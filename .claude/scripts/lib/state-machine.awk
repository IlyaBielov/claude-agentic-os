# lib/state-machine.awk — THE round/gate semantics of work/<KEY>/state.md, in one place.
# Rule text: .claude/rules/flow-state-machine.md § The state machine. Included (as program text, no extra
# fork) by state-log.sh (approve / status) and statusline.sh (the 🔒), so the board and a resume can
# never disagree about whether a gate is cleared. Plain POSIX awk (mawk is the system awk).
#
# API — per key k (a caller reading one file passes k = ""):
#   sm_feed(k, line) → feed one state.md line in file order. Returns the line's kind for a phase token
#                      (done | gate | skipped) and sets SM_TOK; returns "" for anything else (note:,
#                      run start:, spec-sync done:, prose) — those never move a round.
#   sm_status(k, t)  → none     no done/skip of t yet
#                      pending  the open round's done has no gate          (🔒 waits on the human)
#                      approved the open round's done is paired with a gate
#                      held     ship/merge only: a gate recorded BEFORE its round's done (the human OK'd
#                               the push/merge; the outward action has not reported yet)
#                      skipped  the round was recorded as `<t> skipped (<reason>): <ISO>`
#                      ungated  research only: the round reported `research done (no gate): …` — no
#                               signal, no gate shown, so nothing waits on the human and nothing is approved
#                      closed   an earlier board phase reported again (loop-back): t's round is void
#   SM_GL[k,t]       → counter of the gate line standing for t (paired or held), else 0
#   SM_N[k]          → lines fed so far for k (= the file's line number when every line is fed)
#
# Semantics:
#   - `<t> done…` opens a new round of t. A held gate (ship/merge) pairs with it at once.
#   - `<t> gate: approved` pairs with the open, unpaired round. Otherwise: ship/merge → held for the
#     next done (unless one is already held); any other token → stray, ignored (state-log.sh refuses it).
#   - `<t> skipped (…)` ends t's round with no gate.
#   - `review gate: auto-fix …` (kind "fix") closes the review round with no gate: a FAIL looped back unasked.
#   - `research done (no gate): …` opens a research round that has no gate to wait for (status ungated).
#   - A done/skip of a BOARD phase (plan … retro) closes every LATER gated token's round and drops its
#     held gate: a loop-back invalidates what came after it. research / analyze / workspace re-runs
#     are refreshes, not loop-backs — they close nothing.

function sm_init(   n, i, o) {
  if (SM_INIT) return
  SM_INIT = 1
  n = split("research analyze workspace plan certify implement review check verify ship report-back merge retro", o, " ")
  for (i = 1; i <= n; i++) SM_RANK[o[i]] = i
  # the gated steps of the six-step flow (2026-10-17); certify / implement / check / verify are legacy or ungated
  n = split("research plan review ship report-back merge retro", o, " ")
  for (i = 1; i <= n; i++) SM_GATED[o[i]] = 1
  n = split("plan certify implement review check verify ship report-back merge retro", o, " ")
  for (i = 1; i <= n; i++) SM_BOARD[o[i]] = 1
  SM_PRE["ship"] = 1; SM_PRE["merge"] = 1
}

function _sm_close(k, t,   u) {
  for (u in SM_GATED)
    if (SM_RANK[u] > SM_RANK[t]) {
      SM_OPEN[k, u] = 0; SM_GL[k, u] = 0; SM_HELD[k, u] = 0; SM_SKIP[k, u] = 0; SM_NOGATE[k, u] = 0
    }
}

function sm_feed(k, line,   f, nf, t, kd) {
  sm_init()
  SM_N[k]++; SM_TOK = ""
  nf = split(line, f, " ")
  if (nf < 2) return ""
  t = tolower(f[1])
  if (!(t in SM_RANK)) return ""
  if (f[2] ~ /^done/) kd = "done"
  else if (t == "review" && f[2] == "gate:" && f[3] == "auto-fix") {
    # an auto loop-back (state-log.sh auto review-fix): the FAIL round is answered by its fix round — closed,
    # nothing waits on the person; the next step is /dev-implement
    SM_TOK = t; SM_OPEN[k, t] = 0; SM_GL[k, t] = 0; SM_SEEN[k, t] = 1
    return "fix"
  }
  else if (f[2] == "gate:" && f[3] == "approved") kd = "gate"
  else if (f[2] ~ /^skipped/) kd = "skipped"
  else return ""
  SM_TOK = t
  if (kd == "done") {
    if (t in SM_BOARD) _sm_close(k, t)
    SM_SEEN[k, t] = 1; SM_OPEN[k, t] = 1; SM_SKIP[k, t] = 0
    SM_GL[k, t] = SM_HELD[k, t]; SM_HELD[k, t] = 0
    SM_NOGATE[k, t] = (t == "research" && index(line, "(no gate)")) ? 1 : 0
  } else if (kd == "skipped") {
    if (t in SM_BOARD) _sm_close(k, t)
    SM_SEEN[k, t] = 1; SM_OPEN[k, t] = 0; SM_GL[k, t] = 0; SM_HELD[k, t] = 0; SM_SKIP[k, t] = SM_N[k]; SM_NOGATE[k, t] = 0
  } else if (SM_OPEN[k, t] && !SM_GL[k, t] && !SM_NOGATE[k, t]) {
    SM_GL[k, t] = SM_N[k]
  } else if ((t in SM_PRE) && !SM_HELD[k, t]) {
    SM_HELD[k, t] = SM_N[k]
  }
  return kd
}

function sm_status(k, t) {
  if (SM_HELD[k, t]) return "held"
  if (SM_SKIP[k, t]) return "skipped"
  if (SM_OPEN[k, t]) return SM_GL[k, t] ? "approved" : (SM_NOGATE[k, t] ? "ungated" : "pending")
  return SM_SEEN[k, t] ? "closed" : "none"
}

# The counter of the line that stands for sm_status (gate · skip line), for "print the existing line".
function sm_line(k, t) {
  if (SM_HELD[k, t]) return SM_HELD[k, t]
  if (SM_SKIP[k, t]) return SM_SKIP[k, t]
  return SM_GL[k, t] + 0
}
