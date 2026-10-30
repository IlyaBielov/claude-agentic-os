# Capability specs — the living, deployed-truth behavioral spec of the FE

This directory is the dev system's **durable, project-level description of what the Angular FE
actually does**. It is the missing baseline the per-ticket BDD→TDD loop never had: `scenarios.md`
and `*.spec.ts` describe *one change* and then rot in `.claude/work/<KEY>/`; the files here
**accumulate across tickets** so every new ticket starts from what already ships.

Borrowed from OpenSpec (`Fission-AI/OpenSpec`): a **living spec** (deployed truth) + **change
deltas** (authored against it, merged back on ship). See `.claude/rules/tdd-bdd.md` for how this
plugs into the delivery loop.

## Layout
```
.claude/specs/
├── README.md              # this file — the registry index + the authoritative format
└── <capability>/spec.md   # one living spec per FE feature-area (kebab-case)
```
A **capability** is a domain slice of the FE — one per feature-area, named in kebab-case, mirroring
the folder-by-feature layout (`.claude/rules/naming-structure.md`). Examples: `leads`, `payments`,
`auth`, `dashboard`. Keep the name aligned with the feature folder the behavior lives in.

## `spec.md` format (authoritative)
A capability spec is a flat list of **Requirements**, each holding one or more **Scenarios**:

```markdown
# Capability: Leads
> Living behavioral spec — deployed truth as of the last /dev-close.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-close.

## Requirements

### Requirement: Empty-state display
The leads list SHALL show an empty-state panel when the user has zero leads.

#### Scenario: No leads
- Given a user with zero leads
- When the leads page loads
- Then the empty-state panel is shown, with the "create lead" CTA visible

_Provenance:_ ISTL-7104 · `leads-list.component.spec.ts` · unit
```

Rules:
- **Requirement** = the *what*, one RFC-2119 **SHALL** statement, header `### Requirement: <Name>`.
  The name is the stable identity a delta's `MODIFIED`/`REMOVED` refers to — keep it unique per file.
- **Scenario** = the *when*, a concrete Given/When/Then example, header `#### Scenario: <Name>`.
- **Provenance** (one line per requirement), by the scenario's route:
  - `unit` route: `_Provenance:_ <TICKET-KEY> · \`<bare spec filename>\` · unit`
  - `verify` route, covered by a test in the company e2e repo: `_Provenance:_ <TICKET-KEY> · \`UI-<DOMAIN>-<GROUP>-<NN>\` · e2e`
    (the test id — it survives renames and moves there; older lines name a bare `.claude/e2e/` spec file, read the same)
  - `verify` route, routed to a test that is not written yet: `_Provenance:_ <TICKET-KEY> · e2e-todo · <route ref>`,
    or `` e2e-todo · `UI-…-NN` (planned) `` when the Spec map named the id (older lines say `e2e-routed (not yet authored)`, read the same)
  - `verify` route, judgment only (no test exists): `_Provenance:_ <TICKET-KEY> · verify · <mockup/route ref>`
  - `check` route, a deterministic command (a build, a size, a grep): `_Provenance:_ <TICKET-KEY> · check · <the command, bare>`
  Ticket key + a **bare** spec filename (unit) or the mockup/route reference (verify) + the route —
  never an `ispeedtolead-fe` path/config (honors the workspace independence constraint). Gives
  living-spec → ticket → certification traceability. ONE line per requirement, one segment per
  distinct route — not one per scenario. `e2e` is stamped only from ids found on the ticket's e2e
  branch (`/dev-close` § 2, the e2e side), so it never claims a test that does not exist.

## How these files change — ONLY via `/dev-close`
Never hand-edit a `spec.md`. The planner authors each ticket's `scenarios.md` as a **delta**
(`## ADDED` / `## MODIFIED` / `## REMOVED` Requirements) against the relevant capability spec; the
reviewer certifies delta-conformance; and after the ticket's **PR is merged** (deployed truth),
`/dev-close <KEY>` folds the delta in: ADDED appended, MODIFIED replaced by name, REMOVED
deleted by name. That is the only writer. The specs stay sparse early and grow as tickets ship —
expected; no up-front reverse-engineering.

## Registry

| Capability | Requirements | Last-synced ticket | Date |
|------------|--------------|--------------------|------|
| `admin-provider-pings` | 3 | ISTL-7514 | 2026-08-31 |
| `admin-settings-balance-packages` | 4 | ISTL-7539 | 2026-09-02 |
| `automatch-pause-resume` | 19 | ISTL-7793 | 2026-10-22 |
| `automatch-notification-settings` | 1 | ISTL-7227 | 2026-07-14 |
| `deal-predictor-dialog` | 4 | ISTL-6622 | 2026-09-14 |
| `lead-premium-details` | 4 | ISTL-7405 | 2026-08-17 |
| `phone-number-change` | 4 | ISTL-7348 | 2026-07-16 |
| `game-mode-access-control` | 2 | ISTL-7125 | 2026-07-20 |
| `signup-demo-booking` | 1 | ISTL-7356 | 2026-07-20 |
| `orders-list-filters` | 22 | ISTL-7895 | 2026-10-30 |
| `company-lead-refund` | 13 | ISTL-7689 | 2026-10-15 |
| `coupon-club-landing` | 28 | ISTL-7711 | 2026-10-19 |
| `get-leads` | 1 | ISTL-7354 | 2026-07-21 |
| `ai-search` | 6 | ISTL-7455 | 2026-08-26 |
| `game-mode-entry` | 11 | ISTL-7517 | 2026-09-04 |
| `header-saved-lists` | 4 | ISTL-7711 | 2026-10-26 |
| `onboarding` | 9 | ISTL-7347 | 2026-07-24 |
| `auth-infrastructure` | 13 | ISTL-7691 | 2026-10-12 |
| `auth-interceptor` | 4 | ISTL-7154 | 2026-07-27 |
| `balance-burnout-warning` | 14 | ISTL-7565 | 2026-09-09 |
| `next-purchase-banner` | 20 | ISTL-7451 | 2026-08-26 |
| `next-purchase-coupon-settings` | 8 | ISTL-7451 | 2026-08-26 |
| `search-filters` | 95 | ISTL-7911 | 2026-10-30 |
| `automatch-list-filters` | 7 | ISTL-7691 | 2026-10-07 |
| `issues-list-filters` | 5 | ISTL-7691 | 2026-10-05 |
| `lead-hub-filters` | 8 | ISTL-7691 | 2026-10-12 |
| `search-suggestions` | 18 | ISTL-7856 | 2026-10-22 |
| `automatch-signup` | 22 | ISTL-7518 | 2026-08-28 |
| `automatch-setup-wizard` | 16 | ISTL-7858 | 2026-10-28 |
| `subscription2-edit-params` | 5 | ISTL-7386 | 2026-08-05 |
| `closer-program-notification` | 10 | ISTL-7388 | 2026-09-10 |
| `choose-lead-select` | 10 | ISTL-7629 | 2026-09-17 |
| `sidebar-support-menu` | 5 | ISTL-7708 | 2026-10-20 |
| `lead-details` | 3 | ISTL-7528 | 2026-08-31 |
| `partnership-manager-banner` | 10 | ISTL-7546 | 2026-09-03 |
| `game-mode-dialing` | 4 | ISTL-7581 | 2026-09-09 |
| `game-mode-layout` | 4 | ISTL-7599 | 2026-09-10 |
| `game-mode-results` | 18 | ISTL-7560 | 2026-09-16 |
| `bundle-budgets` | 7 | ISTL-7696 | 2026-10-07 |
| `third-party-scripts` | 8 | ISTL-7698 | 2026-10-05 |
| `fonts` | 6 | ISTL-7708 | 2026-10-26 |
| `shopping-cart-analytics` | 6 | ISTL-7923 | 2026-10-30 |
| `admin-categories` | 1 | ISTL-7684 | 2026-10-14 |
| `admin-coupons` | 1 | ISTL-7684 | 2026-10-14 |
| `lead-edit` | 1 | ISTL-7684 | 2026-10-14 |
| `dependency-hygiene` | 11 | ISTL-7711 | 2026-10-26 |
| `icon-system` | 25 | ISTL-7708 | 2026-10-27 |
| `route-preloading` | 10 | ISTL-7710 | 2026-10-28 |
| `realtime-socket` | 5 | ISTL-7706 | 2026-10-26 |
| `static-assets` | 14 | ISTL-7707 | 2026-10-26 |
| `lead-checkout-hold` | 17 | ISTL-7911 | 2026-10-30 |
| `automatch-warm-transfer` | 5 | ISTL-7895 | 2026-10-30 |
| `mycrm-warm-transfer-result` | 5 | ISTL-7895 | 2026-10-30 |
| `lead-checkout-analytics` | 3 | ISTL-7923 | 2026-10-30 |
| `webview-analytics` | 1 | ISTL-7923 | 2026-10-30 |
