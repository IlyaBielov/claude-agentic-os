export type DiffBase = 'head' | 'main'

export type DiffFile = {
  path: string
  status: 'M' | 'A' | 'D' | '?'
  added: number
  removed: number
  hunks: string
  isBinary: boolean
  isCut: boolean
}

export type TicketPhase = {
  /** The state.md token: research · workspace · plan · certify · implement · verify · review · ship · report-back · merge · spec-sync */
  token: string
  /** The board step's name as the status line shows it: Implement, Review, Commit & PR, … */
  label: string
  /** k of 11 (12 once spec-sync folded the delta in). */
  step: number
  /** The step reported done and its 🔒 gate waits on the person. */
  isGate: boolean
}

export type PullRequest = {
  num: number
  /** open · merged · closed */
  state: string
  /** pass · fail · pending · none */
  ci: string
  review: string
  /** mergeable · conflict · unknown */
  mergeable: string
}

/** A spec in the diff that differs from its frozen RED copy (work/<KEY>/specs.red/). */
export type SpecMark = {
  path: string
  /** red: spec-tamper says TAMPERED? / PROVES-NOTHING · amber: CHANGED or not judged yet · ok: benign */
  level: 'red' | 'amber' | 'ok'
  word: string
  note: string
}

/** One piece of the gate line; level picks its colour. */
export type GatePart = { text: string; level: 'ok' | 'amber' | 'red' | 'dim' }

/** A review finding or an open fix-round item that names a file. */
export type Finding = {
  path: string
  line: number | null
  /** red: blocking / FAILED · amber: should fix · dim: pre-existing or FYI */
  level: 'red' | 'amber' | 'dim'
  text: string
}

/** How a criterion stands: every scenario passed · one failed · partly · skipped · not judged yet · no scenario covers it. */
export type AcState = 'pass' | 'likely' | 'fail' | 'partial' | 'skipped' | 'open' | 'uncovered' | 'deferred'

/**
 * What the plan does with a ticket criterion (plan.md § Scope, `- AC3 → post-release: …`):
 * proven in this round · left for a later step or ticket · provable only after release · held by
 * every commit (lint, tests) · owned outside the FE · already true before this round (the living spec,
 * a QA check). '' when the plan says nothing about it.
 */
export type AcFate = 'round' | 'later' | 'post-release' | 'every' | 'not-fe' | 'already' | ''

/** A scenario of the spec map that proves a criterion, with verify's judgement of it. */
export type AcScenario = {
  name: string
  /** unit · e2e · check · manual */
  route: string
  /** likely: a PASS verify did not name this scenario by its title — a row found by its words, by the
   * criterion's number, or the round's PASS verdict alone. Not done until a row names it. */
  state: 'pass' | 'likely' | 'fail' | 'partial' | 'skipped' | 'open'
  /** Verify's words after the verdict: why it failed, what was seen. */
  note: string
  /** `AC3*` in the spec map: our reading of the criterion (a threshold, a page list the ticket does not
   * state), with what is ours in it; null for a scenario that proves the criterion as written. */
  reading: string | null
  /**
   * What ticked it: verify's own row · a PASS verdict that did not name it · its unit specs gone green ·
   * a verify row that names only its criterion (`(AC6)`). '' while nothing has. Absent in older state.
   */
  basis?: 'row' | 'loose' | 'verdict' | 'specs' | 'criterion' | ''
  /** Who put it in the map: the ticket's criterion, ours (`own`), the person's decision (`user`). Absent in older state. */
  origin?: 'ticket' | 'own' | 'user'
  /** For ours and the person's: why it is there, where it was decided. */
  why?: string
  /** `★` in the spec map's Route cell: the criterion's one acceptance test. */
  headline?: boolean
  /** The test, short: an e2e test id, a unit spec's file name, a check's command; '' when the map does not say. */
  target?: string
  /** Every criterion it names, the one it stands under first. Absent in older state. */
  parents?: number[]
  /** The map row's full name (`Requirement · Scenario`): one identity for a row drawn under two criteria. */
  key?: string
  /** The criterion it stands under in full: the first live one it names; under the others it is shared. */
  home?: number
  /** An e2e row whose test the person put off (`verify·e2e (test deferred — user, <gate>)`): driven by hand meanwhile. */
  isTestDeferred?: boolean
}

/** Where the criteria files disagree: what the pane and the gate must not paper over. */
export type AcFinding = {
  /** no-fate · unknown-ac · uncovered (plan) · unjudged · loose · orphan (verify) */
  kind: 'no-fate' | 'unknown-ac' | 'uncovered' | 'unjudged' | 'loose' | 'orphan' | 'no-headline' | 'two-headlines' | 'bad-headline' | 'bad-deferral' | 'no-ac' | 'no-test'
  /** One line in Ukrainian, the file's own words quoted. */
  text: string
  /** A verify-side finding (unjudged · loose) while the contract has moved past the last verify round — a
   *  plan or an implement round opened after it. The next verify round owes the row, so it is shown as
   *  «чекає перевірки», not as a disagreement, and is not counted in FINDINGS. */
  pending?: true
  /** unjudged: the scenario as the criteria tree names it, and its route — the pane marks that row «наступний раунд». */
  scenario?: string
  route?: string
}

/** A scenario the ticket did not ask for: one we added (`own`) or one the person decided (`user`). */
export type AcExtra = AcScenario & {
  origin: 'own' | 'user'
  /** Why it is there: the risk it guards, the gate that decided it; '' when the map does not say. */
  why: string
}

/** One acceptance criterion of the ticket. */
export type AcItem = {
  n: number
  text: string
  /** The plan's short title for it (`- AC3 «…» →` in § Scope); '' without one. Absent in older state. */
  title?: string
  state: AcState
  /** For a failed / partial / skipped one: which scenario and why, in a line. */
  note: string
  scenarios: AcScenario[]
  /** Ours and the person's sub-criteria under it (`AC3 · own — …`, `AC3 · user — …`). Absent in older state. */
  children?: AcScenario[]
  fate: AcFate
  /** The plan's words after the fate: the step that owns it, why it waits; '' without one. */
  fateNote: string
  /** The criterion's own unit run (work/<KEY>/ac-runs.md, fe-check.sh ac <n> / suite): green · red · green but a
   * file a row depends on moved since (`stale`, ac-status only). null without a run or without unit rows. Absent in older state. */
  unitRun?: { state: 'pass' | 'fail' | 'stale'; iso: string } | null
}

/** A ticket worktree's context from work/<KEY>/, null for any other repo. */
export type TicketInfo = {
  key: string
  title: string
  phase: TicketPhase | null
  port: number | null
  pr: PullRequest | null
  /** https://github.com/<owner>/<repo>, '' when unknown */
  gh: string
  /** The ticket's Jira page. */
  jira: string
  /** The source paths plan.md's scope, the fix list and the spec map name; null without a plan.md. */
  scope: string[] | null
  specs: SpecMark[]
  /** What the current phase's gate is deciding, in a few parts; [] when the phase has none to show. */
  gate: GatePart[]
  /** The open fix round's items, else (at Review) the last review round's findings. */
  findings: Finding[]
  /** Where `findings` came from: 'fix round 3' · 'review round 2' · '' */
  findingsFrom: string
  /** The status line's probe of this worktree's serve; null when it has none. */
  serve: 'up' | 'boot' | 'down' | null
  git: GitState | null
  /** Files a merge into origin/dev would conflict on, work in progress included; null when not checked. */
  conflicts: string[] | null
  /** When origin/dev was last fetched (FETCH_HEAD), ms; null when unknown. */
  devFetchedAt: number | null
  /** The acceptance criteria as a checklist; [] when the ticket and the plan name none. */
  acs: AcItem[]
  /** Where the list came from: the ticket's own field, or the plan for a ticket without one. */
  acSource: 'ticket' | 'plan' | 'verify' | ''
  /** Ours and the person's scenarios that name no criterion of the ticket: regressions, self-checks. */
  acExtras: AcExtra[]
  /** What the plan, the spec map and verify.md disagree on (`acLint`). Absent in a snapshot an older module kept. */
  acFindings?: AcFinding[]
  /** The ledger in .claude/history/ (history.sh show --json); null with nothing to show. Absent in a snapshot an older module kept. */
  history?: HistoryInfo | null

  /** The ticket's Playwright UI mode, open (`e2e.sh ui` → runs/<KEY>/ui.pid, its pid alive); null when none. Absent in a snapshot an older module kept. */
  e2eUi?: { port: number } | null
}

/** A bug reported after we shipped, filed by history.sh return. */
export type HistoryReturn = {
  id: string
  date: string
  /** jira · slack · dm · user */
  source: string
  by: string
  /** open · retro-<n> · not-ours · dup */
  status: string
  text: string
}

/** What the pane shows of .claude/history/<KEY>/ and the lessons for the ticket's capabilities. */
export type HistoryInfo = {
  rounds: { name: string; origin: string; pr: string; merged: string; implementRounds: number; verifyRuns: number; verifyFails: number; reviewRounds: number }[]
  returns: HistoryReturn[]
  retros: { name: string; verdict: string; escapes: { step: string; text: string }[] }[]
  lessons: { id: string; step: string; scope: string; lesson: string }[]
}

export type GitState = {
  /** Commits not on origin/<branch>; null when the branch is not on origin at all. */
  unpushed: number | null
  /** Commits on the branch past origin/main. */
  ahead: number
  /** Commits origin/main has that the branch lacks (a rebase is due before the push). */
  behind: number
}

export type DiffSnapshot = {
  repo: string
  branch: string
  /** The base actually diffed: 'main' when an empty uncommitted diff fell back to the whole branch. */
  base: DiffBase
  files: DiffFile[]
  error: string
  at: number
  ticket: TicketInfo | null
}

/** What a test or check run is: fe-check.sh · a unit suite (ng test) · e2e.sh run. */
export type RunKind = 'check' | 'unit' | 'e2e'

/** running · pass · fail · timeout · stopped (killed, or the session lost it) · done (ended, verdict unknown) */
export type RunState = 'running' | 'pass' | 'fail' | 'timeout' | 'stopped' | 'done'

/** What a run's log says so far. */
export type RunProgress = {
  /** building · running · tsc · lint · signing in · waiting for the e2e lock · '' */
  stage: string
  /** Tests finished, and how many there are; null while unknown. */
  done: number | null
  total: number | null
  passed: number
  failed: number
  skipped: number
  /** The test that finished last (e2e), and whether it failed. */
  last: string
  isLastFailed: boolean
  /** The closing verdict in a few words: `1248 passed` · `new red 0 · known red 4`. */
  summary: string
  /** The log's mtime: the last sign of life; null with no log. */
  liveAt: number | null
  /** Waiting on the e2e lock: whose run holds it, with its count. */
  holder: string
  /** The tests that failed, by name, as the log names them; absent in a run an older module kept. */
  failures?: string[]
}

/** gate: Claude waits on the person · red: failed, hangs · amber: worth a look · green: done well */
export type NoteLevel = 'gate' | 'red' | 'amber' | 'green'
/** all · important (the default) · off: the feed alone */
export type NoteMode = 'all' | 'important' | 'off'

/** One line of the pane's «Події» feed. */
export type Note = {
  at: number
  level: NoteLevel
  key: string
  /** What happened, in plain words. */
  title: string
  /** The detail under it: numbers, names, where. */
  lines: string[]
  /** A question the person has answered since. */
  isDone?: boolean
  /** The one line a module before titles kept. */
  text?: string
}

/** The question Claude waits on: since when, for the line under the prompt and the reminder. */
export type Waiting = {
  key: string
  header: string
  text: string
  since: number
  remindedAt: number
}

/** One tsc / lint / unit / e2e run the session or one of its agents started. */
export type Run = {
  /** The Bash call's tool_use_id (`:unit` / `:e2e` when one call runs both). */
  id: string
  kind: RunKind
  key: string
  /** `unit · full suite` · `e2e · --all` · `fe-check · tsc lint test` */
  label: string
  /** The key its duration history is kept under, for the next run's estimate. */
  sig: string
  /** fe-check's steps, in order. */
  steps: string[]
  /** The log progress is read from; '' when there is none to read. */
  log: string
  /** A backgrounded call's task id and output file; '' in the foreground. */
  task: string
  taskOutput: string
  /** Which agent runs it: '' the main loop, else the subagent type. */
  agent: string
  /** The subagent's id ('' the main loop); missing in runs an older module recorded. */
  agentId?: string
  /** How long the last run of the same kind took, for the estimate; null with no history. */
  lastMs?: number | null
  /** Backgrounded inside a synchronous subagent: it dies with the agent's answer, unannounced. */
  isTiedToAgent?: boolean
  startedAt: number
  endedAt: number | null
  state: RunState
  progress: RunProgress
}

/** A subagent of the session, as its tool calls show it working. */
export type AgentRun = {
  id: string
  type: string
  description: string
  startedAt: number
  endedAt: number | null
  /** AgentStatus as $.agent.list() last said; running until it says otherwise. */
  status: string
  tools: number
  /** The tool in flight, else the last one; '' before the first. */
  tool: string
  isInTool: boolean
  /** When `tool` started (in flight) or ended. */
  toolAt: number
  /** What `tool` is about (toolWhat): the command, the file, the pattern. Absent in state an older module kept. */
  what?: string
  /** Calls per tool (short names), for `Read 5 · Bash 3`. */
  kinds?: Record<string, number>
  /** The calls before the current one, newest first, a few. */
  trail?: { tool: string; what: string }[]
  /** Files it edited or wrote, by name, in order. */
  edited?: string[]
  /** Started in the background. */
  isBackground?: boolean
}

/** The animation clock: a frame counter and the time it was taken. */
export type Tick = { frame: number; now: number }

declare module 'claude-code' {
  interface PluginState {
    'dev-hud': {
      repo: string
      /** The ticket followed; '' for a plain repo. Set before the worktree exists (Research, Plan). */
      ticket: string
      /** The ticket this session works on; '' for none, null until asked of the transcript. */
      sessionTicket: string | null
      /** /dev-hud <path> picked a plain repo: it is not taken back to the session ticket. */
      isRepoChosen: boolean
      base: DiffBase
      /** The person picked the base; no automatic whole-branch fallback. */
      isBaseChosen: boolean
      snapshot: DiffSnapshot | null
      isOff: boolean
      /** The pane was asked open and not closed since. */
      isOpen: boolean
      /** The file open in the pane; '' shows the list. */
      selected: string
      /** null: inline every diff only when the change set is small. */
      showAll: boolean | null
      showNoise: boolean
      collapsed: string[]
      /** The list shows only files the scope check flagged. */
      isFlaggedOnly: boolean
      /** Test and check runs, newest first: the running ones and the last few results. */
      runs: Run[]
      /** Criteria the person opened to see their scenarios. */
      openAcs: number[]
      /** The criteria list folded to its header line. */
      isAcFolded: boolean
      /** Criteria sections folded to their header: 'ticket' · 'own' · 'user'. */
      acGroupsFolded: string[]
      /** Extra scenarios the person opened, by name. */
      openExtras: string[]
      /** English texts of the card and the criteria → Ukrainian, as far as translated (prompt v2). */
      uk2: Record<string, string>
      /** A translation request is on its way. */
      isUkBusy: boolean
      /** The person asked for the criteria in English (e). */
      isOriginal: boolean
      /** What the session told the person, newest first. */
      notes: Note[]
      notifyMode: NoteMode
      /** The person opened the «Події» feed (v); folded to its latest event by default. */
      isFeedOpen: boolean
      /** The person opened the test runs (t); folded to the newest run by default. */
      isTestsOpen: boolean
      /** The person opened the subagents (w); folded to the one to look at by default. */
      isAgentsOpen: boolean
      /** The person opened «Історія» (h); folded to one line by default. */
      isHistoryOpen: boolean
      /** Open returns last seen per ticket, so a new one is told once; absent until first looked at. */
      historySeen: Record<string, number>
      /** The question Claude waits on; null when it waits on nothing. */
      waiting: Waiting | null
      /** The session's subagents, running or just finished. */
      agents: AgentRun[]
      /** Advances only while something runs; drives spinners, timers and bars. */
      tick: Tick
    }
  }
}
