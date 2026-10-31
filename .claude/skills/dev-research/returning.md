# A returning ticket — `/dev-research` step A4 (procedure)

Loaded by the MAIN loop of `/dev-research` when `history.sh show <KEY> --brief` (Pass A) says anything but `history: none`: we shipped this ticket before (`.claude/history/<KEY>/`, or a live `work/<KEY>/` with `ship done:`) and it is back. The bullets below are step A4 verbatim; the steps they name (B1, B2, Pass B, Pass D, D9) are the SKILL's.

   - The newest RETURN retro (the newest `retro-<n>` line of `history.sh show <KEY>` that is not `· сесія`;
     read that file's `## Регресійний сценарій для фіксу`) whose regression scenario `research.md` § user-context
     does not hold yet → append it now (`printf '%s\n' "### <ISO> — retro-<n>"
     "<its ## Регресійний сценарій для фіксу>" | bash .claude/scripts/jira/research-write.sh <KEY> user-context
     --append`): the retro wrote it into a work dir the spec-sync teardown deleted, and the plan's blind questions
     read the round's scope from user-context.
   - B1 tells `jira-ticket` `returning: yes — shipped <date> (PR #<n>)`, so 3.1's critical signals are
     weighed against the ship date: a `reopened / QA failed / QA found` comment AFTER it is a return.
   - B2's `"<KEY>"` search also keeps hits after the ship date that describe wrong behavior (a DM from QA,
     a chat message) — people report bugs in Slack long before Jira hears about them.
   - Pass B's message also runs `bash .claude/scripts/close/history.sh scan-jira --key <KEY>`: Jira comments
     after the ship, Bug tickets naming the KEY, and every human review / comment on the ticket's PR
     after the ship. Each 🔴 / 🟡 line is a return candidate for Pass D, exactly like a Slack hit —
     QA reviews the merged PR before it writes anywhere else.
   - In Pass D, every such report the digest or the sweep found becomes a return record,
     `bash .claude/scripts/close/history.sh return <KEY> --source jira|slack|dm --by "<who>" --at <ISO>
     --link <url> --text "<what is wrong, one line>"` (deduplicated by link, so a resume re-files nothing). A hit that
     describes a bug an `open` return already names (`history.sh show <KEY>`: same behavior, any source) is filed
     and then `history.sh mark <KEY> <R…> dup`. A return an earlier fix round already answered (`retro-<n>`, `names r<k>`) is a
     match only for reports dated before the merge of the round that fixed it (r<k+1>: its `merged` timestamp in
     `history.sh show`, or `merge done:` in the live work dir's state.md while that round is not archived yet — full
     timestamps, a same-day merge needs the hour) — those are filed and marked `dup`; «X still broken» dated after
     it is a NEW `open` return: the fix did not work.
     New scope that is not a defect («додайте ще й …») is NOT a return — leave it to the plan.
   - D9 puts no fix-or-explain dispute on an `open` return's items — `/dev-retro` sorts them first (ours ·
     pre-existing · decided at a gate, each with git or history evidence; L-099). Its launch offers `Розібрати повернення
     → /dev-retro <KEY> --return` FIRST, recommended (a bare `<KEY>` is the session retro), `Далі → /dev-plan`
     second, with `повернень n (відкритих m)` from `history.sh show <KEY> --brief`.
