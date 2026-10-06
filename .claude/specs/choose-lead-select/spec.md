# Capability: Choose-lead select
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

One UI construct — `mat-select` + `cdk-virtual-scroll-viewport` + store-backed selection — instantiated in two feature folders: Lead Refund (`pages/issue-create`) and Closer Program contract configuration (`pages/closer-program`). Both hosts carry the same contract, so it is specified once here.

## Requirements

### Requirement: Selected lead label survives virtual-scroll unload
The choose-lead select SHALL display the selected order's name and location/price from the store whenever an order is selected, regardless of whether that order's option row is currently rendered by the virtual scroll.

#### Scenario: Lead Refund — selected order beyond the render window
- Given the Lead Refund choose-lead has 13 eligible orders loaded and the order at index 11 is selected
- When the select panel is closed (its row is not rendered)
- Then the combobox shows that order's name and "city, state $price", not the placeholder

#### Scenario: Closer Program — selected order beyond the render window
- Given the Closer Program choose-lead has 13 eligible orders, `order_id` control set to the id at index 11 and the store's `selectedOrder` set to it
- When the panel is closed
- Then the combobox shows that order's name and location/price, not the "Select lead..." placeholder

#### Scenario: No selection renders the placeholder and no anchor
- Given eligible orders are loaded and nothing is selected
- When the component renders
- Then the combobox shows the placeholder and no `issue-create-choose-lead-selected-anchor` option exists

_Provenance:_ ISTL-7629 · `issue-create-choose-lead.component.spec.ts` · `closer-program-choose-lead.component.spec.ts` · unit

### Requirement: Reopen scrolls to the selected lead
The choose-lead select SHALL, on each panel open, measure the viewport and scroll it to the selected order's index in the eligible list (index 0 when nothing is selected).

#### Scenario: Reopen with a selection at index 11
- Given 13 eligible orders and the order at index 11 selected
- When the panel opens
- Then the viewport's `checkViewportSize` is called and `scrollToIndex` is called with 11

#### Scenario: Open with no selection
- Given eligible orders loaded and no selection
- When the panel opens
- Then `scrollToIndex` is called with 0

#### Scenario: Closer Program reopen with a selection at index 11
- Given the Closer Program choose-lead with 13 eligible orders and index 11 selected
- When the panel opens
- Then `scrollToIndex` is called with 11

_Provenance:_ ISTL-7629 · `issue-create-choose-lead.component.spec.ts` · `closer-program-choose-lead.component.spec.ts` · unit

### Requirement: Selected lead index derivation
The orders state SHALL expose `selectedOrderIndex`, the position of the selected order within `eligibleOrders`, or -1 when nothing is selected.

#### Scenario: Selected order present in the list
- Given 13 orders loaded and the 12th (index 11) selected
- When `selectedOrderIndex` is read
- Then it is 11

#### Scenario: Nothing selected
- Given orders loaded and `selectedOrder` null
- When `selectedOrderIndex` is read
- Then it is -1

#### Scenario: Selected order pinned because absent from the list
- Given the selected order is not in `orders` (so `eligibleOrders` pins it first)
- When `selectedOrderIndex` is read
- Then it is 0

#### Scenario: Closer Program store derives the same index
- Given the Closer Program store with 13 orders and index 11 selected
- When `selectedOrderIndex` is read
- Then it is 11

_Provenance:_ ISTL-7629 · `orders.feature.spec.ts` · `closer-program.store.spec.ts` · unit

### Requirement: Search keeps the current list until results arrive
The orders state SHALL keep `orders` unchanged (not clear it to `[]`) while a search request is in flight, resetting `ordersCurrentPage`/`ordersTotalItems` and setting `ordersLoading`, and replace all three when the response arrives. `ordersCurrentPage`/`ordersTotalItems` are reset — not left at their pre-search values — at search start, so a scroll-triggered `loadOrders()` that manages to fire during or after the request cannot page forward against the stale, pre-search unfiltered cursor.

#### Scenario: Search in flight (Lead Refund store)
- Given 13 orders loaded (page 2, total 13) and `getAll` returns a not-yet-emitted stream
- When `searchOrders('lau')` is called
- Then `orders()` still has 13 items, `ordersCurrentPage()` is 1, `ordersTotalItems()` is 0 and `ordersLoading()` is true, and `getAll` was called once with page 1, `for_refund: true`, search `'lau'`

#### Scenario: Search response replaces the list
- Given a search in flight
- When the response arrives with 1 doc and `totalDocs` 1
- Then `orders()` is that 1 doc, `ordersCurrentPage()` is 2, `ordersTotalItems()` is 1 and `ordersLoading()` is false

#### Scenario: Search error keeps the previous list
- Given 13 orders loaded
- When `searchOrders` fails
- Then `orders()` still has 13 items and `ordersLoading()` is false

#### Scenario: Search in flight (Closer Program store)
- Given the Closer Program store with 13 orders and `getEligibleOrders` not yet emitted
- When `searchOrders('lau')` is called
- Then `orders()` still has 13 items, `ordersCurrentPage()` is 1, `ordersTotalItems()` is 0 and `ordersLoading()` is true, and `getEligibleOrders` was called once with `'lau'`, page 1

#### Scenario: Search response replaces the list (Closer Program store)
- Given a search in flight (Closer Program store)
- When the response arrives with 1 item and `totalDocs` 1
- Then `orders()` is that 1 item, `ordersCurrentPage()` is 2, `ordersTotalItems()` is 1 and `ordersLoading()` is false

#### Scenario: Search error keeps the previous list (Closer Program store)
- Given 13 orders loaded (Closer Program store)
- When `searchOrders` fails
- Then `orders()` still has 13 items and `ordersLoading()` is false

_Provenance:_ ISTL-7629 · `orders.feature.spec.ts` · `closer-program.store.spec.ts` · unit

### Requirement: Selected lead label persists across a search round-trip
The choose-lead select SHALL keep showing the selected order after the option set is rebuilt by a search round-trip (including the auto-clear that follows panel close).

#### Scenario: Option set rebuilt after search clears
- Given 13 eligible orders with index 11 selected and shown in the trigger
- When a search round-trip completes and replaces `orders` with the same 13 orders
- Then the combobox still shows the selected order's label and `selectedOrder()` is unchanged

_Provenance:_ ISTL-7629 · `issue-create-choose-lead.component.spec.ts` · unit

### Requirement: Selection at a low list position survives at runtime
The Lead Refund choose-lead SHALL keep a lead selected at position ≥10 displayed after the panel closes, and on reopen show it checked and scrolled into view.

#### Scenario: Select position 11 by scrolling
- Given Create Ticket → Lead Refund with 13 eligible orders (route-mocked)
- When the user opens the select, scrolls to position 11 and clicks it
- Then the field shows that lead's label after the panel closes; on reopen its row is visible and marked selected

#### Scenario: Select via search then wait for the auto-clear
- Given the same list
- When the user types a term matching position 11, selects the result, and waits more than 500 ms after the panel closes
- Then the field still shows that lead's label

_Provenance:_ ISTL-7629 · `choose-lead-select.spec.ts` · e2e

### Requirement: Refund ticket carries the selected lead
The Lead Refund submission SHALL send `entity_name: 'orders'`, `is_refund: true` and `entity_id` equal to the selected order's id.

#### Scenario: Submit after selecting position 11
- Given position 11 selected, a refund reason and a description filled
- When the user submits (POST intercepted, not forwarded)
- Then the request body has `entity_name: 'orders'`, `is_refund: true` and `entity_id` = the selected id

_Provenance:_ ISTL-7629 · `choose-lead-select.spec.ts` · e2e

### Requirement: Trigger fidelity and keyboard behavior
The choose-lead select SHALL render the selected label on one line in the row's typography, show no duplicate or ghost option for the selected order, and keep arrow-key navigation landing on visible rows after reopen.

#### Scenario: Visual and keyboard pass
- Given position 11 selected
- When the panel is reopened and ArrowUp/ArrowDown are pressed
- Then the label is single-line (name bold, meta muted), exactly one visible option is marked selected, and the active option moves to the neighbors of row 11

_Provenance:_ ISTL-7629 · verify · Create Ticket → Lead Refund → Choose a lead (judgment-only)

### Requirement: Keyboard navigation never lands on the hidden selected-order anchor
The choose-lead select's hidden selected-order anchor option SHALL never become the keyboard-active option — arrow-key/Home/End traversal inside an open panel SHALL always land on a real, visible option instead. Material's own `_skipPredicate` only skips disabled options while the panel is CLOSED, so the always-present hidden anchor could otherwise become `aria-activedescendant` with nothing visible or announced once the real row unloads; the component replaces that predicate through `MatSelect._keyManager.skipPredicate(...)`, a public CDK API.

#### Scenario: End key skips the anchor once the selected row scrolls back out of view
- Given the Lead Refund choose-lead with 50 eligible orders and the order at index 11 selected, reopened (so row 11 is briefly rendered) then scrolled back to the top (so row 11 unloads and the hidden anchor is the sole match again)
- When End is pressed
- Then `aria-activedescendant` resolves to a visible, non-anchor option

_Provenance:_ ISTL-7629 · `choose-lead-select.spec.ts` · e2e

### Requirement: Closer Program parity at runtime
The Closer Program choose-lead SHALL exhibit the same selection persistence and reopen behavior as the Lead Refund choose-lead.

#### Scenario: Position 11 in Closer Program submission form
- Given the Closer Program submission form with ≥11 eligible orders
- When the user selects position 11 and reopens
- Then the field keeps the label and the row is checked and scrolled into view

_Provenance:_ ISTL-7629 · verify · Closer Program → contract configuration → Lead (judgment-only)
