# impact.md — why

FE-Impact is attached right after the PR opens, not after the merge: BE needs its asks as soon as the PR exists, not after a merge that may wait a day.

## L-094
ISTL-7710 r1 (2026-10-19): How to verify step 6 told QA «drag to another column (cancel)» — a confirmation dialog the Kanban never had; drag always changed the status at once. No verify row drove a drag; the author inferred the result from the neighbouring «archive (cancel)». QA filed it as fail R6 (2026-10-28) and it cost a research item, a rewritten step and a reply. The «facts only» line existed but did not say where a fact in How to verify comes from: a verify row that saw it, or the diff. Untouched behavior is «as before», with no detail.

## L-096
ISTL-7710 r2 (2026-10-28): QA's returns were settled at Research, but no step said how to answer them. The main loop offered a message for the person to send by hand; the person answered «додай коментар відповідь Анні як ми зробили в ISTL-7706» — the second time that day. The reply lives in the ticket where QA wrote: an ADF mention of the reporter, «Фейл» — the change and its PR, «Не фейл» — why, behind its own gate (a Jira write is outward-facing).
