# reviewer — rationale

## L-089 — an async fix direction names the queue's state and the error's step (ISTL-7911 retro-1)
Round 1's review proposed replacing `mergeMap` with `concatMap` in the cart chain; built literally, the queued rows
stayed unlocked and the queue worked on a stale snapshot (round 2's review: «після заміни mergeMap → concatMap
`lockItem` / `startHoldSwitch` ставляться лише тоді, коли черга доходить до рядка», `fix-list.md:53`). Round 2
proposed a separate 422 text for the coupon re-apply; its `catchError` also wrapped PATCH 666, so a 422 from the
PATCH got the wrong text (round 3, `fix-list.md:67`). The `fix:` line named only the operator, never what queued items
see meanwhile or whose error the handler catches; the implementer built it literally and the critic checked only
that the item was done. ~20 min (two extra AC31 items in rounds 3 and 4). L-045 looks at the code after a fix, not at
its direction. The Consistency bullet lost its examples (the rule files carry them) to pay for the new sentence.

## L-114 — a fix for stale state names the whole existing refresh path (ISTL-7895 retro-1)
After Resolve on `needs_review` the order in OrderEditComponent stayed stale, and each review round found the next
field: round 6 copy only `warm_transfer`; round 7 status and refund → `(resolved)` + `currentOrder.set`; round 8
`refund_block_reasons`, `updatePropertyFromOrder`, `updateOrderSource`; round 9 `assignForm()` «as refund() does».
The full refresh path (`refund()`, `order-edit.component.ts:557-561`) was there from the start. The `fix:` only
patched the symptom the reviewer saw. ~20 min (round 9 whole, part of round 8). A `fix:` for state stale after a
mutation now names the path another mutation of that component already refreshes it by, every step. The duplicate
`-C` rule left «Start with the diff» — § Bash shape owns it. Retro: history/ISTL-7895/retro-1.md.
