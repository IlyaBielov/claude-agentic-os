# ISTL-7863 — Pause the platform onboarding drip for new registrants and limit news newsletters to engaged users

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-06** · PR [#993](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/993) → `dev` · branch `feature/ISTL-7863-pause-platform-onboarding-drip-new` · commit `0b6493b75`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Admin → Settings → Registration now has a **Send registration reminder email** toggle, placed above the
Abandon email delay / Abandon bonus fields. It controls the "Finish Your Registration" reminder that goes to
sign-ups left unfinished longer than the delay. The toggle saves the `registrations_email_enabled` setting,
which the backend (BE PR [#973](https://github.com/iSpeedToLead/ispeedtolead-be/pull/973), on `dev` since
2026-11-05) checks before sending.

The FE part of this ticket is only this toggle. Pausing the onboarding drip for new registrants and limiting
news newsletters to the engaged segment are not FE code and are not covered by this PR.

## Why it was built this way
- **Off by default, nothing seeded.** The backend treats a missing `registrations_email_enabled` row as off,
  so after release the reminder is paused on every environment without a migration. The form control
  defaults to `false` to show that state.
- **Same pattern as Enable rate limits.** The toggle is a boolean form control saved through the existing
  settings save (`POST /api/settings` the first time, when the row does not exist yet; `PATCH /api/settings/:id`
  after that). The value is stored as the string `"true"` / `"false"`, and the existing load path already maps
  `"false"` back to off. No new code was needed in the settings page itself.
- **Not public.** The setting is read only by the registrations cron, so it is not exposed to users.
- **The delay field stays editable while the toggle is off.** The ticket asks only for an on/off switch; the
  hint under the toggle explains the link to the delay.
- **No mockup existed**, so the toggle follows the existing Enable rate limits toggle on the same tab.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Admin, Settings → Registration: a new toggle, **Send registration reminder email**, off unless someone saved it on.
- Toggle on + Save → the reminder is sent as before, after the Abandon email delay (backend behaviour from PR #973).
- Toggle off + Save → no reminder is sent and unfinished registrations are not queued for it (backend behaviour from PR #973).
- Other fields on the tab behave as before.

## Visual changes
One new toggle with a one-line hint on the Registration tab of Admin Settings, styled like the existing
Enable rate limits toggle. No Figma frame for this ticket.

## Risk & regressions
Low: three files, admin-only screen, no feature flag. The toggle only writes one setting; the email itself is
decided by the backend. Saving twice in a row on an environment where the setting has never been saved can
send a second create request for the same setting — this is existing behaviour of the settings page for any
new setting, not something this change introduced.

## How to verify
On `dev`, log in as an admin and open Settings → Registration.
1. The **Send registration reminder email** toggle is shown above Abandon email delay. On `dev` it is
   currently off (the setting exists with value `false`).
2. Turn it on, click **Save**. The request carries `slug: registrations_email_enabled`, `value: true`
   (`PATCH /api/settings/<id>` on `dev`; `POST /api/settings` on an environment where it was never saved).
   Reload — the toggle stays on.
3. Turn it off, click **Save** → `value: false`; reload — it stays off.
4. Abandon email delay and Abandon bonus keep their values after saving.
5. Email behaviour (backend): with the toggle off, an unfinished registration older than the delay gets no
   reminder and its `date_send_email` stays empty after the registrations cron runs; with it on, the reminder
   goes out as before. This part was not run during FE verification (it needs a new registration and a cron run on `dev`).
6. **Leave the toggle off on `dev` when done**, so `dev` does not start sending reminders.

Unit suite: green (3446 tests); the component spec covers the toggle starting off and becoming on and dirty after a click.

## Context for whoever picks this up next
- The setting key is `registrations_email_enabled`; the value is stored as a string. Anything other than
  `"true"` (including a missing row) means off on the backend.
- After re-enabling, the backend sends only to registrations updated after the switch was turned on, so a long
  pause does not turn into a mass send (PR #973).
- The registrations cron runs every 30 minutes on prod; on `dev` it runs only when an admin triggers it.
- Drip pause and news-to-engaged-only are configuration / marketing work outside this ticket's FE code.

## Entry points
- `src/app/pages/admin/settings/settings.store.ts:10` — `SettingsStore`

## Files changed
- **Modified (3):** `registration-settings.component.html`, `registration-settings.component.spec.ts`, `settings.store.ts`

<details><summary>diffstat</summary>

```
 .../registration-settings.component.html                | 12 ++++++++++++
 .../registration-settings.component.spec.ts             | 17 +++++++++++++++++
 src/app/pages/admin/settings/settings.store.ts          |  1 +
 3 files changed, 30 insertions(+)
```
</details>
