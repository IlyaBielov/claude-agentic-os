# Capability: Admin coupons
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Coupon lead-source picker lists the backend sources
The coupon edit dialog's "Lead source" select SHALL offer `Any` plus `SettingsService.getLeadSourceLabels()`, never a hardcoded list.

#### Scenario: Picker delegates to the service
- Given `getLeadSourceLabels()` returns `['Zeta', 'SMS']` · When `CouponEditComponent` is constructed and initialized with no coupon · Then `sources` is `['Zeta', 'SMS']`

_Provenance:_ ISTL-7684 · `coupon-edit.component.spec.ts` · unit
