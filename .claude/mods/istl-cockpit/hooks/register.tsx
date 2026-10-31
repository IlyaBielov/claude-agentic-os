import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register, Timer } from 'claude-code'

import { notifications, notifyStart, notifyTurn, prNews, reviewNews, ringNews } from './notify'
import type { Ac, AcMedia, AcPlain, AcTest, Board, Claim, Mine, Plain, Reviews, Ticket } from '../types'

// The ticket cockpit: every .worktrees/<KEY>, drawn from .claude/scripts/env/board.sh (the status line's own
// row program + ac-status.sh's criteria), so the pane, the status line and the gates never disagree.
//
// One session, one ticket. The first /dev-<cmd> <KEY> a session runs (or its first edit into
// .worktrees/<KEY>/ or work/<KEY>/ — the status line's ladder: work claims, reading never does) makes KEY
// this session's ticket. From then on:
//   - a /dev-<cmd> for ANOTHER ticket is stopped before it loads anything (typed or the model's Skill call);
//     the way out is a new session, or the deliberate `/dev-cockpit switch <KEY>`;
//   - a ticket another live session holds is stopped in every session but that one (two sessions on one
//     KEY clobber work/ and the worktree);
//   - the pane narrows to this ticket and its criteria; the others shrink to one line with no button.
// Live sessions publish their claim as ${XDG_RUNTIME_DIR}/istl-cache/claims/<session>.json, a heartbeat
// with every refresh; a claim older than STALE_S is a session that is gone.
//
// A second pane, the AC reader, shows one ticket's acceptance criteria in full: the ticket's own wording,
// the state ac-status.sh gave each, the tests under it, and what moved to a later round.
//
// A button only puts a command in the prompt: Enter is the person's, and that typed command is the
// approval phase-launch-guard.sh counts.

const PANE = 'istl-cockpit'
const READER = 'istl-ac'
const SCRIPT = '.claude/scripts/env/board.sh'
const EVERY_MS = 15_000
const STALE_S = 90
const STEPS = ['Research', 'Plan', 'Implement', 'Review', 'Push', 'Merge']
const WAITING = /\b(after|once|until|wait(?:ing)?)\b|чека/i
const KEY = /\b([A-Z][A-Z0-9]+-\d+)\b/
// A ticket key as the person may type it (jira-key.sh upper-cases `istl-7393`), the whole token.
const KEY_TOKEN = /^([a-z][a-z0-9]+-\d+)$/i
const JIRA_BROWSE = /\/browse\/([a-z][a-z0-9]+-\d+)/i
const CMD = /\/dev-[a-z-]+(?: [A-Z][A-Z0-9]+-\d+)?(?: --[a-z-]+)?/
// A slash command as the transcript records it: <command-name>/dev-review</command-name> … <command-args>KEY
const TYPED = /<command-name>\/(dev-[a-z-]+)<\/command-name>\s*<command-args>([^<]*)<\/command-args>/g
// Per-ticket commands that do not pull a ticket into the session's context.
const FREE_COMMANDS = new Set(['dev-exit', 'dev-serve', 'dev-be-serve', 'dev-figma', 'dev-cockpit'])
// Closing and sweeping: refused while another live session holds the ticket, but never claim one — it is
// going away, and the «Можна закрити» lane closes it from whatever session the person is in.
const NO_CLAIM = new Set(['dev-close', 'dev-sweep'])
// ac-status.sh's own marks (lib/ac-status.ts MARK / FATE), so the reader speaks the gates' language.
// one cell each: an en dash is drawn two cells wide in some terminal fonts and shifts its row
const MARK: Record<string, string> = { pass: '✓', likely: '≈', fail: '✗', partial: '~', skipped: '-', open: '·', uncovered: '?', deferred: '»' }
const MARK_COLOR: Record<string, string> = {
  pass: 'success',
  likely: 'suggestion',
  fail: 'error',
  partial: 'error',
  skipped: 'subtle',
  open: 'warning',
  uncovered: 'error',
  deferred: 'suggestion',
}
const FATE: Record<string, string> = { later: 'пізніше', 'post-release': 'після релізу', every: 'на кожному коміті', 'not-fe': 'не фронтенд', already: 'уже виконано' }
const STATE: Record<string, string> = {
  pass: 'пройдено',
  likely: 'ймовірно',
  fail: 'впав',
  partial: 'частково',
  skipped: 'пропущено',
  open: 'відкрито',
  uncovered: 'без сценарію',
  deferred: 'пізніше',
}
// The AC reader's line length for prose: ~80 columns reads; a full-width line does not.
const MEASURE = 84
// ac-ledger.sh's mark for a browser row a Review round opened and the verify agent has not driven yet.
const PENDING = 'not yet tested'
const PENDING_SAID = 'ще не перевірено в браузері — це робить verify на /dev-review'
const ROUTE: Record<string, string> = { unit: 'unit', e2e: 'e2e', check: 'check', manual: 'вручну', verify: 'браузер' }

const board = atom({ plugin: 'istl-cockpit', key: 'board' } as const, null)
const showDone = atom({ plugin: 'istl-cockpit', key: 'showDone' } as const, false)
const mine = atom({ plugin: 'istl-cockpit', key: 'mine' } as const, null)
const others = atom({ plugin: 'istl-cockpit', key: 'others' } as const, [])
const reader = atom({ plugin: 'istl-cockpit', key: 'reader' } as const, null)
// criteria whose tests (`<KEY>#<n>`) or verify media (`<KEY>#<n>:media`) the person opened one by one
const openTests = atom({ plugin: 'istl-cockpit', key: 'openTests' } as const, [])
const plain = atom({ plugin: 'istl-cockpit', key: 'plain' } as const, {})
// per open PR: whom GitHub asks to review it and each reviewer's latest verdict (gh, at most every REVIEWS_S)
const reviews = atom({ plugin: 'istl-cockpit', key: 'reviews' } as const, {})
// a criterion's failure note retold in plain words, keyed by a hash of the raw note (cached in $.store)
const notes = atom({ plugin: 'istl-cockpit', key: 'notes' } as const, {})

const now = () => Math.round(Date.now() / 1000)

// `ending`: the session is closing — no heartbeat may rewrite the claim session.end took down.
// `inFlight`: the refresh running now; the timer, turn.complete and the command share it.
type Ctx = { cwd: string; claims: string; session: string; ending: boolean; inFlight?: Promise<void> }

const claimFile = (ctx: Ctx, session = ctx.session) => `${ctx.claims}/${session}.json`

// The session id can change under a running module with no session.start (/clear, an in-process /resume):
// follow it — the old id's claim comes down, and the ticket is the new conversation's own.
const followSession = async ($: EngineInterface, ctx: Ctx) => {
  const id = await $.session.id()
  if (id === ctx.session) return
  await $.process.run(['rm', '-f', claimFile(ctx)]).catch(() => undefined)
  ctx.session = id
  if (G.__istlCockpit?.timer === timer) G.__istlCockpit = { timer, claim: claimFile(ctx) }
  await update($, mine, () => null)
  await recover($, ctx)
}

// A resumed conversation's ticket, from its transcript: the last /dev-<cmd> <KEY> typed or called that
// ran (a refused Skill call is an error row), `/dev-cockpit switch|release` honoured. Claimed only when no
// live session holds it.
const recover = async ($: EngineInterface, ctx: Ctx) => {
  const rows = await $.session.messages().catch(() => [])
  let found: string | undefined
  for (const row of rows) {
    if (row.role === 'user') {
      for (const m of row.text.matchAll(TYPED)) {
        const [name, args] = [m[1] ?? '', (m[2] ?? '').trim()]
        if (name === 'dev-cockpit') {
          const [verb, arg] = args.split(/\s+/)
          if (verb === 'release') found = undefined
          if (verb === 'switch') found = keyOf(arg ?? '') ?? found
        } else if (!NO_CLAIM.has(name)) {
          found = ticketOf(name, args) ?? found
        }
      }
    }
    for (const use of row.toolUses) {
      if (use.tool !== 'Skill' || use.isError) continue
      const name = String(use.input.skill ?? '')
      if (!NO_CLAIM.has(name)) found = ticketOf(name, String(use.input.args ?? '')) ?? found
    }
  }
  if (found) await claimIfFree($, ctx, found, 'command')
}

const heartbeat = async ($: EngineInterface, ctx: Ctx) => {
  if (ctx.ending) return
  const held = await read($, mine)
  const claim: Claim = { key: held?.key ?? '', session: ctx.session, at: now() }
  await $.fs.write(claimFile(ctx), JSON.stringify(claim)).catch(() => undefined)
}

const readClaims = async ($: EngineInterface, ctx: Ctx) => {
  const entries = await $.fs.list(ctx.claims).catch(() => [])
  const live: Claim[] = []
  for (const entry of entries) {
    if (entry.kind !== 'file' || !entry.name.endsWith('.json') || entry.name === `${ctx.session}.json`) continue
    try {
      const claim = JSON.parse(String(await $.fs.read(`${ctx.claims}/${entry.name}`))) as Claim
      if (claim.key && now() - claim.at <= STALE_S) live.push(claim)
    } catch {
      // a claim being rewritten this instant: the next refresh reads it
    }
  }
  await update($, others, () => live)

  return live
}

const loadBoard = async ($: EngineInterface, ctx: Ctx) => {
  try {
    const { exitCode, stdout, stderr } = await $.process.run(['bash', SCRIPT], { cwd: ctx.cwd, timeoutMs: 60_000 })
    if (exitCode !== 0) throw new Error(stderr.trim().split('\n').pop() || `board.sh: exit ${exitCode}`)
    const next: Board = JSON.parse(stdout)
    const prev = await read($, board)
    await update($, board, () => next)
    ringNews($, prNews(prev, next))
  } catch (err) {
    // keep the last good board on screen: one failed run must not read as «no worktrees»
    await update($, board, prev => ({ ...(prev ?? { tickets: [], remote: '', at: 0 }), error: String(err) }))
  }
}

const refresh = ($: EngineInterface, ctx: Ctx) => {
  ctx.inFlight ??= refreshNow($, ctx).finally(() => {
    ctx.inFlight = undefined
  })

  return ctx.inFlight
}

// The team's GitHub logins → first names (`.claude/team/team.json` people[].github), read once.
let names: Record<string, string> | undefined
const loadNames = async ($: EngineInterface, ctx: Ctx) => {
  if (names) return
  try {
    const team = JSON.parse(String(await $.fs.read(`${ctx.cwd}/.claude/team/team.json`))) as {
      people: { name: string; github?: string }[]
    }
    names = Object.fromEntries(team.people.filter(p => p.github).map(p => [p.github, p.name.split(' ')[0]]))
  } catch {
    names = {}
  }
}
const nameOf = (login: string) => names?.[login] ?? login

// Who each open PR waits for, from GitHub itself: the board's PR cache carries only the review decision.
const REVIEWS_S = 300
const loadReviews = async ($: EngineInterface, ctx: Ctx) => {
  await loadNames($, ctx)
  const held = await read($, reviews)
  for (const t of (await read($, board))?.tickets ?? []) {
    if (!t.pr || t.pr.state !== 'OPEN') continue
    const id = String(t.pr.num)
    if (held[id] && now() - held[id].at < REVIEWS_S) continue
    const repo = /github\.com\/([^/]+\/[^/]+)\/pull\//.exec(t.pr.url)?.[1]
    if (!repo) continue
    try {
      const { exitCode, stdout } = await $.process.run(
        ['gh', 'pr', 'view', id, '-R', repo, '--json', 'reviewRequests,latestReviews'],
        { cwd: ctx.cwd, timeoutMs: 20_000 },
      )
      if (exitCode !== 0) continue
      const pr = JSON.parse(stdout) as {
        reviewRequests?: { login?: string; name?: string }[]
        latestReviews?: { author?: { login?: string }; state?: string }[]
      }
      if (!pr.reviewRequests && !pr.latestReviews) continue
      const next: Reviews = {
        requested: (pr.reviewRequests ?? []).map(r => r.login ?? r.name ?? '').filter(Boolean),
        latest: (pr.latestReviews ?? []).map(r => ({ login: r.author?.login ?? '', state: r.state ?? '' })),
        at: now(),
      }
      await update($, reviews, all => ({ ...all, [id]: next }))
      ringNews($, reviewNews(t.key, t.pr.num, t.pr.url, held[id], next, names ?? {}))
    } catch {
      // gh missing or offline: the card falls back to the resume note
    }
  }
}

const refreshNow = async ($: EngineInterface, ctx: Ctx) => {
  await followSession($, ctx)
  await heartbeat($, ctx)
  await readClaims($, ctx)
  await loadBoard($, ctx)
  void loadReviews($, ctx)
  const open = await read($, reader)
  const t = open ? (await read($, board))?.tickets.find(x => x.key === open) : undefined
  if (t) void retell($, t)
  if (t) void retellNotes($, t)
}

const claim = async ($: EngineInterface, ctx: Ctx, key: string, how: Mine['how']) => {
  await update($, mine, () => ({ key, how, at: now() }))
  await heartbeat($, ctx)
  await openPane($)
}

// Claim `key` unless another live session holds it (an edit or a transcript is no reason to take a ticket
// from the session that works on it).
const claimIfFree = async ($: EngineInterface, ctx: Ctx, key: string, how: Mine['how']) => {
  const busy = (await readClaims($, ctx)).find(c => c.key === key)
  if (busy) {
    $.ui.toast(`${key} уже веде інша сесія, тож ця лишається вільною`)
    return false
  }
  await claim($, ctx, key, how)

  return true
}

// The held ticket's criteria open beside the cockpit by themselves, unfocused — no `a` press needed.
const openPane = async ($: EngineInterface) => {
  const held = await read($, mine)
  const opened = await $.ui.open({ id: PANE, title: held ? `Тікет ${held.key}` : 'Тікети' })
  if (held) await openReader($, held.key, false)

  return opened
}

// ── Plain language. A ticket's criteria are written for whoever verifies them (grep counts, paths, flags);
// the reader retells each in two plain Ukrainian sentences — what it guarantees, how we check it — with a
// small model, once per wording: cached in $.store (across sessions) under a hash of the criteria's text.
const PLAIN_MODEL = 'haiku'
const PLAIN_SYSTEM = `Ти пояснюєш критерії приймання (acceptance criteria) тікета фронтенд-розробнику, який не хоче читати команди.
Для кожного критерію дай:
- "what": одне речення простою українською — що цей критерій гарантує для продукту або коду, без команд, шляхів і прапорців;
- "check": одне коротке речення — як це перевіряємо, людськими словами («пошук у коді не знаходить…», «юніт-тест перевіряє…», «у браузері на ширині 767 px…»);
- "tests": назви тестів у тому ж порядку, перекладені коротко й зрозуміло українською.
Назви з коду (компоненти, пакети, файли) лиши як є й не обгортай у \`code\`. Не вигадуй того, чого немає в тексті.
Усередині текстів не став прямих лапок ": цитати бери в «ялинки».
Пиши грамотною літературною українською: правильні відмінки й узгодження, без кальок з російської та англійської, без канцеляриту.
Відповідай ЛИШЕ JSON-масивом: [{"n":1,"what":"…","check":"…","tests":["…"]}].`

const hash = (text: string) => {
  let h = 5381
  for (let i = 0; i < text.length; i++) h = ((h << 5) + h + text.charCodeAt(i)) | 0

  return (h >>> 0).toString(36)
}

const plainSig = (t: Ticket) => hash(JSON.stringify((t.acs?.items ?? []).map(a => [a.n, a.title, a.text, a.tests.map(s => s.name)])))

// The retellings this module instance is running. A `pending` in $.state with no entry here was started by
// an instance a reload replaced — its call is gone, so it is started again instead of waiting forever.
const telling = new Set<string>()
const PLAIN_TIMEOUT_MS = 90_000
// a ticket with 30+ criteria overruns one reply (cut mid-object), so they are retold in parallel batches
const PLAIN_BATCH = 12

// The model's array of criteria. A reply cut short or one object with a stray quote no longer sinks the rest:
// each `{"n": …}` object is parsed on its own, and the ones that do not parse keep the ticket's own words.
const parsePlain = (text: string): AcPlain[] => {
  const body = text.slice(text.indexOf('['))
  const keep = (list: unknown[]) => list.filter((i): i is AcPlain => typeof (i as AcPlain)?.n === 'number' && typeof (i as AcPlain)?.what === 'string')
  try {
    return keep(JSON.parse(body.slice(0, body.lastIndexOf(']') + 1)) as unknown[])
  } catch {
    const items = body.replace(/^\[\s*/, '').split(/(?<=\})\s*,\s*(?=\{\s*"n"\s*:)/).flatMap(piece => {
      try { return [JSON.parse(piece.trim().replace(/\]$/, ''))] } catch { return [] }
    })
    if (items.length === 0) throw new Error('модель відповіла не JSON-масивом')

    return keep(items)
  }
}

const retell = async ($: EngineInterface, t: Ticket, isRetry = false) => {
  if (!t.acs || t.acs.items.length === 0 || telling.has(t.key)) return
  const sig = plainSig(t)
  const held = (await read($, plain))[t.key]
  // a failed retelling is retried only when the person opens the reader again, never by the timer
  if (held && held.sig === sig && held.state === 'ready') return
  if (held && held.sig === sig && held.state === 'failed' && !isRetry) return
  const stored = (await $.store.get(`plain:${t.key}`)) as Plain | undefined
  if (stored && stored.sig === sig && stored.state === 'ready') {
    await update($, plain, all => ({ ...all, [t.key]: stored }))
    return
  }

  telling.add(t.key)
  const pending: Plain = { sig, state: 'pending', items: [] }
  await update($, plain, all => ({ ...all, [t.key]: pending }))
  const ask = t.acs.items.map(a => ({ n: a.n, title: a.title, text: a.text, tests: a.tests.map(s => s.name) }))
  const batches = Array.from({ length: Math.ceil(ask.length / PLAIN_BATCH) }, (_, i) => ask.slice(i * PLAIN_BATCH, (i + 1) * PLAIN_BATCH))
  const stop = new AbortController()
  const deadline = $.clock.after(PLAIN_TIMEOUT_MS, () => stop.abort())
  let next: Plain
  try {
    const told = await Promise.all(batches.map(async batch => {
      const reply = await $.model.complete(
        {
          model: PLAIN_MODEL,
          system: PLAIN_SYSTEM,
          prompt: `Тікет ${t.key}: ${t.title}\n\nКритерії:\n${JSON.stringify(batch, null, 1)}`,
          maxTokens: 8000,
          effort: 'low',
        },
        { signal: stop.signal },
      )
      if (!reply.isAnswered) {
        throw new Error(reply.reason === 'aborted' ? `модель не відповіла за ${PLAIN_TIMEOUT_MS / 1000} с` : reply.reason)
      }

      return parsePlain(reply.text)
    }))
    next = { sig, state: 'ready', items: told.flat() }
    await $.store.set(`plain:${t.key}`, next)
  } catch (err) {
    next = { sig, state: 'failed', items: [], error: err instanceof Error ? err.message : String(err) }
  } finally {
    deadline.cancel()
    telling.delete(t.key)
  }
  await update($, plain, all => ({ ...all, [t.key]: next }))
}

// A failing criterion's note is what verify / fe-check wrote down for the next round: paths, delays, ids.
// The reader tells it in one or two plain sentences, by the same small model, once per wording.
const NOTE_SYSTEM = `Ти пояснюєш фронтенд-розробнику, що пішло не так під час перевірки критерію приймання.
Тобі дають сирі нотатки перевірки: логи тестів, шляхи до файлів, затримки в мс, ідентифікатори.
Для кожної нотатки напиши 2–3 короткі прості речення, кожне не довше 15 слів:
1) що не працює з погляду користувача; 2) за яких умов; 3) що з цим зараз (причину не знайдено, фікс не допоміг тощо) — лише якщо це видно з нотатки.
Пиши грамотною літературною українською: правильні відмінки й узгодження, без кальок з російської та англійської, без канцеляриту, без крапки з комою і довгих перелічень.
Без шляхів до файлів, мілісекунд, команд, англійських фраз тестів і внутрішніх термінів (модель, розсинхрон, MessageChannel); назви полів і кнопок з інтерфейсу лиши як є. Не вигадуй.
Відповідай ЛИШЕ JSON-масивом рядків у тому ж порядку: ["…","…"].`
// A deferred criterion's reason is the planner's shorthand: a name, a date, ticket.md lines, a commit, r1.
// The reader tells why it left this round and what follows from it, in the same plain register.
const FATE_SYSTEM = `Ти пояснюєш фронтенд-розробнику, чому критерій приймання перенесено з цього раунду.
Тобі дають сирі нотатки плану: імена, дати, номери рядків тікета, хеші комітів, номери раундів (r1, r2).
Для кожної нотатки напиши 1–2 короткі прості речення, кожне не довше 20 слів:
1) хто або що вирішив і чому; 2) хто, коли і де це перевірить або зробить — лише якщо це видно з нотатки.
Не повторюй, що критерій перенесено чи що в цьому раунді він лишається незакритим: це вже видно з картки.
Пиши грамотною літературною українською: правильні відмінки й узгодження, без кальок з російської та англійської, без канцеляриту, без крапки з комою.
Без шляхів до файлів, номерів рядків, хешів комітів, позначок раундів і внутрішніх термінів; імена людей лиши, дату пиши як «12 жовтня». Не вигадуй.
Відповідай ЛИШЕ JSON-масивом рядків у тому ж порядку: ["…","…"].`
// the model that retells notes: grammar matters more than speed here, and a ticket has only a few
const NOTE_MODEL = 'sonnet'
// a new prompt retells every note again: the version is part of each note's cache key
const noteKey = (note: string) => hash(`v2|${note}`)
const fateKey = (note: string) => hash(`fate-v2|${note}`)
const noting = new Set<string>()

const retellNotes = async ($: EngineInterface, t: Ticket) => {
  const items = t.acs?.items ?? []
  try {
    await retellEach($, [...new Set(items.filter(a => a.note && a.state !== 'pass').map(a => a.note))], NOTE_SYSTEM, noteKey)
    await retellEach($, [...new Set(items.filter(a => a.fateNote && a.state === 'deferred').map(a => a.fateNote))], FATE_SYSTEM, fateKey)
  } catch {
    // the store went away under a read (a reload, a closed session): the raw notes stay, the next open asks again
  }
}

const retellEach = async ($: EngineInterface, raw: string[], system: string, noteKey: (note: string) => string) => {
  const held = await read($, notes)
  const ask: string[] = []
  for (const note of raw) {
    const h = noteKey(note)
    if (held[h] || noting.has(h)) continue
    const stored = (await $.store.get(`note:${h}`)) as string | undefined
    if (stored) await update($, notes, all => ({ ...all, [h]: stored }))
    else ask.push(note)
  }
  if (ask.length === 0) return
  for (const note of ask) noting.add(noteKey(note))
  const stop = new AbortController()
  const deadline = $.clock.after(PLAIN_TIMEOUT_MS, () => stop.abort())
  try {
    const reply = await $.model.complete(
      { model: NOTE_MODEL, system, prompt: JSON.stringify(ask, null, 1), maxTokens: 4000, effort: 'low' },
      { signal: stop.signal },
    )
    if (!reply.isAnswered) return
    const said = JSON.parse(reply.text.slice(reply.text.indexOf('['), reply.text.lastIndexOf(']') + 1)) as unknown[]
    for (const [i, note] of ask.entries()) {
      const text = said[i]
      if (typeof text !== 'string' || !text.trim()) continue
      await $.store.set(`note:${noteKey(note)}`, text.trim())
      await update($, notes, all => ({ ...all, [noteKey(note)]: text.trim() }))
    }
  } catch {
    // the raw note stays on screen; the next open asks again
  } finally {
    deadline.cancel()
    for (const note of ask) noting.delete(noteKey(note))
  }
}

const openReader = async ($: EngineInterface, key: string, focus: boolean) => {
  await update($, reader, () => key)
  const t = (await read($, board))?.tickets.find(x => x.key === key)
  // a failed retelling is retried only on the person's own open, never on the automatic one
  if (t) void retell($, t, focus)
  if (t) void retellNotes($, t)

  return $.ui.open({ id: READER, title: `AC ${key}`, ...(focus ? { focus: true } : {}) })
}

// The ticket an argument string names: its first token when that is a key (any case) or a Jira link.
// A key further in is free text (`/dev-retro ISTL-1 like AC-3`), never the ticket.
const keyOf = (args: string) => {
  const first = args.trim().split(/\s+/)[0] ?? ''
  const key = KEY_TOKEN.exec(first)?.[1] ?? JIRA_BROWSE.exec(first)?.[1]

  return key?.toUpperCase()
}

// The ticket a /dev-<cmd> call names, or undefined when the call is not per-ticket.
const ticketOf = (name: string, args: string) => {
  if (!name.startsWith('dev-') || FREE_COMMANDS.has(name)) return undefined

  return keyOf(args)
}

// Why a /dev-<cmd> for `key` must not run in this session, or undefined when it may. Reads the claims
// fresh: a session that claimed the ticket a second ago counts.
const refusal = async ($: EngineInterface, ctx: Ctx, key: string, name: string) => {
  const held = NO_CLAIM.has(name) ? null : await read($, mine)
  const busy = (await readClaims($, ctx)).find(c => c.key === key)
  if (busy) {
    return `${key} уже веде інша сесія (була активна ${ago(busy.at)} тому). Продовжуй там: дві сесії на одному тікеті затирають одна одній work/ і worktree.`
  }
  if (held && held.key !== key) {
    return `Ця сесія веде ${held.key}. Для ${key} відкрий нову сесію — або, якщо справді переходиш, /dev-cockpit switch ${key}.`
  }

  return undefined
}

type Lane = 'mine' | 'waiting' | 'done' | 'busy' | 'close'

// What the NEXT note says beyond the command itself ("after Dmytro approves").
const reason = (t: Ticket) => t.next.replace(CMD, '').replace(/\s+/g, ' ').trim()

// What each next command does, in words, for a card that waits.
const DOES: Record<string, string> = {
  '/dev-merge': 'мерж PR у dev',
  '/dev-push': 'коміт, push і PR',
  '/dev-review': 'рев’ю і перевірка в браузері',
  '/dev-implement': 'виправлення',
  '/dev-close': 'ретро, специфікація й прибирання',
}
const NOT_A_NAME = new Set(['PR', 'The', 'Merge', 'Review', 'CI', 'PM'])

// Why a card waits and what follows, in plain Ukrainian, from the PR's own state (GitHub, via board.sh) and
// the person named in the resume note (`after Dmytro approves`); a note it cannot read is shown as written.
// Ukrainian plural: 1 файл · 2–4 файли · 5+ файлів (11–14 always the last).
const plural = (n: number, [one, few, many]: [string, string, string]) => {
  const d = n % 10
  const dd = n % 100
  if (d === 1 && dd !== 11) return one
  if (d >= 2 && d <= 4 && (dd < 12 || dd > 14)) return few
  return many
}
const both = (who: string[]) => (who.length > 1 ? `${who.slice(0, -1).join(', ')} і ${who[who.length - 1]}` : who[0])

const waitFor = (t: Ticket, rv?: Reviews) => {
  const note = reason(t)
  const named = [...note.matchAll(/\b([A-Z][a-z]+)\b/g)].map(m => m[1] ?? '').find(w => !NOT_A_NAME.has(w))
  let wait = ''
  if (t.pr && t.pr.state === 'OPEN') {
    const pr = `PR #${t.pr.num}`
    // GitHub's own reviewers first; the note's name only while they are not fetched yet
    const requested = rv?.requested.map(nameOf) ?? []
    const by = (state: string) => (rv?.latest ?? []).filter(r => r.state === state).map(r => nameOf(r.login))
    const reviewed = new Set((rv?.latest ?? []).map(r => nameOf(r.login)))
    const changes = by('CHANGES_REQUESTED')
    const commented = by('COMMENTED')
    if (t.pr.review === 'approved') wait = `${pr} апрувнули — можна мержити`
    else if (changes.length) wait = `${both(changes)} ${changes.length > 1 ? 'просять' : 'просить'} зміни в ${pr} — треба виправити`
    else if (requested.length) {
      const again = requested.some(w => reviewed.has(w))
      const many = requested.length > 1
      wait = `чекає, поки ${both(requested)} ${again ? (many ? 'ще раз переглянуть' : 'ще раз перегляне') : many ? 'переглянуть і апрувнуть' : 'перегляне й апрувне'} ${pr}`
    } else if (commented.length) wait = `у ${pr} є коментарі від ${both(commented)} — треба відповісти`
    else if (rv) wait = `${pr} без рев’юера — признач когось у GitHub`
    else if (named) wait = `чекає, поки ${named} ${/re-?review/i.test(note) ? 'ще раз перегляне' : 'апрувне'} ${pr}`
    else wait = `чекає на рев’ю ${pr}`
  } else if (note) wait = note
  const cmd = t.cmd.split(' ')[0] ?? ''
  // a merge after the approval is every waiting card's next step: the lane says it once, a card only another
  const then = t.cmd && cmd !== '/dev-merge' ? `${t.cmd}${DOES[cmd] ? ` — ${DOES[cmd]}` : ''}` : ''

  return { wait, then, isMerge: cmd === '/dev-merge' }
}

// A ticket whose work is over: in dev and its spec synced, or its PR merged. Only its cache is left —
// the worktree (1–2 GB), work/<KEY>/, the port — and /dev-close clears it (only the teardown for a synced
// spec) after its own merge check and the person's pick.
const closable = (t: Ticket) => t.rank >= 8 || (t.pr?.state === 'MERGED' && t.rank >= 6)
const closeCmd = (t: Ticket) => (/^\/dev-close\b/.test(t.cmd) ? t.cmd : `/dev-close ${t.key}`)

const lane = (t: Ticket): Lane => {
  if (t.gate === 'gate' || t.git.dirty > 0 || t.git.ahead > 0) return 'mine'
  if (closable(t)) return 'close'
  if (t.rank >= 7) return 'done'
  // GitHub's verdict beats the resume note: an approved PR or requested changes is the person's move now
  if (t.pr?.state === 'OPEN' && (t.pr.review === 'approved' || t.pr.review === 'changes')) return 'mine'
  if (WAITING.test(reason(t))) return 'waiting'
  return 'mine'
}

type Glyph = { mark: string; color: string; why: string }

const glyph = (t: Ticket): Glyph => {
  if (t.gate === 'gate') return { mark: '◆', color: 'warning', why: 'гейт чекає на тебе' }
  if (t.git.dirty > 0) return { mark: '●', color: 'warning', why: `${t.git.dirty} ${plural(t.git.dirty, ['файл', 'файли', 'файлів'])} не закомічено` }
  if (t.git.ahead > 0) return { mark: '●', color: 'warning', why: `${t.git.ahead} ${plural(t.git.ahead, ['коміт', 'коміти', 'комітів'])} не запушено` }
  if (t.rank >= 7) return { mark: '✓', color: 'success', why: t.rank >= 8 ? 'специфікацію синхронізовано' : 'у dev' }
  // a step started and never closed: live work only while it is fresh, else a /dev- command left open
  if (t.gate === 'active') {
    const stale = t.touched > 0 && now() - t.touched > 3600
    return { mark: '◐', color: 'suggestion', why: stale ? `${t.step} почато ${ago(t.touched)} тому, не завершено` : 'у роботі' }
  }
  return { mark: '○', color: 'subtle', why: '' }
}

// "AC 6/7" and the colour it reads in: green all done, red something failed, amber open work.
const acBadge = (t: Ticket) => {
  if (!t.acs) return undefined
  const { done, total, failed, likely, later } = t.acs
  if (total === 0) return { text: `AC » ${later}`, color: 'subtle' }
  const color = failed > 0 ? 'error' : done === total ? 'success' : 'warning'

  return { text: `AC ${done}/${total}${likely > 0 ? ` ≈${likely}` : ''}`, color }
}

const ago = (sec: number) => {
  if (!sec) return ''
  const s = Math.max(0, now() - sec)
  if (s < 10) return 'щойно'
  if (s < 60) return `${s} с`
  if (s < 3600) return `${Math.round(s / 60)} хв`
  if (s < 86400) return `${Math.round(s / 3600)} год`
  return `${Math.round(s / 86400)} дн`
}

// The session guard is advisory — the OS's own hooks (phase-launch-guard.sh, path-guard.sh) hold the flow —
// so a broken mod must never stop the person's work: it lets the call through, and says the guard was off.
const failOpen = <E, R>($: EngineInterface, e: E, next: (e: E) => R): R => {
  $.ui.toast('кокпіт: перевірку «одна сесія — один тікет» пропущено через помилку моду')

  return next(e)
}

const fit = (text: string, room: number) => (text.length <= room ? text : `${text.slice(0, Math.max(1, room - 1))}…`)

// The session's refresh loop, module-wide so the boot below can start it (register resets all three).
let ctx: Ctx | undefined
let timer: Timer | undefined
let booting: Promise<void> | undefined
// A /reload-plugins re-imports this module and the old instance's timer kept heart-beating the old session id,
// so the ticket read as held by another session: one instance per process, the new one stops the old (L-093).
const G = globalThis as { __istlCockpit?: { timer?: Timer; claim?: string } }
// the previous instance's claim, taken down by the next boot (register has no engine to run `rm`)
let stale: string | undefined

// The refresh loop. session.start boots it; a /reload-plugins re-runs register but not session.start, so
// the first render, turn or command after a reload boots it too — else the board freezes where it was.
const boot = async ($: EngineInterface, cwd: string) => {
  const has = await $.fs.stat(`${cwd}/${SCRIPT}`).then(() => true, () => false)
  if (!has) return
  const runtime = (await $.env.get('XDG_RUNTIME_DIR')) || '/tmp'
  const next: Ctx = { cwd, claims: `${runtime}/istl-cache/claims`, session: await $.session.id(), ending: false }
  await $.process.run(['mkdir', '-p', next.claims]).catch(() => undefined)
  // claims of sessions gone for a day: a crash never ran session.end
  await $.process
    .run(['find', next.claims, '-name', '*.json', '-mmin', '+1440', '-delete'])
    .catch(() => undefined)

  // The loop first: nothing below may leave the board frozen (a reload's second register of the command
  // is one such thing).
  ctx = next
  timer?.cancel()
  if (stale && stale !== claimFile(next)) await $.process.run(['rm', '-f', stale]).catch(() => undefined)
  stale = undefined
  timer = $.clock.every(EVERY_MS, () => void refresh($, next))
  G.__istlCockpit = { timer, claim: claimFile(next) }

  // A resumed session: its ticket from the transcript.
  if (!(await read($, mine))) await recover($, next).catch(() => undefined)

  await $.command
    .register({
      name: 'dev-cockpit',
      description: 'Кокпіт тікетів · ac <KEY> — критерії · switch <KEY> — перевести сесію на тікет · release — звільнити сесію',
    })
    .catch(() => undefined)
  await notifyStart($)
  await refresh($, next)
}
const ensure = ($: EngineInterface) => {
  if (ctx || booting) return
  // the root, not the cwd: a shell `cd` into a worktree before a reload must not turn the cockpit off
  booting = $.session
    .root()
    .then(root => boot($, root))
    .catch(err => $.ui.toast(`кокпіт не оновлюється: ${String(err)}`))
    .finally(() => {
      booting = undefined
    })
}

export const register: Register = on => {
  G.__istlCockpit?.timer?.cancel()
  stale = G.__istlCockpit?.claim
  G.__istlCockpit = undefined
  ctx = undefined
  timer = undefined
  booting = undefined

  notifications(on)

  on('session.start', async ($, e, next) => {
    await boot($, e.cwd)
    if (ctx) void openPane($)

    return next(e)
  })

  on('session.end', async ($, e, next) => {
    if (!ctx) return next(e)
    // A /clear goes on under a new session id with no session.start: the next refresh follows the new id
    // (followSession). Any other end: stop the heartbeat first, so nothing rewrites the claim after the rm.
    if (e.reason !== 'clear') {
      ctx.ending = true
      timer?.cancel()
      await ctx.inFlight?.catch(() => undefined)
    }
    await $.process.run(['rm', '-f', claimFile(ctx)]).catch(() => undefined)

    return next(e)
  })

  on('command.run', { command: 'dev-cockpit' }, async ($, e) => {
    ensure($)
    await booting
    if (!ctx) return { text: 'Кокпіт працює лише в робочому просторі ispeedtolead.' }
    const [verb, arg] = e.args.trim().split(/\s+/)
    const key = arg ? keyOf(arg) : undefined

    if (verb === 'switch') {
      if (!key) return { text: 'Вкажи тікет: /dev-cockpit switch ISTL-1234' }
      const busy = (await readClaims($, ctx)).find(c => c.key === key)
      if (busy) return { text: `${key} уже веде інша сесія (була активна ${ago(busy.at)} тому) — перейди туди.` }
      await claim($, ctx, key, 'switch')
      if (await read($, reader)) await update($, reader, () => key)

      return { text: `Сесія тепер веде ${key}.` }
    }
    if (verb === 'release') {
      await update($, mine, () => null)
      await heartbeat($, ctx)
      await openPane($)

      return { text: 'Сесію звільнено: наступна /dev-команда закріпить новий тікет.' }
    }
    if (verb === 'ac') {
      const target = key ?? (await read($, mine))?.key
      if (!target) return { text: 'Вкажи тікет: /dev-cockpit ac ISTL-1234' }
      await loadBoard($, ctx)
      const opened = await openReader($, target, true)

      return { text: opened.isPlaced ? `Критерії ${target} відкрито.` : `Панель чекає місця: ${opened.reason}` }
    }
    await refresh($, ctx)
    const opened = await openPane($)

    return { text: opened.isPlaced ? 'Кокпіт відкрито.' : `Кокпіт чекає місця: ${opened.reason}` }
  })

  // The person's /dev-<cmd> <KEY>: stopped before the skill renders when the ticket is not this session's.
  // It claims only once the command went through: a hook beneath may still stop it.
  on('prompt.submit', async ($, e, next) => {
    ensure($)
    const name = e.command?.name ?? ''
    const key = e.command && ticketOf(name, e.command.args)
    if (!key || !ctx) return next(e)
    const why = await refusal($, ctx, key, name)
    if (why) {
      $.ui.toast(why, { timeoutMs: 8000 })

      return { drop: why }
    }
    const done = await next(e)
    if (!('drop' in done && done.drop) && !NO_CLAIM.has(name) && !(await read($, mine))) await claim($, ctx, key, 'command')

    return done
  }).catch(failOpen)

  // The model's own Skill call for a /dev-<cmd>, and edits into a ticket's worktree or work dir.
  // A claim lands only when the call went through: phase-launch-guard.sh and the other settings hooks run
  // beneath every plugin, and a call they deny claims nothing.
  on('tool.call', async ($, e, next) => {
    if (!ctx) return next(e)
    if (e.tool === 'Skill') {
      const name = String(e.skill ?? '')
      const key = ticketOf(name, String(e.args ?? ''))
      if (!key) return next(e)
      const why = await refusal($, ctx, key, name)
      if (why) return { deny: why }
      const done = await next(e)
      if (!done.deny && !done.isError && !NO_CLAIM.has(name) && !(await read($, mine))) await claim($, ctx, key, 'command')

      return done
    }
    if (e.tool === 'Edit' || e.tool === 'Write' || e.tool === 'NotebookEdit') {
      const path = String('file_path' in e ? e.file_path : 'notebook_path' in e ? e.notebook_path : '')
      const key = /\/(?:\.worktrees|\.claude\/work)\/([A-Z][A-Z0-9]+-\d+)\//.exec(path)?.[1]
      const done = await next(e)
      const held = await read($, mine)
      if (key && !done.deny && !done.isError) {
        if (!held) await claimIfFree($, ctx, key, 'edit')
        else if (held.key !== key) $.ui.toast(`Правка в ${key}, а сесія веде ${held.key}`)
      }

      return done
    }

    return next(e)
  }).catch(failOpen)

  on('turn.complete', async ($, e, next) => {
    ensure($)
    notifyTurn($, e)
    if (ctx) void refresh($, ctx)

    return next(e)
  })

  // ── The cockpit pane
  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    ensure($)
    const { Box, Text, Button, Link } = $.ui.resolve(e)
    const data = await read($, board)
    const isDoneOpen = await read($, showDone)
    const held = await read($, mine)
    const busy = new Map((await read($, others)).map(c => [c.key, c] as const))
    const revs = await read($, reviews)
    // air off the frame: one column left (marginLeft), two right — they read the same beside the border
    const width = Math.max(30, e.props.bodyColumns - 3)

    if (data === null) return <Text dimColor>Завантажую…</Text>

    const remoteUp = data.remote === 'up'
    let hotkey = 0

    const bar = (t: Ticket) => {
      const current = t.gate === 'gate' ? 'warning' : t.gate === 'active' ? 'suggestion' : 'success'

      return STEPS.map((_, i) => {
        const n = i + 1
        const color = n < t.rank || t.rank >= 7 ? 'success' : n === t.rank ? current : 'subtle'

        return (
          <Text key={`s${n}`} color={color} bold={n === t.rank}>
            {n <= t.rank || t.rank >= 7 ? '━━' : '──'}
            {n < STEPS.length ? ' ' : ''}
          </Text>
        )
      })
    }

    const stepName = (t: Ticket) =>
      `${t.rank >= 8 ? 'Spec' : t.rank === 7 ? 'Retro' : t.step || 'без state.md'}${t.rank >= 1 && t.rank <= 6 ? ` ${t.rank}/6` : ''}`

    // `quiet`: a waiting card's own sentence already says why it waits — no state word in front of the PR
    const meta = (t: Ticket, quiet = false) => {
      const parts: JSX.Element[] = []
      const sep = (k: string) => <Text key={k} dimColor> · </Text>
      const g = glyph(t)
      if (g.why && !quiet) parts.push(<Text key="why" color={g.color}>{g.why}</Text>)
      if (t.pr) {
        const conflict = t.pr.state === 'OPEN' && t.pr.merge === 'conflict'
        if (parts.length) parts.push(sep('s1'))
        parts.push(
          <Link key="pr" href={t.pr.url}>
            <Text dimColor={!conflict}>#{t.pr.num} {t.pr.state.toLowerCase()}</Text>
          </Link>,
        )
        if (conflict) parts.push(<Text key="cf" color="error"> конфлікт</Text>)
        if (t.pr.ci === 'fail') parts.push(<Text key="ci" color="error"> CI ✗</Text>)
        if (t.pr.review === 'approved') parts.push(<Text key="ap" color="success"> ✓ appr</Text>)
      }
      if (t.port) {
        if (parts.length) parts.push(sep('s2'))
        parts.push(
          t.serving ? (
            <Link key="port" href={`http://localhost:${t.port}`}>
              <Text color="success">▶ :{t.port}</Text>
            </Link>
          ) : (
            <Text key="port" dimColor>:{t.port}</Text>
          ),
        )
      }

      return parts
    }

    // The action a ticket offers HERE: fill this prompt (this session's ticket, or any free ticket while
    // the session holds none) · nothing (another live session holds it).
    const action = (t: Ticket, isPrimary: boolean) => {
      const other = busy.get(t.key)
      if (other) return <Text dimColor>⚇ веде інша сесія · {ago(other.at)}</Text>
      if (!t.cmd) return null
      const key = hotkey < 9 ? String(++hotkey) : undefined

      return (
        <Button
          key={`run-${t.key}`}
          label={`▶ ${t.cmd}`}
          hotkey={key}
          variant={isPrimary || t.gate === 'gate' ? 'primary' : undefined}
          dimColor={!isPrimary && t.gate !== 'gate'}
          onPress={() => void $.prompt.fill({ text: t.cmd })}
        />
      )
    }

    const acButton = (t: Ticket, hot?: string) => {
      const badge = acBadge(t)
      if (!badge) return null

      return (
        <Button
          key={`ac-${t.key}`}
          plain
          hotkey={hot}
          dimColor={badge.color === 'success'}
          label={`${badge.text} ▸`}
          onPress={() => void openReader($, t.key, true)}
        />
      )
    }

    // The criteria in one line each, for this session's ticket: what is left reads first.
    const acList = (t: Ticket) => {
      if (!t.acs) return null
      const live = t.acs.items.filter(a => a.state !== 'deferred')
      const room = width - 9

      return (
        <Box flexDirection="column" paddingLeft={2} marginY={1}>
          {live.map(a => (
            <Box key={`a${a.n}`}>
              <Text color={MARK_COLOR[a.state] ?? 'text'}>{MARK[a.state] ?? '·'} </Text>
              <Text dimColor>AC{String(a.n).padEnd(3)}</Text>
              <Text dimColor={a.state === 'pass'}>{fit(a.title || a.text, room)}</Text>
            </Box>
          ))}
          {t.acs.later > 0 && <Text dimColor>» ще {t.acs.later} перенесено на пізніше</Text>}
        </Box>
      )
    }

    const card = (t: Ticket, opts: { withAction: boolean; isPrimary?: boolean }) => {
      const g = glyph(t)
      const why = reason(t)
      const room = width - 3
      const other = busy.get(t.key)
      const waits = waitFor(t, t.pr ? revs[String(t.pr.num)] : undefined)
      // waits on someone outside: whom and for what in one sentence, the criteria at its end; PR and serve under it
      const isWaiting = !opts.withAction && !other

      return (
        <Box key={t.key} flexDirection="column" marginBottom={1}>
          <Box justifyContent="space-between">
            <Box>
              <Text color={g.color}>{g.mark} </Text>
              <Link href={t.jira}>
                <Text bold>{t.key}</Text>
              </Link>
              <Text> </Text>
              {bar(t)}
              <Text dimColor> {stepName(t)}</Text>
            </Box>
            {/* when the ticket's flow last moved (state.md's last line), not when the code changed */}
            <Text dimColor>{t.touched ? `крок ${ago(t.touched)}${ago(t.touched) === 'щойно' ? '' : ' тому'}` : ''}</Text>
          </Box>
          {t.title && (
            <Box paddingLeft={2}>
              <Text>{fit(t.title, room)}</Text>
            </Box>
          )}
          {isWaiting ? (
            <>
              <Box paddingLeft={2} justifyContent="space-between">
                <Box flexShrink={1} marginRight={2}>
                  <Text color="suggestion">⏳ {waits.wait || 'чекає інших'}</Text>
                </Box>
                {acButton(t)}
              </Box>
              <Box paddingLeft={2}>{meta(t, true)}</Box>
            </>
          ) : (
            <Box paddingLeft={2}>{meta(t)}</Box>
          )}
          {why && opts.isPrimary && (
            <Box paddingLeft={2}>
              <Text dimColor>↳ {fit(why, room - 2)}</Text>
            </Box>
          )}
          {opts.isPrimary && acList(t)}
          {isWaiting && waits.then && (
            <Box paddingLeft={2}>
              <Text dimColor>↳ далі {waits.then}</Text>
            </Box>
          )}
          {/* one footer, aligned with the title: what to do left, its criteria right */}
          {!isWaiting && (
            <Box paddingLeft={2} justifyContent="space-between">
              {action(t, opts.isPrimary ?? false) ?? <Text> </Text>}
              {acButton(t, opts.isPrimary ? 'a' : undefined)}
            </Box>
          )}
        </Box>
      )
    }

    // A finished ticket: why it is done, what its note still asks first, and the command that clears it.
    const closeCard = (t: Ticket) => {
      const note = WAITING.test(reason(t)) ? reason(t) : ''
      const cmd = closeCmd(t)
      const key = hotkey < 9 ? String(++hotkey) : undefined

      return (
        <Box key={t.key} flexDirection="column" marginBottom={1}>
          <Box justifyContent="space-between">
            <Box>
              <Text color="success">✓ </Text>
              <Link href={t.jira}>
                <Text bold>{t.key}</Text>
              </Link>
              <Text> </Text>
              {bar(t)}
              <Text dimColor> {stepName(t)}</Text>
            </Box>
            <Text dimColor>{t.touched ? `крок ${ago(t.touched)} тому` : ''}</Text>
          </Box>
          {t.title && (
            <Box paddingLeft={2}>
              <Text>{fit(t.title, width - 3)}</Text>
            </Box>
          )}
          <Box paddingLeft={2} width={width}>
            <Text color="success">
              {t.rank >= 8
                ? 'У dev, специфікацію синхронізовано. Лишилися тільки worktree і кеш тікета.'
                : `PR #${t.pr?.num} змерджено в dev. Лишилися тільки worktree і кеш тікета.`}
            </Text>
          </Box>
          {note && (
            <Box paddingLeft={2} width={width}>
              <Text dimColor>↳ спершу: {note}</Text>
            </Box>
          )}
          <Box paddingLeft={2}>
            <Button
              key={`close-${t.key}`}
              label={`▶ ${cmd}`}
              hotkey={key}
              dimColor
              onPress={() => void $.prompt.fill({ text: cmd })}
            />
          </Box>
        </Box>
      )
    }

    // One line: glyph · key · bar · step · AC — for the tickets that are not this session's.
    const line = (t: Ticket) => {
      const g = glyph(t)
      const other = busy.get(t.key)
      const badge = acBadge(t)

      return (
        <Box key={t.key} justifyContent="space-between">
          <Box>
            <Text color={g.color}>{g.mark} </Text>
            <Link href={t.jira}>
              <Text dimColor>{t.key}</Text>
            </Link>
            <Text> </Text>
            {bar(t)}
            <Text dimColor> {stepName(t)}</Text>
          </Box>
          {other ? (
            <Text dimColor>⚇ веде інша сесія · {ago(other.at)}</Text>
          ) : closable(t) ? (
            <Text color="success">можна закрити · {closeCmd(t).split(' ')[0]}</Text>
          ) : (
            <Text dimColor>{badge?.text ?? g.why}</Text>
          )}
        </Box>
      )
    }

    const header = (label: string, count: number | undefined, color: string) => {
      const tail = count === undefined ? '' : ` ${count}`
      // the title centred between two rules: ──── ТВІЙ ХІД 2 ────
      const rules = Math.max(0, width - label.length - tail.length - 2)
      const left = Math.floor(rules / 2)

      return (
        <Box marginBottom={1}>
          <Text dimColor>{'─'.repeat(left)} </Text>
          <Text bold color={color}>{label.toUpperCase()}</Text>
          <Text dimColor>{tail} {'─'.repeat(rules - left)}</Text>
        </Box>
      )
    }

    const status = (
      <Box justifyContent="space-between" marginTop={1} marginBottom={1}>
        <Text dimColor>
          {held ? `Ця сесія веде ${held.key}` : 'Ця сесія ще не взяла тікет'}
          {busy.size > 0
            ? ` · ${both([...busy.keys()].sort())} ${busy.size === 1 ? 'веде інша сесія' : 'ведуть інші сесії'}`
            : ''}
        </Text>
        <Text color={remoteUp ? 'success' : 'error'}>{remoteUp ? '● dev API' : '● dev API недоступний'}</Text>
      </Box>
    )
    const error = data.error && (
      <Box marginBottom={1}>
        <Text color="error">✗ {fit(data.error, width - 2)}</Text>
      </Box>
    )

    // ── Focused: this session holds a ticket — it, full, with its criteria; the rest, one line each.
    if (held) {
      const own = data.tickets.find(t => t.key === held.key)
      const rest = data.tickets.filter(t => t.key !== held.key)

      return (
        <Box flexDirection="column" width={width} marginLeft={1}>
          {status}
          {error}
          {header('Ця сесія', undefined, 'claude')}
          {own ? (
            card(own, { withAction: true, isPrimary: true })
          ) : (
            <Box marginBottom={1}>
              <Text dimColor>{held.key}: немає worktree — /dev-research ще не запускали або тікет уже закрито.</Text>
            </Box>
          )}
          {rest.length > 0 && header('Інші тікети', rest.length, 'subtle')}
          {rest.map(line)}
          <Box marginTop={1}>
            <Text dimColor>інший тікет — у новій сесії · /dev-cockpit ac|switch &lt;KEY&gt; · release</Text>
          </Box>
        </Box>
      )
    }

    // ── Free: no ticket yet — the whole inbox, the first /dev- command claims the session.
    // A ticket another live session holds is not this session's move: it reads as one line, out of the way.
    const lanes: Record<Lane, Ticket[]> = { mine: [], waiting: [], done: [], busy: [], close: [] }
    for (const t of data.tickets) lanes[busy.has(t.key) ? 'busy' : lane(t)].push(t)

    return (
      <Box flexDirection="column" width={width} marginLeft={1}>
        {status}
        {error}
        {data.tickets.length === 0 && <Text dimColor>Немає worktree — почни з /dev-research &lt;KEY&gt;</Text>}

        {lanes.mine.length > 0 && header('Твій хід', lanes.mine.length, 'warning')}
        {lanes.mine.map(t => card(t, { withAction: true }))}

        {lanes.waiting.length > 0 && header('Чекає інших', lanes.waiting.length, 'suggestion')}
        {lanes.waiting.map(t => card(t, { withAction: false }))}
        {lanes.waiting.some(t => waitFor(t).isMerge) && (
          <Box marginBottom={1}>
            <Text dimColor>↳ після апруву — /dev-merge &lt;KEY&gt;; конфлікти з dev розв’язує merge-коміт</Text>
          </Box>
        )}

        {lanes.close.length > 0 && header('Можна закрити', lanes.close.length, 'success')}
        {lanes.close.map(closeCard)}

        {lanes.busy.length > 0 && header('В інших сесіях', lanes.busy.length, 'subtle')}
        {lanes.busy.map(line)}
        {lanes.busy.length > 0 && <Text> </Text>}

        {lanes.done.length > 0 && (
          <Box marginBottom={1}>
            <Button
              key="toggle-done"
              plain
              dimColor
              hotkey="d"
              label={`${isDoneOpen ? '▾' : '▸'} Готово ${lanes.done.length}`}
              onPress={() => void update($, showDone, open => !open)}
            />
          </Box>
        )}
        {isDoneOpen && lanes.done.map(t => card(t, { withAction: true }))}

        <Text dimColor>перша /dev-команда закріпить тікет за сесією · оновлено {ago(data.at) || '—'}</Text>
      </Box>
    )
  })

  // ── The AC reader: one ticket's criteria, laid out to be read — a chip and a short title per criterion,
  // the ticket's own wording under a rule at a readable measure, the tests folded to one line once they pass.
  on('ui.render', { component: 'Pane', requestId: READER }, async ($, e) => {
    const { Box, Text, Button, Link } = $.ui.resolve(e)
    const data = await read($, board)
    const key = await read($, reader)
    const opened = await read($, openTests)
    const toldNotes = await read($, notes)
    // air off the frame: one column left (marginLeft), two right — they read the same beside the border
    const width = Math.max(30, e.props.bodyColumns - 3)
    // prose reads best at a bounded measure, however wide the pane is
    const measure = Math.min(width - 4, MEASURE)
    const t = data?.tickets.find(x => x.key === key)

    if (!key || !t) return <Text dimColor>{key ? `${key}: немає worktree` : 'Вибери тікет: /dev-cockpit ac ISTL-1234'}</Text>
    if (!t.acs) return <Text dimColor>{key}: критеріїв ще немає — їх додають /dev-research (ticket.md) і /dev-plan.</Text>

    const live = t.acs.items.filter(a => a.state !== 'deferred')
    const later = t.acs.items.filter(a => a.state === 'deferred')
    const badge = acBadge(t)
    const told = (await read($, plain))[t.key]
    const toldOf = (n: number) => (told?.state === 'ready' ? told.items.find(i => i.n === n) : undefined)

    const rule = (k: string) => (
      <Box key={k} marginY={1}>
        <Text dimColor>{'┄'.repeat(Math.max(0, width))}</Text>
      </Box>
    )

    // A paragraph: the ticket's own words · what it guarantees · how we check it, a blank line between, each
    // under its own coloured name. A marked one (» fate, ! note) keeps its mark in a gutter, so wrapped lines
    // align under the text. The name sits outside the body's dim, so it keeps its colour on a done criterion.
    const prose = (
      k: string,
      text: string,
      opts: { gutter?: string; color?: string; dim?: boolean; gap?: boolean; label?: [name: string, color: string] },
    ) => (
      <Box key={k} paddingLeft={1} width={measure + 3} marginTop={opts.gap ? 1 : 0}>
        {opts.gutter !== undefined && <Text color={opts.color} dimColor={!opts.color}>{opts.gutter.padEnd(2)}</Text>}
        <Box width={measure}>
          <Text>
            {opts.label && <Text bold color={opts.label[1]}>{opts.label[0]} </Text>}
            <Text color={opts.color} dimColor={opts.dim}>{text}</Text>
          </Text>
        </Box>
      </Box>
    )

    // A test's note that only repeats its criterion's (shown above it, often prefixed with the test's name)
    // is said once, not under every test; any other note is shown whole — the rows show only once opened.
    // A test row: its name, a dashed leader, and how it is proven flush right, under the criterion's state
    // (the list sits 3 columns in: the tests' own indent plus the expanded list's).
    // A test's note is nested one step under its name (the mark's two columns plus a two-column tab), so it
    // reads as the test's own; wrapped lines align with its first.
    const test = (s: AcTest, i: number, name: string, said?: string) => {
      const hasNote = Boolean(s.note) && !said?.includes(s.note)
      const route = `${s.headline ? '★ ' : ''}${ROUTE[s.route] ?? s.route}`
      const room = width - 3 - 2 - route.length - 2
      const shown = fit(name, room - 3)

      return (
        <Box key={`t${i}`} flexDirection="column">
          <Box>
            <Text color={MARK_COLOR[s.state] ?? 'text'}>{MARK[s.state] ?? '·'} </Text>
            <Text bold={s.headline} dimColor={s.state === 'pass' && !s.headline}>{shown}</Text>
            <Text dimColor> {'-'.repeat(Math.max(1, room - shown.length))} {route}</Text>
          </Box>
          {hasNote && (
            <Box>
              <Text>{'    '}</Text>
              <Box width={measure - 4}>
                <Text dimColor italic>{s.note === PENDING ? PENDING_SAID : s.note}</Text>
              </Box>
            </Box>
          )}
        </Box>
      )
    }

    // verify's screenshots and videos of a criterion's tests, in test order — each test's shots, then its video;
    // a take two tests share is listed once. A file verify gave no caption is named by its test.
    const mediaOf = (a: Ac, said: AcPlain | undefined) => {
      const seen = new Set<string>()
      const out: { kind: 'shot' | 'clip'; path: string; caption: string }[] = []
      a.tests.forEach((s, i) => {
        const add = (m: AcMedia, kind: 'shot' | 'clip') => {
          if (seen.has(m.path)) return
          seen.add(m.path)
          out.push({ kind, path: m.path, caption: m.caption || said?.tests[i] || s.name })
        }
        for (const m of s.shots ?? []) add(m, 'shot')
        for (const m of s.clips ?? []) add(m, 'clip')
      })
      return out
    }
    const MEDIA_ICON = { shot: ['▣', 'permission'], clip: ['▶', 'success'] } as const
    // a path is a file URL segment by segment: a `#` or `?` in a name would end encodeURI's URL early
    const fileUrl = (path: string) => `file://${path.split('/').map(encodeURIComponent).join('/')}`

    const toggle = (id: string) => () => void update($, openTests, all => (all.includes(id) ? all.filter(x => x !== id) : [...all, id]))

    const criterion = (a: Ac) => {
      const fate = FATE[a.fate]
      const isDone = a.state === 'pass' || a.state === 'skipped'
      const passed = a.tests.filter(s => s.state === 'pass').length
      const id = `${t.key}#${a.n}`
      const showAll = opened.includes(id)
      const mark = passed === a.tests.length ? '✓' : a.state === 'fail' ? '✗' : '·'
      const color = MARK_COLOR[a.state] ?? 'text'
      const said = toldOf(a.n)
      const dim = isDone || a.state === 'deferred'
      const media = mediaOf(a, said)
      const showMedia = media.length > 0 && opened.includes(`${id}:media`)
      const shots = media.filter(m => m.kind === 'shot').length
      const mediaCount = [shots > 0 ? `знімки ${shots}` : '', media.length > shots ? `відео ${media.length - shots}` : ''].filter(Boolean).join(' · ')

      return (
        <Box key={`ac${a.n}`} flexDirection="column">
          <Box justifyContent="space-between">
            <Box>
              <Text inverse color={color} bold> AC{a.n} </Text>
              <Text bold={!isDone}> {fit(a.title || a.text, width - 22)}</Text>
            </Box>
            {/* a deferred criterion says where it went (після релізу, не фронтенд…), not only that it left */}
            <Text color={color}>{MARK[a.state] ?? '·'} {(a.state === 'deferred' && fate) || STATE[a.state] || a.state}</Text>
          </Box>
          <Box marginTop={1} flexDirection="column">
            {/* the ticket's own words first, always: the retelling under it is read against them */}
            {said ? (
              <>
                {prose('orig', a.text, { dim: true, label: ['З тікета:', 'claude'] })}
                {prose('what', said.what, { dim, gap: true, label: ['Простими словами:', 'permission'] })}
                {said.check && prose('check', said.check, { dim: true, gap: true, label: ['Як перевіряємо:', 'merged'] })}
              </>
            ) : (
              prose('text', a.text, { dim })
            )}
            {/* why it left this round, after what it is: the badge above already says where it went */}
            {a.state === 'deferred' && a.fateNote && (
              prose('fate', toldNotes[fateKey(a.fateNote)] ?? a.fateNote, { color: 'suggestion', gap: true, label: ['Чому перенесено:', 'suggestion'] })
            )}
          </Box>
          {a.note && !isDone && (
            <Box marginTop={1} flexDirection="column">
              {prose('note', toldNotes[noteKey(a.note)] ?? a.note, { gutter: '!', color: 'warning' })}
            </Box>
          )}
          {a.state !== 'deferred' && a.tests.length > 0 && (
            <Box flexDirection="column" paddingLeft={1} marginTop={1}>
              {/* what verify saw, folded like the tests and a blank line above them; a click opens the file
                  (JediTerm draws no pictures). A caption is a sentence: it wraps under itself, the icon in a gutter */}
              {media.length > 0 && (
                <Box flexDirection="column" marginBottom={1}>
                  <Box>
                    <Text color={MEDIA_ICON[shots > 0 ? 'shot' : 'clip'][1]}>{MEDIA_ICON[shots > 0 ? 'shot' : 'clip'][0]} </Text>
                    <Button key={`media${a.n}`} plain dimColor label={`${mediaCount} ${showMedia ? '▾' : '▸'}`} onPress={toggle(`${id}:media`)} />
                  </Box>
                  {showMedia && (
                    <Box flexDirection="column" paddingLeft={2}>
                      {media.map((m, i) => (
                        <Box key={`m${i}`}>
                          <Text color={MEDIA_ICON[m.kind][1]}>{MEDIA_ICON[m.kind][0]} </Text>
                          <Box width={Math.min(measure, width - 3 - 2 - 2)}>
                            <Link href={fileUrl(m.path)}>
                              <Text>{m.caption}</Text>
                            </Link>
                          </Box>
                        </Box>
                      ))}
                    </Box>
                  )}
                </Box>
              )}
              <Box>
                <Text color={passed === a.tests.length ? 'success' : color}>{mark} </Text>
                <Button
                  key={`tests${a.n}`}
                  plain
                  dimColor
                  label={`тести ${passed}/${a.tests.length} ${showAll ? '▾' : '▸'}`}
                  onPress={toggle(id)}
                />
              </Box>
              {showAll && (
                <Box flexDirection="column" paddingLeft={2}>
                  {a.tests.map((s, i) => test(s, i, said?.tests[i] || s.name, isDone ? undefined : a.note))}
                </Box>
              )}
            </Box>
          )}
        </Box>
      )
    }

    const separated = (items: Ac[]) => items.flatMap((a, i) => (i === 0 ? [criterion(a)] : [rule(`r${a.n}`), criterion(a)]))

    return (
      <Box flexDirection="column" width={width} marginLeft={1}>
        <Box justifyContent="space-between" paddingLeft={1} marginTop={1}>
          <Link href={t.jira}>
            <Text bold>{t.key}</Text>
          </Link>
          <Box>
            <Text color={badge?.color} bold>{badge?.text}</Text>
            {later.length > 0 && <Text dimColor> · {later.length} пізніше</Text>}
            {t.acs.verdict && <Text dimColor> · verify {t.acs.verdict}</Text>}
          </Box>
        </Box>
        {t.title && (
          <Box paddingLeft={1} width={measure + 1}>
            <Text dimColor>{t.title}</Text>
          </Box>
        )}
        {told?.state === 'pending' && (
          <Box marginTop={1} paddingLeft={1}>
            <Text color="suggestion">◐ пояснюю простими словами, а поки показую текст тікета</Text>
          </Box>
        )}
        {told?.state === 'failed' && (
          <Box marginTop={1} paddingLeft={1} width={measure + 1}>
            <Text color="warning">Не вдалося пояснити простими словами ({fit(told.error ?? '', 60)}), тому показую текст тікета. Спробую ще раз, коли знову відкриєш панель.</Text>
          </Box>
        )}
        {rule('top')}

        {separated(live)}

        {/* criteria moved out of this round: always in view, under their own title */}
        {later.length > 0 && (
          <Box flexDirection="column">
            {rule('later')}
            <Box paddingLeft={1} marginBottom={1}>
              <Text bold color="suggestion">» ПЕРЕНЕСЕНО {later.length}</Text>
              <Text dimColor> — у цьому раунді їх не робимо</Text>
            </Box>
            {separated(later)}
          </Box>
        )}

        <Box marginTop={2} paddingLeft={1} flexDirection="column">
          <Text dimColor>✓ пройдено · ≈ ймовірно · ✗ впав · ~ частково · · відкрито · - пропущено · ? без сценарію · » пізніше · ★ головний тест</Text>
        </Box>
      </Box>
    )
  })
}
