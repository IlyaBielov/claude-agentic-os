# ISTL-7793 — RED baseline, round 2

Combined run (fe-check.sh test, warm runner): 3 files · 27 tests (incl. round-1 store specs) · 9 red / 18 green.
New this round: 16 tests — 9 red / 7 green (green = paired negatives / controls that cannot be red before the change).

## auto-match-subscription.store.spec.ts (extended; round-1 describes untouched) — 3 red / 4 green new
| Scenario | Result | Red reason |
|---|---|---|
| Deselecting the last county of a paused program with a resume date is blocked | 🔴 | `update` expected not called, called 1× (no paused guard yet) |
| Paused program without a resume date saves as a draft | 🟢 | control — guards against over-blocking `active: false` |
| Another usable rule keeps the save allowed on a paused program | 🟢 | in-window control (ZIPs keep a paused program saveable) |
| Deselecting the last county of an active program is blocked | 🟢 | existing round-1 spec, reused |
| Refused geo save reports nothing | 🟢 | negative — the store never reports today |
| Accepted geo save reports once with the saved subscription | 🔴 | `geoSaved` expected 1×, got 0 |
| A save without a geo key is not a geo event | 🟢 | negative — guards against over-firing |
| Guest draft still reports its local geo save | 🔴 | `geoSaved` expected 1×, got 0 (reached via setIsGuest + loadSubscriptionById('guest-draft')) |

## auto-match-subscription-zips.component.spec.ts (new) — 2 red / 1 green
| Scenario | Result | Red reason |
|---|---|---|
| Refused removal of the last ZIP puts the chip back | 🔴 | chips expected `['Remove 85001']`, got `[]` — the field never resets on a 400 |
| Accepted save keeps the new list | 🟢 | paired positive — snap-back must never fire on success |
| A retry after a refusal keeps the typed value while in flight | 🔴 | borderline: red in its arrange step (same snap-back as above); the in-flight assertion itself is reached only after implementation |

## auto-match-subscription-summary-geo.component.spec.ts (new) — 4 red / 2 green
Setup fixed after the first run (NG0201 Stripe key provider; testid locators replaced by role/name — testids stay an e2e hook).
| Scenario | Result | Red reason |
|---|---|---|
| Remove on AL — payload, no report before the answer | 🔴 | `geoSaved` expected not called before the answer, called 1× (component reports synchronously) |
| Remove on AL — 400 | 🔴 | `geoSaved` called 1×, expected 0 |
| Remove on AL — success, exactly once | 🟢 | regression contract once the store takes over the call |
| County × on c2 — payload, no report before the answer | 🔴 | same as Remove |
| County × on c2 — 400 | 🔴 | `geoSaved` called 1×, expected 0 |
| County × on c2 — success, exactly once | 🟢 | regression contract |

Note: the `update` payload assertions in the summary-geo "no report before the answer" tests are reached only after implementation (the `geoSaved` assertion fails first).
