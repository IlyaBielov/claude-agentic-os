# ISTL-7902 — Save the warm-transfer call recording on the lead

> **FE report for the team** (QA · BE). Written for someone who has NOT seen this work:
> what changed, why it was decided that way, and what is still owed by other teams.
> Last updated **2026-11-04** (Needs from Backend: none) · PR [#984](https://github.com/iSpeedToLead/ispeedtolead-fe/pull/984) → `dev` · branch `feature/ISTL-7895-warm-transfer-v1-ai-calls` · commit `f108a14a3`
>
> **This document is LIVING.** When the ticket is reopened, fixed, or followed up, UPDATE this
> file in place — never leave a stale version and never start a second one. Say what changed and
> when, so a reader can trust the date above.

## What changed
The warm-transfer call recording now lives where the rest of the warm transfer is. In MyCRM lead details, the Warm transfer tab shows a Call recording block under What the call returned: an audio player with the call transcript, one player per recording, in the order they arrived. Admins see the same block in the same card, above the admin attempts table. The Info tab's Call records no longer repeats the warm-transfer recording; it keeps only proxy phone calls.

## Why it was built this way
- **Split by `callr_actions[].source`.** BE (commit 00a17753b on `dev`) marks each Callr recording as `proxy_phone` or `warm_transfer`. Recordings already come with the order (`GET /api/orders/:id`), so the FE only splits that list; no new request and no new BE field on the warm-transfer attempts.
- **Existing call-records player reused.** The block renders the same `app-call-records` component as Info, so audio, transcript and styling stay identical in both places.
- **A recording without `source` stays in Info.** No guessing by phone numbers: only `source = warm_transfer` moves to the Warm transfer tab.
- **No polling.** A recording that arrives minutes after the call result shows up the next time the lead is opened; the order refetch already brings it.
- **Moved, not duplicated.** The warm-transfer recording is shown only in the Warm transfer tab.
- **Access stays as for every recording.** The player is part of the order, which BE returns only to the lead buyer and admins. The audio file itself is a public Uploadcare link, the same as proxy phone recordings today.

## ⚠ Needs from Backend
<!-- BE-ITEMS — machine-readable block. One `- [ ] BE-<n> — <what is needed>` line per item,
     each naming the endpoint/field/service concretely. If nothing is needed write exactly `None.`
     Keep the marker comment: downstream parsing keys on it. -->
None.

## Behaviour for the user
- Buyer and admin, warm-transfer lead with a recording: Warm transfer tab shows Call recording with audio and transcript; Info → Call records does not show it.
- Several recordings (up to 3 attempts): one player per recording, oldest first.
- Warm-transfer lead without a recording yet: no Call recording block; the rest of the card as before.
- Skipped warm transfer: no block (there is no call).
- Lead without warm transfer: as before.
- A buyer sees no date above the player (BE does not send `call_data` to non-admins), the same as in Info.

## Visual changes
Lead details → Warm transfer tab: new Call recording section (label, audio player, transcript) below What the call returned, separated by a top border. Info → Call records: the warm-transfer recording is gone; the section disappears entirely when an order has only warm-transfer recordings.

## Risk & regressions
Small and local to lead details: the Warm transfer card and the Info call records list. Proxy phone recordings are unaffected (no `source` or `proxy_phone` → Info, as before). The `source` field is already on BE `dev` (commit 00a17753b) and ships with the warm-transfer release.

## How to verify
On `dev`, log in as an admin and open MyCRM lead details for order `6aea0276e13aaa5cfe10b009` (`/my-leads?open_order=6aea0276e13aaa5cfe10b009`):
1. Warm transfer tab → Call recording shows the audio (1:07) and the transcript; the admin attempts table below is unchanged.
2. Info tab → Call records is not shown for this order (its only recording is the warm-transfer one).
3. A lead without warm transfer → no Warm transfer tab; Info as before.
Not checked on dev: a recording arriving after the call result (needs a new warm-transfer call) and the buyer's own view (warm-transfer orders on dev belong to one QA account). Unit suite green.

## Context for whoever picks this up next
- `splitCallRecords` in `warm-transfer.utils.ts` is the single rule: `source === warm_transfer` → Warm transfer tab, everything else → Info. Change it there, not in templates.
- The block sits inside the card's `shown()` branch of `warm-transfer-result`, so it follows the card's visibility.
- `ICallrAction.source` is optional on purpose: older records have no `source`.

## Entry points
- `src/app/pages/my-leads/order-data/order-edit/warm-transfer-result/warm-transfer-result.component.ts` — `WarmTransferResultComponent` (`app-warm-transfer-result`), the `recordings` computed and the Call recording block
- `src/app/pages/my-leads/order-data/order-edit/order-edit.component.ts` — `OrderEditComponent` (`app-order-edit`), `proxyCallRecords` feeding Info → Call records
- `src/app/core/services/warm-transfer/warm-transfer.utils.ts` — `splitCallRecords`
- `src/app/core/interfaces/callr-action.interface.ts` — `CALLR_ACTION_SOURCE`, `ICallrAction.source`

## Files changed
- **Modified (10):** `callr-action.interface.ts`, `warm-transfer.copy.ts`, `warm-transfer.utils.ts`, `warm-transfer.utils.spec.ts`, `order-edit.component.ts`, `order-edit.component.html`, `warm-transfer-result.component.ts`, `warm-transfer-result.component.html`, `warm-transfer-result.component.scss`, `warm-transfer-result.component.spec.ts`

<details><summary>diffstat</summary>

```
 src/app/core/interfaces/callr-action.interface.ts  |  8 ++++
 .../services/warm-transfer/warm-transfer.copy.ts   |  1 +
 .../warm-transfer/warm-transfer.utils.spec.ts      | 17 ++++++++
 .../services/warm-transfer/warm-transfer.utils.ts  | 13 ++++++
 .../order-edit/order-edit.component.html           |  4 +-
 .../order-data/order-edit/order-edit.component.ts  |  5 ++-
 .../warm-transfer-result.component.html            |  9 ++++
 .../warm-transfer-result.component.scss            | 14 ++++++
 .../warm-transfer-result.component.spec.ts         | 50 ++++++++++++++++++++++
 .../warm-transfer-result.component.ts              |  7 ++-
 10 files changed, 124 insertions(+), 4 deletions(-)
```
</details>
