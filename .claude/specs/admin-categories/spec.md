# Capability: Admin categories
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Category lead sources come from the enums cache
The admin Category form SHALL take its lead sources from `SettingsService.getLeadSourceOptions()` / `getLeadSourceLabels()` and SHALL NOT request `GET /api/settings/sources`: the "Lead sources" ratio dialog SHALL offer one option per distinct slug (label disambiguated with the slug when shared), the ratio table SHALL name a saved slug by that same label, and the "Lead source" (`ressurected_sources`) select SHALL list the distinct labels.

#### Scenario: Create form lists sources without the removed endpoint
- Given an admin on `/categories/create` · When the page loads and "Lead sources" → "Create source" opens · Then no request to `/api/settings/sources` was made, the console shows no 404, the Source select lists one option per distinct `lead_sources[].slug` of the enums response (8 on dev, `SMS` present), and after picking one with a ratio "Create source" is enabled

#### Scenario: Component reads both shapes from the service on init
- Given `getLeadSourceOptions()` returns the five-option fixture and `getLeadSourceLabels()` the four labels · When `ngOnInit()` runs with no route id · Then `sources` is the five options, `sourceLabels` the four labels, and `getSourceName('tiktok')` is `YouTube Ads (tiktok)` while `getSourceName('sms')` is `SMS`

#### Scenario: Resurrected-sources select lists deduplicated labels
- Given the same fakes · When the form renders · Then the "Lead source" `mat-select` has exactly the four labels as options, values equal to the labels

#### Scenario: A saved category names its slug
- Given the shared dev category "Real Estate Agent" (`lead_sources: [{ slug: 'google-ads', ratio: 1 }]`) · When `/categories/update/624589a9564ab4284800b3d7` opens · Then the Lead sources table row reads `Google Ads PPC` / `1`

#### Scenario: Removed endpoint has no caller left
- Given the worktree source · When `src/app` is grepped for `settings/sources`, `getSources(` and `LeadSources.sources` · Then there are zero hits

_Provenance:_ ISTL-7684 · `category.component.spec.ts` · unit · ISTL-7684 · `UI-ADMIN-READ-01` · e2e · ISTL-7684 · verify · running app `/categories/update/624589a9564ab4284800b3d7` · ISTL-7684 · check · `grep -rnE "settings/sources|settingsService\.getSources\(|LeadSources\.sources\b" src/app`
