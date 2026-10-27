# Why `agents/e2e-author.md` says what it says

Not loaded by any agent or rule: the incident or reasoning behind an e2e-author imperative, so the agent's
own file carries the rule only.

## L-085 — an account red is read from the DB, never from a fixture name (ISTL-7708 retro-5)
ISTL-7708 (2026-10-26/27): the author stopped `UI-LEADFEED-PAGE-05` with «autotest+admin@ is a wholesaler role (admin
routes 404)», taken from `UserDataProvider.provideAdminWholesalerUser()` and the DTO's `role: WHOLESALER`. The plan
put an Open question on it and the person accepted a hand pass as AC13's proof. On 27.10 `stl-dev users` said
`role admin`; after the amendment a second author found, only by a 7-minute red run, that 4 routes (`/ios-modals`,
`/ios-modal`, `/referrals`, `/admin/closer-program`) 404 because the account lacks `popups_list` / `referrals_list` /
`closer_program_managing`. ~20 min, and AC13 stood a week on a hand pass accepted for a wrong reason. The cause: the
agent seeing an account red had no access to the one source of truth (read-only `mongodb find` was in planner and
verify, not here), so it explained the red from code. The agent now reads `role` and `credentials` itself and
excludes a route naming the missing credential. The description and the § Record aside on `ac-status --ship` were
shortened to pay for it (−47 B net).
