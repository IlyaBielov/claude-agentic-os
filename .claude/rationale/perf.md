# Why `scripts/perf/perf.sh` does what it does

Not loaded by any agent or rule: the incident or reasoning behind a perf.sh behavior.

## L-086 — compare rewrites only its own sections (ISTL-7708 retro-5)
ISTL-7708 (2026-10-26/27): AC11's proof was a hand-written «## AC11 — три чанки і перше завантаження (крок 5)»
section in `perf/compare.md` (the plan gate accepted AC11 on that summary table). On 26.10 a re-measured `after` on
the committed tree erased it and verify round 4 closed FAIL; on 27.10 AC11's ★ row command was `perf.sh compare`
itself — it regenerated the file, erased the section and failed its own row (r7). Both times the section was restored
from `verify.md:262`. ~10 min. The cause: `compare.md` belonged to the script and was written from scratch, while the
plan put a criterion's hand proof in it. Now compare rewrites only the `## ` sections compare.mjs prints (matched up
to ` · `); any other section of the old file is carried over below.
