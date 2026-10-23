# spec-tamper — ISTL-7858 · reference: frozen RED specs (2026-10-23T11:47:22+03:00), else origin/main

## 🟢 benign `src/app/pages/auto-match-subscription/components/auto-match-subscription-save-button/auto-match-subscription-save-button.component.spec.ts` vs frozen RED — titles/comments/format only

## 🟢 benign `src/app/pages/auto-match-subscription/features/with-pricing.feature.spec.ts` vs frozen RED — titles/comments/format only

## 🔴 TAMPERED? `src/app/pages/auto-match-subscription/steps/auto-match-subscription-price-budget/auto-match-subscription-price-budget.component.spec.ts` vs frozen RED — assertion rewritten: expect(lockIcon(container)?.getAttribute('aria-hidden') ?? field.querySelector('

```diff
@@ -138,7 +138,13 @@
-        expect(lockIcon(container)?.getAttribute('aria-hidden') ?? field.querySelector('app-icon')?.closest('[aria-hidden="true"]')?.getAttribute('aria-hidden')).toBe('true');
+        expect(
+          lockIcon(container)?.getAttribute('aria-hidden') ??
+            field
+              .querySelector('app-icon')
+              ?.closest('[aria-hidden="true"]')
+              ?.getAttribute('aria-hidden')
+        ).toBe('true');
```

