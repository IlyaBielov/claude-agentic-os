# Capability: Lead edit
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Lead edit source picker lists the backend sources
The lead create/edit form's "Source" select SHALL offer `SettingsService.getLeadSourceLabels()`, never a hardcoded list.

#### Scenario: Source select offers the backend labels
- Given an admin on `/leads/create` and the captured enums response · When the Source select opens · Then its options equal the distinct `lead_sources[].source` labels in order, `SMS` included

_Provenance:_ ISTL-7684 · `UI-ADMIN-READ-02` · e2e
