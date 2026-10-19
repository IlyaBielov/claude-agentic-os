
## L-028
ISTL-7787 (2026-10-16/19): the scan flagged a ticket-key comment from round 1 that was already in dev; removing it touched a line next to a block dev added on 13.10, so follow-up PR #936 became CONFLICTING and its CI was skipped. Shipped lines are now exempt from the key-comment hit.
