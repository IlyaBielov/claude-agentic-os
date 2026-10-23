# spec-tamper — ISTL-7684 · reference: frozen RED specs (2026-10-14T09:46:42+03:00), else origin/main

## 🟠 CHANGED `src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts` vs frozen RED — setup/data/fixtures moved, no assertion line touched (tests 66→66 · expects 172→172)

```diff
@@ -337,9 +337,9 @@
-  // `getLeadSourceLabels` is declared structurally (not `Pick<SettingsService, …>`) so this file
-  // keeps compiling before the service method exists.
-  const settingsServiceFake: { getEnumsCache: () => undefined; getLeadSourceLabels: () => string[] } = {
+  const settingsServiceFake: Mocked<
+    Pick<SettingsService, 'getEnumsCache' | 'getLeadSourceLabels'>
+  > = {
```

## 🟠 CHANGED `src/app/pages/admin/coupons-list/coupon-edit/coupon-edit.component.spec.ts` vs frozen RED — setup/data/fixtures moved, no assertion line touched (tests 1→1 · expects 1→1)

```diff
@@ -5,14 +5,12 @@
-import { beforeEach, describe, expect, it, vi } from 'vitest';
+import { beforeEach, describe, expect, it, vi } from 'vitest';
-// getLeadSourceLabels is added to SettingsService by this ticket; the fake is typed structurally
-// so the spec compiles before the method exists and fails on the assertion.
-type SettingsFake = { leadStatuses: ReturnType<typeof signal>; getLeadSourceLabels: () => string[] };
+type SettingsFake = Pick<SettingsService, 'leadStatuses' | 'getLeadSourceLabels'>;
```

## 🟠 CHANGED `src/app/shared/components/leads-filters/leads-filters.component.spec.ts` vs frozen RED — setup/data/fixtures moved, no assertion line touched (tests 2→2 · expects 5→5)

```diff
@@ -70,10 +70,9 @@
-  // `getLeadSourceLabels` is declared structurally so this file compiles before the service method exists.
-  const settingsServiceFake: Mocked<Pick<SettingsService, 'getEnumsCache'>> & {
-    getLeadSourceLabels: () => string[];
-  } = {
+  const settingsServiceFake: Mocked<
+    Pick<SettingsService, 'getEnumsCache' | 'getLeadSourceLabels'>
+  > = {
```

