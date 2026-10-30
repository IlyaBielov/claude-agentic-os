# spec-tamper — ISTL-7858 · reference: frozen RED specs (2026-10-28T16:21:12+02:00), else origin/main

## 🟠 CHANGED `src/app/pages/auto-match-subscription/components/auto-match-subscription-priority/auto-match-subscription-priority.component.spec.ts` vs frozen RED — setup/data/fixtures moved, no assertion line touched (tests 6→6 · expects 16→16)

```diff
@@ -100,7 +100,7 @@
-        await new Promise((resolve) => setTimeout(resolve, 5));
+        await new Promise(resolve => setTimeout(resolve, 5));
```

