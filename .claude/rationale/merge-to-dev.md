
## L-030
ISTL-7711 (2026-10-19, extends L-003): PR #937 conflicted on subscription2-edit-summary.component.html. L-003 flagged it as a --take-dev candidate, but the --take-feature option did not say the feature side calls onSwipe(), which dev had removed from the .ts. The user picked feature, the merged tree went red and was rebuilt (~6 min). report_categories now names, for a *.component.html CONTENT conflict, every bare call the feature side adds that dev's .ts of the same component does not contain.
