# spec-tamper — ISTL-7911 · reference: frozen RED specs (2026-10-27T14:58:25+02:00), else origin/main

## 🟠 CHANGED `src/app/shared/components/lead-checkout/lead-checkout-components/lead-checkout-header/lead-checkout-header.component.spec.ts` vs frozen RED — setup/data/fixtures moved, no assertion line touched (tests 9→9 · expects 21→21)

```diff
@@ -223,7 +223,10 @@
-          { provide: LeadCheckoutDatalayerService, useValue: { checkoutCancelOrderClick: vi.fn() } },
+          {
+            provide: LeadCheckoutDatalayerService,
+            useValue: { checkoutCancelOrderClick: vi.fn() },
+          },
```

