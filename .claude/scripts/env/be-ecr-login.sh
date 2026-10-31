#!/usr/bin/env bash
# be-ecr-login.sh — authenticate the local Docker daemon to the monorepo's private AWS ECR registry
# so `docker compose up` can PULL the `*-service:dev-latest` images. Without this the monorepo pull
# 403s (unauthenticated) and the whole :3001 stack fails to start — the exact gap that left the
# monorepo down (be-serve's `npm start` never logs in before compose-up).
#
# Idempotent: an ECR docker login is just a ~12h token written to ~/.docker/config.json. Reads the
# registry/region from the monorepo's own dev/services.config.json (single source of truth) so it never
# drifts from what compose pulls.
#
# Cached: every be-serve --mono calls this, but the token lasts ~12 h, so a successful login stamps
# ${XDG_RUNTIME_DIR:-/tmp}/istl-cache/ecr-login ("<epoch> <registry>"). A stamp < 11 h old for the SAME
# registry — and that registry still present in ~/.docker/config.json (a `docker logout` invalidates it)
# — skips both `aws sts` and the docker login. `--force` (or ISTL_ECR_FORCE=1, which passes through
# be-serve.sh untouched) bypasses the stamp: the fix when compose still 403s / "no basic auth
# credentials" on pull because the token was revoked early.
#
# Usage:  bash .claude/scripts/env/be-ecr-login.sh [--force]  # login (auto-detects registry + region)
#         AWS_PROFILE=developer bash .claude/scripts/env/be-ecr-login.sh
#
# Exit codes:  0 logged in (or cached) · 1 docker login failed · 2 misconfig (no aws/docker/registry) ·
# 3 SSO expired (NEEDS-DECISION: the caller must have the human run `aws sso login` — an
# interactive/browser step we never spawn).
set -euo pipefail

BE_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=/dev/null
. "$BE_LIB_DIR/be-lib.sh"

FORCE="${ISTL_ECR_FORCE:-0}"
for _a in "$@"; do
  case "$_a" in
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,25p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "be-ecr-login.sh: unknown argument '$_a' (only --force)" >&2; exit 2 ;;
  esac
done
STAMP="${XDG_RUNTIME_DIR:-/tmp}/istl-cache/ecr-login"
STAMP_TTL=$(( 11 * 3600 ))                    # the ECR token lasts ~12 h; keep an hour of margin
RETRY_CMD="bash .claude/scripts/env/be-ecr-login.sh --force && bash .claude/scripts/env/be-serve.sh --mono"

AWS_PROFILE_EFF="${AWS_PROFILE:-developer}"   # matches ~/.aws/config [profile developer] (SSO)
CONFIG_JSON="$MONO_DIR/dev/services.config.json"

# ── Preconditions ────────────────────────────────────────────────────────────────────────────
command -v aws    >/dev/null 2>&1 || { echo "🟤 ECR login: aws CLI not found — install it — skipped" >&2; exit 2; }
docker_up                          || { echo "🟤 ECR login: docker daemon not reachable — start Docker — skipped" >&2; exit 2; }
[ -f "$CONFIG_JSON" ]              || { echo "🟤 ECR login: $CONFIG_JSON missing — cannot read registry — skipped" >&2; exit 2; }

# Registry + region come from the monorepo config (node — jq isn't guaranteed on this box).
REGISTRY="$(node -e 'const c=require(process.argv[1]);process.stdout.write(c.ecr&&c.ecr.registry||"")' "$CONFIG_JSON" 2>/dev/null || true)"
[ -n "$REGISTRY" ] || { echo "🟤 ECR login: ecr.registry not set in services.config.json — skipped" >&2; exit 2; }
# 766342288637.dkr.ecr.<region>.amazonaws.com → <region> (fallback to the profile/env region).
REGION="$(printf '%s' "$REGISTRY" | sed -n 's/.*\.ecr\.\(.*\)\.amazonaws\.com.*/\1/p')"
REGION="${REGION:-${AWS_REGION:-${AWS_DEFAULT_REGION:-us-east-1}}}"

# ── Cached login: a fresh stamp for this registry, still known to docker → nothing to do ────────────
if [ "$FORCE" != 1 ] && [ -s "$STAMP" ]; then
  read -r _st_at _st_reg < "$STAMP" || true
  _now=$(date +%s)
  if [[ "${_st_at:-}" =~ ^[0-9]+$ ]] && [ "${_st_reg:-}" = "$REGISTRY" ] && (( _now - _st_at < STAMP_TTL )) \
     && { [ ! -f "$HOME/.docker/config.json" ] || grep -qF "$REGISTRY" "$HOME/.docker/config.json"; }; then
    _age=$(( (_now - _st_at) / 60 ))
    echo "🟢 ECR login: cached ($(( _age / 60 ))h $(( _age % 60 ))m old, token ~12h) — $REGISTRY"
    echo "    a pull still 403s / 'no basic auth credentials' in the mono log → $RETRY_CMD"
    exit 0
  fi
fi

# ── SSO session freshness — fail with an ACTIONABLE message, never hang on a browser prompt ──────
if ! aws sts get-caller-identity --profile "$AWS_PROFILE_EFF" >/dev/null 2>&1; then
  echo "🟠 ECR login: AWS SSO session for profile '$AWS_PROFILE_EFF' is expired or missing." >&2
  echo "    Run this yourself (opens a browser), then re-run be-serve:" >&2
  echo "      ! aws sso login --profile $AWS_PROFILE_EFF" >&2
  exit 3
fi

# ── Login: get-login-password → docker login (password on stdin, never in argv/history) ──────────
echo "→ ECR login: $REGISTRY ($REGION, profile $AWS_PROFILE_EFF)"
if aws ecr get-login-password --region "$REGION" --profile "$AWS_PROFILE_EFF" \
     | docker login --username AWS --password-stdin "$REGISTRY" >/dev/null; then
  mkdir -p "${STAMP%/*}" 2>/dev/null && printf '%s %s\n' "$(date +%s)" "$REGISTRY" > "$STAMP.tmp.$$" \
    && mv -f "$STAMP.tmp.$$" "$STAMP" 2>/dev/null || rm -f "$STAMP.tmp.$$"
  echo "🟢 ECR login: authenticated to $REGISTRY (token ~12h, cached for 11h)"
else
  rm -f "$STAMP"
  echo "🔴 ECR login: docker login failed — retry: $RETRY_CMD" >&2
  exit 1
fi
