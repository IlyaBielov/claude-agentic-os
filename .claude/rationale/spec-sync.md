
## L-076 — APPLIED writes its own `spec-sync done:` (ISTL-7711 retro-3, 2026-10-26)
`spec-sync.sh apply | tail -3 && state-log … "spec-sync done"` wrote done after a REFUSED (another session had
changed specs/README.md): tail's exit code hid the verdict, and /dev-close would have skipped the delta on a re-run.
The line that records the verdict is now written by spec_sync.py itself on APPLIED (only for the real work dir —
a `--work` override, as in the selftest, writes nothing); the skill no longer asks the caller to write it.
