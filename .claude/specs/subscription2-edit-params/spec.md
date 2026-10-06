# Capability: Subscription2 Edit Params
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Param options grouped by display label
The AutoCC/FPM param-edit list SHALL render one selectable row per distinct displayed label, grouping raw enum values whose AB-wording transform yields the same label.

#### Scenario: Colliding AB labels collapse to one row
- Given the `repairs` param enum contains both `'Fully renovated and updated in past 2 years'` and `'No renovation needed: move-in ready'` and the AB-wording flag is on
- When the param-edit list renders
- Then exactly one row labeled «No renovation needed: move-in ready» is shown, and the list has one row fewer than the enum has raw values

#### Scenario: Flag off preserves raw rows
- Given the same enum and the AB-wording flag off
- When the param-edit list renders
- Then every raw enum value renders as its own row with its raw label (one row per value, no grouping)

_Provenance:_ ISTL-7386 · verify · admin AutoCC → Repair scope (Exclude Parameters)

### Requirement: Merged option toggles all underlying raw values
Toggling a grouped row SHALL include or exclude ALL raw enum values behind its label, so the exclude-filter never silently loses one wording variant.

#### Scenario: Checking the merged row includes both raw values
- Given the merged «No renovation needed: move-in ready» row is unchecked (neither raw value in the subscription's included values)
- When the user checks it and saves
- Then the emitted param `values` contain BOTH raw values

#### Scenario: Unchecking the merged row excludes both raw values
- Given both raw values are in the subscription's included values
- When the user unchecks the merged row and saves
- Then the emitted param `values` contain NEITHER raw value

_Provenance:_ ISTL-7386 · verify · admin AutoCC → Repair scope (save payload)

### Requirement: Merged option reflects partial inclusion without silent rewrites
A grouped row SHALL display as checked when AT LEAST ONE of its raw values is included, and an untouched row SHALL NOT alter the saved values on save.

#### Scenario: Half-state renders checked
- Given a subscription whose repairs values include only `'Fully renovated and updated in past 2 years'` (the dominant real state on dev: 43/175 subs)
- When the param-edit list renders
- Then the merged row is checked

#### Scenario: Untouched half-state passes through on save
- Given the same half-state subscription
- When the user saves without toggling the merged row
- Then the emitted `values` are unchanged (still exactly one of the two raw values — no silent normalization)

_Provenance:_ ISTL-7386 · verify · admin AutoCC → Repair scope (save payload)

### Requirement: Excluded-parameters header lists each label once
The «Exclude Parameters» header SHALL list a grouped label only when ALL of its raw values are excluded, and list it exactly once.

#### Scenario: Fully excluded pair appears once
- Given neither raw «no renovation» value is included
- When the param-edit header renders
- Then «No renovation needed: move-in ready» appears exactly once in the excluded list; a half-included pair does not appear at all

_Provenance:_ ISTL-7386 · verify · admin AutoCC → Repair scope (Exclude Parameters header)

### Requirement: Merged row visual parity
The merged row SHALL be visually indistinguishable from sibling option rows (same height, padding, checkbox, and typography).

#### Scenario: AutoCC Repair scope renders four uniform rows
- Given an admin opens AutoCC → Repair scope (Exclude Parameters) with the AB flag on
- When the list renders
- Then exactly 4 rows show (Complete renovation, Major remodel, Cosmetic updates, No renovation needed) with identical row metrics, and toggling the merged row updates its checkbox like any sibling

_Provenance:_ ISTL-7386 · verify · QA screenshot `31878_image (8).png` · admin AutoCC → Repair scope
