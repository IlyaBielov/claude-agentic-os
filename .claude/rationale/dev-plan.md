# dev-plan — rationale

## L-088 — a gate answer is a point edit, never a whole-file rewrite (ISTL-7911 retro-1)
After two answers at the plan gate (13:48) the main loop spawned `planner` «Revise ISTL-7911 plan per gate» and asked
for the FULL text of `plan.md` and `scenarios.md` (~100 KB + ~83 KB). The agent ran 51 min (`plan done` 14:39:45)
while the person kept asking what was going on (E13–E18: «Чому ти запустив довгий планер…?»). The changes were a
few sections: the AC31 Decision, the admin Scope, 3 spec-map rows, the AC21 ★. The only SKILL line («Pass the user's
answers to a re-plan as such…») pushed toward a full re-plan, and «return the files» made the revise time scale with
the plan's size, not the change's. ~40 min lost. Now gate answers and lint findings are point edits; a change of
approach is one spawn that returns only the changed sections and spec-map rows.
