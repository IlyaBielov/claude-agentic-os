# ISTL-7684 — specs.red

4 spec-authors in parallel (one per target file), then one combined red run + one re-run of category.component.spec.ts after a setup fix (FormsModule + NgxMatSelectSearchModule).

## settings.service.spec.ts (author 1)
Extended with `describe('Lead source lists are derived from the enums cache')`; methods read through a typed view `service as unknown as LeadSourceReaders`; fixture = 6-row lead_sources via `service.setEnumsCache({ lead_sources } as IEnums)`.
| Scenario | it | expected red |
|---|---|---|
| Labels are deduplicated in backend order | should return the distinct labels in backend order from getLeadSourceLabels | TypeError: getLeadSourceLabels is not a function |
| Options are one per slug with shared labels disambiguated | should return one option per slug with shared labels suffixed by the slug | TypeError: getLeadSourceOptions is not a function |
| A label unknown to the FE passes through | should pass it through as the last label | TypeError: getLeadSourceLabels is not a function |
| A cold cache yields empty lists | should return empty lists from both methods without throwing | not.toThrow fails — method missing |

## coupon-edit.component.spec.ts (author 4, new)
`When constructed and initialized with no coupon › should offer the lead sources the settings service returns` — TestBed.createComponent with NO_ERRORS_SCHEMA; settings fake `{ leadStatuses: signal([]), getLeadSourceLabels: vi.fn(() => ['Zeta','SMS']) }`. Expected red: assertion — `sources` is still the hardcoded `LeadSources.sources`.

## filters-more.component.spec.ts + leads-filters.component.spec.ts (author 2)
`Requirement: Source filter options follow the backend lead_sources enum › When SettingsService.getLeadSourceLabels returns two labels … › should render exactly those labels as the Source section chips and read them from the service` — own SettingsService provider returning ['Zeta','SMS']; reads checkbox labels in `filters-field-source`; expects the fake called. Expected red: assertion — chips are still the hardcoded list, fake never called.
Fakes: filters-more shared `settingsServiceFake` gains `getLeadSourceLabels: vi.fn().mockReturnValue([])` (structural type); leads-filters fake (:73) `Mocked<Pick<SettingsService,'getEnumsCache'>> & { getLeadSourceLabels }` — setup only.

## category.component.spec.ts (author 3, new)
TestBed.createComponent(CategoryComponent) in a minimal module (declarations + CommonModule, ReactiveForms, MatInput/Select/SlideToggle/Expansion, NO_ERRORS_SCHEMA); settings fake = local interface with `getLeadSourceOptions` / `getLeadSourceLabels` mocks only; `sourceLabels` read via `CategoryComponent & { sourceLabels: string[] }`.
1. When ngOnInit runs with no route id › should read the slug options and the distinct labels from the settings service — expected red: TypeError this.settingsService.getSources is not a function (the fake has no old method)
2. … › should name a saved slug by its disambiguated option label — same TypeError
3. When the form renders › should list exactly the deduplicated labels in the Lead source select, valued by label — same TypeError on first detectChanges

## Red run (fe-check.sh ISTL-7684 test, warm runner)
Combined run: Test Files 4 failed | 1 passed (5) · Tests 9 failed | 96 passed (105).
- settings.service.spec.ts — 4 red: TypeError getLeadSourceLabels / getLeadSourceOptions is not a function (missing implementation); cold-cache test red on `not.toThrow`.
- filters-more.component.spec.ts — 1 red: AssertionError expected ['Google Ads PPC', …(6)] to deeply equal ['Zeta','SMS']; all pre-existing tests green with the extended fake.
- leads-filters.component.spec.ts — green (fake extension only).
- coupon-edit.component.spec.ts — 1 red: AssertionError expected ['Google Ads PPC', …(6)] to deeply equal ['Zeta','SMS'].
- category.component.spec.ts — first run: 3× setup error NG0201 (No provider for NgControl) → back to its author; re-run of that file alone: 3 red on `TypeError: this.settingsService.getSources is not a function` (category.component.ts:170 via ngOnInit :312) — the component still calls the removed endpoint's method, absent from the new-shape fake. Test 3's select-options assertion only executes once ngOnInit no longer throws.

Total: 9 red / 96 green · 0 setup errors.
