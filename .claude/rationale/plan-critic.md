# plan-critic — why two narrow readers and one recheck

2026-11-10, `os-implement-2026-11-10.md` steps 12–14.

- One call read the plan AND every case (ISTL-0796: a 32 KB plan + 18 cases). It refuted two plan premises and gave
  the cases what attention was left; the person's worry — «критик із-за тяжкості буде робити помилки» — was the
  same thing said plainly. Now `premises-plan` reads only the plan, `premises-cases` only the cases and the plan
  beside them.
- Plan ↔ cases was compared by a script (`plan-cases-diff.sh`): 13 / 14 / 16 / 9 lines on four tickets, 0 / 0 / 2 / 2
  of them real. A regex cannot tell a request the plan reads from one a case expects. Meaning is compared by the
  reader that has the code (`mismatch`, with the side the code proves wrong); the script keeps only form and coverage.
- After the critic each author fixes its own refuted items once (the cases' author without the plan), and ONE
  `recheck` looks at the changed items only. A loop «until clean» was rejected: every pass costs 5–8 min and a
  critic can always find one more thing. What is still wrong after the recheck is a question at the plan gate.
