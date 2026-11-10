---
ticket: ISTL-7951
type: Task
generated: 2026-11-09T12:38:31+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7951 — Email validation during registration

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7951

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Highest
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-11-04  |  **Updated:** 2026-11-09  |  **Labels:** —

## 🆕 Delta

- ✏️ **description edited**
- 📎 new attachment: `34456_roadmap-tasks.pen`
- ➖ attachment removed: `34436_roadmap-tasks.pen`
- 🔗 `ISTL-7851` (blocks): Ready for test on dev → **Test on dev**

## Description

Change after design review (2026-11-06). The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-link endpoint, the socket relay, binding to the registration and the confirmation landing page.

Change 2026-11-09. Email confirmation now comes right after the email step, and the phone step comes right after a successful confirmation. SMS phone verification on the phone step stays as it is today (controlled by phone_validation_active).

#### Context

Today we never check that new users own their email. Email+password, Facebook and Apple signups keep email_validated: false forever. Typos and fake addresses get through: lead alerts and receipts bounce, and the address is later marked bad_email.

This task adds email confirmation to every signup flow, right after the user enters the email. The user confirms either by typing a 6-digit code or by clicking the button in the email. After the email is confirmed, the user enters the phone number. Phone verification by SMS works as it does today: if the phone_validation_active setting is on, the user confirms the phone with an SMS code right after entering it.

It applies to new signups only. Existing users are not affected.

Design: https://app.pen.dev/s/LP2JYoBH1QmcDM2K-oC7hXjlG6ceXc4f3HUz4RdS-No (Page 01 — Email verification at signup, screens 01.1–01.4)

Updated design: roadmap-tasks.pen , attached to this task (open it in the pen.dev (https://www.pen.dev/) app or through MCP).

#### How it works for the user

1. Right after the user enters the email, we send an email and show the "Check your inbox" screen (design 01.1). The tab subscribes to the socket room of its registration and shows "Waiting for you to click the link…".

2. The email (design 01.2) has a "Confirm email" button with a one-time link and the same 6-digit code as text.

3. Code path: the user types the code on 01.1.

4. Link path: the button opens /auth/confirm-email?token=… on any device (design 01.4). The page shows a loader, sends the token to the backend and then shows either a big green check ("Email confirmed. Go back to the signup tab to continue — it has already moved on.") or an error with what to do next (table below).

5. At the same moment the backend emits signup_email/verified with {{
{ email, verification_id }}} to the room. The waiting tab fills the code boxes, shows the toast "Email confirmed — let's set up your feed." and moves to the phone step. (Design 01.3 shows the role step next; the order is now email → confirmation → phone.)

# Fallback: if the tab missed the event (it was closed, asleep, or the socket was down), typing the code from the same email still works and returns the same verification.

# On the phone step the user enters the phone number. If phone_validation_active is on, the SMS code step follows, as today. Then the rest of the signup steps go in their current order.

Landing page states:

||Case||What the user sees|

|Expired (older than 30 min)|"This link has expired. Go back to the signup page and click Resend to get a new one."

|Replaced by a newer email or by an email change|"This link is no longer valid — we've sent a newer one. Use the link from the latest email."

|Account already created with it|"This email is already confirmed. Log in to continue." + Log in button

|Malformed or unknown token|"This link is invalid. Open the latest email from us and click the button again."

|Network error or 5xx|"Something went wrong." + Try again button

|Repeat click on a link that is already confirmed|Success again (idempotent: double clicks and email scanners)

The "Check your inbox" screen also has:

* Resend with a countdown.

* "Wrong email? Change it", which goes back to the email step.

* "Open Gmail", a shortcut to the mail provider of the entered address.

* The hint "Can't find it? Check Spam or Promotions."

h2. Scope

New step order

Non-Google signups: email → Check your inbox → phone (+ SMS code if phone_validation_active is on) → the rest of the steps in their current order. The phone step is removed from its old position.

Flows:

* Main signup /auth/signup, every step variant in auth-store.service.ts (default, a, b, c).

* get-leads-signup and auto-match-signup.

* Guest first-lead purchase (payment2.buyFirstTimeLead, guest user auto-created in stripe.js).

Google signups skip the email step and the confirmation; their phone step stays where it is today.

BE (istl-monorepo: user-service, notification-service, api-gateway)

* Public endpoints, whitelisted in api-gateway public-routes.ts:

** send code: { email, brand, registration_id } → creates a pending verification and sends the email;

** verify code: { email, code } → returns a verification id;

** new confirm link: POST /user/signup/email/confirm-link { token } → { status: 'verified', email }, or an error with code LINK_EXPIRED, LINK_REPLACED, LINK_USED or LINK_INVALID. Rate-limited per IP.

* The code is 6 digits. The code and the link token live on the same verification row, are valid for 30 minutes, and are single use: once the verification is consumed by registration, both stop working.

* The row stores registration_id and link_token_hash (a random 32-byte token, only its hash is stored, like the code).

* A new send invalidates the previous code and link: for the same email (as today) and for the same registration_id, whatever email it had. This covers both pending and verified-but-unconsumed rows.

* Confirm link: on success, mark the row verified (verified_via: 'link') and emit the socket event signup_email/verified with {{{ email, verification_id }
}} to the room signup_email/<registration_id> through NotificationClientService.emitSocket. A repeat click on a verified, unconsumed link returns success again.

- Verify code: if the latest row for the email is already verified by link and isn't consumed, a correct code returns the same verification_id instead of VERIFICATION_CODE_EXPIRED.

- The S2S check / consume calls also match registration_id.

- The email link points to /auth/confirm-email?token=… on the brand's front URL, instead of /auth/signup/verify-email?email=….

- Before sending, check the address against the email opt-out list (OptoutClientService). If it's opted out, return an error and don't send.

- Email type CONFIRM_SIGNUP_EMAIL with an MJML template. Macros: code, confirmation link, expiry in minutes.

stl-websocket

- New handlers {{signup_email/subscribe 
{ registrationId }
}} → join {{$

{prefix}
:signup_email/<registrationId>}}, and signup_email/unsubscribe. No JWT, because the user isn't logged in yet. Validate that registrationId is an ObjectId.

BE (ispeedtolead-be)

- POST /api/auth/registration and the guest purchase flow (payment2.js, stripe.js) require registration together with email_verification_id, in addition to the current SMS verification check. Check that the email verification is verified, belongs to the submitted email and to this registration, and isn't used yet. Set email_validated: true. The sms_verification check and phone_validated stay as today.

- On success, write a snapshot to the registration document: {{email_verification: 
{ verification_id, email, verified_via, verified_at }
}}.

- POST /registrations/create and PATCH /registrations/update/:id strip email_verification from the body, so a client can't set it.

- Guest first-lead purchase creates a registration with source: 'lead_checkout' before the code is sent (the enum value already exists).

- Google signups keep working as today (email_validated: true, no code).

FE (ispeedtolead-fe)

- A new signup step "Check your inbox" with code entry, right after the email step in all the flows above.

- Move the phone step to right after "Check your inbox" in every variant and flow (except Google signups). The SMS code part of the phone step stays as it is.

- Wait until the registration is created before calling send code. Today createRegistration() is fire-and-forget.

- On "Check your inbox", subscribe to signup_email/subscribe with the registration id, and unsubscribe when leaving the step. On signup_email/verified, ignore the event if its email differs from the email currently in the form; otherwise store verification_id, fill the code boxes, show the toast and go to the phone step.

- A new public page /auth/confirm-email (design 01.4) with the loader, success and error states from the table above. It must work in white-label builds (DealSpeed).

- Opt-out error state: "We can't send emails to this address" + a link to contact support.

#### Email changed after confirmation

The confirmation is bound to the pair (registration, email). The FE keeps verification_id only while the email in the form stays the same.

- The user goes back and changes the email, or starts signup again in the same tab (same stl-registration-id): the FE drops verification_id, and the email step leads to "Check your inbox" again. The new send invalidates the old confirmation, so the old link shows "replaced", the old code is rejected, and registration with the old verification id returns 400.

- Back and forward without changing the email: no new send, the stored confirmation is reused.

- The old email's link is clicked after the change: the backend rejects it as replaced. The FE also ignores any socket event for a different email.

- The same email in two tabs or two registrations: the latest send wins, as today.

- After a successful registration the verification is consumed and stl-registration-id is cleared, as today.

#### Out of scope

- Existing users: no re-verification, no backfill of email_validated.

- SMS phone verification at signup: its logic, phone_validation_active and its backdoor key stay as they are. Only the position of the phone step changes.

- The profile flows (additional emails, primary email change) stay as they are.

- Voluntary phone verification in Profile → Notifications and Game Mode (PhoneVerifyComponent) stays.

#### Technical notes

- Already on dev (istl-monorepo#126, ispeedtolead-be#982): signup_email_verifications collection, send/verify code, S2S check/consume, email_verification_id on registration. This task extends them as described above.

- Brute-force protection: limit wrong attempts per code and sends per email/IP, at least as strict as SMS verification today (rateLimitGuard SMS_VERIFICATION). The confirm-link endpoint gets its own per-IP limit.

- Residual risk: anyone who knows a registration_id can join its room and receive the verification_id. The id lives only in the signup tab's localStorage, and registration also requires the matching email and registration. Accepted for now; a per-session socket secret can be added later if needed.

- The phone step keeps using phone_validation_active and its backdoor key. The email step uses the email_validation_backdoor_key setting for QA autotests.

#### Acceptance criteria

1. In main signup, get-leads-signup, auto-match-signup and guest first-lead purchase, right after entering the email the user sees "Check your inbox" and gets an email with a "Confirm email" button and a 6-digit code. The user can't get to the phone step without confirming the email.

2. Entering the correct code moves the user to the phone step and shows the "Email confirmed" toast. The created user has email_validated: true.

3. Clicking "Confirm email" opens a page with a loader, then a green check and "Email confirmed". The waiting signup tab moves to the phone step by itself and shows the toast.

4. The link works on another device or browser, and the original signup tab still moves on.

5. After the link was clicked, typing the code from the same email in the signup tab still completes the step.

6. The phone step comes right after the email is confirmed and no longer appears at its old position in any variant. SMS verification on it works as today: with phone_validation_active on, the user confirms the phone by SMS code.

7. Expired, replaced, already used and invalid links each show their own message and next step. A repeat click on a confirmed link shows success again.

8. A wrong code shows an error and doesn't move the user on. After the attempt limit is reached, the user has to request a new code.

9. A code or link older than 30 minutes, already used, or replaced by a resend is rejected.

10. Resend is unavailable until the countdown ends. After a resend only the new code and link work.

11. "Change it" returns the user to the email step. After the email changes, the old code and link no longer work, and registration without a confirmation of the new email returns 400.

12. If the email is on the opt-out list, no email is sent and the user sees an error with a link to contact support.

13. Registration and guest purchase without a valid email verification id (non-Google), or with a verification id of another registration, return 400 and no user is created.

14. After a successful registration, its registrations document has email_verification filled. A client can't set email_verification through /registrations/create or /registrations/update.

15. Google signups work as before, without a code, with the phone step in its current place.

16. Existing users log in and buy as before, and nobody asks them to confirm their email.

#### Possible conflicts

- ISTL-7851 (Ready for BE): it adds an opt-out check to notification-service EmailService.send(). An opted-out address is skipped silently, and if the lookup fails, the send throws. The signup email goes through this path, so this task must check opt-out before sending to show the error, and must handle the throw. 7851 also sets email_validated / bad_email in user-service email-change.service.ts; the signup flow should follow the same field rules.

## Custom fields (AC / Notes for DEV / Impact / etc.)

### Status category
In Progress

### Mobile development
Yes

### Requirements
Business
Stakeholder
Solution

### Assigned BE
Stanislav Chernov

### Assigned FE
Ilya Bielov


## Зв'язані тікети (батьківський · сабтаски · лінки — 1 рівень)

- · **блокує** `ISTL-7851` — Respect bad_email and email opt-outs in notification-service and Customer.io sync *(Test on dev)*

### `ISTL-7851` — Respect bad_email and email opt-outs in notification-service and Customer.io sync

**блокує**  |  Task  |  Test on dev  |  пріоритет Medium  |  Oleksii Vasylenko

#### Context

We are marking invalid addresses with bad_email: true and adding them to optout_emails (see ISTL-7850). The legacy mail path (aws.email) already honours optout_emails. Two places still don't:

- monorepo notification-service sends through its own SES client and checks only MX records. It skips optout_emails and bad_email. It sends cart purchase, closer program, affiliate bonus, referral invitation, and email change / additional email confirmation mails. …

## Development (PRs / branches — Jira dev panel)

- **#982** `OPEN` — [ISTL-7951] Accept the signup email proof instead of SMS
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/982  ·  `feature/ISTL-7951-signup-email-verification` → `dev`  ·  updated 2026-11-05
- **#126** `MERGED` — [ISTL-7951] Email confirmation code at signup
  - https://github.com/iSpeedToLead/istl-monorepo/pull/126  ·  `feature/ISTL-7951-signup-email-verification` → `dev`  ·  updated 2026-11-05
- branch `feature/ISTL-7951-signup-email-socket` — iSpeedToLead/stl-websocket
- branch `feature/ISTL-7951-signup-email-verification` — iSpeedToLead/ispeedtolead-be

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34456` roadmap-tasks.pen — text/plain — 2401149 B — Description #1

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Sergey Maystrenko *(2026-11-09)*
  - before: *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
  - after:  *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
- **description** edited by Sergey Maystrenko *(2026-11-09)*
  - before: *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
  - after:  *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
- **description** edited by Sergey Maystrenko *(2026-11-06)*
  - before: *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
  - after:  *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
- **description** edited by Sergey Maystrenko *(2026-11-06)*
  - before: *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
  - after:  *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
- **description** edited by Sergey Maystrenko *(2026-11-06)*
  - before: *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
  - after:  *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
- **description** edited by Sergey Maystrenko *(2026-11-06)*
  - before: h2. Context

Today new users confirm their phone with an SMS code at signup, and we never check that they own their email. Email+password, Facebook and Apple signups keep {{email_validated: false}} forever. Typos and fake addresses get through: lead alerts and receipts bounce, and the address is lat
  - after:  *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
- 👤 assignee changed 5× — latest Stanislav Chernov → **Ilya Bielov** by Ilya Bielov *(2026-11-09)*

_Status: 11 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

## Comments (chronological, full — raw)

- **Stanislav Chernov** *(2026-11-04)*: Release config for 

ISTL-7951
FE In progress

(env vars and settings)

Before each release, check which of these already exist in the environment and add the missing ones.

ispeedtolead-be (monolith)

- USER_SERVICE_URL — required, new. The base URL of user-service inside the cluster, for the S2S calls POST /internal/signup-email-verification/check|consume. The monolith does not build service URLs itself (unlike the monorepo services), so it must be set, next to PARTNER_SERVICE_URL / SEARCH_SERVICE_URL. Value by the monorepo naming: http://user-service.<namespace>.svc.cluster.local (dev on dev, istl on prod). Without it, every signup and guest checkout that sends email_verification_id gets 503; the SMS and Google flows keep working.

- USER_SERVICE_TIMEOUT_MS — optional. Timeout for the calls above; the default is 5000 ms.

- JWT_S2S_SECRET — already exists. It must equal user-service S2S_JWT_SECRET (the same pairing partner-service and search-service already use).

istl-monorepo

- Service URLs are built automatically (http://<service>.<namespace>.svc.cluster.local); nothing to set for the gateway → user-service route.

- user-service DS_FRONT_URL — prod only, new: https://dealspeed.co. The monolith sends DealSpeed users to their own front only on production (utils/getDomain.js → DS_DOMAIN); on dev and stage they share the iSpeedToLead front. Not set → DealSpeed signups get a link to FRONT_URL, which is the right behaviour on dev/stage.

- user-service FRONT_URL, S2S_JWT_SECRET — already exist.

Admin settings (monolith settings collection)

- email_validation_backdoor_key — new, for QA autotests. A secret accepted as email_verification_id on registration that skips the email code step. If it is not set, the backdoor is off. Do not set it on prod unless QA needs it there.

- phone_validation_active / phone_validation_backdoor_key — unchanged; they still apply to old clients that send sms_verification.

Dev (2026-11-05): istl-monorepo#126 and ispeedtolead-be#982 are merged into dev. Checked in apps/dev/monolith: USER_SERVICE_URL is missing, JWT_S2S_SECRET is present. To add on dev: USER_SERVICE_URL; optionally the email_validation_backdoor_key setting for QA.

Rollout order

1. istl-monorepo (user-service, notification-service, api-gateway).

2. ispeedtolead-be with USER_SERVICE_URL.

3. FE.

The BE accepts both sms_verification and email_verification_id during the transition. Removing the SMS path is a separate follow-up ticket after the FE is released.
- **Sergey Maystrenko** *(2026-11-06)*: Scope addition: kill switch for email confirmation

We send signup emails through third-party providers, and our delivery rate isn't perfect. If sending breaks, signups must not stop. So email confirmation gets an admin toggle, the same way SMS has phone_validation_active.

Setting

- New setting email_validation_active in the monolith settings collection, on by default.

- Toggle in Admin → Settings → SMS settings, next to phone_validation_active (sms-settings.component.html, settings.store.ts).

- FE reads it from the settings cache (settingsService.getSettingsCacheValue('email_validation_active')), like the phone toggle.

When it's off

- FE: every signup flow (main signup, get-leads-signup, auto-match-signup, guest first-lead purchase) skips the "Check your inbox" step. No code is sent.

- BE (POST /api/auth/registration, payment2.js, stripe.js): email_verification_id isn't required. The user is created with email_validated: false.

- The registration snapshot gets {{email_verification: 
{ email, verified_via: 'skipped_disabled', verified_at: null }
}}, so reports show how many signups went through without confirmation.

- The BE reads the setting on every request (no stale cache). The FE may still show the step to a user who loaded the page before the switch. If that user sends no verification id, the BE accepts them while the setting is off.

When it's turned back on

- New signups go through confirmation again. Users created while it was off keep email_validated: false. No backfill.

Acceptance criteria (added)

1. With email_validation_active off, every signup flow skips the email step, registration and guest purchase succeed without email_verification_id, and the user has email_validated: false. The registration has verified_via: 'skipped_disabled'.

2. With it on, everything works as described in the task, and registration without a valid verification id returns 400.

3. Switching the setting in the admin takes effect for new signups without a deploy.
- **Stanislav Chernov** *(2026-11-09)*: BE is on dev, ready for FE. Checked on dev: confirm by link and by code → registration (email_validated: true). Swagger has the details; what FE needs to know:

Flow

1. POST /api/registrations/create → keep registration._id.

2. POST /api/v2/user/signup/email/send-code {{
{email, registration_id}
}} → {{

{can_resend_at}
}}. The email has a 6-digit code and a link (both 30 min, single use; a new send invalidates the previous ones).

3. Signup tab subscribes to the socket: emit {{signup_email/subscribe 
{registrationId}
}} (no token needed), listen {{signup_email/verified 

{email, verification_id}
}}; signup_email/unsubscribe on leave.

4. Two ways to confirm:

- Code in the signup tab: {{POST /api/v2/user/signup/email/verify-code 
{email, code}
}} → {{

{verification_id}
}}.

- Link /auth/confirm-email?token=… (new FE page): {{POST /api/v2/user/signup/email/confirm-link 
{token}
}} → {{

{status:'verified', email}
}}. Show "Email confirmed, return to the signup tab". The signup tab gets signup_email/verified and continues automatically with its verification_id.

5. POST /api/auth/registration (and guest checkout) with email_verification_id + registration. sms_verification is no longer needed.

Errors (code in the 400/429 body)

- verify-code: VERIFICATION_CODE_INVALID, VERIFICATION_CODE_EXPIRED, VERIFICATION_ATTEMPTS_EXCEEDED (429 → resend).

- send-code: VERIFICATION_RESEND_COOLDOWN / VERIFICATION_SEND_LIMIT (429), EMAIL_OPTED_OUT.

- confirm-link: LINK_EXPIRED, LINK_REPLACED (a newer email was sent), LINK_USED, LINK_INVALID, LINK_RATE_LIMITED (429, show "Something went wrong, try again").

Notes

- Public setting email_validation_active: when false, skip the email step; registration works without email_verification_id.

- Code input: add autocomplete="one-time-code" (Safari offers the code from Mail).

- The link in the email goes through SES click tracking (awstrack.me redirect), then lands on /auth/confirm-email — confirm only via the POST on page load, never on GET prefetch.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 3/3
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 2 PR(s), 2 branch(es)
- [x] Related tickets fetched — 1/1 deep
- [x] Custom fields scanned — 5 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 33 events, 6 content edit(s), 5 assignee move(s), 0 reopen(s), 11 status toggles
- [x] Attachments listed — 1 (downloaded after the parse)
- [x] Attachment context map — 1/1 referenced in ticket text
- [x] attachments/INDEX.md written — 1 entries, 1 caption(s) preserved
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — 4 change(s) vs the previous fetch
