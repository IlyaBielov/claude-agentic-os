---
key: ISTL-7951
round: r3
title: Email validation during registration
origin: 2026-11-11T15:02:52+02:00
archived: 2026-11-11T16:00:36+02:00
branch: feature/ISTL-7951-replace-sms-activation-email-confirmation
pr: 1008
ships: 1
merged: 2026-11-11T13:59:51Z
dev_sha: f4237051a31f
capabilities: —
implement_rounds: 2
verify_runs: 2
verify_fails: 1
review_rounds: 2
gate_notes: 1
files: 12
---

# ISTL-7951 · r3 — Email validation during registration

Знімок `work/ISTL-7951/` на момент teardown. Код — у PR і git, тут — рішення і докази.

## Рішення на гейтах (`note: … gate:` зі state.md)

- plan gate: Адмінка — Виправити на FE (адмінка досилає public: true для email_validation_active; POST → PATCH за _id)
