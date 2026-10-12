#!/usr/bin/env bash
# dangerous-actions-blocker.sh — PreToolUse(Bash) safety backstop.
# Blocks a small set of high-blast-radius commands (exit 2 + stderr → Claude self-corrects).
# Backstop only: permission prompts are still the primary guard. No jq (uses python3).
#
# Design: fail-OPEN on parse errors or non-Bash tools (never brick a legit session);
# block ONLY on high-confidence destructive patterns. Keep the list tight to avoid
# false blocks that train the user to disable the hook.
set -uo pipefail

INPUT=$(cat)

# Extract tool_name + tool_input.command without jq (line 1 = tool, line 2 = command).
# The command is flattened to ONE line for the regexes below:
#  - a DATA heredoc body (`cat > f <<EOF`, `cat <<EOF` inside $(…), `tee f <<EOF`) is dropped — it is
#    text written to a file / a commit message, never executed; a heredoc fed to a shell or an
#    interpreter (`bash <<EOF`, `cat <<EOF | sh`) is kept, so it cannot smuggle a command past us;
#  - a line continuation joins with a space, every other newline becomes `;` — a newline IS a
#    command boundary, so a dangerous command on line 2 is still anchored by CB.
PARSED=$(printf '%s' "$INPUT" | python3 -c '
import sys, json, re
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit()
ti = d.get("tool_input") or {}
cmd = (ti.get("command") or "").replace("\\\n", " ")
HD = re.compile(r"<<(-?)[ \t]*([\x27\x22]?)([A-Za-z_][A-Za-z0-9_]*)\2")
EXEC = re.compile(r"\|\s*(sudo\s+)?(bash|sh|zsh|python3?|node|perl|ruby)\b")
out, lines, i = [], cmd.split("\n"), 0
while i < len(lines):
    ln = lines[i]; out.append(ln); i += 1
    m = HD.search(ln)
    if not m:
        continue
    seg = re.split(r"\$\(|;|&&|\|\||\(", ln[:m.start()])[-1].strip()
    if re.match(r"(cat|tee)\b", seg) and not EXEC.search(ln):
        term, dash = m.group(3), m.group(1) == "-"
        while i < len(lines) and (lines[i].lstrip("\t") if dash else lines[i]) != term:
            i += 1
        i += 1
print(d.get("tool_name") or "")
print(" ; ".join(out))
# line 3: the user\x27s LAST TYPED prompt in this session (not a selector answer, not a tool result), flattened —
# the consent signal for --remote-dev. No transcript → empty → no consent. Read ONLY when the command
# names --remote-dev: a long session transcript is megabytes, and every other Bash call pays nothing.
prompt = ""
try:
    if "--remote-dev" not in cmd:
        raise StopIteration
    with open(str(d.get("transcript_path") or ""), encoding="utf-8", errors="replace") as fh:
        for ln in fh:
            try:
                e = json.loads(ln)
            except Exception:
                continue
            if not isinstance(e, dict) or e.get("isSidechain") or e.get("type") != "user":
                continue
            # only what the person typed: a skill body, a subagent report or a summary is stored as an
            # isMeta / non-human user entry, and its text would otherwise read as their consent
            org = e.get("origin")
            if e.get("isMeta") or e.get("isCompactSummary") or (isinstance(org, dict) and org.get("kind") not in (None, "human")):
                continue
            c = (e.get("message") or {}).get("content")
            if isinstance(c, str):
                txt = c
            elif isinstance(c, list) and not any(isinstance(x, dict) and x.get("type") == "tool_result" for x in c):
                txt = " ".join(str(x.get("text", "")) for x in c if isinstance(x, dict) and x.get("type") == "text")
            else:
                continue
            if txt.strip():
                prompt = txt
except Exception:
    pass
print(prompt.replace("\n", " ")[:4000])
' 2>/dev/null)
TOOL=$(printf '%s' "$PARSED" | sed -n '1p')
CMD=$(printf '%s' "$PARSED" | sed -n '2p')
PROMPT=$(printf '%s' "$PARSED" | sed -n '3p')
ROOT="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)}"

[ "$TOOL" = "Bash" ] || exit 0
[ -n "$CMD" ] || exit 0

block() {
  printf 'dangerous-actions-blocker: refused to run this command.\nReason: %s\nCommand: %s\nIf this is genuinely intended, run it yourself or rephrase.\n' "$1" "$CMD" >&2
  exit 2
}

# Dequoted copy: quote chars stripped so a quoted target (rm -rf "$HOME") is still
# caught, while command-boundary anchoring (CB) stops a dangerous string that merely
# appears INSIDE a quoted argument (e.g. git commit -m "...git reset --hard...") from
# tripping the guard — those false blocks are what train users to disable the hook.
DEQ=$(printf '%s' "$CMD" | tr -d "\"'")
CB='(^|[;&|(])[[:space:]]*'   # command position: start of line, or right after ; & | (
# Optional wrapper prefix at command position — so `sudo rm -rf /`, `env X=y rm -rf /`,
# `time chmod -R 777 ~`, `xargs rm -rf /` don't slip past a command-boundary-anchored rule.
# Matches zero+ leading VAR=val assignments and/or wrapper commands before the real command.
WRAP='([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+|(sudo|doas|env|nice|time|command|xargs|nohup|setsid|exec|then|do|else)[[:space:]]+)*'
# git global options between `git` and the subcommand — `git -C <dir> push --force` is the HOUSE
# STYLE (CLAUDE.md: `git -C <dir>` for git), so a rule spelled `git[[:space:]]+push` never saw it.
GITOPT='([[:space:]]+(-C|-c|--git-dir|--work-tree|--namespace)([[:space:]]+|=)[^[:space:];&|]+|[[:space:]]+(--no-pager|--bare|--no-replace-objects|-P))*'
GIT="git${GITOPT}[[:space:]]+"
ROOTHOME='(/|/\*|~|~/|\$HOME|\$\{HOME\}|/home/[a-zA-Z0-9_.-]+)/?([[:space:]]|$)'
# segs <subcommand-regex> — every `git [globalopts] <sub> …` segment at command position, one per line
segs(){ printf '%s' "$CMD" | grep -Eo "${CB}${WRAP}${GIT}($1)([[:space:]][^;&|]*)?" ; }

# --- High-confidence destructive patterns (extended regex) ---
# rm with any recursive/force flag (combined -rf, split -r -f, or --recursive/--force,
# any order) targeting the whole filesystem root or $HOME. Whole root/home only;
# subdir deletes (rm -rf $HOME/proj, rm -rf ./build) are deliberately still allowed.
printf '%s' "$DEQ" | grep -Eq "${CB}${WRAP}rm[[:space:]]+([^;&|]*[[:space:]])?(-[a-zA-Z]*[rRfF][a-zA-Z]*|--recursive|--force)([[:space:]][^;&|]*)?[[:space:]]${ROOTHOME}" \
  && block "recursive/force delete of a root/home path"

# rm with --no-preserve-root is never legitimate for an agent
printf '%s' "$DEQ" | grep -Eq 'rm[[:space:]][^;&|]*--no-preserve-root' \
  && block "rm --no-preserve-root"

# git force-push — `-f`, `--force`, a cluster (`-uf`, `-fu`) and a `+ref` refspec; --force-with-lease stays
# allowed, judged within the SAME push segment (a lease on another command never licenses this one).
while IFS= read -r s; do
  s=$(printf '%s' "$s" | tr -d "\"'")   # judged dequoted: `"+feat"` / `'-f'` are the same push
  printf '%s' "$s" | grep -Eq -- '--force-with-lease' && continue
  printf '%s' "$s" | grep -Eq '[[:space:]](-[a-zA-Z]*f[a-zA-Z]*|--force)([[:space:]]|$)' \
    && block "git force push (use --force-with-lease if you must)"
  printf '%s' "$s" | grep -Eq '[[:space:]]\+[^[:space:]]+' \
    && block "git push +ref is a force push (use --force-with-lease if you must)"
done < <(segs 'push')

# git hard reset / clean -f that discards work (clean WITHOUT -f is a dry-run/no-op → allowed)
printf '%s' "$CMD" | grep -Eq "${CB}${WRAP}${GIT}(reset[[:space:]]+--hard|clean[[:space:]]+(-[a-zA-Z]*[fF][a-zA-Z]*|--force))" \
  && block "git command that permanently discards uncommitted work"

# --- Project git-flow guard (user rule, ABSOLUTE): NEVER create a feature branch from
# an integration branch. Branches are cut STRICTLY from main; PRs still TARGET dev.
# Matches the branch-CREATE forms only — plain `git fetch/log/diff origin/dev` and
# `gh pr create --base dev` (the required PR target) are intentionally NOT matched.
# Learned from ISTL-7101 r2: a dev-cut branch dragged in dev-only tripwire code.
INTNAME='(dev|develop|development|master|staging|stage|release[A-Za-z0-9._/-]*)'
DEVRE="(refs/remotes/[^/[:space:]]+/|remotes/[^/[:space:]]+/|refs/heads/|origin/|upstream/)?${INTNAME}"
# a revision suffix still names the integration tip: origin/dev~0, dev^, dev^{commit}, dev@{1}
REV='([~^][0-9]*|\^\{[^}]*\}|@\{[^}]*\})*'
END='([[:space:];&|)]|$)'
# env-var override that forces the base (exactly how ISTL-7101 r2 went wrong)
printf '%s' "$CMD" | grep -Eiq "WORKTREE_BASE_BRANCH=${DEVRE}([[:space:]]|\$)" \
  && block "forcing a forbidden base via WORKTREE_BASE_BRANCH — cut from main only (PR still targets dev)"
# is_int <ref> — true when the ref (quotes, a push `+`, refs/heads/, refs/remotes/<r>/, origin/ and a
# revision suffix stripped) names an integration branch
is_int(){
  local n=${1//[\"\']/}; n=${n#+}; n=${n#refs/heads/}; n=${n#refs/remotes/*/}; n=${n#remotes/*/}; n=${n#origin/}; n=${n#upstream/}
  ( shopt -s nocasematch; [[ $n =~ ^${INTNAME}${REV}$ ]] )
}
# git worktree add [...] origin/dev   (dev as the start-point commit-ish). `--detach` without -b/-B
# creates NO branch — merge-to-dev.sh's scratch worktree `worktree add --detach <dir> origin/dev`.
while IFS= read -r s; do
  printf '%s' "$s" | grep -Eiq "[[:space:]]${DEVRE}${REV}([[:space:]]|\$)" || continue
  printf '%s' "$s" | grep -Eq '[[:space:]]--detach([[:space:]]|$)' \
    && ! printf '%s' "$s" | grep -Eq '[[:space:]]-[bB]([[:space:]]|$)' && continue
  block "git worktree add from an integration branch — cut from main only"
done < <(segs 'worktree[[:space:]]+add')
# git checkout [--track] -b/-B NAME origin/dev   |   git switch -c/-C/--create NAME [--track] origin/dev
# (plain `git checkout dev` / `git checkout --track origin/dev` only LOOK at dev — no new feature name)
printf '%s' "$CMD" | grep -Eiq "${CB}${WRAP}${GIT}(checkout|switch)[[:space:]]([^;&|]*[[:space:]])?(-[bBcC][[:space:]]*|(--create|--force-create)(=|[[:space:]]+))[^;&|]*[[:space:]]${DEVRE}${REV}${END}" \
  && block "creating a branch from an integration branch — cut from main only"
# git branch [-f|--track|-t …] NAME [opts] origin/dev[~N]   (create/move a branch onto an integration
# tip). Only creation flags may precede NAME, so `--contains/--merged origin/dev`, `-a`, `-d` stay free.
BOPT='([[:space:]]+(-f|--force|-t|--track(=[a-z]+)?|--no-track|-q|--quiet|--create-reflog|--recurse-submodules))*'
printf '%s' "$CMD" | grep -Eiq "${CB}${WRAP}${GIT}branch${BOPT}[[:space:]]+[^-[:space:];&|][^[:space:];&|]*${BOPT}[[:space:]]+${DEVRE}${REV}${END}" \
  && block "creating a branch from an integration branch — cut from main only"
# git update-ref refs/heads/NAME origin/dev   (plumbing spelling of the same cut)
while IFS= read -r s; do
  read -ra t <<< "$s"
  for ((k=0; k+1<${#t[@]}; k++)); do
    r=${t[k]//[\"\']/}
    [[ $r == refs/heads/* ]] && ! is_int "$r" && is_int "${t[k+1]}" \
      && block "update-ref pointing a branch at an integration branch — cut from main only"
  done
done < <(segs 'update-ref')
# git push <remote> origin/dev:feature/X   (an integration ref pushed INTO a non-integration name
# creates/moves that feature branch onto dev). `HEAD:dev` (merge-to-dev) and `dev:dev` stay free.
while IFS= read -r s; do
  read -ra t <<< "$s"
  for r in "${t[@]}"; do
    r=${r//[\"\']/}
    [[ $r == *:* ]] || continue
    src=${r%%:*}; dst=${r#*:}
    [ -n "$dst" ] && is_int "$src" && ! is_int "$dst" \
      && block "pushing an integration branch into a feature branch — cut from main only"
  done
done < <(segs 'push')

# --- Hook integrity (CLAUDE.md § Entry points: "A hook rejection means STOP — never --no-verify").
# Judged on a copy with quoted strings removed, so a commit message quoting the flag never trips it.
NOQ=$(printf '%s' "$CMD" | sed -E "s/\"[^\"]*\"//g; s/'[^']*'//g")
printf '%s' "$NOQ" | grep -Eq "${CB}${WRAP}${GIT}(commit|push|merge|rebase|am|cherry-pick|revert)([[:space:]][^;&|]*)?[[:space:]]--no-verify([[:space:]]|$)" \
  && block "--no-verify skips the repo's git hooks — a hook rejection means STOP, never a bypass"
# `-n` is --no-verify for commit only (for push/clean it is --dry-run), also inside a flag cluster (-an, -sn)
printf '%s' "$NOQ" | grep -Eq "${CB}${WRAP}${GIT}commit([[:space:]][^;&|]*)?[[:space:]]-[a-zA-Z]*n[a-zA-Z]*([[:space:]]|$)" \
  && block "git commit -n (--no-verify) skips the repo's git hooks — a hook rejection means STOP, never a bypass"
# core.hooksPath pointed elsewhere = every repo hook silently off. merge-to-dev.sh owns the one sanctioned
# use, inside its own merge worktree — the agent's command line never needs it.
printf '%s' "$NOQ" | grep -Eq "core\.hooksPath=|${CB}${WRAP}${GIT}config([[:space:]][^;&|]*)?[[:space:]]core\.hooksPath[[:space:]]+[^-[:space:]]" \
  && block "redirecting core.hooksPath disables the repo's git hooks (merge-to-dev.sh owns the only sanctioned use)"

# --- dev never flows INTO a feature (git-flow rule 3, the other direction): merge / pull / rebase /
# reset onto an integration ref. Conflicts with dev are resolved in the merge commit by merge-to-dev.sh,
# which runs them in its own scratch worktree — never on the agent's command line. Read-only forms
# (`log origin/dev..HEAD`, `diff origin/dev...X`, `merge-base`, `branch --merged origin/dev`) stay free.
printf '%s' "$CMD" | grep -Eiq "${CB}${WRAP}${GIT}(merge|rebase|pull|reset)([[:space:]][^;&|]*)?[[:space:]]${DEVRE}${REV}${END}" \
  && block "merging / rebasing / resetting a feature onto an integration branch — dev never flows into a feature (merge-to-dev.sh resolves conflicts in the merge commit)"

# --- Work-discarding forms beyond reset --hard / clean -f (2026-10-09 audit) ---
# `checkout -- <paths>` / `checkout -f` / `restore <paths>` (without --staged) overwrite uncommitted edits;
# `stash drop|clear` and `reset --keep` throw saved work away. `restore --staged` only unstages → allowed.
printf '%s' "$NOQ" | grep -Eq "${CB}${WRAP}${GIT}checkout([[:space:]][^;&|]*)?[[:space:]](--|-[a-zA-Z]*f[a-zA-Z]*|--force)([[:space:]]|$)" \
  && block "git checkout -- / -f discards uncommitted work — commit or stash it, or ask the user"
printf '%s' "$NOQ" | grep -Eq "${CB}${WRAP}${GIT}restore([[:space:]][^;&|]*)?([[:space:]]|$)" \
  && ! printf '%s' "$NOQ" | grep -Eq "${CB}${WRAP}${GIT}restore([[:space:]][^;&|]*)?[[:space:]](--staged|-S)([[:space:]]|$)" \
  && block "git restore discards uncommitted work (only --staged unstages) — ask the user"
printf '%s' "$NOQ" | grep -Eq "${CB}${WRAP}${GIT}(stash[[:space:]]+(drop|clear)|reset[[:space:]]+([^;&|]*[[:space:]])?--keep)([[:space:]]|$)" \
  && block "git stash drop/clear or reset --keep throws saved work away — ask the user"

# --- --remote-dev is the user's opt-in (CLAUDE.md § Run without a pick): only when their last typed
# prompt says so. An agent never falls back to the remote backend on its own.
if printf '%s' "$NOQ" | grep -Eq -- '(worktree-serve\.sh|dev-serve)[^;&|]*--remote-dev'; then
  printf '%s' "$PROMPT" | grep -q -- '--remote-dev' \
    || block "--remote-dev is strict user opt-in: the user's last message does not ask for it (start the LOCAL backend with be-serve.sh instead, or ask)"
fi

# --- An UNTRACKED script under .claude/scripts or .claude/skills/*/scripts is not the OS: `bash .claude/scripts/*`
# is allow-listed, so a freshly written file there would run with no prompt. Tracked or staged = the OS.
# A path written through a variable the same command sets (`R=/abs/ws; bash $R/.claude/scripts/x.sh`) is
# resolved first — unresolved it read as untracked and refused a tracked script (twice, 2026-10-09).
declare -A VARS=([CLAUDE_PROJECT_DIR]="$ROOT" [HOME]="$HOME")
while IFS= read -r a; do VARS[${a%%=*}]=${a#*=}; done \
  < <(printf '%s\n' "$DEQ" | grep -Eo '(^|[;&|[:space:]])[A-Za-z_][A-Za-z0-9_]*=[^[:space:];&|$]+' | sed -E 's/^[;&|[:space:]]//')
while IFS= read -r s; do
  read -ra t <<< "$s"
  for ((k=0; k+1<${#t[@]}; k++)); do
    case "${t[k]}" in bash|sh|source|.) ;; *) continue ;; esac
    j=$((k+1)); while (( j+1 < ${#t[@]} )) && [[ "${t[j]}" == -* ]]; do j=$((j+1)); done   # bash -x / -e x.sh
    p=${t[j]//[\"\']/}
    for v in "${!VARS[@]}"; do p=${p//\$\{$v\}/${VARS[$v]}}; p=${p//\$$v/${VARS[$v]}}; done
    case "$p" in
      *.claude/scripts/*|*.claude/skills/*/scripts/*|*.claude/hooks/*) ;;
      *) continue ;;
    esac
    rel=${p#"$ROOT"/}
    git -C "$ROOT" ls-files --error-unmatch -- "$rel" >/dev/null 2>&1 \
      || block "$rel is not tracked by the Agentic OS repo — an untracked script never runs unprompted (git add it after review, or run it yourself)"
  done
done < <(printf '%s\n' "$DEQ" | tr ';&|' '\n\n\n')

# --- Dumping the whole environment leaks every token the shell holds (be-serve.sh's .env, gh, npm).
printf '%s' "$NOQ" | grep -Eq "${CB}(printenv|env)[[:space:]]*($|[;&|)])" \
  && block "a bare env/printenv dumps every secret in the environment — name the one variable you need"
printf '%s' "$NOQ" | grep -Eiq "${CB}printenv[[:space:]]+[A-Z0-9_]*(TOKEN|SECRET|PASSWORD|PASS|API_KEY|CREDS)" \
  && block "printing a credential variable — ask the user for the value you need"

# piping a network fetch straight into a shell (backstop only: does NOT catch
# bash <(curl …) or a two-step download-then-run — permission prompts cover those)
printf '%s' "$CMD" | grep -Eq '(curl|wget)[[:space:]][^;&|]*\|[[:space:]]*(sudo[[:space:]]+)?(bash|sh|zsh)([[:space:]]|$)' \
  && block "piping a downloaded script directly into a shell"

# world-writable perms on a root/home tree — any 777 / a+rwx form, flag-order agnostic
printf '%s' "$DEQ" | grep -Eq "${CB}${WRAP}chmod[[:space:]]+([^;&|]*[[:space:]])?(0?777|a=?\+?rwx|ugo\+rwx)([[:space:]][^;&|]*)?[[:space:]](/|~|~/|\$HOME|\$\{HOME\})([[:space:]]|$)" \
  && block "chmod 777/a+rwx on a root/home path"

# Mongo dropDatabase from the shell — require the call parens so `grep dropDatabase`
# and `git log --grep dropDatabase` (no parens) don't false-block
printf '%s' "$DEQ" | grep -Eq 'dropDatabase[[:space:]]*\(' \
  && block "MongoDB dropDatabase from the shell"

# dd to a block device / mkfs
printf '%s' "$CMD" | grep -Eq '\bmkfs(\.|[[:space:]])|dd[[:space:]][^;&|]*of=/dev/' \
  && block "raw disk write / filesystem format"

exit 0
