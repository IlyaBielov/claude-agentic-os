#!/usr/bin/env bash
# gb.sh — read-only view of the FE's GrowthBook feature flags, and the two asymmetries that bite.
#
# WHY this exists: dozens of flags gate what the FE actually renders, so a verify agent cannot tell
# "feature is off behind a flag" from "the change is broken" without looking. It also catches the
# failure that already shipped once — an experiment left live in GrowthBook after its last FE
# consumer was deleted keeps bucketing users and firing `Experiment Viewed` into dead data.
#
# Reconciles THREE sources:
#   1. what GrowthBook serves      → the public SDK payload (the same URL the browser fetches)
#   2. what the FE asks for        → isFeatureEnabled('x') / getFeatureValue('x', …) in src/
#   3. the delta between them      → `orphans`
#
# The SDK client key is PUBLIC by design (it ships in every browser bundle), and the endpoint is an
# unauthenticated GET — so this needs no secret and can never write. Key + host are DISCOVERED from
# the FE repo at runtime, never hardcoded: the Agentic OS stays independent of the FE sub-project,
# and a rotated key keeps working.
#
# Usage:
#   gb.sh [status]          flags GrowthBook serves + which the FE reads          (default)
#   gb.sh orphans           served-but-unread (dead exposure) + read-but-unserved (silent fallback)
#   gb.sh show <flag>       one flag's defaultValue + rules
#   gb.sh json              raw SDK payload
#   gb.sh doctor            what this script resolved, and whether each step worked
# Options:
#   --env <name>  environment file to read the key from (default: local-dev — what `/dev-serve` uses;
#                 a ticket served --local reads local). `--env prod` reads environment.ts.
set -uo pipefail

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/../lib/ws.sh"
ENVNAME="local-dev"
CMD=""
ARG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --env) ENVNAME="${2:?--env needs a name}"; shift 2 ;;
    --prod) ENVNAME="prod"; shift ;;
    -h|--help) sed -n '2,27p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) if [ -z "$CMD" ]; then CMD="$1"; else ARG="$1"; fi; shift ;;
  esac
done
CMD="${CMD:-status}"

# --- discover the Angular repo at runtime, never hardcoded (CLAUDE.md § Constraint) ---
FE="$(fe_repo)" || exit 1

# --- resolve the environment file that carries apiHost + clientKey ---
if [ "$ENVNAME" = "prod" ]; then ENVFILE="$FE/src/environments/environment.ts"
else ENVFILE="$FE/src/environments/environment.$ENVNAME.ts"; fi
[ -f "$ENVFILE" ] || {
  echo "gb: no environment file for --env $ENVNAME ($ENVFILE)" >&2
  echo "    available: $(cd "$FE/src/environments" 2>/dev/null && ls environment*.ts | sed 's/environment\.\{0,1\}//;s/\.ts//' | tr '\n' ' ')" >&2
  exit 1; }

read -r API_HOST CLIENT_KEY < <(python3 - "$ENVFILE" <<'PY'
import re,sys
s=open(sys.argv[1],encoding='utf-8').read()
def pick(k):
    m=re.search(k+r"\s*:\s*['\"]([^'\"]+)['\"]", s)
    return m.group(1) if m else ''
print(pick('apiHost') or '-', pick('clientKey') or '-')
PY
)
# python failing (or printing nothing) leaves BOTH empty, and the '-' guards below would pass
[ -n "${API_HOST:-}" ] && [ -n "${CLIENT_KEY:-}" ] || {
  echo "gb: could not parse growthBook apiHost/clientKey from $(basename "$ENVFILE") (python3 failed or printed nothing)" >&2; exit 1; }
[ "$CLIENT_KEY" != "-" ] || { echo "gb: no growthBook.clientKey in $(basename "$ENVFILE") — flags are disabled for this env" >&2; exit 1; }
[ "$API_HOST" != "-" ] || { echo "gb: no growthBook.apiHost in $(basename "$ENVFILE") — nothing to query" >&2; exit 1; }

PAYLOAD="$(mktemp)"; trap 'rm -f "$PAYLOAD"' EXIT
# no -f: the status code itself is the verdict (curl prints 000 when nothing answered)
HTTP="$(curl -sS --max-time 12 -o "$PAYLOAD" -w '%{http_code}' "$API_HOST/api/features/$CLIENT_KEY" 2>/dev/null)"
HTTP="${HTTP:-000}"

if [ "$CMD" = "doctor" ]; then
  echo "GrowthBook — resolved config"
  echo "  FE repo      $FE"
  echo "  env file     $(basename "$ENVFILE")   (--env $ENVNAME)"
  echo "  apiHost      $API_HOST"
  echo "  clientKey    $CLIENT_KEY   (public — ships in the browser bundle)"
  if [ "$HTTP" = "200" ]; then echo "  🟢 SDK payload  HTTP 200, $(wc -c <"$PAYLOAD") bytes"
  else echo "  🟤 SDK payload  HTTP $HTTP — offline or key rejected; every flag falls back to its FE default"; fi
  exit 0
fi

if [ "$HTTP" != "200" ]; then
  echo "🟤 GrowthBook unreachable (HTTP $HTTP) — treat every flag as its FE fallback value."
  echo "   Checked $API_HOST/api/features/$CLIENT_KEY  ·  gb.sh doctor for details"
  exit 0
fi
[ "$CMD" = "json" ] && { cat "$PAYLOAD"; exit 0; }

python3 - "$PAYLOAD" "$CMD" "$ARG" "$ENVNAME" "$FE" <<'PY'
import json,re,sys
from pathlib import Path
payload,cmd,arg,envname,fe=sys.argv[1:6]
d=json.load(open(payload))
feats=d.get('features') or {}
exps={e.get('key') for e in (d.get('experiments') or []) if isinstance(e,dict)}

# --- read the FE source once ---
src=Path(fe)/'src'
files={}
for pat in ('*.ts','*.html'):
    for f in src.rglob(pat):
        try: files[f]=f.read_text(encoding='utf-8',errors='replace')
        except OSError: pass

RE_READ=re.compile(r"(?:isFeatureEnabled|getFeatureValue)\(\s*'([^']+)'")
RE_SIG =re.compile(r"this\.(\w+)\.set\(\s*flags\['([^']+)'\]")

# The GrowthBook service is the file that both reads flags AND fans them into signals.
service=next((f for f,t in files.items() if RE_READ.search(t) and RE_SIG.search(t)), None)

flag2sig={}
if service:
    for sig,key in RE_SIG.findall(files[service]): flag2sig[key]=sig

# A read inside the service proves nothing — the signal it fills may have no consumer.
# So "live" means: read OUTSIDE the service, or its signal referenced outside the service.
reads=set(); direct=set()
for f,t in files.items():
    ks=set(RE_READ.findall(t))
    reads|=ks
    if f!=service: direct|=ks
outside='\n'.join(t for f,t in files.items() if f!=service)

# A signal can reach a component indirectly (`modeLabel = computed(() => this.modeNaming() …)`),
# so walk the service's own member graph to a fixpoint instead of stopping at one hop.
# Limitation: edges are read from each member's declaration statement, so a signal used ONLY
# deep inside a multi-statement method body can still read as unconsumed — verify before deleting.
members, edges = set(), {}
if service:
    txt=files[service]; lines=txt.split('\n')
    RE_DECL=re.compile(r'^\s*(?:readonly\s+|private\s+|public\s+)*(\w+)\s*=')
    for i,ln in enumerate(lines):
        m=RE_DECL.match(ln)
        if not m: continue
        name=m.group(1); members.add(name)
        stmt, depth = '', 0                      # join lines until parens balance
        for l in lines[i:i+40]:
            stmt+=l+'\n'; depth+=l.count('(')-l.count(')')
            if depth<=0 and l.rstrip().endswith((';','}')): break
        edges[name]={n for n in re.findall(r'this\.(\w+)', stmt) if n!=name}

# \bname\b matches exactly when name is a whole \w+ token, so one token set replaces a scan per member
tokens=set(re.findall(r'\w+', outside))
reach=members & tokens
changed=True
while changed:                                    # fixpoint: reachable members pull in their deps
    changed=False
    for m in list(reach):
        for dep in edges.get(m,()):
            if dep in members and dep not in reach: reach.add(dep); changed=True
live=direct | {k for k,sig in flag2sig.items() if sig in reach}

def val(v):
    s=json.dumps(v) if not isinstance(v,str) else v
    return (s[:22]+'…') if len(s)>23 else s

if cmd=='show':
    if not arg: print("gb: show needs a flag key"); sys.exit(1)
    f=feats.get(arg)
    if f is None:
        print(f"🟤 '{arg}' is NOT served by GrowthBook ({envname}) — the FE always gets its fallback.")
        print("   read in FE: "+("yes" if arg in reads else "no"))
        sys.stdout.flush()
        sys.exit(0)
    print(f"{arg}   (env {envname})")
    print(f"  defaultValue : {json.dumps(f.get('defaultValue'))}")
    sig=flag2sig.get(arg)
    if arg in direct:            who='yes — read directly by a component/service'
    elif arg in live:            who=f'yes — via signal `{sig}`'
    elif arg in reads:           who=f'NO — the GrowthBook service fills `{sig}`, but nothing reads it'
    else:                        who='NO — no FE code mentions it'
    print(f"  consumed     : {who}")
    rules=f.get('rules') or []
    print(f"  rules        : {len(rules)}")
    for i,r in enumerate(rules,1):
        kind='experiment' if ('variations' in r or 'coverage' in r) else 'force'
        print(f"    {i}. {kind}  {json.dumps({k:v for k,v in r.items() if k in ('condition','coverage','force','hashAttribute','variations','weights')})[:160]}")
    sys.exit(0)

served=set(feats)
# dead = GrowthBook serves it, but nothing downstream consumes it. A read inside the
# GrowthBook service alone does NOT count: it fills a signal no component ever reads.
dead   = sorted(served - live)
missing= sorted(reads - served)     # FE reads it, GrowthBook never serves it

if cmd=='orphans':
    print(f"GrowthBook ↔ FE reconciliation  (env {envname})\n")
    if dead:
        print(f"🟠 served but NO FE consumer — {len(dead)}")
        print("   GrowthBook keeps bucketing and firing `Experiment Viewed` into data nothing reads.")
        for k in dead:
            sig=flag2sig.get(k)
            why=f"signal `{sig}` has no reader" if k in reads and sig else "no FE code mentions it"
            print(f"     {k:<26} {why}{'   ⚠ live experiment' if k in exps else ''}")
    else:
        print("🟢 every served flag has an FE consumer")
    print()
    if missing:
        print(f"🟠 read by the FE but NOT served — {len(missing)}")
        print("   These silently fall back to the FE default on every load.")
        for k in missing: print(f"     {k}")
    else:
        print("🟢 every flag the FE reads is served")
    sys.exit(0)

# status (default)
print(f"GrowthBook  ·  env {envname}  ·  {len(feats)} flags served, {len(exps)} experiments\n")
w=max((len(k) for k in feats), default=10)
for k in sorted(feats):
    f=feats[k]; rules=len(f.get('rules') or [])
    mark='🟢' if k in live else '🟠'
    tail=[]
    if rules: tail.append(f"{rules} rule{'s' if rules>1 else ''}")
    if k in exps: tail.append("experiment")
    if k not in live:
        tail.append("NO consumer" + (f" (signal `{flag2sig[k]}` unread)" if k in reads and k in flag2sig else ""))
    print(f"  {mark} {k.ljust(w)}  default={val(f.get('defaultValue')).ljust(8)}  {' · '.join(tail)}")
print()
if dead or missing:
    print(f"⚠ {len(dead)} served without a consumer · {len(missing)} read but unserved → gb.sh orphans")
else:
    print("🟢 GrowthBook and the FE agree on every flag")
PY
