# lib/board-rows.awk — one row per ticket KEY for the board: the CURRENT phase, the gate state, the PR with
# its badges, spec-sync, git counts and the cleaned title. Read by statusline.sh (the worktree rows) and
# board.sh (the cockpit mod's JSON), so the status line and the cockpit can never disagree.
# Program text only: the caller prepends lib/state-machine.awk and runs
#   awk -v keys="<KEY …>" -v gs=<0|1> "$SM_AWK$BOARD_AWK" <pr-status> <git-state> <work/K/state.md …> <work/K/ticket.md …>
# Output: one \037-separated line per key —
#   key pr prstate synced rank(k/6) gate(gate|skipped|active|done|approved) title dirty ahead behind hasgit ref ci review merge base
  BEGIN {
    # k/6 = the step of the six-step flow (2026-10-17); legacy tokens fold into the step that now does their work
    n = split("research:1 workspace:1 plan:2 certify:3 implement:3 check:3 review:4 verify:4 ship:5 report-back:5 merge:6 retro:7", o, " ")
    for (i = 1; i <= n; i++) { split(o[i], kv, ":"); rank[kv[1]] = kv[2] + 0 }   # analyze has no rank
    ng = split("plan review ship report-back merge retro", G, " ")
    for (i = 1; i <= ng; i++) gated[G[i]] = 1              # the research gate is conditional → never 🔒 here
    sm_init()
  }
  FILENAME ~ /\/pr-status$/ {                             # NUM STATE CI REVIEW MERGE BASE HEAD
    if (!($1 in st)) { st[$1] = $2; ci[$1] = $3; rv[$1] = $4; mg[$1] = $5; bs[$1] = $6 }
    if (NF >= 7 && $7 != "?" && !($7 in refnum)) refnum[$7] = $1   # newest PR per head ref
    next }
  FILENAME ~ /\/git-state$/ {                             # KEY DIRTY AHEAD BEHIND REF
    if (!($1 in gl)) { gl[$1] = 1; gd[$1] = $2; ga[$1] = $3; gb[$1] = $4; keyref[$1] = $5 }
    next }
  FILENAME != lastf { lastf = FILENAME; m = split(FILENAME, pp, "/"); k = pp[m-1] }
  FILENAME ~ /\/ticket\.md$/ {                            # "# KEY — title": drop key + [TAGS], ASCII only
    if (!(k in title) && $0 ~ /^# [A-Z]+-[0-9]+/) {
      t = $0; sub(/^# [A-Z]+-[0-9]+/, "", t); gsub(/\[[^]]*\]/, "", t); gsub(/[^ -~]/, "", t)
      gsub(/\( *\)/, "", t)                                # brackets emptied by the ASCII filter (Cyrillic)
      gsub(/  +/, " ", t); sub(/^ /, "", t); sub(/ $/, "", t); title[k] = t }
    next }
  {                                                       # …/work/<KEY>/state.md
    if ($0 ~ /^[ \t]*$/ || $0 ~ /^#/) next
    l = tolower($0)
    if (l ~ /^note:/) next                                # free text: never a phase, gate or PR signal
    if (match($0, /PR #[0-9]+/)) pr[k] = substr($0, RSTART + 4, RLENGTH - 4)
    if (l ~ /^spec-sync done/) { cur[k] = 8; kind[k] = "done"; ctok[k] = ""; synced[k] = 1; next }
    kd = sm_feed(k, $0); tok = SM_TOK                     # rounds + gates: lib/state-machine.awk (= state-log.sh)
    if (match(l, /^[a-z-]+ started:/)) {                 # state-log.sh begin: the step in flight
      tok = substr(l, 1, index(l, " ") - 1)
      if (tok in rank) { cur[k] = rank[tok]; kind[k] = "active"; ctok[k] = tok }
      next }
    if (tok == "analyze" && kd == "done" && ctok[k] != "plan") {   # the /dev-plan scout pass: Plan is under way
      cur[k] = rank["plan"]; kind[k] = "active"; ctok[k] = "plan"; next }
    if (kd == "fix") { cur[k] = rank["implement"]; kind[k] = "active"; ctok[k] = "implement"; next }   # auto fix round: implement next
    if (kd == "" || !(tok in rank)) next                  # run start · analyze · prose
    cur[k] = rank[tok]; kind[k] = kd; ctok[k] = tok       # the LAST token line is the current phase
  }
  END {
    nk = split(keys, K, " ")
    for (i = 1; i <= nk; i++) {
      k = K[i]; b = cur[k] + 0; t = ctok[k]
      if (kind[k] == "done" && (t in gated) && sm_status(k, t) == "pending") g = "gate"   # 🔒: reported, not approved
      else if (kind[k] == "skipped" && b < 5) g = "skipped"   # 🟤 (dim): certify / verify skipped; a skipped
                                                          # report-back / retro leaves its step done, not dimmed
      else if (kind[k] == "active") g = "active"          # started, not yet reported
      else if (b >= 5) g = "done"                         # push / merge / retro / synced
      else if (kind[k] == "gate") g = "approved"
      else g = "active"
      p = (k in pr) ? pr[k] : (((k in keyref) && (keyref[k] in refnum)) ? refnum[keyref[k]] : "")
      ps = (p != "" && (p in st)) ? st[p] : ""
      # A merged PR while this round has not reached Commit & PR is from an EARLIER round (one branch per
      # ticket: a follow-up re-opens the same branch, its merged PR stays the newest by ref). PREV draws
      # as merged but asks for nothing — /dev-spec-sync would tear down the work in flight.
      if (ps == "MERGED" && b >= 1 && b < 5) ps = "PREV"
      h = (gs && (k in gl)) ? 1 : 0
      printf "%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\037%s\n",
        k, p, ps, (k in synced) ? 1 : 0, b, g, title[k],
        h ? gd[k] : 0, h ? ga[k] : 0, h ? gb[k] : 0, h, h ? keyref[k] : "",
        ci[p], rv[p], mg[p], bs[p]
    }
  }
