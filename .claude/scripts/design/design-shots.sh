#!/usr/bin/env bash
# design-shots.sh <KEY> before|after|marks [--only id,id] [--force] — the /dev-design camera.
# Logic and the WHY live in design-shots.py (same folder); this is the front door. Plain foreground call, never
# run_in_background. Last stdout line = the verdict: READY: · SKIP: · ERROR:.
set -euo pipefail
exec python3 -I "$(dirname "${BASH_SOURCE[0]}")/design-shots.py" "$@"
