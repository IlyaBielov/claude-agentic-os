# spec-tamper — ISTL-7793 · reference: frozen RED specs (2026-10-21T16:28:01+03:00), else origin/main

## 🟢 benign `src/app/pages/auto-match-subscription/components/auto-match-subscription-zips/auto-match-subscription-zips.component.spec.ts` vs frozen RED — titles/comments/format only

## 🟢 benign `src/app/pages/auto-match-subscription/components/auto-match-subscription-summary/auto-match-subscription-summary-geo/auto-match-subscription-summary-geo.component.spec.ts` vs frozen RED — titles/comments/format only

## 🟠 CHANGED `src/app/pages/auto-match-subscription/components/auto-match-subscription-sources/auto-match-subscription-sources.component.spec.ts` vs frozen RED — setup/data/fixtures moved, no assertion line touched (tests 7→7 · expects 25→25)

```diff
@@ -13,8 +13,8 @@
-import { mapSourcesToAPI, LEAD_SOURCES } from '../../features/with-lead-sources.feature';
+import { LEAD_SOURCES, mapSourcesToAPI } from '../../features/with-lead-sources.feature';
@@ -68,7 +68,6 @@
-
```

