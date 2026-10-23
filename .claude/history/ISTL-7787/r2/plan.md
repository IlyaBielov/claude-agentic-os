## Plan: ISTL-7787 — Add Year built filter to Leadfeed filters (round 2: reconcile FE with the deployed BE)

**Result of the reconciliation: the FE on HEAD `267fd697f` already agrees with the BE contract on `origin/dev`. No FE production code change is required. This round is verify-only on the product code: re-prove the three criteria against the real backend (no `page.route` enums patch), author the durable e2e tests the living spec still points at (`ISTL-7787.spec.ts`, a file removed with `.claude/e2e/` on 2026-10-15), fold fix #918 into the living spec, which never absorbed it, and add ONE guard spec for the typed edge cases the critic found uncovered (a typed Min at/above the ceiling, a typed Max at/below the floor, clearing one field) — the only FE diff of the round, test-only.**

Proof, item by item (FE paths under `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7787/src/app/`, BE under `/home/ilya/WebstormProjects/ispeedtolead/ispeedtolead-be/`):
- `filter: true` → section shows. BE `utils/leadParams.js:97` `filter: true`. FE `modules/search-filters/components/filters-more/filters-more.component.ts:418-422` builds `paramsByField` only from `param.filter`, `:440` `yearBuiltParam = paramsByField().get('year')`, template `filters-more.component.html:458-480` renders the section under `@if (yearBuiltParam())`. Nothing else gates it (`:395`: premium branching removed by design).
- Bucket keys. BE enum `leadParams.js:100-109` = `1800-1900 … 2010-2025` (monorepo copy identical, BE-contract #3). FE slider tags edges positionally (`filters-range/filters-range.utils.ts:389-396` `withOpenEdges`) and the raw-chip path names the same two tokens (`utils/search-filters.utils.ts:52` `openEdges: { start: '1800-1900', end: '2010-2025' }`). The payload stays the backend strings (`search-filters.utils.spec.ts:405-417, 473-480`). Match.
- Edge semantics. BE `helpers/lead.helper.js:344-353`: a raw year < 1800 falls into `1800-1900`, > 2025 into `2010-2025`, a label keeps its lower bound → the FE's `<1900` / `2010+` captions describe exactly what those buckets hold. Match.
- Premium. BE drops `lead_details[year]` for a user with no live `premium_end` and no `leads_list` (`controllers/leads.js:941-950`); registration sets `premium_end = 2082762000000` (2036) for everyone (`controllers/auth.js:775`), so a fresh e2e user is premium. DB: `ilya-wholesaler@` 2036, `autotest+wholesaler@` 2026-12-10.
- Migration (user-context item). **DB proves `--apply` has NOT run on stl-dev:** 756 leads carry a non-bucket `form.year` (`2010-2022` ×734, `2023` ×13, `2024` ×6, `1740`, `1770`, `1995`), 726 of the `2010-2022` ones visible + published; 7 of the 2000 newest visible leads carry `2010-2022`. All are mappable by `getYearBucket` (script `modules/leads/scripts/migrateLegacyYearBucket.js:51-69`, `:136` reindexes search-service). Not an FE matter; it shapes an Open question.
- Live counts (`range:year`). This branch has no filter-counts FE: `lead-filter-counts.store.ts` / `.utils.ts` exist only on `origin/dev` (ISTL-7681, freshness list) — the footer here reads `store.getDraftCount()` (`filters-more.component.ts:123`), proven reacting in r1 (`r1/verify.md` R5). Whether the dev-only ISTL-7681 code includes the `year` group is unproven from this worktree → Open question 2.
- Living spec vs HEAD. `.claude/specs/search-filters/spec.md:2203` says the parked Min field shows `1900`, `:2200` says Max 2030 is «corrected to 2010», `:587` says the clamped fields show `1900` / `2010` — HEAD's specs say the opposite (`filters-range.component.spec.ts:395-398, 461-473`). `r1/round.md` archived 2026-10-09, #918 merged 2026-10-14: the fix was never spec-synced → explicit MODIFIED below.
- Typed edge cases the critic named (traced on HEAD, no spec covers them). A typed Min **above the ceiling** is clamped, not parked: `filters-range.component.ts:503-525` `acceptTyped` clamps 2024 → 2010 (`clampToBounds`, `:530-535`) and rewrites the field to `2010`; `dropBounds` (`:288-303`) parks only `min <= floor` / `max >= ceiling`, so Min 2010 survives; on blur `finalize` (`:667-690`) → `snapBucketRange(2010, null)` → `snapMin` (`filters-range.utils.ts:161-167`) lands on the `2010-2025` start → span `{7, 8}` → emission `['2010-2025']`, Min field `2010` (`writeFields`/`boundText`, `:781-822`: a non-null side shows its number). Symmetrically a typed Max **below the floor** (1850) clamps to 1900 → `snapMax` (`:169-178`) hits the open-start bucket (`containingClosed(1900)`, its max is 1900) → span `{0, 1}` → `['1800-1900']`, Max field `1900`. **Clearing one field** after Min 1950 + Max 1980: `parse('')` → `null` (`:643-645`), `onBlur` keeps the undirty Max (`:547-551`), `finalize(null, 1980, 'min')` keeps `current.to` (`:683`) → span `{0, 4}` → `['1800-1900','1900-1950','1950-1970','1970-1980']`, Min field empty (open edge → `parked` false, `:794-800`), Min handle `aria-valuenow` 0. The existing specs cover Min ≤ floor (`:258-269`), Max ≥ ceiling (`:228-238`, `:377-383`) and both-sides-out (`:387-405`) — not these three paths → new guard spec (see Decisions).

### Scope
- Files to modify: **FE repo — test only:** `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts` (one new `describe('Scenario: Мін на стелі і макс на підлозі …')` block with the three edge cases; no production file changes — `/dev-implement`'s scope gate should see a spec-only diff).
  e2e repo (`/home/ilya/WebstormProjects/ispeedtolead/e2e-tests/.worktrees/ISTL-7787/`, authored at Verify): `pages/shared-sections/leads-list/filters-more.dialog.ts` (new Page Object, exported from that index), `pages/lead-feed/leads-feed.page.ts` (`filtersMoreDialog` + `openAllFilters()`), `tests/ISTL/API/crud/leads/search-filter/search-filter-helpers.ts` (`SeedLeadOptions.yearBuilt` → `form_year`), `tests/ISTL/UI/LeadFeed page/lead-feed-year-built-filter.spec.ts` (new), `Documentation/subsystems/ui-leadfeed.md` (map reconcile, `last_touched` today).
- Files to read for context: `filters-more.component.ts:395-447`, `filters-more.component.html:432-480`, `filters-range/filters-range.component.ts:288-303, 503-560, 667-690, 781-822`, `filters-range/filters-range.utils.ts:134-217, 384-396`, `filters-range/filters-range.component.spec.ts:178-503` (the `mountYear` / `type` / `blur` / `lastValues` helpers the new block reuses), `filters-more.component.spec.ts:718-778`, `search-filters.utils.ts:24-56`, BE `utils/leadParams.js:87-112`, `helpers/lead.helper.js:341-353`, `controllers/leads.js:937-953`, `controllers/auth.js:775`, `modules/leads/scripts/migrateLegacyYearBucket.js`; e2e `pages/shared-sections/leads-list/search-filters.section.ts:39-68`, `pages/lead-feed/leads-feed.page.ts`, `search-filter-helpers.ts:104-154`, `data/lead/lead-params-enums.ts:29-36`, `.claude/history/ISTL-7684/r1/scenarios.md:94-96` (its `filters-more.dialog.ts`); `.claude/history/ISTL-7787/retro-1.md § Регресійний сценарій для фіксу`.
- Acceptance criteria:
  - AC1 «Year built стоїть під Years of ownership, у тому ж стилі» → this round: verify-only — the section now renders from the real enums cache (`filter: true` on dev); e2e `UI-LEADFEED-FILTER-04` + one screenshot vs mockup 34081
  - AC2 «Стопи слайдера <1900, 1900 … 2010, 2010+» → this round: verify-only — captions and the seven tick labels from the real `year` enum; same e2e test
  - AC3 «Поля і слайдер поводяться як Years of ownership» → this round: URL/request/chip round trip and the seeded-lead match on the real feed (`UI-LEADFEED-FILTER-04/05`), the #918 typing regression (`UI-LEADFEED-FILTER-06` + existing unit specs), plus one new guard spec for the typed ceiling/floor/clear-one-field paths (`filters-range.component.spec.ts`)
- Out of scope: any FE production code change (none is required by the contract); the MyCRM/orders `year_built` chip group; the DealSpeed marketplace's stale `2010-2022` option (`core/services/leads.service.ts:593`, read only by `modules/properties/components/deal-marketplace-filter/deal-marketplace-filter.component.ts:354` — not Lead Feed); ISTL-7681's filter-counts FE (dev-only, not on this branch); running the BE migration (BE's, CLI, `--apply` is Vladimir's).

### Steps
#### Foundation
— none (no shared code change).
#### AC1 — Year built під Years of ownership
1. No FE code. Verify on `http://localhost:4205/leads` with the local BE as-is (no `page.route` on `/api/settings/enums`): All filters → `filters-field-year` is the next section after `filters-field-owned_years`; one 1440px screenshot vs mockup `/home/ilya/WebstormProjects/ispeedtolead/.claude/work/ISTL-7787/attachments/34081_image-20261008-075636.png` — `filters-more.component.html:458-480` — the r1 proof ran on a client-side flipped flag; this is the first run on the deployed flag.
#### AC2 — Стопи слайдера
2. No FE code. Verify captions `<1900` / `2010+` and tick labels `1900 1950 1970 1980 1990 2000 2010` (`filters-range.component.html:60-70`) from the real enum — `filters-range.utils.ts:389-396` — positional `withOpenEdges` must land on the BE's first/last bucket.
#### AC3 — Як Years of ownership
3. No FE code. Verify the round trip on the real feed: max handle → boundary 1, Show results → `POST /leads/all` body `lead_details[year]=1800-1900`, URL the same, chip `Year built: <1900`, reload restores both — `search-filters.utils.ts:47-55` — the raw-chip edge tokens must equal the BE enum's edges.
4. No FE code. The post-migration `2010+` path is shown on an FE mock (`page.route` returns a lead with `year` `2010-2025`, as after `--apply`) — no shared-data read (user, plan gate 2026-10-16). The dev `--apply` is asked of Vladimir after the ticket is done.
5. Spec-author (step 4, `/dev-specs`): add `describe('Scenario: Мін на стелі і макс на підлозі, очищення одного поля')` to `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts` next to «A typed year inside an edge bucket narrows the filter» (`:337-384`), reusing `mountYear` / `type` / `blur` / `lastValues` / `el`: (a) Min `2024` typed alone + blur → field `2010`, `lastValues()` `['2010-2025']`, `groupChipsLabel` `Year built: 2010+`; (b) Max `1850` typed alone + blur → field `1900`, `['1800-1900']`, chip `Year built: <1900`; (c) Min `1950` + Max `1980` + blur, then Min `''` + blur → Min field `''`, min handle `aria-valuenow` `0`, `['1800-1900','1900-1950','1950-1970','1970-1980']`, Max field still `1980`, chip `Year built: <1900 - 1980` — `filters-range.component.ts:288-303, 503-525, 667-690` — the behavior ships at HEAD, so the block is green on arrival: a characterization guard, recorded as such in `specs.red.md` (Decision 2); `fe-check.sh ISTL-7787 ac 3` stamps it. No implementer change follows.
#### e2e
6. `e2e.sh setup ISTL-7787`; add `pages/shared-sections/leads-list/filters-more.dialog.ts` (`FiltersMoreDialog`: `getByTestId('filters-field-year')`, `filters-field-owned_years`, `filters-range-year-built-{min,max,min-handle,max-handle}`, `filters-range-tick-labels`, `filters-more-apply`), expose it on `LeadsFeedPage` as `filtersMoreDialog` with `openAllFilters()`, open it through the existing `filtersSection.allFiltersButton` (`search-filters.section.ts:64-66`) — same file/class name ISTL-7684's unmerged e2e branch used, so QA merges by union (Decision 3).
7. Extend `seedPublishedLead` with `yearBuilt?: YearOfConstruction` passed as `form_year` (`webhook/requests.ts:80` accepts it; `lead-params-enums.ts:29` `Y1800_1900`), state `WY` as in `checkout-payment-error.spec.ts:42`; the seeded lead stays in place (e2e main `testing-discipline.md:81-83`, ISTL-7739 — deleting it leaves the feed stale); the test's own user via `dataGenerator.generateNewUser()` + `registerUser` (premium per `auth.js:775`), handed to `userData` at once.
8. Author `lead-feed-year-built-filter.spec.ts`: `UI-LEADFEED-FILTER-04` (section after Years of ownership, nine stops, handle → request/URL/chip → reload), `UI-LEADFEED-FILTER-05` (seeded `1800-1900` lead visible under `<1900`, not visible under `2010+`), `UI-LEADFEED-FILTER-06` (`pressSequentially('1920')` into Min → field reads `1920` after the last key, blur, Show results → request starts at `1900-1950`, no `1800-1900`); reconcile `Documentation/subsystems/ui-leadfeed.md`; `e2e.sh lint`, `e2e.sh run own`.

### Decisions
- **Verify-only round on product code, zero production diff** — chose it over inventing an FE change: every contract point (flag, enum, edges, premium) is matched line by line above · an FE change would be drift against a contract that already holds.
- **Specs step runs for ONE guard block, green on arrival (not 🟤 skipped)** — the critic's gap (typed Min above the ceiling, typed Max below the floor, clearing one field) has no spec at HEAD (`filters-range.component.spec.ts` covers Min ≤ floor `:258-269`, Max ≥ ceiling `:228-238, :377-383`, both-out `:387-405`); the behavior itself ships in #918, so a RED is impossible — the block is a characterization guard, `specs.red.md` records «green on arrival — behavior at HEAD, regression guard» for it, and the other `unit` rows stay reused green specs · the alternative, skipping Specs and leaving the gap to `verify·manual`, would leave the «parks that side» wording unproven against three user-reachable inputs; rewriting the existing green specs as `describe('Scenario: …')` stays off (churn on a merged fix).
- **New e2e ids `UI-LEADFEED-FILTER-04..06`, Page Object `pages/shared-sections/leads-list/filters-more.dialog.ts`** — `01..03` are held by ISTL-7684's e2e branch (`.claude/history/ISTL-7684/r1/verify.md:19`, 03 deferred), not yet in e2e `main`; chose the same Page Object file/class name so the later QA merge is a union · a different name would leave two dialogs for one modal.
- **Seeded-lead row is `verify·e2e`, not the r1 shared-data count read** — the test seeds its own lead through the sanctioned fixture path (`rules/e2e-repo.md § Data`), so «the BE honours `lead_details[year]`» becomes deterministic · the legacy-bucket count stays `verify·manual` evidence, never a ★.
- **MODIFIED for #918** — the living spec contradicts HEAD on the parked/clamped field text (`spec.md:2200, 2203, 587` vs `filters-range.component.spec.ts:395-398, 461-473`); folding the fix in explicitly, with the retro's three regression scenarios · leaving it would keep a stale «deployed truth».
- **Requirement wording tightened, not behavior** — «a typed value at or beyond the floor/ceiling parks that side» now says which side parks (Min ≤ floor, Max ≥ ceiling) and that the opposite overshoot clamps to the last/first bucket · the old sentence read as if Min 2024 cleared the filter, which `dropBounds` (`filters-range.component.ts:300-301`) does not do.

### Risks
- `migrateLegacyYearBucket.js --apply` not run on dev (DB: 756 leads, 734 `2010-2022`, 726 visible): a `2010+` selection misses them until it runs; new intake already writes buckets (BE-contract #5) → not FE; FE-Impact names the dev and prod `--apply` as the BE release step; the e2e is unaffected (own seeded lead).
- Boundary-year convention: BE puts a raw year ON a stop into the lower bucket (`lead.helper.js:351` `year <= upper`: 2000 → `1990-2000`) while the FE's stop `2000` starts `2000-2010` — a house built exactly in a stop year sits one bucket below what the slider suggests. Inherent to the enum labels, no FE change (AC2 fixes the stops) → FE-Impact tells BE/QA.
- Non-premium accounts (expired `premium_end`, no `leads_list`) still see the section (`filters-more.component.ts:395`) while the BE silently drops the key (`controllers/leads.js:947-950`) — same as `owned_years`, pre-existing, out of scope (r1 plan) → verify with premium accounts only (`ilya-wholesaler@` 2036).
- e2e seeding can answer 400 «Publish window is closed in the lead state» outside US daytime (`.claude/history/ISTL-7684/retro-1.md:18-19`); `UI-LEADFEED-FLOW-03..05` were known-red for the same reason → run Verify's e2e during the WY publish window or pick a state whose window is open; a 400 is `🟤 SKIPPED (env)`, not FAILED.
- `fe-check.sh ac <n>` resolves unit rows by `describe('Scenario: <title>')`; the existing specs use the `(Scenario title)` suffix form → the ledger may report `scenario without a test` for the reused AC2/AC3 unit rows → the Targets below name the exact describe/it; the gate treats a «no test» on a reused green spec as reuse, not a red. The new guard block uses the `Scenario:` form so `ac 3` resolves it.
- The guard block's chip texts (`Year built: 2010+`, `<1900`, `<1900 - 1980`) are derived from `groupChipLabel` → `formatBucketRangeLabel` (`filters-range.component.ts:736-743`) by reading, not by a run → if the spec-author finds a different literal, the block pins the actual label and the finding goes to the Specs gate (a label defect would be a real finding, not a spec fix).
- freshness hot: every search-filters file differs on `origin/dev` (ISTL-7681 and this ticket's own #909/#918) → the only FE change is an appended `describe` in a spec file; a conflict there is additive.
- The dev-only ISTL-7681 count code may list range groups by key → `range:year` counts unproven here (Open question 2).

### Measurement
measure: n/a — no FE production code change; a spec file, the e2e repo and the living spec are the only artifacts.

### BDD Scenarios + Spec map (the contract — approved at the Plan gate, certified RED before code)

Сценарії і spec map → work/ISTL-7787/scenarios.md


### Amendments
- 2026-10-16 · plan gate · Межа 2000 — Спитати Natalia: будинок рівно 2000 року бек кладе у `1990-2000` (`lead.helper.js:351`), як AutoMatch; Ilya питає Natalia (авторку AC2), чи це прийнятно. FE межі не визначає, тож сценарії і спеки не змінюються; відповідь «змінити» — це BE-правило Vladimir, поза цим раундом FE. FE-Impact описує правило межі для QA.
- 2026-10-16 · plan gate · Перевірка — HEAD + ручна на DEV: e2e FILTER-04..06 ганяються на HEAD; після мержу в dev — одна ручна перевірка Year built на задеплоєному DEV (секція, стопи, `<1900` дає запит `lead_details[year]=1800-1900`), записується у verify.md / FE-Impact.

### Open questions (block implementation until answered)
- [x] **Міграція на dev.** Вирішено на гейті плану 2026-10-16: для тесту — FE-мок стану після `--apply`; Vladimir'у пишемо про `--apply` на dev, коли з задачею все буде добре.
- [x] **Лічильники ISTL-7681 для Year built.** Вирішено на гейті плану 2026-10-16: «N leads in range» під Year built додає Dmytro в ISTL-7681 (його гілка вже містить f09c3d6f5; на origin/dev `rangeCounts` у filters-more.component.ts:301-311 рахує лише square / lotSize / ownedYears). Цей тікет його не робить; FE-Impact і повідомлення Dmytro називають рядок `yearBuilt: inRange('year', 'lead_details[year]')`.
## Brief

**Orientation:** `work/ISTL-7787/research.md` — `digest` (what the human approved at Research) · `user-context` (standing decisions: reconcile FE with the deployed BE; the post-migration state is proven on an FE mock, Vladimir is asked for the dev `--apply` after the ticket is done).

**Binding rules** (final touched files: `filters-range.component.spec.ts` + the e2e repo files): `rules/tdd-bdd.md` · `rules/angular-conventions.md` · `rules/typescript.md` · `rules/async-signals.md` · `rules/forms-data.md` · `rules/naming-structure.md` · `rules/e2e-repo.md` (e2e-tests/**) · `rules/verify-design.md`.

### Index

Index note: `claude-db.sh uses YEAR_BUILT_FILTER_OPTIONS` returns 0 rows, but grep finds two importers (`leads-filters.component.ts:31,217,712` and `search-filters.constant.ts:3`). Treat the index as incomplete for that const.

Year-built and ownership hits in `/home/ilya/WebstormProjects/ispeedtolead/.worktrees/ISTL-7787`:

- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:100` — `FiltersMoreComponent` (`app-filters-more`), the modal that holds the filter sections
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:416-421` — comment that a param gets a control only when `filter: true`; the research says the FE hides the section while `filter: false`
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:225` — form control `year_built: [null]`
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:437` — `ownedYearsParam`, reads `owned_years` param
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:440` — `yearBuiltParam`, reads `year` param
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:441-443` — `yearBuiltBuckets` computed from `year` param enum, filtered
- `src/app/modules/search-filters/components/filters-more/filters-more.component.ts:502` — `yearBuilt = computed(() => ORDERS_YEAR_BUILT)`
- `src/app/modules/search-filters/components/filters-more/filters-more.component.html:294-302` — `@case (section.yearBuilt)`: select for `year_built`, `data-testid="filters-field-year_built"`
- `src/app/modules/search-filters/components/filters-more/filters-more.component.html:446` — "Years of ownership" range field label
- `src/app/modules/search-filters/components/filters-more/filters-more.component.html:458-476` — `@case (section.yearBuiltRange)`: range field, `name="year-built"`, `groupKey` = `rangeGroupKeys.yearBuilt`, `buckets` = `yearBuiltBuckets()`
- `src/app/modules/search-filters/components/filters-more/filters-more.component.html` — template renders `FiltersRangeComponent`, `IstlSelectComponent`, `FiltersChipGroupComponent` and others
- `src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts:775` — spec expects `filters-field-year_built`
- `src/app/modules/search-filters/components/filters-more/filters-more.component.scss` — styles for the modal sections
- `src/app/modules/search-filters/components/filters-range/filters-range.component.ts:50` — `FiltersRangeComponent` (`app-filters-range`), the Min/Max plus slider; its comment names Years of ownership as a bucket-range user
- `src/app/modules/search-filters/components/filters-range/filters-range.component.html` — range template (not yet opened)
- `src/app/modules/search-filters/components/filters-range/filters-range.component.scss` — range styles
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:17-21` — `RANGE_GROUP_KEYS`: `ownedYears: 'range:owned_years'`, `yearBuilt: 'range:year'`
- `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts:155-427` — year-built-min/max tests, including slider stops
- `src/app/modules/search-filters/components/filters-range/filters-range.utils.spec.ts` — utils spec (not opened)
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:47` — `FILTER_MORE_SECTION.yearBuiltRange` in the schema list
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:46` and `:140` — `FILTER_MORE_SECTION.ownedYears` (the adjacent "Years of ownership" entry)
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:132` — `FILTER_MORE_SECTION.yearBuilt` (select section)
- `src/app/modules/search-filters/constants/search-filters-schema.constant.ts:165` — `year_built` chips-label map from `ORDERS_YEAR_BUILT`
- `src/app/modules/search-filters/constants/search-filters.constant.ts:3` — imports `YEAR_BUILT_FILTER_OPTIONS`
- `src/app/modules/search-filters/constants/search-filters.constant.ts:30` — `ORDERS_YEAR_BUILT: IstlSelectOption[]` built from `YEAR_BUILT_FILTER_OPTIONS`
- `src/app/modules/search-filters/models/search-filters.models.ts:33` — `FILTER_MORE_SECTION.yearBuilt = 'year-built'`
- `src/app/modules/search-filters/models/search-filters.models.ts:40-41` — `ownedYears: 'owned-years'`, `yearBuiltRange: 'year-built-range'`
- `src/app/modules/search-filters/models/search-filters.models.ts` — `FiltersMoreFormType` / `FilterMoreSection` types
- `src/app/modules/search-filters/utils/search-filters.utils.ts:24` — comment: three bucket-range filters (Square footage / Lot size / Years of ownership)
- `src/app/modules/search-filters/utils/search-filters.utils.ts:45` — `ownedYears` chip label "Years of ownership"
- `src/app/modules/search-filters/utils/search-filters.utils.ts:50-52` — `yearBuilt` range group key and label (the research's 47-55 range was not checked line by line)
- `src/app/modules/search-filters/store/search-filters.store.ts` — `SearchFiltersStore` (`store`), the shared filter state; injected by 15 components (see below)
- `src/app/shared/constants/year-built-filter-options.ts:2` — `YEAR_BUILT_FILTER_OPTIONS` (value/label pairs)
- `src/app/shared/components/leads-filters/leads-filters.component.ts:31` — imports `YEAR_BUILT_FILTER_OPTIONS` (not in index)
- `src/app/shared/components/leads-filters/leads-filters.component.ts:217` — `yearBuiltOptions = YEAR_BUILT_FILTER_OPTIONS`
- `src/app/shared/components/leads-filters/leads-filters.component.ts:712` — chip text lookup from `YEAR_BUILT_FILTER_OPTIONS`
- `src/app/shared/components/leads-filters/leads-filters.component.html` / `.scss` — legacy leads-filters template and styles (not opened)
- `src/app/core/services/orders.service.ts:229` — `year_built?: string[]` in the orders params type

Who renders or injects these (from `claude-db.sh uses`):
- `FiltersComponent` (`src/app/modules/search-filters/components/filters/filters.component.ts`) imports and renders `FiltersMoreComponent`
- `FiltersMoreComponent` imports and renders `FiltersRangeComponent`
- `SearchFiltersStore` is injected by: AiSearchBtnComponent, AiSearchInputComponent, FiltersBottomComponent, FiltersComponent, FiltersFloatingComponent, FiltersLocationComponent, FiltersMoreComponent, FiltersSearchComponent, GetLeadsComponent (`src/app/pages/get-leads/get-leads.component.ts`), LeadsListComponent (`src/app/pages/leads/leads-list/leads-list.component.ts`), MyLeadsComponent (`src/app/pages/my-leads/my-leads.component.ts`), SavedFiltersComponent, SearchFiltersComponent, SearchFiltersDatalayerService, SelectedFiltersComponent

Not found in the index for this ticket: `filter: true` gating, the `migrateLegacyYearBucket` script (it lives in the BE repo, not FE), and any `shared/components/lead-*` renderer of year built.

### Тести поруч

**Unit:**

**filters-more.component.ts** (`src/app/modules/search-filters/components/filters-more/filters-more.component.ts:100`)
- Spec: `src/app/modules/search-filters/components/filters-more/filters-more.component.spec.ts` (370-779)
- `:372-516` "Show results button with live count": the count label, spinner and disabled state for each draft. Pins behavior the ticket won't change.
- `:519-566` "Analytics reporting": `filterApplyClick` reports the last real count, 0 only when none was ever seen.
- `:570-618` "apply() promotion": a clean draft skips `applyDraft()`, a dirty one calls it.
- `:621-675` "countLoading / pendingChoices": spinner and pending choices clear when the modal closes.
- `:678` and `:697-716`: Orders minimum date and admin-only Status section.
- `:719` given `leadParamsWithYear(true)` → Year built range renders right after `filters-field-owned_years`, mode `bucket`, label "Year built", groupKey `range:year`, and `lead_details[year]` control registered. Asserts `filters-field-year` testid, which the template was not checked for.
- `:748` given year `filter: false` → no Year built section and no control, Years of ownership still renders. This is the "absent while filter false" case.
- `:759` given no `year` param → same absent result.
- `:768` given orders entity → `filters-field-year_built` chip group present, no `filters-field-year` range section.
- Fakes: `FakeFiltersRangeComponent` (`:89`, CVA stand-in with inputs only); `IstlSelectComponent` and the other sub-components are faked the same way. Setup at `:200-205` (`GrowthBookServiceFake`, typed subset) and `:207-252` (`leadParamFixture`, `leadParamsWithYear`, `YEAR_VALUES` 8 buckets). `renderFiltersMore` (`:254-309`) fakes UserStore, UserFiltersService, DriverJsService, ProvidersService, SettingsService.getEnumsCache (`:297`), SaleStatusABService and the datalayer, all as `Mocked<Pick<…>>`.
- Living specs citing this file: `.claude/specs/automatch-list-filters/spec.md:137,152`, `.claude/specs/issues-list-filters/spec.md:37`, `.claude/specs/lead-hub-filters/spec.md:47`, `.claude/specs/search-filters/spec.md:671`.

**filters-range.component.ts** (`src/app/modules/search-filters/components/filters-range/filters-range.component.ts:50`)
- Spec: `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts`
- `:131-176` "Year built scale stops": tick captions `<1900` and `2010+`, seven interior labels, min=1900 / max=2010 on inputs. The owned_years variant (`:162`) keeps captions 0 and 50+.
- `:178-284` "Year built behaves like Years of ownership": a max handle on boundary 7 emits buckets up to 2000-2010 with no edge bucket, tagged `range:year`. A min handle on boundary 1 emits from 1900-1950 through the open bucket.
- `:286-335` typed-per-key input: typed 1920 / 1980 snap to bucket edges, and an unfinished `19` on blur parks on `<1900`.
- `:337-384` typed year inside an edge bucket narrows the filter. Owned_years Max 45 ends at 30-50, Max 50 at 50+.
- `:386-459` two-way inputs, swaps and snapping on the other side. `:461-486` open-edge handles leave the field empty. `:488` screen-reader text for edges.
- Fakes: none. The spec mounts the real component with `TestBed.createComponent` (`:64-76`), `YEAR_BUCKETS` (`:15-24`) and `OWNED_YEARS_BUCKETS` (`:27-36`). `setPlannedInput` (`:49-55`) swallows missing inputs.
- Living specs: `.claude/specs/search-filters/spec.md:589` (ISTL-7787 · `filters-range.component.spec.ts` · unit).

**filters-range.utils.ts** (`src/app/modules/search-filters/components/filters-range/filters-range.utils.ts:17-21`)
- Spec: `src/app/modules/search-filters/components/filters-range/filters-range.utils.spec.ts`
- `:47-58` `withOpenEdges`: first bucket open-start and last open-end, backend value kept.
- `:60-88` bucket scale: floor 1900, ceiling 2010, open indexes at both ends, backend strings as option values.
- `:90-118` snapping: Min 1960 / Max 1995 → 1950 / 2000, Max 2030 clamps to 2010, Min 1800 clamps to 1900, swapped 2005 / 1975 reorders.
- `:120-154` `formatBucketRangeLabel`: `<1900`, `2010+`, `2000 - 2010+`, `1950 - 2010`, and the default thousands separator kept for square footage.
- Fakes: none, pure functions. Imports not opened.
- Living specs citing this file: none found.

**search-filters-schema.constant.ts** (`src/app/modules/search-filters/constants/search-filters-schema.constant.ts:47,46,140,132,165`)
- Spec: none in this directory (`ls-files` for `constants/*.spec.ts` returned nothing).
- Living specs citing: none.

**search-filters.constant.ts** (`src/app/modules/search-filters/constants/search-filters.constant.ts:3,30`)
- Spec: none.
- Living specs citing: none.

**search-filters.models.ts** (`src/app/modules/search-filters/models/search-filters.models.ts:33,40-41`)
- Spec: none. The types are imported by the specs above (`FILTER_MORE_SECTION` in `search-filters.store.spec.ts:16`, `filters-more.component.spec.ts:25`).

**search-filters.utils.ts** (`src/app/modules/search-filters/utils/search-filters.utils.ts:24,45,50-52`)
- Spec: `src/app/modules/search-filters/utils/search-filters.utils.spec.ts`
- `:405-417` "Year built request payload and chip": a draft with year buckets sends `lead_details[year]` semicolon-joined backend values.
- `:431-462` "When the range:year chip is removed": nulls `lead_details[year]` for a raw string or the slider option array, other keys untouched.
- `:463-471` deep link or saved filter carrying `lead_details[year]` keeps it verbatim as a string and counts it as one active filter.
- `:473-480` "Year built bucket mapping": Min 1950 / Max 1980 → `'1950-1970;1970-1980'`, never display spans.
- `:62-150` `narrowCountiesByState`, `dropCountiesOnStateChange`, `handleFiltersFromApi` (drops retired `lead_details[owner]`).
- `:156-236` chip labels across leads and orders hosts. `:297-318` `removeFilter` rejoins survivors with `;`.
- Fakes: none. Pure functions.
- Living specs citing this file: `.claude/specs/automatch-list-filters/spec.md:137`, `.claude/specs/issues-list-filters/spec.md:37`, `.claude/specs/search-filters/spec.md:63,608`.

**search-filters.store.ts** (`src/app/modules/search-filters/store/search-filters.store.ts`, `SearchFiltersStore`)
- Spec: `src/app/modules/search-filters/store/search-filters.store.spec.ts`
- Year built is not tested in the store spec. Sibling methods it covers:
- `:120-166` live count: null answer leaves the label countless, late answer for a superseded draft ignored, returning to an answered draft restores its count.
- `:168-220` Save filter enablement with an applied search.
- `:222-290` saved-filter payload carries the applied search and omits the key when none.
- `:414-428` `applyDraft` threads `leadParamWording` into chip labels. `:430-476` `draftApplyId` counts Show-results applies only.
- `:478`, `:492` `applyAiFilters` and `removeFilter` re-resolve chip labels.
- `:704-737` the ISTL-7618 flag swaps the State + County schema.
- Fakes (`:33-50`, `:53-83`, `:85-118`): `UserStoreFake` (user, company, isAuth), `UserFiltersServiceFake` (`getByUser`), `DriverJsServiceFake` (highlight, reset), `GrowthBookServiceFake` (`leadParamWording`, `combinedStateCountyFilter`). All are typed subsets, provided via `TestBed`.
- Living specs citing this file: `.claude/specs/automatch-list-filters/spec.md:47,137`, `.claude/specs/issues-list-filters/spec.md:37,97,107`, `.claude/specs/lead-hub-filters/spec.md:47,132`, `.claude/specs/search-filters/spec.md:671`.

**year-built-filter-options.ts** (`src/app/shared/constants/year-built-filter-options.ts:2`)
- Spec: none (`ls-files` finds only the `.ts` source).
- Pinned indirectly by `.claude/specs/orders-list-filters/spec.md:22-23`: "exactly the 8 buckets from `YEAR_BUILT_FILTER_OPTIONS`", not a unit spec.

**leads-filters.component.ts** (`src/app/shared/components/leads-filters/leads-filters.component.ts:31,217,712`)
- Spec: `src/app/shared/components/leads-filters/leads-filters.component.spec.ts`. Grep for year_built / YEAR_BUILT / year-built / yearBuilt returned no hits.
- Living specs citing: none.

**orders.service.ts** (`src/app/core/services/orders.service.ts:229`)
- Spec: none found under `src/app/core/services/` for `year_built`. The orders spec files were not searched for this type.

**e2e:**

## E2E map: year-built and ownership (ISTL-7787)

Verified: no test reaches the year-built or ownership UI. Nothing in `pages/**` or `tests/**` matches `year`, `owned`, `filters-more`, `filters-range`, `filters-field-` or `year-built`. The only filter UI that tests touch is the leads-list bar around the modal.

**Selectors in the ticket's files**

| Selector / label | E2E locator | Result |
|---|---|---|
| `app-filters-more` (FiltersMoreComponent) | none | no test reaches it |
| `app-filters-range` (FiltersRangeComponent) | none | no test reaches it |
| `filters-field-year_built` | none | no test reaches it |
| `year-built` range, "Years of ownership" label | none | no test reaches it |
| `app-filters` (FiltersComponent) | `pages/shared-sections/leads-list/search-filters.section.ts:14` | reached (see UI specs below) |
| "All filters" button | `pages/shared-sections/leads-list/search-filters.section.ts:64-66` | reached: visibility only |
| "State & County" button | `pages/shared-sections/leads-list/search-filters.section.ts:53-55` | reached: visibility only |
| `istl-select[formcontrolname="status"]` | `pages/shared-sections/leads-list/search-filters.section.ts:56` | reached: visibility only |
| `app-filters-bottom` sort / "leads found" | `pages/shared-sections/leads-list/search-filters.section.ts:80-81` | reached: visibility only |
| hide on hold/sold out switch | `pages/shared-sections/leads-list/search-filters.section.ts:87-89`, used at `pages/lead-feed/leads-feed.page.ts:67` | reached: clicked |
| `app-filters-search` combobox | `pages/shared-sections/leads-list/search-filters.section.ts:34` | reached: search |
| `app-search-filters>section` | `pages/shared-sections/leads-list/leads-list.section.ts:14` | reached (container) |

**UI specs using these Page Objects**

- `tests/ISTL/UI/Home Page/homepage-ui-elements.spec.ts:7` — `UI-HOMEPAGE-READ-01` (tags `@unauth @prod`). Asserts that State & County, Status, All filters (`:42-44`), Sort by and the leads count (`:49-50`) are visible. It never opens the All filters modal.
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:16` — `UI-LEADFEED-FLOW-01`. Logs in, enables the hide on hold/sold out toggle (`leads-feed.page.ts:67`), and asserts a lead card and a Buy control are visible.
- `tests/ISTL/UI/LeadFeed page/lead-feed-smoke.spec.ts:42` — `UI-LEADFEED-FLOW-02`. Opens the exclusive feed, buys the first lead, and reaches the payment step. Filters are not touched.
- `tests/ISTL/UI/LeadFeed page/checkout-payment-error.spec.ts:231,262,292` — `UI-LEADFEED-FLOW-03/04/05`. Search by zip and city via `leads-feed.page.ts:98` (search section), then checkout and payment-error assertions. Filters modal not touched.

**Test-id vocabulary** (`scripts/test-id-registry.json`)

- Grammar: `:3`, `^(API|UI|INT)-<DOMAIN>-<GROUP>-\d{2}\s`.
- Domains that fit: `LEAD_SRCH` (`:10`), `LEAD` (`:8`), `LEAD_SAVED_FILTER` (`:14`), `HOMEPAGE` (`:29`), `LEADFEED` (`:26`).
- Groups that fit: `FILTER` (`:41`), `SEARCH` (`:40`), `READ` (`:35`), `FLOW` (`:46`).
- Existing UI ids: `UI-HOMEPAGE-READ-01`, `UI-LEADFEED-FLOW-01..05`, `UI-AUTOMATCH-FLOW-01`. No `UI-LEAD_SRCH-*` id exists anywhere in the repo.
- Existing `API-LEAD_SRCH-FILTER-01..27` ids (`scripts/test-id-registry.json:431-1115`) are API-only.

**API client methods for arranging data**

- Leads list: `getAllLeads` (`utils/clients/http/ispeedtolead/routes/api/leads/leads.ts:102`), `getPublicLeads` (`:118`). The query type `LeadsQueryParams` (`routes/api/leads/requests.ts:10-96`) has no `year_built` or `owned_years` field. It has `lot_size_range` (`:95`) and no square-footage field.
- FPM subscription: `createSubscription` (`routes/api/subscriptions/subscriptions.ts:160`). Body `CreateSubscriptionBody` (`routes/api/subscriptions/requests.ts:43-70`) carries `filters: FpmFilterConfig`, whose `year_built_min`/`year_built_max` (`:33-34`) and `min_square`/`max_square` (`:30-31`) exist. It lacks `owned_years` and any ownership field.
- Property subscription: `createPropertySubscription` (`routes/api/property-subscriptions/property-subscriptions.ts:43`). Its request type (`routes/api/property-subscriptions/requests.ts`) has no year or ownership field.
- Saved filters: `createUserFilter` (`routes/api/user-filters/user-filters.ts:131`). Body `CreateUserFilterBody` (`routes/api/user-filters/requests.ts:29-35`) shows only notification fields in the lines read; the criteria shape was not inspected.
- Orders: `getAllOrders` (`routes/api/orders/orders.ts:31`). Its request type has no year field (the FE's `year_built` at `orders.service.ts:229` has no e2e counterpart).
- Ownership data path: the provider webhook sends `form_owned_years` (`routes/api/providers/webhook/requests.ts:64`; `utils/clients/http/ispeedtolead/axios-deprecated/providers/requests/send-lead.request.ts:46-47`). The lead generator sets it at `generators/send-lead-webhook-body-builder.ts:273,429` and `generators/data-generator.ts:166`. The owned-years option list is at `data/fixed-price-mode-parameters.ts:79`.
- Year built on seeded leads: `utils/helpers/lead.helpers.ts:67` (random) and `:131` (fixed `Y1800_1900`); the model field is `data/lead/lead.interface.ts:43`.

