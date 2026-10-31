# dev-merge — rationale

## L-067
ISTL-7706 (2026-10-26): on exit 4 the agent spawned the implementer straight away, skipping the red-tree
selector the skill required, then admitted it. No harm: the fix was folded with `--verify --continue` and the
Merge gate was re-asked with the diff. The selector asked nothing that is the person's (`flow-phase-report.md` § 3:
how it is fixed is the agent's call, nothing leaves the machine), and step 3.4(c) re-asks the Merge gate anyway —
so the rule went, not the behaviour. The deps-failed (exit 5) selector stays: npm is fixed with the person.
