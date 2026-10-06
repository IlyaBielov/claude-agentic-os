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
  /** k of 10 (11 once spec-sync folded the delta in). */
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

declare module 'claude-code' {
  interface PluginState {
    'dev-diff': {
      repo: string
      /** The ticket followed; '' for a plain repo. Set before the worktree exists (Research, Plan). */
      ticket: string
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
    }
  }
}
