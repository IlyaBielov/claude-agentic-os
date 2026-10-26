# ISTL-7706 — до / після

до `1949e62c0` (2026-10-13T09:51:08+03:00) → після `55633c2e4` (2026-10-19T17:31:01+03:00)

## Mobile (медіана)

| роль · маршрут | FCP ms | LCP ms | TBT ms | 3p JS KB | 3p KB |
|---|---|---|---|---|---|
| admin /leads | 5128 → 4496 (-632 (-12%)) | 5128 → 4496 (-632 (-12%)) | 5435 → 2675 (-2760 (-51%)) | 666.2 → 161.3 (-504.9 (-76%)) | 678.3 → 188.9 (-489.4 (-72%)) |
| wholesaler /leads | 4624 → 4352 (-272 (-6%)) | 4624 → 4352 (-272 (-6%)) | 4704 → 2845 (-1859 (-40%)) | 650.4 → 161.4 (-489 (-75%)) | 662.5 → 188.8 (-473.7 (-72%)) |
| guest / | 4252 → 4732 (+480 (+11%)) | 4252 → 4732 (+480 (+11%)) | 3645 → 3586 (-59 (-2%)) | 212.2 → 212.1 (-0.1 (0%)) | 220.8 → 363.7 (+142.9 (+65%)) |

## Сторонні запити

| роль · маршрут | запитів | KB | зникли хости | нові хости | console errors |
|---|---|---|---|---|---|
| admin /leads | 23 → 22 | 592.9 → 347.5 (-245.4 (-41%)) | sr-client-cfg.amplitude.com, js-na1.hs-scripts.com, js.stripe.com, widget.intercom.io, survey.survicate.com, surveys-static.survicate.com, api2.amplitude.com, speed-to-lead-test.s3.amazonaws.com, speed-to-lead-test.s3.us-east-1.amazonaws.com | api.dev.is2l.net, accounts.google.com, cdn.trustedform.com, ipwhois.pro, www.googleapis.com, api.trustedform.com | 2 → 4 |
| wholesaler /leads | 22 → 22 | 593 → 347.7 (-245.3 (-41%)) | sr-client-cfg.amplitude.com, js-na1.hs-scripts.com, js.stripe.com, widget.intercom.io, survey.survicate.com, surveys-static.survicate.com, api2.amplitude.com, speed-to-lead-test.s3.amazonaws.com, speed-to-lead-test.s3.us-east-1.amazonaws.com | api.dev.is2l.net, accounts.google.com, cdn.trustedform.com, ipwhois.pro, www.googleapis.com, api.trustedform.com | 3 → 4 |
| guest / | 14 → 23 | 402.4 → 595.2 (+192.8 (+48%)) | speed-to-lead-test.s3.amazonaws.com | api.dev.is2l.net | 3 → 3 |

▲ vitals/net — dev serve, не prod: доказ — різниця на однаковому стенді. TBT/LCP коливаються ±10–15% між прогонами; менша різниця — шум.
