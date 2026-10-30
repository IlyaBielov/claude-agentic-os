# plan-critic — why its rules exist

## Why an independent reader
The Plan gate is where most escapes are born: a scenario nobody wrote, a rule of the ticket's people the
plan quietly overrode, a «fact» about the BE nobody read, a choice that belonged to the person parked in
`### Risks`. The planner cannot catch these in its own output — it reads its plan through the reasoning
that wrote it.

## L-037
ISTL-7710 (2026-10-14, retro-1): route preloading. Verify r1 found 3 blockers the plan never foresaw —
a guest on /auth/login prefetched ~170 chunks, preloading my-leads ran the Kanban's module-scope
`<link>` (+467 KB Syncfusion CSS on /leads and the login page), and the burst started ~1.5 s after
navigation while the first lead card came at ~9.4 s. ~45 min (an extra implement + verify round). The
questions mode now asks, for code a change loads or starts sooner, what it does at module scope and what
the page is still fetching at that moment.

## L-051 — a removed condition is walked on every transition that reads it (ISTL-7856 retro-1)
The plan dropped `suggestions().length` from the `recentSearches` condition (plan.md:97, «свідомо знято») and named
what that meant for typing, but not for closing. On main the condition emptied Recent together with the rows, so the
panel left in one frame; now on close it shrank to Recent for a frame and every recent row played its
`recent-row-leave`. The Requirement promised «out for at most 80 ms when it unmounts» (scenarios.md:80) but no
Scenario had a Then for the close; verify (rounds 1–3, PASS 11/11) measured only enter animations, and the person
found the flicker and jump on a hand test before the push; round 5 then caught Clear all too. ~21 min (rounds 4–5)
and a PASS with a visible AC4 defect. The critic did run L-004 on this plan and found the Enter defect: the check
asked whether the plan names each behavior the removed condition gave, but not on which transitions to look, so
typing and Enter were checked and closing was not. The line now lists the transitions (open, update, close, clear,
navigate) and is shorter than before (a consolidation of L-004's line). Not a script: what a removed condition
guaranteed on each transition is the semantics of a computed and a template; grep finds the reads, not the guarantee.

## L-103
ISTL-7911 r1 (return retro-2): the plan replaced `lead-checkout-select-hold` with a view-model `holdChoiceOptions` with no
price; the calls kept firing but `cart_lead_hold_option_click` now carried the static `HOLD_TIME` record (hold_price 50
instead of the real 90). The scenario and spec pinned only `hold_type`, verify passed it. The L-004 lens named input /
guard / flag / condition, not a replaced component and its calls' arguments. Widened in place; the header sentence
«The planner carries each of these as a rule and still missed them…» moved here (−56 B net).
