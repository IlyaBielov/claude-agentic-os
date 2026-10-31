#!/usr/bin/env bash
# design-tokens.sh — the bridge between Figma variables and the FE's CSS custom properties.
#
# WHY: the FE already names its global tokens after the design system (`--text-main-900`,
# `--stroke-soft-200`, `--main-base`), yet component SCSS carries thousands of raw hex literals —
# almost every frequent one duplicating an existing token. `rules/flow-figma.md` says "map design
# variables to OUR tokens", but without a table every agent guessed. This script IS the table,
# derived from the tree at runtime (no path to the Angular repo is hard-coded), plus the audit that
# keeps a diff from adding more duplicates.
#
# Usage:
#   design-tokens.sh map     <tree>                        all tokens: name · value · same-value aliases
#   design-tokens.sh resolve <tree> <figma-var|#hex>...    each → matching CSS var(s), or `no token`
#   design-tokens.sh resolve <tree> --json <file|->        get_variable_defs JSON ({"text/main-900":"#0A0D14"})
#   design-tokens.sh audit   <tree> [base]                 new hex literals in the tree's diff vs merge-base
#   design-tokens.sh audit   <tree> --patch <diff.patch>   same, over a pre-computed patch (review-bundle.sh)
#
# Token source: every `--name: #hex` declared in a *.scss/*.css file that is NOT a component stylesheet
# (`*.component.scss`) and not under node_modules/dist/.angular. Component-local custom properties are
# not design tokens. Matching: a Figma name is normalized (lower-case, `/` ` ` `_` → `-`) and looked up
# by name first, then by value; hex is compared as lower-case 6/8-digit (`#abc` → `#aabbcc`).
#
# Audit scope: ADDED lines in *.scss / *.css / *.html (inline styles are banned anyway). A line that
# itself declares a custom property (`--x: #…`) is a token definition, not a duplicate, and is skipped.
# Output is markdown, empty when there is nothing to report; exit 0 either way (it informs a reviewer,
# it does not gate).
set -uo pipefail

cmd=${1:-}; tree=${2:-}
[[ -n "$cmd" && -n "$tree" ]] || { sed -n '12,16p' "$0" >&2; exit 2; }
[[ -d "$tree" ]] || { echo "ERROR: no such tree: $tree" >&2; exit 2; }
shift 2

patch=""; base="origin/main"; json=""; args=(); TMPS=()
trap 'rm -f "${TMPS[@]}"' EXIT   # one trap for both temp files; python runs as a child so it fires
while (( $# )); do
  case "$1" in
    --patch) patch=${2:?--patch needs a file}; shift 2 ;;
    --json)  json=${2:?--json needs a file or -}; shift 2 ;;
    *)       args+=("$1"); shift ;;
  esac
done

if [[ "$cmd" == audit && -z "$patch" ]]; then
  [[ ${#args[@]} -gt 0 ]] && base=${args[0]}
  mb=$(git -C "$tree" merge-base "$base" HEAD 2>/dev/null) || { echo "ERROR: no merge-base with $base in $tree" >&2; exit 2; }
  patch=$(mktemp); TMPS+=("$patch")
  { git -C "$tree" diff "$mb" -- '*.scss' '*.css' '*.html'
    # untracked files are the ticket's new files until the Commit step — diff them against nothing
    git -C "$tree" ls-files --others --exclude-standard -- '*.scss' '*.css' '*.html' \
      | while IFS= read -r f; do git -C "$tree" diff --no-index -- /dev/null "$f"; done
  } > "$patch" 2>/dev/null
fi
[[ "$json" == - ]] && { json=$(mktemp); TMPS+=("$json"); cat > "$json"; }

python3 - "$cmd" "$tree" "$patch" "$json" "${args[@]}" <<'PY'
import json, os, re, signal, sys
signal.signal(signal.SIGPIPE, signal.SIG_DFL)   # `| head` is a normal way to read the map

cmd, tree, patch, jfile, *args = sys.argv[1:]
HEX = re.compile(r'(?<![&\w])#(?:[0-9a-fA-F]{8}|[0-9a-fA-F]{6}|[0-9a-fA-F]{3})(?![\w-])')   # not &#169; / #add-btn
DECL = re.compile(r'^\s*(--[a-z0-9-]+)\s*:\s*(#[0-9a-fA-F]{3,8})\b', re.I)
SKIP_DIRS = {'node_modules', 'dist', '.angular', '.git', 'coverage'}

def norm_hex(h):
    h = h.lower()
    if len(h) == 4:
        h = '#' + ''.join(c * 2 for c in h[1:])
    return h

def norm_name(n):
    n = n.strip().lower().lstrip('-')
    return '--' + re.sub(r'[/\s_]+', '-', n)

tokens = {}                    # name → (hex, "file:line") — first declaration wins
for root, dirs, files in os.walk(tree):
    dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
    for f in files:
        if not f.endswith(('.scss', '.css')) or f.endswith('.component.scss'):
            continue
        p = os.path.join(root, f)
        try:
            lines = open(p, encoding='utf-8', errors='replace').read().splitlines()
        except OSError:
            continue
        for i, line in enumerate(lines, 1):
            m = DECL.match(line)
            if m and m.group(1).lower() not in tokens:
                tokens[m.group(1).lower()] = (norm_hex(m.group(2)), f'{os.path.relpath(p, tree)}:{i}')

by_value = {}
for n, (h, _) in tokens.items():
    by_value.setdefault(h, []).append(n)
# Design-system families first (what a Figma variable maps to), library/widget-local properties last.
DS = ('--text-', '--bg-', '--stroke-', '--icon-', '--main-', '--color-')
def rank(n):
    return next((i for i, p in enumerate(DS) if n.startswith(p)), len(DS)), n
for names in by_value.values():
    names.sort(key=rank)

def show(names, cap=3):
    out = ' · '.join(f'var({n})' for n in names[:cap])
    return out + (f' +{len(names) - cap} more' if len(names) > cap else '')

def resolve(q):
    if HEX.fullmatch(q.strip()):
        names = by_value.get(norm_hex(q.strip()), [])
        return show(names) if names else 'no token — new color, raise it'
    n = norm_name(q)
    if n in tokens:
        return f'var({n})'
    return 'no token with this name'

ATTR = re.compile(r'''=\s*("[^"]*"|'[^']*')''')

def value_part(path, body):
    # Only where a colour can live. SCSS/CSS: the declaration value — after `{` (a selector like
    # `#add-btn` is an id, not a colour) and after the property's `:`. HTML: quoted attribute values
    # (`style="…"`, `fill="…"`) — a bare `#bed` there is a template reference variable.
    if path.endswith('.html'):
        return ' '.join(ATTR.findall(body))
    body = body.rsplit('{', 1)[-1]
    return body.split(':', 1)[1] if ':' in body else ''

if cmd == 'map':
    print(f'# Design tokens — {len(tokens)} CSS custom properties with a color value\n')
    print('| token | value | same value |\n|---|---|---|')
    for n in sorted(tokens):
        h, _ = tokens[n]
        alias = ', '.join(a for a in by_value[h] if a != n)
        print(f'| `{n}` | `{h}` | {alias or "—"} |')

elif cmd == 'resolve':
    pairs = []
    if jfile:
        data = json.load(open(jfile))
        for k, v in data.items():
            pairs.append((k, v if isinstance(v, str) else json.dumps(v)))
    pairs += [(a, None) for a in args]
    print('| figma | value | our token |\n|---|---|---|')
    for k, v in pairs:
        by_name = norm_name(k) if not HEX.fullmatch(k.strip()) else None
        if by_name and by_name in tokens:
            hit = f'var({by_name})'
            if v and HEX.fullmatch(v.strip()) and norm_hex(v.strip()) != tokens[by_name][0]:
                hit += f' ⚠ value differs: ours {tokens[by_name][0]}'
        elif v and HEX.fullmatch(v.strip()):
            hit = resolve(v)
            if not hit.startswith('no token'):
                hit += ' (by value)'
        else:
            hit = resolve(k)
        print(f'| `{k}` | `{v or "—"}` | {hit} |')

elif cmd == 'audit':
    rows, cur, ln = [], None, 0
    for raw in open(patch, encoding='utf-8', errors='replace'):
        line = raw.rstrip('\n')
        if line.startswith('+++ '):
            cur = line[4:].removeprefix('b/')
            cur = None if cur == '/dev/null' else cur
            continue
        if line.startswith('@@'):
            m = re.search(r'\+(\d+)', line)
            ln = int(m.group(1)) - 1 if m else 0
            continue
        if not cur or not cur.endswith(('.scss', '.css', '.html')):
            continue
        if line.startswith('+'):
            ln += 1
            body = line[1:]
            if DECL.match(body) or body.lstrip().startswith(('//', '/*', '*')):
                continue
            for h in HEX.findall(value_part(cur, body)):
                names = by_value.get(norm_hex(h), [])
                rows.append((cur, ln, h, names))
        elif not line.startswith('-'):
            ln += 1
    if rows:
        dup = sum(1 for r in rows if r[3])
        print(f'# Hex audit — {len(rows)} new hex literal(s), {dup} duplicate an existing token\n')
        print('A duplicate is a review finding (rules/flow-figma.md § Tokens): use the token. A new color with no')
        print('token is worth a question, not a finding.\n')
        print('| file:line | hex | existing token |\n|---|---|---|')
        for f, n, h, names in rows:
            print(f'| `{f}:{n}` | `{h}` | {show(names) or "— none"} |')
PY
