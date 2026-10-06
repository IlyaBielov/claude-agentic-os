# Capability: Game Mode Dialing
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Dial target is the selected lead's agent phone
Game Mode SHALL dial the `agentPhone` of the lead whose call is being started, normalized to a `tel:` URI containing only digits and a leading `+`, and SHALL NOT reference any shared or hardcoded dial number.

#### Scenario: Drawer call dials the selected lead without a reminder
- Given the pre-call reminder is off and the trainee has opened lead `doug-kowalski` (`agentPhone` `+1 (220) 220-5843`) in the details drawer on `/game-mode`
- When they click the drawer's Call button
- Then `window.open` is called exactly once with `tel:+12202205843` and `_self`, and the pre-call dialog is not opened

#### Scenario: MyCRM row call dials that row's lead
- Given the pre-call reminder is off and the MyCRM table lists `linda-hernandez` (`+1 (630) 634-9527`)
- When they click the Call button in Linda's row
- Then `window.open` is called once with `tel:+16306349527`

#### Scenario: Two different leads dial two different numbers
- Given the pre-call reminder is off on MyCRM
- When they click Call for `marcus-okafor` and then Call for `patricia-whitmore`
- Then the two `window.open` calls carry `tel:+15707744502` and `tel:+19106294095` respectively — the number follows the lead, not a constant

#### Scenario: Shared dial constant is gone from the codebase
- Given the shipped source tree
- When `src/` is searched for `GAME_DIAL_NUMBER` and for the digits `810) 379-7037`
- Then there are zero matches, while each demo lead still carries its own `agentPhone`

_Provenance:_ ISTL-7581 · `game-mode.component.spec.ts` · `game-mode-crm.component.spec.ts` · unit (constant-removal scenario: verify · source grep, 0 hits)

### Requirement: Pre-call dialog carries the number that will be dialed
When the pre-call reminder is on, Game Mode SHALL open the pre-call dialog with `dialNumber` equal to the selected lead's `agentPhone` and `leadId` equal to that lead's id, and SHALL dial exactly that number only after the dialog closes with `start: true`.

#### Scenario: Dialog payload carries the lead's phone
- Given the pre-call reminder is on
- When the trainee starts a call for `marcus-okafor`
- Then `DialogService.open` is called once with `PreCallModalComponent` and data `{ dialNumber: '+1 (570) 774-4502', leadId: 'marcus-okafor', registeredNumber: <user phone> }`, and `window.open` has not been called yet

#### Scenario: Starting from the dialog dials the same number
- Given the dialog above is open
- When it closes with `{ start: true, dontRemind: false, changeNumber: false }`
- Then `window.open` is called once with `tel:+15707744502` — the digits of the `dialNumber` the dialog received

#### Scenario: Dismissing the dialog does not dial
- Given the dialog above is open
- When it closes with no result (Esc / backdrop) or with `changeNumber: true`
- Then `window.open` is never called

#### Scenario: Don't-remind opts out and still dials
- Given the dialog above is open
- When it closes with `{ start: true, dontRemind: true, changeNumber: false }`
- Then `setPreCallReminder(false)` is called and `window.open` is called once with the lead's `tel:` URI

_Provenance:_ ISTL-7581 · `game-mode.component.spec.ts` · `game-mode-crm.component.spec.ts` · unit

### Requirement: No dial without a lead phone
Game Mode SHALL NOT open a `tel:` URI when the selected lead has no `agentPhone` digits, and SHALL open none when no lead is selected.

#### Scenario: Lead with an empty agent phone
- Given the pre-call reminder is off and a demo lead whose `agentPhone` is `''` is selected
- When the trainee clicks Call
- Then `window.open` is not called and no error is thrown

#### Scenario: Lead whose agent phone has no digits
- Given the pre-call reminder is off and a demo lead whose `agentPhone` is `'+'` (a sign with no digits) is selected
- When the trainee clicks Call
- Then `window.open` is not called

_Provenance:_ ISTL-7581 · `game-mode.component.spec.ts` · `game-mode-crm.component.spec.ts` · unit

### Requirement: A real call reaches the per-lead Game Mode agent
Dialing a demo lead from the trainee's registered number SHALL connect to that lead's Retell Game Mode persona and produce a result row for that lead.

#### Scenario: Tel handoff on the running app matches the lead
- Given the dev serve with `window.open` instrumented to record its arguments
- When Call is clicked for each of the four demo leads (reminder off)
- Then each recorded URI is `tel:` + that lead's `agentPhone` digits, and none is `tel:+18103797037`

#### Scenario: Retell result lands on the dialed lead
- Given a game-mode test user dials `marcus-okafor` from their registered number on the deployed build
- When the call ends and n8n ingests
- Then `game_mode_results` gains/updates a row for that user with `agent_id: 'marcus-okafor'` and `agent_phone` whose last 10 digits are `5707744502`, and the lead shows as scored in the UI

_Provenance:_ ISTL-7581 · verify · /game-mode + /game-mode/my-crm (window.open capture, 8/8 leads matched); Retell-result scenario is human-only and was NOT exercised before merge
