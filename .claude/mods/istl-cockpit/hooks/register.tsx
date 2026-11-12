import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register, Timer } from 'claude-code'

import { notifications, notifyStart, notifyTurn, prNews, reviewNews, ringNews } from './notify'
import type { Be, BeState, Board, Claim, Mine, Reviews, Ticket } from '../types'

// The ticket cockpit: every .worktrees/<KEY>, drawn from .claude/scripts/env/board.sh (the status line's own
// row program), so the pane, the status line and the gates never disagree.
//
// One session, one ticket. The first /dev-<cmd> <KEY> a session runs (or its first edit into
// .worktrees/<KEY>/ or work/<KEY>/ — the status line's ladder: work claims, reading never does) makes KEY
// this session's ticket. From then on:
//   - a /dev-<cmd> for ANOTHER ticket is stopped before it loads anything (typed or the model's Skill call);
//     the way out is a new session, or the deliberate `/dev-cockpit switch <KEY>`;
//   - a ticket another live session holds is stopped in every session but that one (two sessions on one
//     KEY clobber work/ and the worktree);
//   - the pane narrows to this ticket; the others shrink to one line with no button.
// Live sessions publish their claim as ${XDG_RUNTIME_DIR}/istl-cache/claims/<session>.json, a heartbeat
// with every refresh; a claim older than STALE_S is a session that is gone.
//
// A button only puts a command in the prompt: Enter is the person's, and that typed command is the
// approval phase-launch-guard.sh counts.

const PANE = 'istl-cockpit'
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
const FREE_COMMANDS = new Set(['dev-exit', 'dev-serve', 'dev-be-serve', 'dev-design', 'dev-cockpit'])
// Closing and sweeping: refused while another live session holds the ticket, but never claim one — it is
// going away, and the «Можна закрити» lane closes it from whatever session the person is in.
const NO_CLAIM = new Set(['dev-close', 'dev-sweep'])
const board = atom({ plugin: 'istl-cockpit', key: 'board' } as const, null)
const showDone = atom({ plugin: 'istl-cockpit', key: 'showDone' } as const, false)
const mine = atom({ plugin: 'istl-cockpit', key: 'mine' } as const, null)
const others = atom({ plugin: 'istl-cockpit', key: 'others' } as const, [])
// per open PR: whom GitHub asks to review it and each reviewer's latest verdict (gh, at most every REVIEWS_S)
const reviews = atom({ plugin: 'istl-cockpit', key: 'reviews' } as const, {})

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
  ownId(id)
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
    if (G.__istlOwnIds?.has(entry.name.slice(0, -'.json'.length))) continue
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

const openPane = async ($: EngineInterface) => {
  const held = await read($, mine)

  return $.ui.open({ id: PANE, title: held ? `Тікет ${held.key}` : 'Тікети' })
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
  '/dev-close': 'архів раунду й прибирання',
}
// What a card's button starts, in words, beside it — so the command is never a riddle.
const STARTS: Record<string, string> = {
  '/dev-research': 'Розібрати тікет',
  '/dev-plan': 'План і сценарії перевірки',
  '/dev-implement': 'Код за планом',
  '/dev-review': 'Рев’ю і перевірка в браузері',
  '/dev-push': 'Коміт, push і PR',
  '/dev-merge': 'Мерж PR у dev',
  '/dev-close': 'Архів і прибирання',
}
// The gated step in words: «рев’ю чекає твого рішення»
const STEP_UA: Record<string, string> = {
  Research: 'дослідження', Plan: 'план', Implement: 'реалізація', Review: 'рев’ю', Push: 'push', Merge: 'мерж',
}
// A line starts with a capital letter; a phrase after « · » stays lower-case.
const cap = (text: string) => (text ? text[0]!.toUpperCase() + text.slice(1) : text)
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

// The palette (2026-11-11): colour = what kind of thing it is, so one glance sorts the board.
//   act   lilac   — waits on the person's decision (a gate)
//   dirty orange  — work not committed yet · ahead teal — committed, not pushed (two different next steps)
//   live  green   — up right now (a serve, an approved PR) · busy blue — a step in flight, a wait on others
//   danger red    — CI failed, a conflict, behind origin · everything else plain or dim
const PAL = { act: 'autoAccept', dirty: 'claude', ahead: 'planMode', live: 'success', busy: 'suggestion', danger: 'error' } as const

type Glyph = { mark: string; color: string; why: string }

// One round mark for every state; the colour says which (2026-11-11, Ilya): ✓ done stays a tick.
const glyph = (t: Ticket): Glyph => {
  const live = t.pr?.state === 'OPEN' || t.pr?.state === 'DRAFT'
  // a problem first: it blocks whatever comes next
  if (live && t.pr?.merge === 'conflict') return { mark: '●', color: PAL.danger, why: 'Конфлікт з dev' }
  if (live && t.pr?.ci === 'fail') return { mark: '●', color: PAL.danger, why: 'CI впав' }
  if (t.git.behind > 0) return { mark: '●', color: PAL.danger, why: `${t.git.behind} позаду origin` }
  if (t.gate === 'gate') return { mark: '●', color: PAL.act, why: cap(`${STEP_UA[t.step] ?? 'крок'} чекає твого рішення`) }
  if (t.git.dirty > 0) return { mark: '●', color: PAL.dirty, why: `${t.git.dirty} ${plural(t.git.dirty, ['файл', 'файли', 'файлів'])} не закомічено` }
  if (t.git.ahead > 0) return { mark: '●', color: PAL.ahead, why: `${t.git.ahead} ${plural(t.git.ahead, ['коміт', 'коміти', 'комітів'])} не запушено` }
  if (t.rank >= 7) return { mark: '✓', color: PAL.live, why: t.rank >= 8 ? 'Специфікацію синхронізовано' : 'У dev' }
  // a step started and never closed: live work only while it is fresh, else a /dev- command left open
  if (t.gate === 'active') {
    const stale = t.touched > 0 && now() - t.touched > 3600
    return { mark: '●', color: PAL.busy, why: stale ? `${t.step} почато ${ago(t.touched)} тому, не завершено` : 'У роботі' }
  }
  return { mark: '●', color: 'subtle', why: '' }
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
  $.ui.toast('Кокпіт: перевірку «одна сесія — один тікет» пропущено через помилку моду')

  return next(e)
}

const fit = (text: string, room: number) => (text.length <= room ? text : `${text.slice(0, Math.max(1, room - 1))}…`)

// A branch cut from the MIDDLE: `feature/ISTL-7911-checkout-cart-remove-48-hour-2` keeps its key and its tail
// (`feature/ISTL-7911-…-48-hour-2`) — the two ends are what tells one branch of a ticket from another.
export const fitMid = (text: string, room: number) => {
  if (text.length <= room) return text
  const keyed = /^.*?[A-Z][A-Z0-9]+-\d+-?/.exec(text)?.[0] ?? ''
  const head = keyed && keyed.length <= room - 4 ? keyed : text.slice(0, Math.max(1, Math.floor((room - 1) / 2)))
  const tail = text.slice(text.length - Math.max(1, room - head.length - 1))

  return `${head}…${tail}`
}

// The Jira board column's colour by its category: in progress stands out, done recedes.
// Everything that is Jira — the ticket key (a link to it) and its column on the board — is Jira's blue, so it never
// reads as one of the board's states (PAL). A finished ticket's column recedes.
const JIRA = 'ide'

// The session's refresh loop, module-wide so the boot below can start it (register resets all three).
let ctx: Ctx | undefined
let timer: Timer | undefined
let booting: Promise<void> | undefined
// A /reload-plugins re-imports this module and the old instance's timer kept heart-beating the old session id,
// so the ticket read as held by another session: one instance per process, the new one stops the old (L-093).
const G = globalThis as { __istlCockpit?: { timer?: Timer; claim?: string }; __istlOwnIds?: Set<string> }
// Every session id this process has been: a claim under one of them is this process's own, never «another
// session» — an instance that outlived a reload kept heart-beating the old id after a resume (L-093 again).
const ownId = (id: string) => (G.__istlOwnIds ??= new Set()).add(id)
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
  ownId(next.session)
  timer?.cancel()
  // an instance whose boot finished after the next register still runs its loop: stop it, take its claim down
  if (G.__istlCockpit?.timer && G.__istlCockpit.timer !== timer) G.__istlCockpit.timer.cancel()
  stale ??= G.__istlCockpit?.claim
  if (stale && stale !== claimFile(next)) await $.process.run(['rm', '-f', stale]).catch(() => undefined)
  stale = undefined
  timer = $.clock.every(EVERY_MS, () => void refresh($, next))
  G.__istlCockpit = { timer, claim: claimFile(next) }

  // A resumed session: its ticket from the transcript.
  if (!(await read($, mine))) await recover($, next).catch(() => undefined)

  await $.command
    .register({
      name: 'dev-cockpit',
      description: 'Кокпіт тікетів · switch <KEY> — перевести сесію на тікет · release — звільнити сесію',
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
    .catch(err => $.ui.toast(`Кокпіт не оновлюється: ${String(err)}`))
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

      return { text: `Сесія тепер веде ${key}.` }
    }
    if (verb === 'release') {
      await update($, mine, () => null)
      await heartbeat($, ctx)
      await openPane($)

      return { text: 'Сесію звільнено: наступна /dev-команда закріпить новий тікет.' }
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

    let hotkey = 0
    // A link: the terminal's own OSC 8 span — the IDE terminal shows its hand pointer and opens it on Ctrl+click.
    // (Tried 2026-11-11: a plain-click Button with xdg-open opens without Ctrl, but loses the hand pointer — a
    // Button cannot hold a Link; Ilya chose the terminal's link.)
    const go = (href: string, addr: string, child: JSX.Element) => (
      <Link key={addr} href={href}>
        {child}
      </Link>
    )

    const bar = (t: Ticket) => {
      const current = t.gate === 'gate' ? PAL.act : t.gate === 'active' ? PAL.busy : PAL.live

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
      const add = (k: string, el: JSX.Element) => {
        if (parts.length) parts.push(sep(`s-${k}`))
        parts.push(el)
      }
      // uncommitted and unpushed are two different next steps (a commit · a push): each gets its own words
      const { dirty, ahead, behind } = t.git
      if (t.gate === 'gate' && !quiet) add('gate', <Text key="why" color={g.color}>{g.why}</Text>)
      if (dirty > 0) add('dirty', <Text key="dirty" color={PAL.dirty}>{dirty} {plural(dirty, ['файл', 'файли', 'файлів'])} не закомічено</Text>)
      if (ahead > 0) add('ahead', <Text key="ahead" color={PAL.ahead}>{ahead} {plural(ahead, ['коміт', 'коміти', 'комітів'])} не запушено</Text>)
      if (behind > 0) add('behind', <Text key="behind" color="error">{behind} позаду origin</Text>)
      if (t.gate !== 'gate' && dirty === 0 && ahead === 0 && g.why && g.color !== PAL.danger && !quiet) add('why', <Text key="why" color={g.color}>{g.why}</Text>)
      if (t.codex) add('codex', <Text key="codex" color="suggestion">codex ▶ {t.codex.role} {ago(t.codex.since)}</Text>)
      if (t.pr) {
        const live = t.pr.state === 'OPEN' || t.pr.state === 'DRAFT'
        const conflict = live && t.pr.merge === 'conflict'
        if (parts.length) parts.push(sep('s1'))
        parts.push(
          go(t.pr.url, `pr-${t.key}`, <Text dimColor={!conflict}>#{t.pr.num} {t.pr.state.toLowerCase()}</Text>),
        )
        if (conflict) parts.push(<Text key="cf" color="error"> конфлікт</Text>)
        if (t.pr.ci === 'fail') parts.push(<Text key="ci" color="error"> CI ✗</Text>)
        if (live && t.pr.ci === 'pass') parts.push(<Text key="ci" dimColor> CI ✓</Text>)
        if (live && t.pr.ci === 'pending') parts.push(<Text key="ci" color={PAL.busy}> CI •</Text>)
        if (t.pr.review === 'approved') parts.push(<Text key="ap" color="success"> ✓ appr</Text>)
        if (live && t.pr.review === 'changes') parts.push(<Text key="ch" color={PAL.act}> зміни</Text>)
        // the branch it merges INTO: dev is the flow's target (quiet); anything else on a live PR is to be retargeted
        if (t.pr.base && t.pr.base !== '?' && (live || t.pr.base !== 'dev'))
          parts.push(<Text key="base" dimColor={t.pr.base === 'dev' || !live} color={t.pr.base !== 'dev' && live ? PAL.act : undefined}> → {t.pr.base}</Text>)
      }
      return parts
    }

    // The ticket's serve, beside its step on the card's first line: green ▶ while it serves, dim otherwise
    const serve = (t: Ticket) =>
      t.port ? (
        // one unshrinkable piece: squeezed by the Jira column, a bare Link wrapped onto a line of its own
        <Box flexShrink={0}>
          <Text dimColor> · </Text>
          {go(
            `http://localhost:${t.port}`,
            `port-${t.key}`,
            t.serving ? <Text color={PAL.live}>▶ localhost:{t.port}</Text> : <Text dimColor>localhost:{t.port}</Text>,
          )}
        </Box>
      ) : null

    // The action a ticket offers HERE: fill this prompt (this session's ticket, or any free ticket while
    // the session holds none) · nothing (another live session holds it).
    const action = (t: Ticket, isPrimary: boolean) => {
      const other = busy.get(t.key)
      if (other) return <Text dimColor>⚇ Веде інша сесія · {ago(other.at)}</Text>
      if (!t.cmd) return null
      const key = hotkey < 9 ? String(++hotkey) : undefined

      const starts = STARTS[t.cmd.split(' ')[0] ?? '']

      return (
        <Box>
          <Button
            key={`run-${t.key}`}
            label={`▶ ${t.cmd}`}
            hotkey={key}
            variant={isPrimary || t.gate === 'gate' ? 'primary' : undefined}
            dimColor={!isPrimary && t.gate !== 'gate'}
            onPress={() => void $.prompt.fill({ text: t.cmd })}
          />
          {starts && <Text dimColor> {starts}</Text>}
        </Box>
      )
    }

    const card = (t: Ticket, opts: { withAction: boolean; isPrimary?: boolean }) => {
      const g = glyph(t)
      const why = reason(t)
      const room = width - 3
      const other = busy.get(t.key)
      const waits = waitFor(t, t.pr ? revs[String(t.pr.num)] : undefined)
      const moved = t.touched ? `Останній крок ${ago(t.touched)}${ago(t.touched) === 'щойно' ? '' : ' тому'}` : ''
      // waits on someone outside: whom and for what in one sentence; PR and serve under it
      const isWaiting = !opts.withAction && !other

      return (
        <Box key={t.key} flexDirection="column" marginBottom={1}>
          <Box justifyContent="space-between">
            <Box flexShrink={0}>
              <Text color={g.color}>{g.mark} </Text>
              {go(t.jira, `jira-${t.key}`, <Text bold color={JIRA}>{t.key}</Text>)}
              {/* its column on the Jira board, beside the key */}
              {t.status ? (
                <Text key="jira">
                  <Text dimColor> [</Text>
                  <Text color={JIRA} dimColor={t.statusCat === 'done'}>{fit(t.status, 16)}</Text>
                  <Text dimColor>]</Text>
                </Text>
              ) : null}
              <Text> </Text>
              {bar(t)}
              <Text dimColor> {stepName(t)}</Text>
              {serve(t)}
            </Box>
            {/* when the ticket's flow last moved (state.md's last line), not when the code changed — on the right of
                the first line; squeezed, it is what gives way, never the key, the step or the serve */}
            <Text dimColor wrap="truncate-start">{moved}</Text>
          </Box>
          {t.title && (
            <Box paddingLeft={2}>
              <Text>{fit(t.title, room)}</Text>
            </Box>
          )}
          {t.branch && (
            <Box paddingLeft={2}>
              <Text key="branch" dimColor>{fitMid(t.branch ?? '', Math.max(12, room))}</Text>
            </Box>
          )}
          {isWaiting ? (
            <>
              <Box paddingLeft={2}>
                <Text color="suggestion">⏳ {cap(waits.wait) || 'Чекає інших'}</Text>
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
          {isWaiting && waits.then && (
            <Box paddingLeft={2}>
              <Text dimColor>↳ Далі {waits.then}</Text>
            </Box>
          )}
          {/* one footer, aligned with the title: what to do */}
          {!isWaiting && <Box paddingLeft={2}>{action(t, opts.isPrimary ?? false) ?? <Text> </Text>}</Box>}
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
              {go(t.jira, `jira-${t.key}`, <Text bold color={JIRA}>{t.key}</Text>)}
              <Text> </Text>
              {bar(t)}
              <Text dimColor> {stepName(t)}</Text>
            </Box>
            <Text dimColor>{t.touched ? `Останній крок ${ago(t.touched)} тому` : ''}</Text>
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
              <Text dimColor>↳ Спершу: {note}</Text>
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

    // One line: glyph · key · bar · step · state — for the tickets that are not this session's.
    const line = (t: Ticket) => {
      const g = glyph(t)
      const other = busy.get(t.key)

      return (
        <Box key={t.key} justifyContent="space-between">
          <Box>
            <Text color={g.color}>{g.mark} </Text>
            {go(t.jira, `jira-${t.key}`, <Text color={JIRA} dimColor>{t.key}</Text>)}
            <Text> </Text>
            {bar(t)}
            <Text dimColor> {stepName(t)}</Text>
            {/* a serve that runs is said here too — the header counts it, the eye should find it */}
            {t.serving && serve(t)}
          </Box>
          {t.codex ? (
            <Text color="suggestion">codex ▶ {t.codex.role} {ago(t.codex.since)}{other ? ' · ⚇ інша сесія' : ''}</Text>
          ) : other ? (
            <Text dimColor>⚇ Веде інша сесія · {ago(other.at)}</Text>
          ) : closable(t) ? (
            <Text color="success">Можна закрити · {closeCmd(t).split(' ')[0]}</Text>
          ) : (
            <Text dimColor>{g.why}</Text>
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

    // ── The header: the same in both modes, always first — who holds what, how fresh the board is, the backends,
    // and the tickets in one line. The BE row is the status line's (it hides there while this pane is alive).
    const beRow = (be: Be | undefined) => {
      // a serve that runs uses its backend: a down part it needs is red, a down part nobody needs is grey
      const live = data.tickets.filter(t => t.serving)
      const usesLocal = live.some(t => t.backend === 'local')
      const usesRemote = live.some(t => t.backend !== 'local')
      const part = (k: string, name: string, state: BeState, used: boolean, href?: string) => {
        if (state === 'up') {
          const label = <Text color="success">{name} ✓</Text>

          return href ? (
            go(href, `be-${k}`, label)
          ) : (
            <Box key={k}>{label}</Box>
          )
        }
        if (state === 'starting') return <Text key={k} color={PAL.busy}>{name} …</Text>

        return <Text key={k} color={used ? 'error' : undefined} dimColor={!used}>{name} ✗</Text>
      }
      const remote = be?.remote ?? data.remote
      const dev =
        remote === 'up' ? (
          <Text key="dev" color="success">dev ✓</Text>
        ) : remote === '' ? (
          <Text key="dev" dimColor>dev ?</Text>
        ) : (
          <Text key="dev" color={usesRemote ? 'error' : undefined} dimColor={!usesRemote}>
            {remote === 'vpn' ? 'dev ✗ WARP off' : 'dev ✗'}
          </Text>
        )
      const sp = (k: string) => <Text key={k}>  </Text>
      const parts: JSX.Element[] = [dev, <Text key="d0" dimColor> · локальний  </Text>]
      if (be) {
        parts.push(part('v1', 'v1', be.v1, usesLocal, `http://localhost:${be.ports.v1}/api`), sp('s1'))
        parts.push(part('v2', 'v2', be.v2, usesLocal, `http://localhost:${be.ports.v2}/api/v2`))
        if (be.phase) parts.push(<Text key="ph" color={PAL.busy}>  {be.phase}</Text>)
        parts.push(sp('s2'), part('rb', 'rabbit', be.rabbit, usesLocal))
        if (be.swagger) parts.push(<Text key="d1" dimColor> · </Text>, part('sw', 'swagger', 'up', false, `http://localhost:${be.ports.swagger}/swagger`))
        const svc = be.svc
        if (svc) {
          if (svc.ready < svc.total || svc.unhealthy > 0) {
            const down = svc.down.length ? ` (${svc.down.slice(0, 2).join(', ')}${svc.down.length > 2 ? ` +${svc.down.length - 2}` : ''} down)` : ''
            parts.push(<Text key="d2" dimColor> · </Text>, <Text key="svc" color={PAL.danger}>{svc.ready}/{svc.total} svc{down}</Text>)
          }
          if (svc.uptime) parts.push(<Text key="d3" dimColor> · up {svc.uptime}</Text>)
        }
      } else parts.push(<Text key="nobe" dimColor>?</Text>)

      return <Box flexWrap="wrap">{parts}</Box>
    }

    // the tickets in one line — what waits on the person first, in words: «4 тікети: 1 на гейті · 2 не запушені»
    const tally = () => {
      const n = data.tickets.length
      const count = (f: (t: Ticket) => boolean) => data.tickets.filter(f).length
      const items: [string, string | undefined][] = []
      const add = (c: number, text: string, color?: string) => c > 0 && items.push([`${c} ${text}`, color])
      add(count(t => t.gate === 'gate'), 'на гейті', PAL.act)
      const dirty = count(t => t.git.dirty > 0)
      add(dirty, dirty === 1 ? 'не закомічений' : 'не закомічені', PAL.dirty)
      const ahead = count(t => t.git.ahead > 0)
      add(ahead, ahead === 1 ? 'не запушений' : 'не запушені', PAL.ahead)
      const open = count(t => t.pr?.state === 'OPEN')
      add(open, `${plural(open, ['PR відкритий', 'PR відкриті', 'PR відкритих'])}`)
      const live = count(t => t.serving)
      add(live, `${plural(live, ['сайт запущено', 'сайти запущено', 'сайтів запущено'])}`, PAL.live)

      return (
        <Box flexWrap="wrap">
          <Text dimColor>
            {n}
            {items.length ? ':' : ''}
          </Text>
          {items.map(([text, color], i) => (
            <Text key={text} color={color}>
              <Text dimColor>{i ? ' · ' : ' '}</Text>
              {text}
            </Text>
          ))}
        </Box>
      )
    }

    // three labelled rows in a frame — Сесія · Бекенд · Тікети — so the eye finds each by its label
    const inner = width - 4
    const row = (label: string, body: JSX.Element) => (
      <Box>
        <Box width={8} flexShrink={0}>
          <Text dimColor>{label}</Text>
        </Box>
        <Box flexGrow={1}>{body}</Box>
      </Box>
    )
    const elsewhere = [...busy.keys()].sort()
    const status = (
      <Box flexDirection="column" width={width} borderStyle="round" borderDimColor paddingX={1} marginTop={1} marginBottom={1}>
        {row(
          'Сесія',
          <Box justifyContent="space-between" width={inner - 8}>
            <Text>
              {held ? <Text bold>Веде {held.key}</Text> : <Text dimColor>Без тікета</Text>}
              {elsewhere.length > 0 && (
                <Text dimColor>
                  {' · '}
                  {both(elsewhere)} {elsewhere.length === 1 ? 'в іншій сесії' : 'в інших сесіях'}
                </Text>
              )}
            </Text>
            <Text dimColor>Оновлено {ago(data.at) || '—'}</Text>
          </Box>,
        )}
        {row('Бекенд', beRow(data.be))}
        {row('Тікети', tally())}
      </Box>
    )
    const error = data.error && (
      <Box marginBottom={1}>
        <Text color="error">✗ {fit(data.error, width - 2)}</Text>
      </Box>
    )

    // ── Focused: this session holds a ticket — it, full; the rest, one line each.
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
            <Text dimColor>Інший тікет — у новій сесії · /dev-cockpit switch &lt;KEY&gt; · release</Text>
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

        {lanes.mine.length > 0 && header('Твій хід', lanes.mine.length, 'text')}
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

        <Text dimColor>Перша /dev-команда закріпить тікет за сесією</Text>
      </Box>
    )
  })
}
