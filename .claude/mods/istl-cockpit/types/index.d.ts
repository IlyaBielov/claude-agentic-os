export type Pr = {
  num: number
  state: string
  ci: string
  review: string
  merge: string
  base: string
  url: string
}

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
  // the ticket's column on the Jira board and its category (new · indeterminate · done); '' when Jira did not answer
  status?: string
  statusCat?: string
  // the worktree's git ref ('' when unknown)
  branch?: string
  // a Codex run in flight for this ticket (scripts/codex/codex-run.sh): its role and the epoch it started
  codex?: { role: string; since: number } | null
}

// This session's ticket: claimed by the first /dev-<cmd> <KEY> it runs (or an edit into that ticket's
// worktree / work dir), moved only by `/dev-cockpit switch <KEY>`.
export type Mine = { key: string; how: 'command' | 'edit' | 'switch'; at: number }

// Another live session's claim, read from the shared claims dir.
export type Claim = { key: string; session: string; at: number }

// One open PR's reviewers, as GitHub has them: requested logins, and each reviewer's latest verdict
// (APPROVED · CHANGES_REQUESTED · COMMENTED · DISMISSED), fetched at `at` (epoch seconds).
export type Reviews = { requested: string[]; latest: { login: string; state: string }[]; at: number }

// The backends, for the header's BE row (board.sh `be`, from the probe and be-svc caches the status line reads too).
// remote dev: up · vpn (WARP off) · down · '' (not probed yet); the shared local BE: v1 legacy · v2 monorepo · rabbit.
export type BeState = 'up' | 'starting' | 'down'
export type Be = {
  remote: string
  v1: BeState
  v2: BeState
  rabbit: BeState
  swagger: boolean
  // v2's boot phase while it starts ('' otherwise)
  phase: string
  // the monorepo services be-serve.sh selected, while the stack runs
  svc: { ready: number; total: number; unhealthy: number; uptime: string; down: string[] } | null
  ports: { v1: number; v2: number; swagger: number }
}

export type Board = { tickets: Ticket[]; remote: string; be?: Be; at: number; error?: string }

declare module 'claude-code' {
  interface PluginState {
    'istl-cockpit': { board: Board | null; showDone: boolean; mine: Mine | null; others: Claim[]; reviews: Record<string, Reviews> }
  }
}
