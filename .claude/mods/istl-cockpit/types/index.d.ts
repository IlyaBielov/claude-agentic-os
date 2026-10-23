export type Pr = {
  num: number
  state: string
  ci: string
  review: string
  merge: string
  base: string
  url: string
}

// One test under a criterion, as ac-status.sh ticks it.
// A screenshot or a video verify took: its absolute path and what it shows ('' when verify gave no caption).
export type AcMedia = { path: string; caption: string }

// `shots` / `clips`: verify's screenshots and videos of it (absent in a board cached before them).
export type AcTest = { name: string; state: string; route: string; headline: boolean; note: string; shots?: AcMedia[]; clips?: AcMedia[] }

// One acceptance criterion: `title` the OS's short Ukrainian name, `text` the ticket's own wording,
// `state` pass · likely · fail · partial · skipped · open · uncovered · deferred, `fate` why it is not this round.
export type Ac = {
  n: number
  title: string
  text: string
  state: string
  fate: string
  fateNote: string
  note: string
  tests: AcTest[]
}

export type Acs = {
  source: string
  verdict: string
  done: number
  total: number
  likely: number
  failed: number
  later: number
  items: Ac[]
}

// One criterion retold for a person by a small model: what it guarantees and how we check it, in plain
// Ukrainian, plus the tests' names the same way, in order.
export type AcPlain = { n: number; what: string; check: string; tests: string[] }

// A ticket's retold criteria, keyed by `sig` (a hash of the criteria's text): a changed ticket retells again.
export type Plain = { sig: string; state: 'ready' | 'pending' | 'failed'; items: AcPlain[]; error?: string }

export type Ticket = {
  key: string
  title: string
  rank: number
  step: string
  gate: string
  pr: Pr | null
  git: { dirty: number; ahead: number; behind: number }
  port: number | null
  serving: boolean
  backend: string
  next: string
  cmd: string
  touched: number
  jira: string
  acs: Acs | null
}

// This session's ticket: claimed by the first /dev-<cmd> <KEY> it runs (or an edit into that ticket's
// worktree / work dir), moved only by `/dev-cockpit switch <KEY>`.
export type Mine = { key: string; how: 'command' | 'edit' | 'switch'; at: number }

// Another live session's claim, read from the shared claims dir.
export type Claim = { key: string; session: string; at: number }

// One open PR's reviewers, as GitHub has them: requested logins, and each reviewer's latest verdict
// (APPROVED · CHANGES_REQUESTED · COMMENTED · DISMISSED), fetched at `at` (epoch seconds).
export type Reviews = { requested: string[]; latest: { login: string; state: string }[]; at: number }

export type Board = { tickets: Ticket[]; remote: string; at: number; error?: string }

declare module 'claude-code' {
  interface PluginState {
    'istl-cockpit': { board: Board | null; showDone: boolean; mine: Mine | null; others: Claim[]; reader: string | null; openTests: string[]; reviews: Record<string, Reviews>; notes: Record<string, string>; plain: Record<string, Plain> }
  }
}
