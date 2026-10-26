# spec-tamper — ISTL-7711 · reference: frozen RED specs (2026-10-20T10:32:46+03:00), else origin/main

## 🟠 CHANGED `src/app/modules/game-mode/store/game-mode.store.spec.ts` vs origin/main — setup/data/fixtures moved, no assertion line touched (tests 55→55 · expects 156→156)

```diff
@@ -724,8 +724,7 @@
-          | { bonusCredited?: boolean | null; bonusAmount?: number | null }
-          | undefined;
+          { bonusCredited?: boolean | null; bonusAmount?: number | null } | undefined;
@@ -1597,8 +1596,7 @@
-          | { overallScore?: number | null; summary?: string }
-          | undefined;
+          { overallScore?: number | null; summary?: string } | undefined;
```

## 🟢 benign `src/app/pages/coupon-club/components/micro-survey-widget/micro-survey-widget.component.spec.ts` vs origin/main — removed with its code (`src/app/pages/coupon-club/components/micro-survey-widget/micro-survey-widget.component.ts` is deleted too)

## 🟠 CHANGED `src/app/pages/coupon-club/directives/reveal-on-scroll.directive.spec.ts` vs origin/main — setup/data/fixtures moved, no assertion line touched (tests 8→8 · expects 23→23)

```diff
@@ -265,8 +265,7 @@
-      | ((query: string) => MediaQueryList)
-      | undefined;
+      ((query: string) => MediaQueryList) | undefined;
```

