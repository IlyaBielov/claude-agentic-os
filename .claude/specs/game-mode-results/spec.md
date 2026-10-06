# Capability: Game Mode results
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Attempts are fetched when a scored lead's details open
The Game Mode store SHALL request `GET /api/v2/lead/game-mode/attempts` for the selected lead's `agent_id` (oldest first, the first page of 100) when a lead that already has a result is selected, SHALL NOT request it for an unscored lead, SHALL NOT request further pages until the user asks for them, and SHALL reset the attempt selection whenever the selected lead changes.

#### Scenario: Request carries the lead's agent id and paging
- Given `GameModeService` · When `getAttempts('doug-kowalski')` is called · Then exactly one GET hits `/lead/game-mode/attempts` on the v2 base with query `agent_id=doug-kowalski`, `page=1`, `limit=100`, `sortValue=asc`.

#### Scenario: Selecting a scored lead loads its attempts
- Given results loaded with a result for `doug-kowalski` · When `selectLead('doug-kowalski')` is called · Then `getAttempts` is called once with `'doug-kowalski'` and, while pending, `attemptsPanel()` is null and `selectedAttemptResult()` equals `selectedResult()`.

#### Scenario: Selecting an unscored lead loads nothing
- Given results loaded with no result for `linda-hernandez` · When `selectLead('linda-hernandez')` is called · Then `getAttempts` is not called and `attemptsPanel()` is null.

#### Scenario: Changing lead resets the attempt selection
- Given attempts for `doug-kowalski` loaded and `Try 2` selected · When `selectLead('marcus-okafor')` is called · Then `selectedAttemptId()` is null before Marcus's attempts arrive.

#### Scenario: Opening a lead never fetches page 2 by itself
- Given a lead whose first page returns `hasNextPage: true` · When the lead is selected and loading completes · Then `getAttempts` has been called exactly once, with `page=1`.

_Provenance:_ ISTL-7560 · `game-mode.store.spec.ts` · unit

### Requirement: Attempt tabs are numbered chronologically
The store SHALL expose one tab per attempt labelled `Try 1 … Try N` in `date_created` ascending order regardless of the order the BE returns them, each carrying the attempt's score on the 0–100 ring scale, and SHALL expose the attempts count.
#### Scenario: Newest-first payload becomes Try 1 … Try N by date
- Given the BE returns attempts `[B (date 200, score 7.4), A (date 100, score 8.8)]` · When the panel is derived · Then `tabs` is `[{ label: 'Try 1', ringScore: 88 }, { label: 'Try 2', ringScore: 74 }]` and `count` is 2.
#### Scenario: Unscored attempt has no ring score
- Given an attempt whose `score` is null · When the panel is derived · Then that tab's `ringScore` is null and the tab renders `—` in place of the number.

_Provenance:_ ISTL-7560 · `game-mode-attempts.mapper.spec.ts` · unit

### Requirement: Best attempt is selected by default
When attempts load for the selected lead the store SHALL select the attempt the BE marks `is_best` (falling back to the one whose `callRecordId` equals `best_call_record_id`, then to the newest), unless an attempt is already selected.
#### Scenario: Best attempt wins the default
- Given attempts `[Try 1 is_best true, Try 2 is_best false]` arrive · When loading completes · Then `selectedAttemptId()` is Try 1's id and `attemptsPanel().selectedId` equals it.
#### Scenario: Fallback to the best call record id
- Given no attempt carries `is_best: true` and `best_call_record_id` equals Try 2's `callRecordId` · When loading completes · Then Try 2 is selected and marked `isBest`.
#### Scenario: Fallback to the newest attempt
- Given no `is_best` and `best_call_record_id` null · When loading completes · Then the newest attempt is selected and no tab is marked best.

_Provenance:_ ISTL-7560 · `game-mode-attempts.mapper.spec.ts` · unit

### Requirement: Selecting an attempt shows that attempt's score and analysis
The store SHALL derive the CloserCoach result from the selected attempt's own `results` payload, and the bonus verdict shown with it SHALL remain the lead's (best-result) verdict so bonus/threshold behavior is unchanged.
#### Scenario: Switching tabs switches the analysis
- Given Try 1 (`overallScore` 8.8, summary "Strong") is selected · When `selectAttempt(<Try 2 id>)` is called with Try 2 (`overallScore` 7.4, summary "Gaps") · Then `selectedAttemptResult()` has `overallScore` 7.4, `summary` "Gaps", and its `categories` come from Try 2's `categoryScores`.
#### Scenario: Coach renders the selected attempt's payload
- Given CloserCoach receives `result` for Try 2 and a panel with Try 2 selected · When it renders · Then the ring shows `74`, the summary text is Try 2's, and the `Try 2` badge is present.
#### Scenario: Bonus verdict follows the lead, not the attempt
- Given the lead's result has `bonusCredited: false`, `bonusAmount: null` · When Try 2 (a non-best attempt) is selected · Then `selectedAttemptResult().bonusCredited` is false and `bonusAmount` is null — identical to the lead's — and `callsCompleted()`/`totalCredits()` are unchanged by the selection.
#### Scenario: Tab click emits the attempt id
- Given `AttemptTabsComponent` with two tabs · When the user clicks the `Try 2` tab · Then `select` emits Try 2's id exactly once.

_Provenance:_ ISTL-7560 · `game-mode.store.spec.ts` · unit

### Requirement: Best attempt is visually identified
The results view SHALL mark the best attempt in three places — a `Best` marker on its tab (text plus dot, never colour alone), a `BEST ATTEMPT` badge in the coach header while it is the selected attempt, and a `Best` chip beside the best score in the attempts strip — and SHALL show none of these for a non-best selection.
#### Scenario: Best tab carries a textual marker
- Given a panel where Try 1 `isBest` · When the tabs render · Then the `Try 1` tab has accessible text containing "Best" and class `attempt-tabs__tab--best`, and the `Try 2` tab has neither.
#### Scenario: Header badges for the best attempt
- Given CloserCoach with a panel whose selected tab is `Try 1` (`isBest`) · When it renders · Then `attempt-try-badge` reads "Try 1" and `best-attempt-badge` is present.
#### Scenario: Header badges for a non-best attempt
- Given the selected tab is `Try 2` (not best) · When it renders · Then `attempt-try-badge` reads "Try 2" and no `best-attempt-badge` exists.
#### Scenario: Strip names the best try
- Given a panel with `bestRingScore` 88 and `bestTab` Try 1 · When the strip renders · Then the BEST SCORE block shows "88", "/ 100", "Try 1" and a "Best" chip.

_Provenance:_ ISTL-7560 · `attempt-tabs.component.spec.ts` · unit

### Requirement: Best-score tooltip explains the best-score logic
The attempts strip SHALL show, next to BEST SCORE, a keyboard-focusable info button whose tooltip reads exactly: "This is your best score so far. Every call you make is analyzed — pick a specific attempt below to see its score and feedback."
#### Scenario: Tooltip copy on hover
- Given the strip is rendered · When the user hovers `best-score-info` · Then a `tooltip` role element appears with the exact copy above.
#### Scenario: Tooltip is reachable by keyboard
- Given the drawer's CloserCoach tab is open in the running app · When the user Tabs to the ⓘ button · Then it shows a visible focus ring and the tooltip appears without a mouse.

_Provenance:_ ISTL-7560 · `game-mode-results.spec.ts` · e2e

### Requirement: Leads without recorded attempts fall back to the best result
When the attempts response has zero items, fails, or is still loading, the results view SHALL render exactly today's best-result CloserCoach with no attempts strip and no Try/BEST ATTEMPT badges.
#### Scenario: Zero attempts (legacy lead)
- Given results hold a best result for `doug-kowalski` and the BE returns `items: []` · When the lead is selected and loading completes · Then `attemptsPanel()` is null and `selectedAttemptResult()` is `selectedResult()`.
#### Scenario: Attempts request fails
- Given `getAttempts` errors (500) · When the lead is selected · Then `attemptsPanel()` is null, `selectedAttemptResult()` is `selectedResult()`, `results()` is untouched, and a later `selectLead` still triggers a new request.
#### Scenario: Coach without a panel shows no attempt UI
- Given CloserCoach with `attemptsPanel` null and a scored result · When it renders · Then no `app-attempt-tabs`, `attempt-try-badge` or `best-attempt-badge` exists while the ring, breakdown and existing bonus chip logic render as before.
#### Scenario: Legacy lead on dev
- Given a dev game-mode user whose scored lead has a `game_mode_results` row but no `game_mode_attempts` rows · When they open View results · Then the drawer shows the familiar single-result CloserCoach with no strip and no console errors.

_Provenance:_ ISTL-7560 · `game-mode.store.spec.ts` · unit

### Requirement: Attempt tabs are keyboard operable and accessible
The attempt switcher SHALL be a `tablist` of native `button` tabs exposing `aria-selected`, with roving tabindex (only the selected tab is in the Tab order **within the tablist**), ArrowLeft/ArrowRight/Home/End moving focus and selection, Enter/Space activating, an accessible name on the tablist, each tab's accessible name carrying its score, and a visible focus ring; any Load more control SHALL sit outside the tablist as its own single tab stop and SHALL NOT be reachable by the tablist's arrow keys.

#### Scenario: Tabs expose selection state
- Given a panel with Try 1 selected · When the tabs render · Then the container has `role="tablist"`, both buttons have `role="tab"`, Try 1 has `aria-selected="true"` and Try 2 `aria-selected="false"`.

#### Scenario: Keyboard switch in the running app
- Given the drawer open on a lead with two mocked attempts · When the user Tabs to the tablist (focus lands on the selected `Try 1`) and presses ArrowRight (roving tabindex, automatic activation) · Then the ring, summary and header badges switch to Try 2, `aria-selected` moves, and the focus ring is visible on the active tab.

#### Scenario: Arrow keys never reach the Load more control
- Given a panel with three tabs and `hasMore` true · When focus is on the last tab and ArrowRight is pressed · Then focus and selection wrap to the first tab and `loadMoreRequest` does not emit.

_Provenance:_ ISTL-7560 · `attempt-tabs.component.spec.ts` · unit

### Requirement: Attempts strip matches the design intent
The strip and header badges SHALL match mockup 33107 in structure and metrics: strip as a white 16px-radius card with ATTEMPTS / BEST SCORE stats left and the YOUR TRY switcher right, tabs as bordered pills with the active one outlined in the brand red, new header pills sized like the existing DEMO LEAD / band pills, the tab row wrapping onto further rows rather than overflowing the card when a lead has many attempts, the layout stacking below 1100px, and at 480px and below the two stats SHALL stack one above the other with the best-score fraction and every item of the BEST SCORE row kept on a single unbroken line, and the Try tabs SHALL form an even grid of equal-width cells filling the card from the left (column count following the available width) instead of content-sized right-packed pills; the loading skeleton in the same slot SHALL adopt the same phone-width layout.

#### Scenario: Desktop layout vs mockup
- Given the drawer open at ≥1200px with two mocked attempts · When compared with `attachments/33107_image-20260903-135101.png` · Then the strip order, badge row (DEMO LEAD · band · Try N · BEST ATTEMPT) and tab styling match the intent, and the Try/BEST ATTEMPT pills share the existing pills' height and padding.

#### Scenario: Narrow layout stacks
- Given the same drawer at ≤1100px · When it renders · Then the strip's stats and switcher stack vertically with no horizontal overflow, matching the coach header's own stacking.

#### Scenario: Ten attempts wrap instead of overflowing
- Given the drawer open at ≥1200px on a lead with 10 attempts · When the strip renders · Then every `Try` tab is fully visible inside the card, wrapped onto additional right-aligned rows, with no horizontal scrollbar — unlike `attachments/33582_изображение-20260914-135818.png`.

#### Scenario: Phone-width best-score fraction stays on one line
- Given the drawer open on the two-attempt mock, resized to 412×915 after opening, with the non-best `Try 2` selected · When the strip renders · Then the `best-score` stat's value span (`.attempt-tabs__stat-value`) occupies a single line box (one client rect; its `/ 100` suffix's top is not below the number's top) and the card has no horizontal overflow (`scrollWidth ≤ clientWidth + 1`).

#### Scenario: Phone-width best-score row items never collide
- Given the same 412×915 drawer with `Try 2` selected · When the strip renders · Then `.attempt-tabs__best-try`, `.attempt-tabs__best-chip` and `attempts-view-best` each render as one line box, their bounding boxes are pairwise non-intersecting, each lies inside the `.attempt-tabs` card, and the ATTEMPTS stat's bottom edge is at or above the BEST SCORE stat's top edge (stacked, not side by side).

#### Scenario: Phone-width tabs form an even grid
- Given a single-page three-attempt mock (`Try 1` best) and the drawer resized to 412×915 after opening · When the strip renders · Then all three `role="tab"` buttons have the same width (±1px), the first tab's left edge is flush with the tablist's left edge (±1px), every tab's left edge coincides (±1px) with the left edge of some tab in the first row, and no tab's right edge exceeds the card's.

#### Scenario: Phone-width rendering at the user's own width
- Given the drawer at ~398px viewport (the width of `work/ISTL-7560/user-screenshot-responsive.png`) with three attempts · When compared with that screenshot · Then `87 / 100` is one line, `Try 2 · Best · View best` sit on one line with clear gaps, and the three Try cards sit in one row of equal cells; at 360×800 the same content shows two equal columns with the third card bottom-left, no overflow, console clean.

#### Scenario: Phone-width loading skeleton mirrors the strip
- Given the attempts response delayed at 412×915 · When `attempts-strip-skeleton` is visible and then replaced by the strip · Then the skeleton's two stat blocks are stacked, its tab blocks are equal-width grid cells from the left, and the strip that replaces it does not change the card's height or the cells' column positions.

#### Scenario: Tablet range renders as today
- Given the same three-attempt mock and the drawer resized to 800×900 after opening · When the strip renders · Then the ATTEMPTS stat's right edge is left of the BEST SCORE stat's left edge (side by side), the three tabs share one row with each tab ≤ 130px wide (content-sized pills, not stretched cells), and the card has no horizontal overflow.

_Provenance:_ ISTL-7560 · `game-mode-results.spec.ts` · e2e (desktop + ten-attempt wrap) · verify (phone widths ≤480px — measured in-browser, judgment-only, no durable test)

### Requirement: MyCRM table shows each lead's best score and call-analysis progress
The MyCRM table SHALL show, per lead row, a Best score cell (the lead's best-result score plus "/ 100", and a "Best of N · Try X" line whenever a best try is resolvable from that lead's own fetched attempts) and a Call-column sub-line reporting "N analyzed · M analyzing", both derived from that lead's own attempts state independent of which lead is selected in the drawer, and SHALL render "—" in the Best score cell for a lead with no result yet.
#### Scenario: Best-score cell with a resolvable best try
- Given a lead has a result and its attempts are loaded with a resolvable best try · When the row renders · Then the Best score cell shows the score, "/ 100" and "Best of N · Try X".
#### Scenario: Best-score cell for a result with zero fetched attempts
- Given a lead has a result but no attempts have been fetched for it · When the row renders · Then the Best score cell shows the score alone, with no "Best of" line.
#### Scenario: Best-score cell for a lead with no result yet
- Given a lead has no result · When the row renders · Then the Best score cell shows "—".
#### Scenario: Call sub-line reports analyzed/analyzing counts
- Given a lead's attempts are loaded with 3 analyzed and 1 still analyzing · When the row renders · Then the Call column shows "3 analyzed · 1 analyzing" under the Call/View results button.
#### Scenario: Call sub-line is absent for an idle lead
- Given a lead has no result yet · When the row renders · Then the Call column shows no sub-line.

_Provenance:_ ISTL-7560 · `game-mode-crm.component.spec.ts` · unit

### Requirement: MyCRM eagerly loads attempts for every scored lead
MyCRM's Best-score cells and Call sub-lines SHALL be backed by an eager attempts load that fires, once, for every lead that already has a result — independent of the CloserCoach drawer ever being opened for that lead — and SHALL NOT retry a lead whose attempts request errored.
#### Scenario: Every scored lead's attempts load once results arrive
- Given results arrive holding two scored leads and one unscored lead · When MyCRM renders · Then `getAttempts` is called exactly once for each scored lead and never for the unscored one.
#### Scenario: An errored lead's attempts are not retried automatically
- Given `getAttempts` errors for a scored lead · When further unrelated state recomputes happen · Then `getAttempts` is called exactly once for that lead — never a second time without the user reselecting it.

_Provenance:_ ISTL-7560 · `game-mode.store.spec.ts` · unit

### Requirement: MyCRM loading skeletons reserve the same height as their loaded state
While a scored lead's attempts are loading, the Best-score cell SHALL render a skeleton that occupies the same fixed content box every other Best-score branch (scored with a "Best of" line, scored alone, or empty) renders into, so the row never visibly resizes once loading resolves.
#### Scenario: Every Best-score branch shares one wrapper
- Given the Best-score cell in turn renders its loading, scored+Best-of, scored-alone and empty branches · When each renders · Then all four render inside the same `.game-mode-crm__score-cell` wrapper (jsdom cannot measure pixel heights, so the wrapper's presence — backed by a fixed `min-height` in the component's SCSS — is the certified invariant).

_Provenance:_ ISTL-7560 · `game-mode-crm.component.spec.ts` · unit

### Requirement: Attempt tabs are wired to their panel for assistive tech
Each attempt tab SHALL carry `aria-controls` pointing at the CloserCoach panel it switches, and that panel SHALL carry `role="tabpanel"` plus `aria-labelledby` pointing at the currently selected tab's own element id, so a screen-reader user can resolve which panel a tab controls and which tab currently labels the visible panel.
#### Scenario: Each tab's aria-controls matches the panel's id
- Given a resolved attempts panel with two tabs · When the tabs render · Then every tab's `aria-controls` attribute equals the panel element's own `id`.
#### Scenario: The panel's aria-labelledby matches the selected tab's id
- Given the panel's selectedId is Try 2 · When it renders · Then the panel's `aria-labelledby` equals Try 2's tab element `id`, not Try 1's.

_Provenance:_ ISTL-7560 · `attempt-tabs.component.spec.ts` · unit

### Requirement: Non-best attempt explains why the best score still stands
The results view SHALL render, between the attempts strip and the score breakdown, an informational banner whenever the selected attempt is scored and is not the lead's best — reading "Scored {score} — your best is still {best}. Your feedback for this attempt is ready below." with the sub-line "Your best attempt is what counts for bonus credits and unlocking LeadFeed. This attempt was still analyzed in full." — and SHALL render nothing in that slot otherwise, changing no bonus or threshold behavior.

#### Scenario: Banner appears for a scored non-best attempt
- Given CloserCoach has a panel whose selected tab is `Try 1` (ringScore 78, not best) and `bestRingScore` 92 · When it renders · Then `attempt-not-best-notice` is present, its text contains "Scored 78 — your best is still 92." and "Your feedback for this attempt is ready below.", and the sub-line names bonus credits and unlocking LeadFeed.

#### Scenario: No banner on the best attempt
- Given the selected tab is `Try 2` and `isBest` is true · When it renders · Then no `attempt-not-best-notice` exists and the panel's children order (header → strip → breakdown) is unchanged.

#### Scenario: No banner while the selected attempt is still analyzing
- Given the selected tab's `ringScore` is null and it is not best · When it renders · Then no `attempt-not-best-notice` exists.

#### Scenario: No banner when the lead has no best score to compare against
- Given a panel whose `bestRingScore` is null and a non-best selected tab · When it renders · Then no `attempt-not-best-notice` exists.

#### Scenario: Legacy lead with no attempts panel shows no banner
- Given CloserCoach with `attemptsPanel` null and a scored result · When it renders · Then no `attempt-not-best-notice` exists and the existing no-strip fallback is untouched.

#### Scenario: The banner never moves the bonus verdict
- Given the lead result has `bonusCredited: false` at threshold 80 and the selected non-best attempt scored 78 · When the banner renders · Then `bonus-not-earned-note` still quotes the LEAD's score and `bonus-not-earned-chip` presence is unchanged.

#### Scenario: The banner is announced and does not reserve space when absent
- Given the drawer open on a lead whose best is Try 2 · When the user switches from Try 2 to Try 1 and back · Then the banner element carries `role="status"`, appears with the two scores, and on returning to the best attempt disappears leaving no empty gap between the strip and "Score breakdown".

#### Scenario: Banner matches the QA reference rendering
- Given the drawer open at ≥1200px with a non-best attempt selected · When compared with `attachments/33584_изображение-20260914-135803.png` · Then the banner sits directly under the attempts strip and above "Score breakdown", full panel width, with the leading circle icon, a bold first line and a muted smaller second line, and no horizontal overflow.

_Provenance:_ ISTL-7560 · `closer-coach.component.spec.ts` · unit

### Requirement: Attempts beyond the first page are loaded on demand
The Game Mode store SHALL keep each loaded lead's paging state (`page`, `hasNextPage`, `totalDocs`, `loadingMore`), SHALL request the next page only on an explicit user request for the selected lead, SHALL append the new attempts and their mapped analyses to the ones already loaded without renumbering existing tabs, and SHALL treat a missing or inconsistent pagination field as "no further pages".

#### Scenario: The first request is unchanged and later pages carry their page number
- Given `GameModeService` · When `getAttempts('doug-kowalski')` then `getAttempts('doug-kowalski', 2)` are called · Then the first GET carries `page=1`, `limit=100`, `sortValue=asc` and the second carries `page=2` with the same `agent_id`, `limit` and `sortValue`.

#### Scenario: Paging state is kept when attempts load
- Given the BE returns 100 items with `page: 1`, `totalDocs: 137`, `hasNextPage: true` · When loading completes · Then `attemptsPanel().hasMore` is true, `remaining` is 37 and `loadingMore` is false.

#### Scenario: Load more appends without renumbering
- Given page 1 is loaded (`Try 1 … Try 100`, `hasNextPage` true) and the user requests more · When page 2 returns 37 items · Then the panel's tabs are `Try 1 … Try 137` with the first 100 labels and ids unchanged, `hasMore` is false and `remaining` is 0.

#### Scenario: A newly loaded attempt shows its own analysis
- Given page 2 has landed · When an attempt from page 2 is selected · Then `selectedAttemptResult()` carries that attempt's own `overallScore`, summary and categories — not the lead's best result.

#### Scenario: No duplicate request while a page is in flight or exhausted
- Given `loadMoreAttempts()` is called twice before page 2 resolves, and once more after a response with `hasNextPage: false` · When the calls are made · Then `getAttempts` is called exactly once for page 2 and never for page 3.

#### Scenario: A failed page keeps what is already loaded
- Given page 1 is loaded and page 2 errors (500) · When the error lands · Then the panel still shows the 100 loaded tabs, `loadingMore` is false, `hasMore` is still true, and a further `loadMoreAttempts()` retries page 2.

#### Scenario: A late page is dropped after the account changes
- Given page 2 is in flight and `resetAttemptsOnUserChange` fires · When page 2's response lands · Then `attempts` stays empty and no attempt from it is visible.

#### Scenario: A malformed pagination payload cannot produce an endless control
- Given the BE returns `hasNextPage: true` with `items: []` (or omits `totalDocs`/`hasNextPage` entirely) · When the response is normalized · Then `hasMore` is false and `remaining` is 0.

_Provenance:_ ISTL-7560 · `game-mode.store.spec.ts` · unit

### Requirement: The attempts strip offers Load more only when more attempts exist
The attempts strip SHALL render a Load more control after the tab list — never inside it — only while more attempts remain on the server, labelled with the remaining count, disabled and marked busy while a page is loading, emitting exactly one load request per activation, and SHALL leave keyboard focus inside the strip when the control disappears after the final page.

#### Scenario: No control for a fully loaded strip
- Given a panel with `hasMore` false · When the strip renders · Then no `attempts-load-more` control exists and the strip's stats/switcher layout is byte-identical to today's.

#### Scenario: Control shows the remaining count and emits once
- Given a panel with `hasMore` true and `remaining` 37 · When the strip renders and the user activates `attempts-load-more` · Then its accessible name contains "Load more" and "37", and `loadMoreRequest` emits exactly once.

#### Scenario: Control is a sibling of the tab list, not a tab
- Given a panel with `hasMore` true · When the strip renders · Then `attempts-load-more` has no `role="tab"`, is not a descendant of the `role="tablist"` element, and the tablist's children are exactly the `Try` tabs.

#### Scenario: Busy state while a page loads
- Given a panel with `hasMore` true and `loadingMore` true · When the strip renders · Then `attempts-load-more` is disabled, carries `aria-busy="true"` and does not emit on activation.

#### Scenario: Focus stays in the strip after the last page
- Given the user activated `attempts-load-more` and the panel then re-renders with `loadingMore` false and `hasMore` false · When the control is removed · Then focus is on the last tab button, not on `document.body`.

#### Scenario: Keyboard path in the running app
- Given the drawer open with a two-page mocked attempts response · When the user Tabs from the selected tab to `attempts-load-more` (visible focus ring) and presses Enter · Then the new tabs are appended, the control disappears, focus remains inside the strip and the console stays clean.

_Provenance:_ ISTL-7560 · `attempt-tabs.component.spec.ts` · unit

### Requirement: A non-best attempt offers a one-click way back to the best one
The attempts strip SHALL render a `View best` control beside the BEST SCORE stat — outside the tab list and
never as a tab — exactly while a best attempt exists and is not the one currently selected; activating it
SHALL select the best attempt through the strip's existing selection output, and SHALL leave keyboard focus
on the newly selected best tab rather than on the document body when the control disappears.

#### Scenario: Link appears only while a non-best attempt is selected
- Given a panel with `Try 2` marked best and `Try 1` selected · When the strip renders · Then `attempts-view-best` is present with the accessible name "View best".

#### Scenario: No link on the best attempt
- Given the same panel with `Try 2` selected · When the strip renders · Then no `attempts-view-best` control exists and the BEST SCORE stat row is byte-identical to today's.

#### Scenario: No link when the lead has no best attempt
- Given a panel in which no tab carries `isBest` · When the strip renders · Then no `attempts-view-best` control exists.

#### Scenario: Activating it selects the best attempt
- Given a panel with `Try 2` best and `Try 1` selected · When the user activates `attempts-view-best` · Then `attemptSelect` emits exactly once with `Try 2`'s id and no new output is emitted.

#### Scenario: The link is not a tab and the arrow keys never reach it
- Given a panel with `Try 1` selected and `Try 2` best · When the strip renders and focus is on the last tab and ArrowRight is pressed · Then `attempts-view-best` has no `role="tab"`, is not a descendant of the `role="tablist"` element, and focus wraps within the tabs without reaching it.

#### Scenario: Focus lands on the best tab after activation
- Given the user activated `attempts-view-best` and the control is therefore removed · When the strip re-renders with the best tab selected · Then focus is on that best tab button, not on `document.body`.

#### Scenario: Placement matches the QA reference
- Given the drawer open at ≥1200px on a lead with a non-best attempt selected · When compared with `attachments/33584_изображение-20260914-135803.png` · Then `View best` sits beside the best chip in the BEST SCORE stat, reads as a text link rather than a filled button, and does not push the stat row onto a second line.

_Provenance:_ ISTL-7560 · `attempt-tabs.component.spec.ts` · unit

### Requirement: Game Mode results reload when the same account signs back in
The Game Mode store SHALL treat a logged-out gap as a real change of session: after `UserStore.logout()` clears the user and the per-account reset empties `results`/`attempts`, the SAME account signing back in without a page reload SHALL re-issue the results fetch rather than being deduplicated as a repeat of the user already seen — and an account whose id does not change but which ENTERS game mode mid-session SHALL likewise fetch, so neither transition can strand the page on an empty Game Mode.

#### Scenario: The same account logs back in after a logout
- Given results are loaded for user `u1` and the SPA then logs out (the user signal goes to null, clearing `results` and `resultsLoaded`) · When `u1` signs back in with no page reload · Then `getResults` has been called twice, `resultsLoaded` is true again, and the lead's result is present.

#### Scenario: An account exits game mode and re-enters it mid-session
- Given results are loaded for a game-mode user `u1` · When the same `u1` exits game mode (`game_mode_exited_at` set) and then re-enters it (`game_mode_exited_at` back to null), with no page reload and no change of id · Then `getResults` has been called twice — the re-entry is not discarded as a repeat of the user already seen.

_Provenance:_ ISTL-7560 · `game-mode.store.spec.ts` · unit
