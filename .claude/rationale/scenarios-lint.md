
## L-031
ISTL-7711 (2026-10-19): the MODIFIED block "Elements pinned to the bars ride with them" carried only the new scenario; spec-sync replaces a block by name, so 4 living scenarios of ISTL-7767 would have been deleted. The reviewer caught it, not the lint. The lint now fails a MODIFIED block that neither restates each living scenario verbatim nor names it in _Was:_; the planner.md prose that asked for it was removed (−201 B). First run also flagged ISTL-7706:70 and ISTL-7708:75.
