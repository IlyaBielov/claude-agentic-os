# Capability: Get Leads
> Living behavioral spec — deployed truth as of the last /dev-spec-sync.
> Requirement = SHALL statement; Scenario = Given/When/Then. Edited ONLY via /dev-spec-sync.

## Requirements

### Requirement: Guest Homepage Footer Seam Is Uniform Grey
The guest (logged-out) homepage SHALL render the footer region with the same page grey background
(`--color-bg`, `#EDEFF3`) as the rest of the page, with no white background band and no border line
at the seam between the pagination block and the footer.

#### Scenario: No white strip between pagination and footer
- Given a guest (not logged in) user on `/homepage?page=1`
- When they scroll to the bottom so the pagination block and footer are both visible
- Then the area between the pagination block and the footer copyright row is the uniform page grey
  (`#EDEFF3`) with no white horizontal band.

#### Scenario: No visible border line above the footer
- Given the same guest homepage bottom in view
- When inspecting the top edge of the footer (`.footer__layout`)
- Then there is no `#D9DBE9` (or any) border-top line rendered above the footer copyright row.

#### Scenario: Footer background matches the page background
- Given the guest homepage footer is in view
- When comparing the computed background color of the footer region against the `.homepage` background
- Then both resolve to `#EDEFF3` (`--color-bg`), i.e. they are visually identical.

_Provenance:_ ISTL-7354 · verify · `/homepage` (Homepage2, guest) @ `31169_image-20260715-132339.png` (PR #699)
