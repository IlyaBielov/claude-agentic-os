# criteria.ts — why its rules exist

## L-053 — every-commit ticks on a PASS check, a row belongs to the scenario it names (ISTL-7856 retro-1)
On the hand test the person saw AC6 «відкрито» on the board although the full suite had passed on the same tree
(«Що з цим?», «Причом пуш до виконаного AC?», session-trace E31–E34), and the row «Набір не закриває панель
(позитивний контроль)» hung on ≈ because the matcher gave its name to another row (E55). ~12 min, and the first
fix of criteria.ts was blocked by the auto-mode classifier («Self-Modification») until the person allowed it.
Causes: `shippedGreen` (L-017) ticks an every-commit criterion only after `ship done`, while its proof — a PASS
round of check.md on the current tree — exists before the push; and `looseRow` handed a row whose name contains
another scenario's to the wrong scenario. Now `checkedGreen` also ticks it when the last check.md round is PASS on
the tree being judged, and `looseRow` leaves a row that names another scenario of the map (`others`) to that one.
This extends L-017's rule (the person rejected «every-commit ticks on ship done» as the only evidence), not
duplicates it.
