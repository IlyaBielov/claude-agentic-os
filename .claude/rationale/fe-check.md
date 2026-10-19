
## L-029
ISTL-7711 (2026-10-19): removing the signup orphan left two private inject() fields unread; tsc and lint were green, the reviewer caught it and a fix round cost ~17 min. The app pass now runs with --noUnusedLocals; TS6133/6138 in the files the diff changed print as 🟠 and never fail the verdict (the whole app is not clean under that flag).
