import { atom, read } from 'claude-code'
import type { EngineInterface, On, ToolCallResult, TurnCompleteInput } from 'claude-code'

import type { Board, Reviews } from '../types'

// Sound and a desktop banner when the session needs the person: a gate (AskUserQuestion), a permission
// prompt or an idle reminder, a script's NEEDS-DECISION · REFUSED · ERROR, a hook refusing a command, a
// long turn that ended — and news on a ticket's PR the board and GitHub report. Every policy — which sound, quiet while the window is active, no repeat within
// 20 s, mute — lives in .claude/scripts/env/notify.sh; this module only says what happened.
//
// Main loop only: a subagent's question or failing script is its own loop's business, and the workflow it
// runs in ends in the main loop's gate or turn end anyway. Advisory like the rest of the cockpit: a
// failure here never touches the call it heard about.

const NOTIFY = '.claude/scripts/env/notify.sh'
// a turn shorter than this ended while the person was still watching
const LONG_TURN_MS = 120_000
// the verdict line of an OS script (CLAUDE.md § What binds on every call)
const VERDICT = /^(NEEDS-DECISION\b.*|REFUSED:.*|ERROR:.*)$/
const NOTIFICATION: Record<string, string> = {
  permission_prompt: 'Потрібен дозвіл',
  elicitation_dialog: 'Потрібна відповідь',
}
// Claude Code's ~60 s reminder after every turn: notify.sh keeps it quiet in the active window and after a
// ring for the same ticket
const IDLE = 'idle_prompt'

type Kind = 'gate' | 'ask' | 'idle' | 'done' | 'fail' | 'warn' | 'pr' | 'test'
// whose ticket the banner names (default: this session's), and an event every live session sees
type Of = { key?: string; once?: string }

const line = (text: string, room = 160) => {
  const first = text.split('\n').map(s => s.trim()).find(Boolean) ?? ''
  return first.length <= room ? first : `${first.slice(0, room - 1)}…`
}

const lines = (text: string) => text.split('\n').map(s => s.trim()).filter(Boolean)

// the ticket this session holds (register.tsx claims it), for the notification's title
const mine = atom({ plugin: 'istl-cockpit', key: 'mine' } as const, null)

// the workspace's notify.sh, found under the session's root (a shell `cd` into a worktree does not move it);
// not found is asked again next time
let script: string | undefined

async function where($: EngineInterface) {
  if (script) return script
  const path = `${await $.session.root()}/${NOTIFY}`
  if (await $.fs.stat(path).then(() => true, () => false)) script = path

  return script
}

async function run($: EngineInterface, args: string[]) {
  const path = await where($)
  if (!path) return undefined

  return $.process.run(['bash', path, ...args], { timeoutMs: 5000 })
}

// fire and forget: the call or the turn it heard about never waits on the sound
function send($: EngineInterface, kind: Kind, title: string, body = '', of: Of = {}) {
  void ring($, kind, title, body, of).catch(() => undefined)
}

async function ring($: EngineInterface, kind: Kind, title: string, body: string, of: Of) {
  const key = of.key ?? (await read($, mine).catch(() => null))?.key ?? '-'
  await run($, [...(of.once ? ['--once', of.once] : []), kind, key, title, body])
}

export async function notifyStart($: EngineInterface) {
  await $.command
    .register({ name: 'dev-notify', description: 'Звук і банери · off [хв] — вимкнути · on — увімкнути · test — перевірити', immediate: true })
    .catch(() => undefined)
}

export function notifyTurn($: EngineInterface, e: TurnCompleteInput) {
  if (e.agentId || e.isAborted) return
  if (e.reason === 'error') send($, 'fail', 'Хід обірвався на помилці', line(e.answer))
  // wall-clock, a wait on the person included: «хід тривав», not «працював»
  else if (e.durationMs >= LONG_TURN_MS) send($, 'done', `Готово · хід тривав ${Math.round(e.durationMs / 60_000)} хв`, line(e.answer))
}

// The cockpit's own session.start and turn.complete hooks call notifyStart and notifyTurn (an event is
// hooked once per module); the rest are hooks of their own.
// One ring a ticket's PR earned; `once` is its id, the same in every live session that sees the change.
export type News = { kind: Kind; key: string; title: string; body: string; once: string }

// A PR's news between two boards: merged or closed, CI turned red or green, a conflict with dev appeared.
// The first board of a session is the baseline, never news. Every live session sees the same change, so
// each event carries one id and rings once (notify.sh --once).
export function prNews(prev: Board | null, next: Board): News[] {
  if (!prev || next.error) return []
  const out: News[] = []
  for (const t of next.tickets) {
    const was = prev.tickets.find(x => x.key === t.key)?.pr
    const pr = t.pr
    if (!was || !pr || was.num !== pr.num) continue
    const say = (kind: Kind, what: string, title: string) => out.push({ kind, key: t.key, title, body: pr.url, once: `pr${pr.num}-${what}` })
    if (was.state === 'OPEN' && pr.state === 'MERGED') say('pr', 'merged', `PR #${pr.num} змерджено`)
    else if (was.state === 'OPEN' && pr.state === 'CLOSED') say('warn', 'closed', `PR #${pr.num} закрито без мержу`)
    if (pr.state !== 'OPEN') continue
    // GitHub's in-between states (`none` right after a push, `unknown` while it recomputes mergeability) are
    // often what the previous board caught: only the state the PR left matters
    if (was.ci !== 'fail' && pr.ci === 'fail') say('fail', 'ci-fail', `PR #${pr.num}: CI впав`)
    else if (was.ci !== 'pass' && pr.ci === 'pass') say('pr', 'ci-pass', `PR #${pr.num}: CI зелений`)
    if (was.merge !== 'conflict' && pr.merge === 'conflict') say('warn', 'conflict', `PR #${pr.num}: конфлікт з dev`)
  }

  return out
}

const VERDICT_SAID: Record<string, string> = { APPROVED: 'апрувнув', CHANGES_REQUESTED: 'просить зміни в', COMMENTED: 'прокоментував' }

// A reviewer's new verdict on a PR, between two reads of GitHub; the first read is the baseline.
export function reviewNews(key: string, num: number, url: string, prev: Reviews | undefined, next: Reviews, names: Record<string, string>): News[] {
  if (!prev) return []

  return next.latest.flatMap(r => {
    const said = VERDICT_SAID[r.state]
    if (!said || prev.latest.some(p => p.login === r.login && p.state === r.state)) return []
    const kind: Kind = r.state === 'CHANGES_REQUESTED' ? 'warn' : 'pr'

    return [{ kind, key, title: `${names[r.login] ?? r.login} ${said} PR #${num}`, body: url, once: `pr${num}-${r.login}-${r.state}` }]
  })
}

export function ringNews($: EngineInterface, news: News[]) {
  for (const n of news) send($, n.kind, n.title, n.body, { key: n.key, once: n.once })
}

// what a finished Bash call says to the person: a hook refused it, or an OS script stopped on its verdict.
// The verdict is the script's last line; one that fails exits non-zero, and its verdict comes back inside
// the error text with stderr maybe after it, so there the last few lines are read.
function heard($: EngineInterface, command: string, done: ToolCallResult<'Bash'>) {
  const text = done.isError ? String(done.text ?? '') : !done.deny && done.result ? done.result.stdout : ''
  // the engine's own wording for a PreToolUse refusal, at the start of the result
  const refused = done.isError && /^PreToolUse:\S+ hook error\b/.test(text)
  if (refused) {
    send($, 'warn', 'Хук зупинив команду', line(text.replace(/^.*?(refused to run this command\.?|hook error:[^\n]*)\s*/s, '')))
    return
  }
  if (!command.includes('.claude/scripts/')) return
  const candidates = done.isError ? lines(text).slice(-4).reverse() : lines(text).slice(-1)
  const verdict = candidates.map(s => s.match(VERDICT)?.[1]).find(Boolean)
  if (verdict) send($, verdict.startsWith('ERROR') ? 'fail' : 'warn', (verdict.split(/[:(]/)[0] ?? verdict).trim(), line(verdict))
}

export function notifications(on: On) {
  on('command.run', { command: 'dev-notify' }, async ($, e) => {
    const [verb, minutes] = e.args.trim().split(/\s+/)
    const args =
      verb === 'off' ? ['mute', ...(minutes ? [minutes] : [])]
      : verb === 'on' ? ['unmute']
      : verb === 'test' ? ['test', '-', 'Перевірка звуку', 'Так звучить і виглядає нотифікація Agentic OS']
      : ['status']
    const out = await run($, args).catch(() => undefined)
    if (!out) return { text: 'Нотифікації працюють лише в робочому просторі ispeedtolead.' }
    if (out.exitCode !== 0) return { text: 'Так: /dev-notify off [хвилини] · on · test' }
    if (verb === 'test') return { text: 'Мав пролунати звук і з’явитися банер. Нема — перевір гучність і `notify.sh status`.' }
    const said = out.stdout.trim()

    return { text: said === 'NOTIFY: on' ? 'Звук і банери увімкнено.' : said.startsWith('NOTIFY: muted until') ? `Вимкнено до ${said.slice(-5)}.` : 'Вимкнено, доки не скажеш /dev-notify on.' }
  })

  // a gate: the question waits for the person from this moment
  on('tool.call', { tool: 'AskUserQuestion' }, async ($, e, next) => {
    if (!e.agentId) {
      const last = (e.questions ?? []).at(-1)
      if (last) send($, 'gate', last.header || 'Питання', line(last.question))
    }

    return next(e)
  })

  // a script's verdict that stops the flow, and a command a hook refused
  on('tool.call', { tool: 'Bash' }, async ($, e, next) => {
    const done = await next(e)
    if (e.agentId) return done
    try {
      heard($, e.command, done)
    } catch {
      // advisory: the command already ran, its result goes back as it came
    }

    return done
  })

  // Claude Code's own: a permission prompt, the idle reminder
  on('classic.Notification', async ($, e, next) => {
    if (e.notification_type === IDLE) send($, 'idle', 'Сесія чекає на тебе', line(e.message))
    const title = NOTIFICATION[e.notification_type]
    if (title) send($, 'ask', title, line(e.message))

    return next(e)
  })
}
