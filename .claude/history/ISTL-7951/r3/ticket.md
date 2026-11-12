---
ticket: ISTL-7951
type: Task
generated: 2026-11-11T13:02:54+00:00
source: jira-fetch.sh
schema: 1
layer: 5
section: machine
---

# ISTL-7951 — Email validation during registration

🔗 https://ispeedtolead.atlassian.net/browse/ISTL-7951

**Type:** Task  |  **Status:** FE In progress  |  **Priority:** Highest
**Assignee:** Ilya Bielov  |  **Reporter:** Sergey Maystrenko
**Created:** 2026-11-04  |  **Updated:** 2026-11-11  |  **Labels:** reopen, requirements_changed

## Description

Change after design review (2026-11-06). The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-link endpoint, the socket relay, binding to the registration and the confirmation landing page.

Change 2026-11-09. Email confirmation now comes right after the email step, and the phone step comes right after a successful confirmation. SMS phone verification on the phone step stays as it is today (controlled by phone_validation_active). Google signups skip the confirmation only when Google itself says the email is verified (see "How registration checks the email").

#### Context

Today we never check that new users own their email. Email+password, Facebook and Apple signups keep email_validated: false forever. Typos and fake addresses get through: lead alerts and receipts bounce, and the address is later marked bad_email.

This task adds email confirmation to every signup flow, right after the user enters the email. The user confirms either by typing a 6-digit code or by clicking the button in the email. After the email is confirmed, the user enters the phone number. Phone verification by SMS works as it does today: if the phone_validation_active setting is on, the user confirms the phone with an SMS code right after entering it.

It applies to new signups only. Existing users are not affected.

Design: https://app.pen.dev/s/LP2JYoBH1QmcDM2K-oC7hXjlG6ceXc4f3HUz4RdS-No (Page 01 — Email verification at signup, screens 01.1–01.4)

Updated design: roadmap-tasks.pen, attached to this task (open it in the pen.dev (https://www.pen.dev/) app or through MCP).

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

h2. How registration checks the email

POST /api/auth/registration and the guest purchase flow let a user through only in one of these two cases. The proof is the Google token or the verification row in user-service, never a flag in the registrations document: the client can write that document through /registrations/create and /registrations/update.

1. Google token with a verified email. The request has gtoken, verifyIdToken passes (as today), and the token payload has email_verified: true. The user's email is taken from the token, not from the request body. No code is needed; the user gets email_validated: true.

2. Email verification id. Everyone else: email+password, Facebook, Apple, and Google when email_verified is missing or false. The body must have registration and email_verification_id. The backend calls the S2S check in user-service and requires all of these:

* the verification is verified;

* its email equals the email the user is created with;

* its registration_id equals the submitted registration;

* it isn't consumed yet.

If everything matches, the backend creates the user with email_validated: true, calls consume so the verification can't be reused, and writes the snapshot email_verification to the registrations document.

Neither case → 400, no user is created.

The SMS check runs alongside and doesn't change: with phone_validation_active on, sms_verification is still required as today.

h2. Scope

New step order

Signups that need confirmation: email → Check your inbox → phone (+ SMS code if phone_validation_active is on) → the rest of the steps in their current order. The phone step is removed from its old position.

Flows:

* Main signup /auth/signup, every step variant in auth-store.service.ts (default, a, b, c).

* get-leads-signup and auto-match-signup.

* Guest first-lead purchase (payment2.buyFirstTimeLead, guest user auto-created in stripe.js).

Google signups with email_verified: true skip the email step and the confirmation; their phone step stays where it is today. Google signups without it go through "Check your inbox" for the email from the Google account.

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

- POST /api/auth/registration and the guest purchase flow (payment2.js, stripe.js) implement the rules from "How registration checks the email". The sms_verification check and phone_validated stay as today.

- Google: today controllers/auth.js:658 takes the email from the body first (req.body?.email || gpayload?.email), and controllers/auth.js:853 sets email_validated: true for any Google signup. Change both: with a gtoken, the email comes from the token payload, and email_validated: true without a code only when email_verified === true.

- On success, write a snapshot to the registration document: {{email_verification: 
{ verification_id, email, verified_via, verified_at }
}}.

- POST /registrations/create and PATCH /registrations/update/:id strip email_verification from the body, so a client can't set it.

- Guest first-lead purchase creates a registration with source: 'lead_checkout' before the code is sent (the enum value already exists).

FE (ispeedtolead-fe)

- A new signup step "Check your inbox" with code entry, right after the email step in all the flows above.

- Move the phone step to right after "Check your inbox" in every variant and flow. The SMS code part of the phone step stays as it is.

- Google signup: if the Google token's email_verified isn't true, show "Check your inbox" for the Google account's email before the next step.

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

13. Registration and guest purchase return 400 and create no user when there is neither a Google token with email_verified: true nor a valid email verification id; when the verification id belongs to another registration or another email; or when it was already used.

14. After a successful registration, its registrations document has email_verification filled. A client can't set email_verification through /registrations/create or /registrations/update.

15. Google signup with email_verified: true works as before, without a code, with the phone step in its current place. The created user's email is the one from the Google token, even if the request body has a different email.

16. Google signup without email_verified: true shows "Check your inbox" and can't finish without confirming the email.

17. Existing users log in and buy as before, and nobody asks them to confirm their email.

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

- · **блокує** `ISTL-7851` — Respect bad_email and email opt-outs in notification-service and Customer.io sync *(Ready to test on prod)*
- · **блокує** `ISTL-7982` — Signup email confirmation for iOS and Android: code-only email, Apple email counts as verified *(Ready for BE)*

### `ISTL-7851` — Respect bad_email and email opt-outs in notification-service and Customer.io sync

**блокує**  |  Task  |  Ready to test on prod  |  пріоритет Medium  |  Oleksii Vasylenko

#### Context

We are marking invalid addresses with bad_email: true and adding them to optout_emails (see ISTL-7850). The legacy mail path (aws.email) already honours optout_emails. Two places still don't:

- monorepo notification-service sends through its own SES client and checks only MX records. It skips optout_emails and bad_email. It sends cart purchase, closer program, affiliate bonus, referral invitation, and email change / additional email confirmation mails. …

### `ISTL-7982` — Signup email confirmation for iOS and Android: code-only email, Apple email counts as verified

**блокує**  |  Task  |  Ready for BE  |  пріоритет Medium  |  Stanislav Chernov

#### Context

ISTL-7951 adds email confirmation at signup: we send an email with a "Confirm email" button (one-time link) and a 6-digit code. The link opens the web page /auth/confirm-email and notifies the waiting web signup tab over a socket. In the iOS and Android apps this doesn't work: the link opens the web app in a browser, not the app, and the app doesn't listen to the socket event. Mobile users should just type the code.

Sign in with Apple is iOS-only, and Apple verifies the email of every Apple ID itself (including private relay addresses). Asking these users for a code adds a step without adding any protection.

#### Scope

BE (istl-monorepo: user-service, notification-service) …

## Development (PRs / branches — Jira dev panel)

- **#126** `MERGED` — [ISTL-7951] Email confirmation code at signup
  - https://github.com/iSpeedToLead/istl-monorepo/pull/126  ·  `feature/ISTL-7951-signup-email-verification` → `dev`  ·  updated 2026-11-05
- **#982** `OPEN` — [ISTL-7951] Accept the signup email proof instead of SMS
  - https://github.com/iSpeedToLead/ispeedtolead-be/pull/982  ·  `feature/ISTL-7951-signup-email-verification` → `dev`  ·  updated 2026-11-05
- **#1007** `MERGED` — [ISTL-7951] fix(signup): QA return fixes, email settings panel and tab status check
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1007  ·  `feature/ISTL-7951-replace-sms-activation-email-confirmation` → `dev`  ·  updated 2026-11-11
- **#999** `MERGED` — [ISTL-7951] feat(signup): confirm email by code or link before the phone step
  - https://github.com/iSpeedToLead/ispeedtolead-fe/pull/999  ·  `feature/ISTL-7951-replace-sms-activation-email-confirmation` → `dev`  ·  updated 2026-11-09
- branch `feature/ISTL-7951-replace-sms-activation-email-confirmation` — iSpeedToLead/ispeedtolead-fe
- branch `feature/ISTL-7951-signup-email-socket` — iSpeedToLead/stl-websocket
- branch `feature/ISTL-7951-signup-email-verification` — iSpeedToLead/istl-monorepo

## Attachments (downloaded into `attachments/`; context+captions: `attachments/INDEX.md`)

- `34491` ISTL-7951-FE-IMPACT.md — application/octet-stream — 11630 B — not embedded (attached directly)

## Change history (relevant edits — raw facts, judge freshness in analysis)

- **description** edited by Sergey Maystrenko *(2026-11-09)*
  - before: *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
  - after:  *Change after design review (2026-11-06).* The "Confirm email" button in the email now confirms the address by itself, and the signup tab that is waiting moves on without the user typing the code. Already on dev: send/verify code and the registration check. Still to do: the link token, the confirm-l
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
- 👤 assignee changed 12× — latest Danylo Lozenko → **Ilya Bielov** by Danylo Lozenko *(2026-11-10)*

_Status: 21 workflow transition(s), 0 reopen(s). Toggles omitted as noise._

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

- New setting email_validation_active in the monolith settings collection. Email confirmation is on only when the value is true. A missing setting or any other value means off, on both BE and FE. To turn confirmation on in an environment (including prod at release), the setting must exist there with true.

- Toggle in Admin → Settings → Email settings → Email validation (moved from SMS settings, see comment 37931).

- FE reads it from the settings cache, like the phone toggle.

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

4. When email_validation_active is missing from the settings collection, or has any value other than true, signup behaves exactly as with the setting off (AC 18), on both BE and FE. The admin toggle shows it as deactivated.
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
- **Stanislav Chernov** *(2026-11-09)*: Correction to my previous comment (spec change 2026-11-09), already on dev. SMS verification stays as an option; the email proof is added on top of it, not instead of it.

POST /api/auth/registration and guest checkout POST /api/payment/first-time-lead:

Setting
What to send

email_validation_active on (non-Google)
email_verification_id + registration — required, otherwise 400 Email verification id is required (guest: Missing required fields)

phone_validation_active on
sms_verification too, exactly as today (registration: 400 if missing, 404 if invalid; guest: 400)

phone_validation_active off
no sms_verification needed

email_validation_active off
email step is skipped, no email_verification_id needed

- Guest checkout now follows phone_validation_active like registration (before, it always required SMS).

- phone_validated and the phone-uniqueness rule are unchanged from before 

ISTL-7951
FE In progress

.

- Google: no email proof; SMS as today.

- There is no "legacy" fallback any more: without email_verification_id (switch on) registration returns 400.

- Dev right now: phone_validation_active = false, email_validation_active = true → only email_verification_id + registration are needed.

- Socket, send-code / verify-code / confirm-link and error codes are unchanged from my previous comment.
- **Yevhen Chernyshov** *(2026-11-09)*: Sergey Maystrenko (https://ispeedtolead.atlassian.net/secure/ViewProfile.jspa?accountId=5b48ac4c6185bd2c25581ea3) РЕЛІЗИТИ РАЗОМ З МОБІЛКОЮ 🚨
- **Danylo Lozenko** *(2026-11-10)*: бекенд (ispeedtolead-be, istl-monorepo)

1. Google signup, email (за кодом, на dev не відтворювали): у controllers/auth.js:656 email береться з body раніше за email із gtoken. За тікетом при gtoken email має братися з токена.

2. Google signup, email_verified (за кодом): поле ніде не перевіряється. У signupVerification.service.js гілка isGoogle → accept пропускає будь-який Google без email-доказу. Це суперечить AC15/AC16 тікета, але збігається з твоїм коментарем «Google: без email-доказу». Уточни, яка поведінка правильна, і онови тікет або код. Якщо правильний тікет, на FE теж потрібен крок «Check your inbox» для Google без email_verified.

3. Застарілий текст у листі (confirm-signup-email.mjml): «Closed the signup page? Click the button below to open it again, then enter the code.» Тепер кнопка сама підтверджує email, а не відкриває сторінку signup.

фронтенд (ispeedtolead-fe)

1. Пустий тост після підтвердження email. Справа зверху біла плашка з двома зеленими галочками, текст «Email confirmed — let’s set up your feed.» не видно. Схоже, .signup-toast фарбує label у #fff, а фон лишається білим із stl-material-snackbar.scss. Галочка ::before малюється на двох елементах з .mat-mdc-snack-bar-label. Тост також з'являється справа зверху, а не знизу, і має червону смугу прогресу.

2. Код зі старого листа не працює в новій вкладці. Сценарій: закрив вкладку на «Check your inbox», відкрив /auth/signup у новій з тим самим email (через >60 с). Стан листа в sessionStorage, тож alreadySent = false, і крок сам шле новий лист. Бекенд анулює попередній, і код зі старого листа повертає «Invalid code». За тікетом (п. 6, fallback для закритої вкладки) він має працювати.

3. Помилка cooldown одразу при відкритті кроку. Якщо «Check your inbox» відкривається повторно до 60 с (нова вкладка, повторний submit в AutoMatch), одразу видно червоне «Please wait a moment before requesting another email.». При цьому «Resend link» активний без countdown: canResendAt не виставляється з відповіді cooldown.

4. Повторний signup у тій самій вкладці пропускає підтвердження. Знову /auth/signup після підтвердження з тим самим email одразу веде на крок phone, нового листа немає. За тікетом (розділ «Email changed after confirmation») FE має скинути verification_id і знову показати «Check your inbox». Якщо поточна поведінка задумана, треба оновити тікет.

5. Поле телефону очищується після помилки у гостьовій покупці: після «User with this phone number already exists.» поле порожнє, і номер треба вводити заново.

6. На телефоні вкладка signup не переходить далі сама, якщо посилання відкрито з поштового застосунку: вкладка у фоні пропускає socket-подію, а після повернення статус не перевіряється. Код працює. Питання до бізнесу вже поставили; як варіант, при visibilitychange чи reconnect перевіряти, чи email уже підтверджено.

7. Для інформації: крок email-confirm додано лише у варіант c в allSteps. Варіанти a, b, default зараз недосяжні (activeVariant жорстко c), але якщо A/B повернуть, там підтвердження не буде.
- **Stanislav Chernov** *(2026-11-10)*: Google signup — on dev. POST /api/auth/registration with gtoken:

- Token has email_verified: true → no email step: don't call send-code, don't send email_verification_id. The user gets email_validated: true.

- email_verified missing or false → same as email signup: "Check your inbox" for the Google account's email, then send email_verification_id + registration. Without them → 400 Email verification id is required.

- With a gtoken, the user's email is always the one from the Google token (the body email is ignored).

- SMS (phone_validation_active) works as described in my previous comment.
- **Sergey Maystrenko** *(2026-11-10)*: Попросив Ілью перенести налаштування в Email settings → Email validation
- **Stanislav Chernov** *(2026-11-10)*: Re: comment 37926 (https://ispeedtolead.atlassian.net/browse/ISTL-7951?focusedCommentId=37926) — backend part, all on dev:

1. Google email from the token — fixed: with a gtoken the user's email is taken from the token payload.

2. Google email_verified — fixed per AC15/AC16: no code only when the token has email_verified: true; otherwise the email proof is required (400 Email verification id is required). Details for FE in comment 37929.

3. Email copy — the line now says: "Prefer not to type the code? Click the button below — it confirms your email, and the signup page moves on by itself."

For FE item 3 (cooldown): the 429 VERIFICATION_RESEND_COOLDOWN body now also has can_resend_at (epoch ms), same field as in the 200 response, so the step can show the countdown right away. Example from dev: {{

{"can_resend_at":1794320620525,"statusCode":429,"message":"Please wait a moment before requesting another code","code":"VERIFICATION_RESEND_COOLDOWN"}
}}.

FE item 2: on the backend this is by design — a new send invalidates the previous code and link. The fix is on FE: don't send a new email automatically when "Check your inbox" opens for an email that was just sent (use can_resend_at / the cooldown answer instead).

FE item 6 (phone tab misses the socket event): needs a status endpoint on the backend (e.g. by registration_id). We'll add it once the business answers the open question.

Note: comment 37785 ("BE accepts both sms_verification and email_verification_id during the transition") is outdated — see 37898.
- **Danylo Lozenko** *(2026-11-11)*: Фронт: зрозуміле повідомлення замість «Email verification id is required»

Якщо перевірку email увімкнули в адмінці, поки користувач проходить signup без кроку «Check your inbox», на останньому кроці бекенд повертає 400 Email verification id is required, і показується технічний попап.

Рішення бізнесу: замість нього показати зрозумілий текст на кшталт «We need to verify your email. Please start the registration again.» і кнопку, що повертає на початок signup (далі вже з кроком «Check your inbox»).

1. Фронт + бекенд: вкладка signup сама перевіряє, чи email уже підтверджено

На телефоні вкладка signup у фоні пропускає socket-подію signup_email/verified: посилання відкривається з поштового застосунку, браузер рве з'єднання, подія губиться. Після повернення вкладка висить на «Check your inbox», хоча email підтверджено.

Рішення бізнесу: вкладка має сама перевіряти, чи вже був апрув.

- BE: публічний ендпоінт статусу за registration_id (з rate limit), що повертає verified + verification_id, якщо підтвердження є і ще не використане.

- FE: на visibilitychange і після reconnect сокета викликати його і, якщо email підтверджено, йти далі як після socket-події.
- **Stanislav Chernov** *(2026-11-11)*: Re: comment 37977 (https://ispeedtolead.atlassian.net/browse/ISTL-7951?focusedCommentId=37977), item 2 — status endpoint is on dev.

GET /api/v2/user/signup/email/status?registration_id=<id> — public, no token.

- {{200 
{"verified": true, "email": "...", "verification_id": "..."}
}} — the email of this registration is confirmed and the confirmation isn't used yet. Same payload as the signup_email/verified socket event: ignore it if email differs from the email in the form, otherwise store verification_id and go to the phone step. verified: true always means registration / guest checkout will accept this verification_id.

- {{200 
{"verified": false, "email": null, "verification_id": null}
}} — not confirmed yet (or already used / replaced by a newer email). Stay on "Check your inbox".

- 400 — registration_id is not a valid id.

- 429 code: VERIFICATION_STATUS_RATE_LIMITED — more than 60 calls per 15 min from one IP. Treat as "not verified yet", don't retry in a loop.

Call it on visibilitychange (tab back to visible) and after the socket reconnects, only while "Check your inbox" is open. No polling on a timer needed.

Item 1 (the "start again" message instead of Email verification id is required) is FE-only: the registration still answers {{400 

{"message": "Email verification id is required"}
}}.
- **Sergey Maystrenko** *(2026-11-11)*: Spec fix: email_validation_active is off when the setting is missing

Comment 37848 (https://ispeedtolead.atlassian.net/browse/ISTL-7951?focusedCommentId=37848) said the setting is "on by default". That was wrong, and the comment is now corrected.

The rule now: email confirmation is on only when email_validation_active has the value true. A missing setting, an empty value or any other value means off: no "Check your inbox" step, and registration doesn't require email_verification_id.

What changed in comment 37848

- "Setting": "on by default" is replaced with the rule above, plus a release note: on every environment where confirmation must work (including prod), the setting has to be created with true.

- New AC 21: with the setting missing or not true, signup behaves exactly as with the setting off (AC 18), on both BE and FE, and the admin toggle shows it as deactivated.

- The toggle location is updated to Email settings → Email validation (it was moved there, see comment 37931).

Status in code

- BE: already matches the rule (ispeedtolead-be commit dfad97d8, on dev).

- FE: still treats a missing setting as on (settings.service.ts, emailValidationActive checks !== 'false'). It needs to check for 'true', and the spec case "keeps the step when the slug is absent" has to be flipped.
- **Stanislav Chernov** *(2026-11-11)*: Change on dev: email_validation_active is on only when its value is 'true'.

- Missing setting, empty or any other value → email confirmation is off (registration and guest checkout don't require email_verification_id, user gets email_validated: false, registration verified_via: skipped_disabled). Before, a missing setting meant on.

- FE: read it the same way — show "Check your inbox" only when the setting is 'true'.

Current values (read-only check):

DB
email_validation_active

stl-dev
'false' (switched off in the admin)

stl-stage
not set

stl-test (qa)
not set

stl-prod
not set

Release step (each environment): create the setting, otherwise email confirmation stays off after the release:

node scripts/seedEmailValidationActiveSetting.js --apply (ispeedtolead-be, with that environment's MONGO_URI; creates value: 'true', public: true, never overwrites an existing value). Or create it in Admin → Email settings → Email validation.

## Fetch completeness (self-check — deterministic)

- [x] Issue fetched — fields=*all, expand=changelog+renderedFields+names
- [x] All comments fetched — 13/13
- [x] Remote links fetched — 0 found
- [x] Development panel fetched — 4 PR(s), 3 branch(es)
- [x] Related tickets fetched — 2/2 deep
- [x] Custom fields scanned — 5 kept, 3 noise hidden, 3 empty template(s) hidden
- [x] Changelog scanned — 64 events, 7 content edit(s), 12 assignee move(s), 0 reopen(s), 21 status toggles
- [x] Attachments listed — 1 (downloaded after the parse)
- [x] Attachment context map — 0/1 referenced in ticket text
- [x] attachments/manifest.tsv written — 1 row(s)
- [x] Informal mention scan — 0 candidate(s)
- [x] Design links scanned — 0 figma link(s), 0 node-scoped
- [x] Delta vs previous fetch — first fetch — no baseline yet
