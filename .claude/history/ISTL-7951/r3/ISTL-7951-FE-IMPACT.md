# ISTL-7951 — Email validation during registration

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-11** · PR [#1008](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1008) → `dev` · branch `feature/ISTL-7951-replace-sms-activation-email-confirmation` · commit `5dcfd2f15` (follow-up to PR [#1007](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/1007), [#999](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/999))
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
Registration confirms the email (code or link) instead of the SMS step. The first part shipped in PR #999. PR #1007 is the follow-up after the QA return of 10.11 and the comments of 11.11:
- the defects QA reported;
- Google sign-up without a verified email;
- the admin switch moved to its own panel;
- a clear message when the email check is switched on in the middle of a signup;
- the Check your inbox step asks the backend for the confirmation status by itself.

PR #1008 (11.11, after the spec fix of the same day) changes one rule: the email step is on only when the setting `email_validation_active` is `true`. A missing setting, an empty value or any other value means off. Before, the FE treated a missing setting as on.

## Why it was built this way
- **One shared Check your inbox component.** Main signup, guest purchase and the AutoMatch dialog all use it, so every fix and the status check land in all three at once.
- **Status check on two triggers only.** The step asks `GET /api/v2/user/signup/email/status` when the tab becomes visible again or the socket reconnects, and only while it is waiting for the confirmation.
  - There is no timer and no retry, as agreed with BE on 11.11. The endpoint allows 60 calls per 15 min per IP, and rejected calls count too.
  - Any error is treated as not confirmed.
  - An answer that arrives after Resend is dropped, because the new letter cancels the old confirmation.
- **No check when the step opens.** A new signup pass must start with Check your inbox again (the ticket's rule about changing the email after confirming). A check on open would skip that.
- **The registration error is matched on its exact text.** The backend answers `400 Email verification id is required` without a `code` field, so the FE matches that text exactly. Main signup then shows the message We need to verify your email. Please start the registration again. with a Start again button, which fully reloads `/auth/signup` so the settings and the form are fresh. AutoMatch shows the text under the form and refreshes the settings, so the next Create account click opens Check your inbox.
- **The email proof lives in page memory only.** A reload or a new tab starts the confirmation again. The letter itself is remembered for 30 min per (registration, email) pair, so the step does not send a new letter on its own, and the code from the earlier letter still works.
- **Google sign-up.** The email is taken from the Google token, the same way the backend reads it, not from an address typed earlier. `email_verified: true` skips the step; otherwise the step is shown.

- **The kill switch reads exactly like the backend.** The FE is on only for the value `true` (same check as the backend's signup verification), so the site and the backend never disagree about whether the step is required. A failed `GET /api/settings` also reads as off.
- **The admin save makes the setting public.** The site reads settings through the public list, but `POST /api/settings` stores only `slug` and `value`, and `public` defaults to false. A setting created from the admin would switch the check on in the backend while the site does not see it, and every signup would end in Start again. So for `email_validation_active` the admin sends `public: true` with every edit, and right after creating the row it sends `PATCH {public: true}`. If that second request fails, the next Save updates the created row instead of creating it again.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Someone confirms the email from the letter on their phone and comes back to the signup tab. Signup then moves on by itself, with the toast Email confirmed — let's set up your feed. Without confirmation, for another email, or on a backend error, nothing changes on screen.
- The toast is a readable dark pill at the bottom with one check mark.
- Opening Check your inbox again for the same email within 30 min does not send a new letter. When the backend answers too early, the user sees a countdown instead of a red error.
- Guest purchase: after User with this phone number already exists. the phone number stays in the field.
- A Google account without a verified email goes through Check your inbox.
- With the setting missing, empty or anything other than `true`, there is no Check your inbox step: signup goes from email straight to the phone step, guest purchase and AutoMatch go on without a letter.
- Admin: the Email validation panel shows deactivated for everything except `true`.
- Admin: the email validation switch is now under Settings, Email settings, Email validation (between Early bird discount and Game Mode), not under SMS settings.

## Visual changes
- The Check your inbox toast style.
- The new Email settings panel on `/settings`.
- The Start again popup in main signup and the text under the AutoMatch form.

## Risk & regressions
- **Merge with `dev`.** `auth-store.service.ts` conflicts with `dev`; it is resolved in the merge commit.
- **Kill switch.** Signup with `email_validation_active` set to anything but `true` (or missing) skips the email step.
- **Release.** stage, qa and prod have no `email_validation_active` row yet, so email confirmation stays off there after the release until it is created: either the backend seed script (`seedEmailValidationActiveSetting.js --apply`, creates `value: true, public: true`) or the admin switch.
- **Not covered by this PR.** The guest purchase still shows Missing required fields when the check is switched on mid-flow. `/set-password` and coupon-club still send no email proof.

## How to verify
On `dev`, as a guest, at `/auth/signup`:
1. Enter a new email and Continue.
2. On Check your inbox, open the letter on another device or tab and click Confirm email.
3. Come back to the signup tab. The step moves on to the phone step with the toast. Exactly one `GET /api/v2/user/signup/email/status?registration_id=…` is sent per return to the tab.
4. Switch the email check on in admin while a signup is in progress without a confirmed email. Finishing the signup shows the Start again popup.

5. In admin, `/settings`, Email settings, Email validation: on an environment without the row, switch it on and Save. The network shows `POST /api/settings` and then `PATCH /api/settings/<id>` with `{public: true}`; a guest `GET /api/settings` then lists the setting.
6. With the setting missing or not `true`, Continue on `/auth/signup` goes straight to Add phone number, and no `send-code` request is sent.

The unit suite is green. PR #1007: 17 of 17 browser scenarios passed. PR #1008: 6 of 6 passed (settings answers mocked, nothing written on dev).

## Context for whoever picks this up next
- The confirmed state is the backend's call: `verified: true` means the proof will be accepted. The FE only compares the email (trimmed, lowercased) and takes `verification_id`.
- The step goes on through the same path for the code, the socket event and the status answer. A guard stops it from going on twice.
- The rule lives in one place, `SettingsService.emailValidationActive`; main signup, Google, guest purchase and AutoMatch all read it. Do not add a second copy of the check.
- Other admin settings created through `POST /api/settings` still have the old weakness: a second Save before the list refreshes posts a duplicate. Only `email_validation_active` is guarded.
- Status checks run only while the component is alive and waiting. Leaving the step destroys it, together with its listeners.

## Entry points
- `src/app/shared/components/email-confirm-flow/email-confirm-flow.component.ts:53` — `EmailConfirmFlowComponent` (`app-email-confirm-flow`)
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-registration-card/auto-match-subscription-registration-card.component.ts:97` — `AutoMatchSubscriptionRegistrationCardComponent` (`app-auto-match-subscription-registration-card`) · shown on `/auto-match-signup`, `/auto-match/:id`
- `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-account-step/lead-checkout-account-step.component.ts:58` — `LeadCheckoutAccountStepComponent` (`app-lead-checkout-account-step`)
- `src/app/shared/components/otp-code-input/otp-code-input.component.ts:23` — `OtpCodeInputComponent` (`app-otp-code-input`)
- `src/app/shared/components/email-confirm-panel/email-confirm-panel.component.ts:57` — `EmailConfirmPanelComponent` (`app-email-confirm-panel`)
- `src/app/pages/auth/signup/signup-email-confirm/signup-email-confirm.component.ts:24` — `SignupEmailConfirmComponent` (`app-signup-email-confirm`)
- `src/app/pages/auth/confirm-email/confirm-email.component.ts:44` — `ConfirmEmailComponent` (`app-confirm-email`)
- `src/app/pages/auth/signup/signup-email/signup-email.component.ts:43` — `SignupEmailComponent` (`app-signup-email`) · shown on `/auth/signup`
- `src/app/pages/auto-match-subscription/steps/auto-match-subscription-registration-card/email-confirm-dialog/email-confirm-dialog.component.ts:31` — `EmailConfirmDialogComponent` (`app-auto-match-email-confirm-dialog`)
- `src/app/pages/admin/settings/email-settings/email-settings.component.ts:13` — `EmailSettingsComponent` (`app-email-settings`)
- `src/app/pages/admin/settings/settings.component.ts:133` — `SettingsComponent` (`app-settings`) · shown on `/settings`
- `src/app/pages/auth/signup/signup-flow-tests/signup-flow-test-c/signup-flow-test-c.component.ts:33` — `SignupFlowTestCComponent` (`app-signup-flow-test-c`) · shown on `/auth/signup`
- `src/app/pages/auth/auth-store.service.ts:91` — `AuthStoreService`
- `src/app/core/services/signup-email-verification.service.ts:64` — `SignupEmailVerificationService`
- `src/app/pages/auto-match-subscription/auto-match-subscription.store.ts:68` — `EMAIL_PROOF_MISSING_TEXT`
- _+8 more changed source files — see Files changed_

## Files changed
- **Added (28):** `is-guest.guard.spec.ts`, `signup-email-verification.model.ts`, `signup-email-verification.service.spec.ts`, `signup-email-verification.service.ts`, `email-settings.component.html`, `email-settings.component.ts`, `auth-store.service.spec.ts`, `confirm-email.component.html`, `confirm-email.component.scss`, `confirm-email.component.spec.ts`, `confirm-email.component.ts`, `signup-email-confirm.component.html` _+16 more_
- **Modified (23):** `is-guest.guard.ts`, `settings.service.spec.ts`, `settings.service.ts`, `settings.component.html`, `settings.component.ts`, `settings.store.ts`, `auth-store.service.ts`, `auth.routes.ts`, `signup-header.component.html`, `signup-email.component.ts`, `signup-flow-test-c.component.html`, `signup-flow-test-c.component.ts` _+11 more_

<details><summary>diffstat</summary>

```
 src/app/pages/auth/auth-store.service.spec.ts      | 417 +++++++++++++++++++++
 src/app/pages/auth/auth-store.service.ts           | 188 +++++++++-
 src/app/pages/auth/auth.routes.ts                  |   6 +
 .../confirm-email/confirm-email.component.html     |  35 ++
 .../confirm-email/confirm-email.component.scss     |  44 +++
 .../confirm-email/confirm-email.component.spec.ts  |  91 +++++
 .../auth/confirm-email/confirm-email.component.ts  |  76 ++++
 .../signup-header/signup-header.component.html     |   6 +
 .../signup-email-confirm.component.html            |  25 ++
 .../signup-email-confirm.component.spec.ts         |  96 +++++
 .../signup-email-confirm.component.ts              |  77 ++++
 .../signup-email/signup-email.component.spec.ts    |  93 +++++
 .../signup/signup-email/signup-email.component.ts  |  54 ++-
 .../signup-flow-test-c.component.html              |   3 +
 .../signup-flow-test-c.component.ts                |   2 +
 src/app/pages/auth/signup/signup-texts.ts          |   4 +
 .../auto-match-subscription.store.spec.ts          |  99 ++++-
 .../auto-match-subscription.store.ts               |  44 ++-
 ...h-subscription-registration-card.component.html |   9 +-
 ...ubscription-registration-card.component.spec.ts | 158 ++++++++
 ...tch-subscription-registration-card.component.ts | 184 +++++++--
 .../email-confirm-dialog.component.scss            |   9 +
 .../email-confirm-dialog.component.ts              |  35 ++
 .../email-confirm-flow.component.spec.ts           | 300 +++++++++++++++
 .../email-confirm-flow.component.ts                | 198 ++++++++++
 .../email-confirm-panel.component.html             | 120 ++++++
 .../email-confirm-panel.component.scss             |  81 ++++
 .../email-confirm-panel.component.spec.ts          |  28 ++
 .../email-confirm-panel.component.ts               |  95 +++++
 .../lead-checkout-account-step.component.html      |  31 +-
 .../lead-checkout-account-step.component.scss      |   4 +
 .../lead-checkout-account-step.component.spec.ts   | 128 +++++++
 .../lead-checkout-account-step.component.ts        | 183 +++++++--
 .../lead-checkout/lead-checkout.store.ts           |   5 +
 .../services/guest-checkout.service.ts             |   1 +
 .../otp-code-input/otp-code-input.component.html   |  19 +
 .../otp-code-input/otp-code-input.component.scss   |  44 +++
 .../otp-code-input/otp-code-input.component.ts     | 116 ++++++
 src/styles.scss                                    |  32 ++
 51 files changed, 3648 insertions(+), 123 deletions(-)
```
</details>
