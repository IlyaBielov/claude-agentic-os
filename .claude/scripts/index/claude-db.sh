#!/usr/bin/env bash
# claude-db.sh — query the FE project index (.claude/project.db). The agents' cheap alternative to
# grepping + reading files for structural questions. The index describes origin/main — the base every
# ticket is cut from; a ticket's OWN changes are not in it (grep the worktree, or build a per-tree index:
# claude-reseed.sh --repo <worktree>, then CLAUDE_DB=<that db> claude-db.sh …). Prints a freshness
# banner (⚠ STALE when origin/main moved past the indexed SHA). An INDEX → verify file:line before editing.
#
# Usage (a <term> may be an alternation: 'a|b' or 'a\|b'):
#   claude-db.sh                      # index stats + freshness
#   claude-db.sh find <term>          # fuzzy search over every exported symbol (exact name first)
#   claude-db.sh component <name|sel> # file:line + injects / imports / template tags + who renders it + its routes
#   claude-db.sh service <name>       # file:line + what it injects + who injects it + its HTTP calls
#   claude-db.sh uses <Symbol|sel>    # reverse deps: who injects / imports / renders it in a template / routes to it
#   claude-db.sh route <url|fragment> # '/leads/42' → the route that matches it; 'leads' → routes containing it
#   claude-db.sh endpoints [substr]   # FE-side HTTP calls (method · environment base · resolved path · caller)
#   claude-db.sh be-stats             # BE (live-OpenAPI) index: per-service endpoint/schema counts + freshness
#   claude-db.sh be-endpoints [substr]# BE endpoints the backend actually EXPOSES (method/path/service)
#   claude-db.sh be-schema <name>     # a BE DTO/schema's fields (+ which service)
#   claude-db.sh be-trace <path|op>   # an endpoint's FULL shape: method/path + request DTO fields + response DTO fields
#   claude-db.sh contract [--drift]   # FE v2 calls ↔ BE endpoints; --drift = only v2 calls with NO BE match
#   claude-db.sh path <A> <B> [--rel renders,template,injects,imports] [--max 6]
#                                     # the shortest chain of edges A → B (else B → A, marked), each edge with
#                                     #   its file; A / B = a class, a selector or a route URL ('/leads/42')
#   claude-db.sh precedent "<text>" [--k 5]  # past tickets / lessons like this text
#   claude-db.sh precedent --key <KEY>        #   … like that ticket's title + description + AC (itself excluded)
#   claude-db.sh precedent --files <KEY> [--k 5]            # what broke before in the files plan.md § Кроки names
#                                             #   (fix items, blocking findings, FAILED cases, returns from QA) —
#                                             #   /dev-implement and /dev-review hand it to the implementer / reviewer
#   claude-db.sh precedent --zone <KEY> [--returns] [--k 5] # … in the ticket's zone before there is a plan (the
#                                             #   nearest past tickets) — /dev-plan hands it to the planner, and with
#                                             #   --returns (only QA's returns, ≤ 3) to the QA-case author
#   claude-db.sh precedent-index              # rebuild .claude/precedent.db (FTS5; a query rebuilds it by itself
#                                             #   when history/ moved) — lib/precedent.py has the WHY
#   claude-db.sh sql "<SELECT ...>"   # raw read-only SQL; tables: components services pipes directives guards
#                                     #   interceptors interfaces enums stores exports routes api_endpoints edges
#                                     #   (+ views symbols, pages); edges.rel ∈ injects|imports|template|renders
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="${SCRIPT_DIR%/.claude/scripts/index}"
# precedent lives in its own db (lib/precedent.py) — answered before project.db is even looked for
case "${1:-}" in
  precedent)
    shift
    if [ "${1:-}" = "--key" ]; then shift; exec python3 -I "$SCRIPT_DIR/../lib/precedent.py" key "$@"; fi
    case "${1:-}" in --files|--zone) exec python3 -I "$SCRIPT_DIR/../lib/precedent.py" defects "$@" ;; esac
    exec python3 -I "$SCRIPT_DIR/../lib/precedent.py" query "$@" ;;
  precedent-index) exec python3 -I "$SCRIPT_DIR/../lib/precedent.py" index ;;
esac
DB="${CLAUDE_DB:-$ROOT/.claude/project.db}"
command -v sqlite3 >/dev/null 2>&1 || { echo "claude-db: sqlite3 not installed" >&2; exit 1; }
[ -f "$DB" ] || { echo "claude-db: no index at $DB — run  bash .claude/scripts/index/claude-reseed.sh" >&2; exit 1; }

# plain rows (~2.5× fewer tokens than -box); an empty result SAYS so — silence reads like "nothing uses it"
q() { local out; out=$(sqlite3 -readonly -header -separator ' | ' "$DB" "$1"); if [ -n "$out" ]; then printf '%s\n' "$out"; else echo "(0 rows)"; fi; }
qs(){ sqlite3 -readonly "$DB" "$1"; }

banner() {
  local sy='?' fc='?' sc='?' last='' fe='' tree='' head warn="" k v
  while IFS=$'\t' read -r k v; do
    case "$k" in synced_at) sy=$v;; file_count) fc=$v;; symbol_count) sc=$v;; fe_head_sha) last=$v;; fe_root) fe=$v;; tree) tree=$v;; esac
  done < <(sqlite3 -readonly -separator $'\t' "$DB" "SELECT key, value FROM meta WHERE key IN
             ('synced_at','file_count','symbol_count','fe_head_sha','fe_root','tree')" 2>/dev/null || true)
  if [ -n "$fe" ] && [ -d "$fe" ]; then
    # shared index → compare with origin/main (a tree that never moves always equals itself); a per-tree
    # index → with that tree's HEAD. Local refs only: no network in a read path.
    if [ "$tree" = "as-is" ]; then head=$(git -C "$fe" rev-parse HEAD 2>/dev/null || echo '')
    else head=$(git -C "$fe" rev-parse origin/main 2>/dev/null || echo ''); fi
    [ -n "$head" ] && [ "$head" != "$last" ] && warn="  ⚠ STALE: ${tree:-origin/main} ${head:0:8} ≠ indexed ${last:0:8} — run claude-reseed.sh"
  fi
  echo "# ${tree:-origin/main} · $fc files · $sc symbols · synced $sy${warn}"
}

cmd="${1:-stats}"; arg="${2:-}"; RAW="${2:-}"
arg=${arg//\\|/|}                                   # grep-style 'a\|b' → 'a|b'
sq=${arg//\'/\'\'}                                  # SQL-literal-safe copy of the argument
IFS='|' read -r -a ALTS <<<"$sq"                    # alternation parts
inlist() { local o="" x; for x in "${ALTS[@]}"; do x="${x#"${x%%[![:space:]]*}"}"; x="${x%"${x##*[![:space:]]}"}"; [ -n "$x" ] && o+="${o:+,}'$x'"; done; echo "${o:-''}"; }
likeany() { local col=$1 o="" x; for x in "${ALTS[@]}"; do x="${x#"${x%%[![:space:]]*}"}"; x="${x%"${x##*[![:space:]]}"}"; [ -n "$x" ] && o+="${o:+ OR }$col LIKE '%$x%'"; done; echo "(${o:-0})"; }
ftsq() { local o="" x; for x in "${ALTS[@]}"; do x="${x#"${x%%[![:space:]]*}"}"; x="${x%"${x##*[![:space:]]}"}"; [ -n "$x" ] && o+="${o:+ OR }\"${x//\"/\"\"}\"*"; done; echo "$o"; }
# a selector (app-card-empty) or an attribute selector resolves to the component/directive NAME
names() { qs "SELECT name FROM components WHERE name IN ($(inlist)) OR selector IN ($(inlist))
             UNION SELECT name FROM directives WHERE name IN ($(inlist)) OR selector IN ($(inlist))
             UNION SELECT name FROM pipes WHERE name IN ($(inlist)) OR pipe_name IN ($(inlist))
             UNION SELECT name FROM symbols WHERE name IN ($(inlist))"; }
nlist() { local o="" n; while IFS= read -r n; do [ -n "$n" ] && o+="${o:+,}'$n'"; done; echo "${o:-$(inlist)}"; }   # stdin = names

case "$cmd" in
  stats|"")
    banner
    q "SELECT 'components' k, COUNT(*) n FROM components
       UNION ALL SELECT 'services', COUNT(*) FROM services
       UNION ALL SELECT 'stores', COUNT(*) FROM stores
       UNION ALL SELECT 'pipes', COUNT(*) FROM pipes
       UNION ALL SELECT 'directives', COUNT(*) FROM directives
       UNION ALL SELECT 'guards', COUNT(*) FROM guards
       UNION ALL SELECT 'interceptors', COUNT(*) FROM interceptors
       UNION ALL SELECT 'interfaces+enums', (SELECT COUNT(*) FROM interfaces)+(SELECT COUNT(*) FROM enums)
       UNION ALL SELECT 'exports (fn/const/type/class/module)', COUNT(*) FROM exports
       UNION ALL SELECT 'routes (with full URL)', COUNT(*) || ' (' || SUM(full_path IS NOT NULL) || ')' FROM routes
       UNION ALL SELECT 'api_endpoints', COUNT(*) FROM api_endpoints
       UNION ALL SELECT 'edges ' || rel, COUNT(*) FROM edges GROUP BY rel;" ;;
  find)
    [ -n "$arg" ] || { echo "usage: claude-db.sh find <term>"; exit 2; }
    banner
    q "SELECT name, kind, file FROM symbols_fts WHERE symbols_fts MATCH '$(ftsq)'
       ORDER BY (name IN ($(inlist))) DESC, rank LIMIT 40;" ;;
  component|comp)
    [ -n "$arg" ] || { echo "usage: claude-db.sh component <name|selector>"; exit 2; }
    banner
    # exact name/selector wins; otherwise substring. Details only for ONE match — a fuzzy term would
    # otherwise mix several components' edges into one answer.
    W="name IN ($(inlist)) OR selector IN ($(inlist))"
    C=$(qs "SELECT COUNT(*) FROM components WHERE $W")
    [ "$C" = 0 ] && { W="$(likeany name) OR $(likeany selector)"; C=$(qs "SELECT COUNT(*) FROM components WHERE $W"); }
    q "SELECT name, selector, layer, file, line FROM components WHERE $W ORDER BY name LIMIT 20;"
    # details for each exact hit (≤3) — a name can exist twice, so every edge is tied to its FILE
    if [ "$C" -le 3 ]; then
      while IFS='|' read -r N F; do
        echo "== $N · $F"
        echo "-- injects --";  qs "SELECT COALESCE(group_concat(dst, ', '), '(none)') FROM edges WHERE src='$N' AND file='$F' AND rel='injects';"
        echo "-- imports --";  qs "SELECT COALESCE(group_concat(dst, ', '), '(none)') FROM edges WHERE src='$N' AND file='$F' AND rel='imports';"
        echo "-- renders in its template --"; qs "SELECT COALESCE(group_concat(dst, ', '), '(none)') FROM edges WHERE src='$N' AND file='$F' AND rel='template';"
        echo "-- used by --"
        q "SELECT src AS used_by, rel, file FROM edges WHERE dst='$N' AND (dst_file='$F' OR dst_file IS NULL) AND rel IN ('imports','template') ORDER BY rel, src LIMIT 80;"
        echo "-- routes --"
        q "SELECT DISTINCT e.src AS url, e.file FROM edges e WHERE e.rel='renders' AND e.dst='$N' AND (e.dst_file='$F' OR e.dst_file IS NULL) ORDER BY 1 LIMIT 20;"
      done < <(qs "SELECT name, file FROM components WHERE $W ORDER BY name LIMIT 3")
    fi ;;
  service|svc)
    [ -n "$arg" ] || { echo "usage: claude-db.sh service <name>"; exit 2; }
    banner
    W="name IN ($(inlist))"
    C=$(qs "SELECT COUNT(*) FROM services WHERE $W")
    [ "$C" = 0 ] && { W="$(likeany name)"; C=$(qs "SELECT COUNT(*) FROM services WHERE $W"); }
    q "SELECT name, provided_in, layer, file, line FROM services WHERE $W ORDER BY name LIMIT 20;"
    if [ "$C" = 1 ]; then
      N=$(qs "SELECT name FROM services WHERE $W")
      echo "-- injects --";     qs "SELECT COALESCE(group_concat(dst, ', '), '(none)') FROM edges WHERE src='$N' AND rel='injects';"
      echo "-- injected by --"; q "SELECT src AS injected_by, src_kind, file FROM edges WHERE dst='$N' AND rel='injects' ORDER BY src LIMIT 80;"
      echo "-- http calls --";  q "SELECT method, base, path, line FROM api_endpoints WHERE service='$N' LIMIT 60;"
    fi ;;
  uses|impact)
    [ -n "$arg" ] || { echo "usage: claude-db.sh uses <Symbol|selector>"; exit 2; }
    banner
    NM=$(names)
    L=$(nlist <<<"$NM")
    C=$(qs "SELECT COUNT(*) FROM edges WHERE dst IN ($L)")
    if [ -z "$NM" ] && [ "$C" = 0 ]; then
      # not an indexed symbol — a class method never is: show its call sites on origin/main by text
      # instead of claiming nothing calls it (ISTL-7706: «getCount … nothing references it», 10 callers)
      FE=$(qs "SELECT value FROM meta WHERE key='fe_root'"); RX=$(IFS='|'; echo "${ALTS[*]}" | tr -d ' ')
      HITS=$([ -n "$FE" ] && git -C "$FE" grep -n -E "\.($RX)\(" origin/main -- 'src/**/*.ts' 2>/dev/null | grep -v '\.spec\.ts:' | head -60 || true)
      [ -n "$HITS" ] && { echo "# $L is not an indexed symbol (class methods are not) — call sites on origin/main by text; read each receiver:"; printf '%s\n' "$HITS"; exit 0; }
      echo "# $L is not declared in origin/main and nothing references it — a typo, a third-party name, or new in this ticket (grep the worktree)"; exit 0
    fi
    echo "# $C reference(s) to $L — by relation: $(qs "SELECT group_concat(rel || ' ' || n, ' · ') FROM (SELECT rel, COUNT(*) n FROM edges WHERE dst IN ($L) GROUP BY rel)")"
    # a name declared in >1 file → show which declaration each reference hits
    if [ "$(qs "SELECT COUNT(DISTINCT file) FROM symbols WHERE name IN ($L)")" -gt 1 ]; then
      q "SELECT src AS depends_on_it, src_kind, rel, file, dst_file AS points_at FROM edges WHERE dst IN ($L) ORDER BY dst_file, rel, src LIMIT 150;"
    else
      q "SELECT src AS depends_on_it, src_kind, rel, file FROM edges WHERE dst IN ($L) ORDER BY rel, src LIMIT 150;"
    fi
    [ "$C" -gt 150 ] && echo "# … first 150 shown — narrow with: sql \"SELECT … FROM edges WHERE dst IN ($L) AND file LIKE '%<area>%'\"" || true ;;
  route|routes)
    [ -n "$arg" ] || { echo "usage: claude-db.sh route <url|fragment>"; exit 2; }
    banner
    U="/${sq#/}"; U="${U%/}"; [ -z "$U" ] && U="/"
    # a concrete URL first ('/leads/42' matches '/leads/:id'); otherwise a fragment of the path
    if [ "$(qs "SELECT COUNT(*) FROM routes WHERE '$U' GLOB url_glob AND (length(full_path)-length(replace(full_path,'/','')) = length('$U')-length(replace('$U','/','')) OR full_path LIKE '%**')")" != 0 ]; then
      if [ "$(qs "SELECT COUNT(*) FROM routes WHERE '$U' GLOB url_glob AND (length(full_path)-length(replace(full_path,'/','')) = length('$U')-length(replace('$U','/','')) OR full_path LIKE '%**') AND full_path NOT LIKE '%**'")" = 0 ]; then
        echo "# no route matches $U — Angular falls through to the wildcard:"
        q "SELECT full_path, component, file, line FROM routes WHERE '$U' GLOB url_glob AND (length(full_path)-length(replace(full_path,'/','')) = length('$U')-length(replace('$U','/','')) OR full_path LIKE '%**') LIMIT 5;"
      else
        # exact match before :param match; the lazy 'loader' row of a parent is context, listed after
        q "SELECT full_path, component, loader, file, line FROM routes
           WHERE '$U' GLOB url_glob AND (length(full_path)-length(replace(full_path,'/','')) = length('$U')-length(replace('$U','/','')) OR full_path LIKE '%**') AND full_path NOT LIKE '%**'
           ORDER BY (full_path = '$U') DESC, (component = '') , length(full_path) DESC LIMIT 20;"
      fi
    else
      q "SELECT COALESCE(full_path, '?/' || path) AS url, component, loader, file, line FROM routes
         WHERE $(likeany full_path) OR $(likeany path) OR $(likeany component) ORDER BY 1 LIMIT 40;"
    fi ;;
  endpoints|api)
    banner
    if [ -n "$arg" ]; then q "SELECT method, base, path, service, file, line FROM api_endpoints WHERE $(likeany path) OR $(likeany raw) OR $(likeany service) LIMIT 80;"
    else echo "# $(qs 'SELECT COUNT(*) FROM api_endpoints') calls (first 80) — base = the environment key the path is relative to; '' = unresolved (raw)"; q "SELECT method, base, path, service, file FROM api_endpoints LIMIT 80;"; fi ;;
  be-stats)
    _besync=$(qs "SELECT value FROM meta WHERE key='be_synced_at'" 2>/dev/null || echo '')
    if [ -z "$_besync" ]; then echo "# no BE index yet — run  bash .claude/scripts/index/claude-be-index.sh  (local :3001, else remote dev — WARP on)"; exit 0; fi
    echo "# BE index (live OpenAPI) · synced $_besync"
    _bestale=$(qs "SELECT value FROM meta WHERE key='be_stale_services'" 2>/dev/null || echo '')
    [ -n "$_bestale" ] && echo "# ⚠ stale (OpenAPI didn't answer at that sync — rows kept from an earlier one): $_bestale"
    q "SELECT name AS service, endpoints, schemas FROM be_services ORDER BY endpoints DESC;" ;;
  be-endpoints|be-ep)
    if [ -n "$arg" ]; then q "SELECT method, path, service, req_schema AS req, res_schema AS res FROM be_endpoints WHERE $(likeany path) OR $(likeany service) OR $(likeany operation_id) ORDER BY service, path LIMIT 80;"
    else q "SELECT method, path, service, req_schema AS req, res_schema AS res FROM be_endpoints ORDER BY service, path LIMIT 80;"; fi ;;
  be-schema)
    [ -n "$arg" ] || { echo "usage: claude-db.sh be-schema <name>"; exit 2; }
    q "SELECT service, name, props FROM be_schemas WHERE $(likeany name) LIMIT 20;" ;;
  be-trace)
    [ -n "$arg" ] || { echo "usage: claude-db.sh be-trace <path|operationId>"; exit 2; }
    banner
    echo "-- endpoint(s) --"
    q "SELECT method, path, service, req_schema AS req, res_schema AS res FROM be_endpoints WHERE $(likeany path) OR $(likeany operation_id) ORDER BY service, path LIMIT 12;"
    echo "-- request/response DTO fields (props capped at 200 chars — use be-schema <name> for full) --"
    q "SELECT DISTINCT 'REQ' dir, s.name, substr(s.props,1,200) AS fields
         FROM be_endpoints e JOIN be_schemas s ON s.name = e.req_schema
        WHERE ($(likeany e.path) OR $(likeany e.operation_id)) AND e.req_schema <> ''
       UNION ALL
       SELECT DISTINCT 'RES', s.name, substr(s.props,1,200)
         FROM be_endpoints e JOIN be_schemas s ON s.name = replace(e.res_schema,'[]','')
        WHERE ($(likeany e.path) OR $(likeany e.operation_id)) AND e.res_schema <> ''
        LIMIT 20;" ;;
  contract)
    banner
    # only v2 calls can pair (the BE index is the v2 gateway's OpenAPI); legacy-base calls are counted, not listed
    echo "# $(qs "SELECT COUNT(*) || ' v2 calls · ' || SUM(n) || ' paired' FROM (SELECT MAX(be_path IS NOT NULL) n FROM contract WHERE fe_base='baseUrlV2' GROUP BY fe_file, fe_line, fe_method)") · $(qs "SELECT COUNT(*) FROM api_endpoints WHERE base NOT IN ('baseUrlV2','')") on legacy bases (no OpenAPI) · $(qs "SELECT COUNT(*) FROM api_endpoints WHERE base=''") unresolved/absolute"
    if [ "$arg" = "--drift" ]; then
      echo "-- FE v2 calls with NO matching BE endpoint --"
      q "SELECT fe_method, fe_path, fe_service, fe_file, fe_line FROM contract c WHERE fe_base='baseUrlV2' AND be_path IS NULL
           AND NOT EXISTS (SELECT 1 FROM contract d WHERE d.fe_file=c.fe_file AND d.fe_line=c.fe_line AND d.be_path IS NOT NULL)
         ORDER BY fe_service LIMIT 80;"
    else
      q "SELECT fe_method, fe_path, be_service, be_path FROM contract WHERE fe_base='baseUrlV2' ORDER BY (be_path IS NULL), fe_service LIMIT 80;"
    fi ;;
  path)
    # BFS by node distance in one recursive CTE (UNION dedupes (node, depth), so a cycle cannot loop and the
    # work stays nodes × depth, never paths), then a walk back from B over predecessors one step closer to A
    PA="${2:-}"; PB="${3:-}"
    [ -n "$PA" ] && [ -n "$PB" ] || { echo "usage: claude-db.sh path <A> <B> [--rel renders,template,injects,imports] [--max 6]"; exit 2; }
    RELS="renders,template,injects,imports"; MAX=6; shift 3
    while [ $# -gt 0 ]; do
      case "$1" in
        --rel|--max) [ $# -ge 2 ] || { echo "claude-db: path: $1 needs a value"; exit 2; }
                     if [ "$1" = --rel ]; then RELS="$2"; else MAX="$2"; fi; shift 2 ;;
        *) echo "claude-db: path: unknown argument '$1'"; exit 2 ;;
      esac
    done
    [[ "$MAX" =~ ^[0-9]+$ ]] && [ "$MAX" -ge 1 ] && [ "$MAX" -le 12 ] || { echo "claude-db: path: --max must be 1..12"; exit 2; }
    RL=""
    for r in ${RELS//,/ }; do
      case "$r" in renders|template|injects|imports) RL+="${RL:+,}'$r'" ;; *) echo "claude-db: path: unknown rel '$r' (renders|template|injects|imports)"; exit 2 ;; esac
    done
    [ -n "$RL" ] || { echo "claude-db: path: --rel is empty"; exit 2; }
    resolve() {   # <term> → node names: a URL → its route node(s), a selector → its class, else the term itself
      local t="${1//\'/\'\'}" u out
      if [[ "$t" == /* ]]; then
        u="${t%/}"; [ -z "$u" ] && u="/"
        out="$(qs "SELECT DISTINCT src FROM edges WHERE rel='renders' AND src='$u'")"
        [ -n "$out" ] || out="$(qs "SELECT DISTINCT r.full_path FROM routes r JOIN edges e ON e.src = r.full_path AND e.rel = 'renders'
                                    WHERE '$u' GLOB r.url_glob AND r.full_path NOT LIKE '%**'
                                      AND length(r.full_path)-length(replace(r.full_path,'/','')) = length('$u')-length(replace('$u','/',''))")"
      else
        ALTS=("$t"); out="$(names)"
      fi
      printf '%s\n' "${out:-$1}"
    }
    vals() { local o="" n; while IFS= read -r n; do [ -n "$n" ] && o+="${o:+,}('${n//\'/\'\'}')"; done <<<"$1"; echo "$o"; }
    inl() { local o="" n; while IFS= read -r n; do [ -n "$n" ] && o+="${o:+,}'${n//\'/\'\'}'"; done <<<"$1"; echo "$o"; }
    fw() {        # <start nodes> → the CTE `fw(node, d)`: every node reachable in ≤ MAX steps, at its least depth
      echo "WITH RECURSIVE r(node, d) AS (SELECT column1, 0 FROM (VALUES $(vals "$1"))
              UNION SELECT e.dst, r.d + 1 FROM r JOIN edges e ON e.src = r.node WHERE r.d < $MAX AND e.rel IN ($RL)),
            fw AS (SELECT node, MIN(d) d FROM r GROUP BY node)"
    }
    walk() {      # <from nodes> <to nodes> → the path's edges, one `src|rel|dst|file` line each, A first; none → nothing
      local cte hit cur d prev
      cte="$(fw "$1")"
      hit="$(qs "$cte SELECT node || '|' || d FROM fw WHERE node IN ($(inl "$2")) ORDER BY d, node LIMIT 1")"
      [ -n "$hit" ] || return 0
      cur="${hit%|*}"; d="${hit##*|}"
      [ "$d" = 0 ] && { echo "$cur|=|$cur|"; return 0; }
      local lines=()
      while [ "$d" -gt 0 ]; do
        prev="$(qs "$cte SELECT e.src || '|' || e.rel || '|' || e.dst || '|' || e.file FROM edges e JOIN fw ON fw.node = e.src AND fw.d = $((d - 1))
                    WHERE e.dst = '${cur//\'/\'\'}' AND e.rel IN ($RL) ORDER BY e.src, e.rel LIMIT 1")"
        [ -n "$prev" ] || return 0
        lines=("$prev" "${lines[@]}")
        cur="${prev%%|*}"; d=$((d - 1))
      done
      printf '%s\n' "${lines[@]}"
    }
    NA="$(resolve "$PA")"; NB="$(resolve "$PB")"
    banner
    out="$(walk "$NA" "$NB")"; dir=""
    [ -n "$out" ] || { out="$(walk "$NB" "$NA")"; [ -n "$out" ] && dir="# зворотний напрям: $PB → $PA (від $PA до $PB шляху нема)"; }
    if [ -z "$out" ]; then echo "(no path ≤ $MAX)"; exit 0; fi
    [ -n "$dir" ] && echo "$dir"
    chain="$(head -1 <<<"$out" | cut -d'|' -f1)"
    while IFS='|' read -r s r d f; do [ "$r" = "=" ] || chain+=" —$r→ $d"; done <<<"$out"
    echo "$chain"
    while IFS='|' read -r s r d f; do [ "$r" = "=" ] || echo "  $s —$r→ $d   $f"; done <<<"$out" ;;
  sql)
    [ -n "$RAW" ] || { echo "usage: claude-db.sh sql \"SELECT ...\""; exit 2; }
    q "$RAW" ;;
  *)
    # bare SQL passthrough: claude-db.sh "SELECT ..."
    q "$cmd" ;;
esac
