# ISTL-7951 — Email validation during registration

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-09** · PR [#999](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/999) → `dev` · branch `feature/ISTL-7951-replace-sms-activation-email-confirmation` · commit `7a5540449`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
New users now prove they own their email before the account is created. In every non-Google signup flow (main signup `/auth/signup`, `/get-leads-signup`, `/auto-match-signup` and the guest first-lead purchase) a **Check your inbox** step appears right after the email. The user confirms by typing the 6-digit code from the letter or by clicking **Confirm email** in it (the link opens `/auth/confirm-email`, and the signup tab moves on by itself through the socket event). The phone step now comes right after the confirmation; the SMS code on it works as before and depends on `phone_validation_active`, including the guest checkout. Admins can switch the email step off with the new **Email validation** toggle in Admin → Settings → SMS settings (`email_validation_active`).

## Why it was built this way
- **Email proof on top of SMS, not instead of it.** The ticket description (09.11) keeps SMS phone verification as it is today, and BE was aligned to it: with `phone_validation_active` on, registration and guest checkout send `sms_verification` together with `email_verification_id` + `registration`.
- **Guest checkout follows `phone_validation_active`.** It used to send an SMS code always, because BE always required it. BE now checks the guest SMS only while the setting is on, so the FE does the same as signup: with the setting off, the phone is checked with `POST /api/auth/phone` (taken number) and the user goes straight to payment. VoIP / opt-out numbers are checked only when an SMS is sent, exactly as in signup without a code.
- **The registration record is created before the letter is sent.** The letter and the proof are bound to the abandoned-registration id (`registrations/create`), so `send-code` always waits for that id. One proof works only for that email and that registration.
- **A confirmed email is reused on back navigation.** Going back from the phone step or from payment with the same email sends no new letter; changing the email voids the old proof and opens Check your inbox again.
- **The toggles are read at the moment of the step,** not on page load, so an admin switch works without a deploy or a reload. A missing `email_validation_active` setting counts as on, the same as on BE.
- **Guest AutoMatch confirms in a dialog on submit** (the card is a single form), and the submit button stays disabled from the first click until the dialog closes, so a double click sends one letter.
- **AutoMatch still sends today's SMS bypass token** so that with the email toggle off the account keeps `phone_validated: true` as before.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Non-Google signup: email → Check your inbox (code boxes, Resend with a countdown, Change it, Open Gmail for Gmail addresses, a Spam / Promotions hint) → phone (+ SMS code while `phone_validation_active` is on) → the rest of the steps in their current order.
- Correct code → toast **Email confirmed — let's set up your feed.** and the phone step. A wrong, expired, used or replaced code shows the backend error and does not let the user on.
- `/auth/confirm-email` shows a separate message for each state: confirmed (green check), expired, replaced by a newer letter, already used (with Log in), invalid, and a network error with Try again. Clicking a confirmed link again shows success again.
- Opt-out email: the letter is not sent, the user sees an error with a support link.
- Guest first-lead purchase: Check your inbox in the checkout dialog, then the SMS code only while `phone_validation_active` is on; with it off, a taken phone shows **User with this phone number already exists.** under the field, otherwise straight to payment.
- `email_validation_active` off: no Check your inbox anywhere, the phone step follows the email.
- Google signup and existing users: as before.

## Visual changes
- New: Check your inbox step / panel (signup, guest checkout dialog, AutoMatch dialog), 6-cell code input, `/auth/confirm-email` page with its states.
- Admin → Settings → SMS settings: new **Email validation** toggle next to Phone validation.
- The phone step moved right after Check your inbox; its look is as before.

## Risk & regressions
- Touches every signup flow and the guest first-lead purchase — a broken email step blocks new signups. Mitigation: `email_validation_active` off returns all flows to email → phone without a letter.
- Until this FE is on dev / prod, the link in the letter points to a page that does not exist on the old FE.
- Signup step order changed in the active variant (`c`); the other step variants are not reachable today (the variant is fixed to `c`).
- Guest checkout with `phone_validation_active` off no longer sends an SMS code.

## How to verify
On `dev` (today `phone_validation_active` = false, `email_validation_active` = true), as a guest with a new email you can receive:
1. `/auth/signup` → enter the email → Check your inbox → enter the code from the letter → toast and the phone step, no SMS code → finish signup.
2. Same, but click **Confirm email** in the letter in another browser → green check page; the first tab moves to the phone step by itself.
3. Old link after Resend → replaced message; garbage token `/auth/confirm-email?token=abc` → invalid message.
4. Change it → another email → Check your inbox again; the code from the first letter is rejected.
5. `/get-leads-signup` and `/auto-match-signup` (double-click Create account → one dialog, one letter).
6. Guest first-lead purchase from a lead card without login → Check your inbox → code → payment, no SMS code; a phone of an existing account → the taken-phone error.
7. Admin → Settings → SMS settings → Email validation off → a new signup has no Check your inbox.

Unit suite: 293 files / 3594 tests pass; production build passes.

## Context for whoever picks this up next
- The proof is one-time and bound to (email, registration id): a new letter, a changed email or a used proof voids it. The FE must always send the `registration` the letter was sent for.
- `registrations/create` must finish before `send-code` — the letter needs the id.
- The socket room is `signup_email/<registrationId>`; an event with another email is ignored, and the subscription is renewed after every reconnect.
- The letter state (sent / confirmed) lives in sessionStorage, so a reload keeps the step; a closed tab and the same email again sends a new letter.
- `phone_validation_active` is compared as `=== 'true'`, `email_validation_active` as `!== 'false'` — the same as on BE.
- Guest checkout: `sms_verification` is added to `first-time-lead` only when present; with the setting off it is never sent.

## Entry points
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-account-step/lead-checkout-account-step.component.ts:58` — `LeadCheckoutAccountStepComponent` (`app-lead-checkout-account-step`)
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-registration-card/auto-match-subscription-registration-card.component.ts:97` — `AutoMatchSubscriptionRegistrationCardComponent` (`app-auto-match-subscription-registration-card`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/shared/components/email-confirm-flow/email-confirm-flow.component.ts:52` — `EmailConfirmFlowComponent` (`app-email-confirm-flow`)
- `src/app/shared/components/otp-code-input/otp-code-input.component.ts:23` — `OtpCodeInputComponent` (`app-otp-code-input`)
- `src/app/shared/components/email-confirm-panel/email-confirm-panel.component.ts:57` — `EmailConfirmPanelComponent` (`app-email-confirm-panel`)
- `src/app/pages/auth/confirm-email/confirm-email.component.ts:44` — `ConfirmEmailComponent` (`app-confirm-email`)
- `src/app/pages/auth/signup/signup-email/signup-email.component.ts:43` — `SignupEmailComponent` (`app-signup-email`) · shown on `/auth/signup`
- `src/app/pages/auth/signup/signup-email-confirm/signup-email-confirm.component.ts:20` — `SignupEmailConfirmComponent` (`app-signup-email-confirm`)
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-registration-card/email-confirm-dialog/email-confirm-dialog.component.ts:31` — `EmailConfirmDialogComponent` (`app-auto-match-email-confirm-dialog`)
- `src/app/pages/auth/signup/signup-flow-tests/signup-flow-test-c/signup-flow-test-c.component.ts:33` — `SignupFlowTestCComponent` (`app-signup-flow-test-c`) · shown on `/auth/signup`
- `src/app/pages/auth/auth-store.service.ts:68` — `AuthStoreService`
- `src/app/core/services/signup-email-verification.service.ts:46` — `SignupEmailVerificationService`
- `src/app/core/services/settings.service.ts:59` — `SettingsService`
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:96` — `GUEST_DRAFT_ID`
- `src/app/core/guards/is-guest.guard.ts:6` — `isGuestGuard`
- _+6 more changed source files — see Files changed_

## Files changed
- **Added (26):** `is-guest.guard.spec.ts`, `signup-email-verification.model.ts`, `signup-email-verification.service.spec.ts`, `signup-email-verification.service.ts`, `auth-store.service.spec.ts`, `confirm-email.component.html`, `confirm-email.component.scss`, `confirm-email.component.spec.ts`, `confirm-email.component.ts`, `signup-email-confirm.component.html`, `signup-email-confirm.component.spec.ts`, `signup-email-confirm.component.ts` _+14 more_
- **Modified (20):** `is-guest.guard.ts`, `settings.service.spec.ts`, `settings.service.ts`, `settings.store.ts`, `sms-settings.component.html`, `auth-store.service.ts`, `auth.routes.ts`, `signup-header.component.html`, `signup-email.component.ts`, `signup-flow-test-c.component.html`, `signup-flow-test-c.component.ts`, `signup-texts.ts` _+8 more_

<details><summary>diffstat</summary>

```
 src/app/pages/admin/settings/settings.store.ts     |   1 +
 .../sms-settings/sms-settings.component.html       |  22 ++
 src/app/pages/auth/auth-store.service.spec.ts      | 280 ++++++++++++++++++
 src/app/pages/auth/auth-store.service.ts           | 160 +++++++++-
 src/app/pages/auth/auth.routes.ts                  |   6 +
 .../confirm-email/confirm-email.component.html     |  35 +++
 .../confirm-email/confirm-email.component.scss     |  44 +++
 .../confirm-email/confirm-email.component.spec.ts  |  91 ++++++
 .../auth/confirm-email/confirm-email.component.ts  |  76 +++++
 .../signup-header/signup-header.component.html     |   6 +
 .../signup-email-confirm.component.html            |  11 +
 .../signup-email-confirm.component.spec.ts         |  77 +++++
 .../signup-email-confirm.component.ts              |  47 +++
 .../signup-email/signup-email.component.spec.ts    |  93 ++++++
 .../signup/signup-email/signup-email.component.ts  |  54 ++--
 .../signup-flow-test-c.component.html              |   3 +
 .../signup-flow-test-c.component.ts                |   2 +
 src/app/pages/auth/signup/signup-texts.ts          |   4 +
 .../auto-match-subscription.store.ts               |   6 +
 ...h-subscription-registration-card.component.html |   9 +-
 ...ubscription-registration-card.component.spec.ts | 102 +++++++
 ...tch-subscription-registration-card.component.ts | 168 +++++++++--
 .../email-confirm-dialog.component.scss            |   9 +
 .../email-confirm-dialog.component.ts              |  35 +++
 .../email-confirm-flow.component.spec.ts           | 148 ++++++++++
 .../email-confirm-flow.component.ts                | 165 +++++++++++
 .../email-confirm-panel.component.html             | 120 ++++++++
 .../email-confirm-panel.component.scss             |  81 ++++++
 .../email-confirm-panel.component.spec.ts          |  28 ++
 .../email-confirm-panel.component.ts               |  95 ++++++
 .../lead-checkout-account-step.component.html      | 324 +++++++++++----------
 .../lead-checkout-account-step.component.spec.ts   | 126 ++++++++
 .../lead-checkout-account-step.component.ts        | 183 +++++++++---
 .../lead-checkout/lead-checkout.store.ts           |   5 +
 .../services/guest-checkout.service.ts             |   1 +
 .../otp-code-input/otp-code-input.component.html   |  19 ++
 .../otp-code-input/otp-code-input.component.scss   |  44 +++
 .../otp-code-input/otp-code-input.component.ts     | 116 ++++++++
 src/styles.scss                                    |  18 ++
 46 files changed, 2909 insertions(+), 259 deletions(-)
```
</details>
