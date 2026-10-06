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
' 2>/dev/null)
TOOL=$(printf '%s' "$PARSED" | sed -n '1p')
CMD=$(printf '%s' "$PARSED" | sed -n '2p')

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

# --- High-confidence destructive patterns (extended regex) ---
# rm with any recursive/force flag (combined -rf, split -r -f, or --recursive/--force,
# any order) targeting the whole filesystem root or $HOME. Whole root/home only;
# subdir deletes (rm -rf $HOME/proj, rm -rf ./build) are deliberately still allowed.
printf '%s' "$DEQ" | grep -Eq "${CB}${WRAP}rm[[:space:]]+([^;&|]*[[:space:]])?(-[a-zA-Z]*[rRfF][a-zA-Z]*|--recursive|--force)([[:space:]][^;&|]*)?[[:space:]]${ROOTHOME}" \
  && block "recursive/force delete of a root/home path"

# rm with --no-preserve-root is never legitimate for an agent
printf '%s' "$DEQ" | grep -Eq 'rm[[:space:]][^;&|]*--no-preserve-root' \
  && block "rm --no-preserve-root"

# git force-push — both `-f` and `--force` spellings; still allow --force-with-lease
printf '%s' "$CMD" | grep -Eq "${CB}${WRAP}${GIT}push([[:space:]]+[^;&|]*)?[[:space:]](-f|--force)([[:space:]]|$)" \
  && ! printf '%s' "$CMD" | grep -Eq -- '--force-with-lease' \
  && block "git force push (use --force-with-lease if you must)"

# git hard reset / clean -f that discards work (clean WITHOUT -f is a dry-run/no-op → allowed)
printf '%s' "$CMD" | grep -Eq "${CB}${WRAP}${GIT}(reset[[:space:]]+--hard|clean[[:space:]]+(-[a-zA-Z]*[fF][a-zA-Z]*|--force))" \
  && block "git command that permanently discards uncommitted work"

# --- Project git-flow guard (user rule, ABSOLUTE): NEVER create a feature branch from
# an integration branch. Branches are cut STRICTLY from main; PRs still TARGET dev.
# Matches the branch-CREATE forms only — plain `git fetch/log/diff origin/dev` and
# `gh pr create --base dev` (the required PR target) are intentionally NOT matched.
# Learned from ISTL-7101 r2: a dev-cut branch dragged in dev-only tripwire code.
INTNAME='(dev|develop|development|master|staging|stage|release[A-Za-z0-9._/-]*)'
DEVRE="(refs/remotes/[^/[:space:]]+/|refs/heads/|origin/)?${INTNAME}"
# a revision suffix still names the integration tip: origin/dev~0, dev^, dev^{commit}, dev@{1}
REV='([~^][0-9]*|\^\{[^}]*\}|@\{[^}]*\})*'
END='([[:space:];&|)]|$)'
# env-var override that forces the base (exactly how ISTL-7101 r2 went wrong)
printf '%s' "$CMD" | grep -Eiq "WORKTREE_BASE_BRANCH=${DEVRE}([[:space:]]|\$)" \
  && block "forcing a forbidden base via WORKTREE_BASE_BRANCH — cut from main only (PR still targets dev)"
# is_int <ref> — true when the ref (quotes, a push `+`, refs/heads/, refs/remotes/<r>/, origin/ and a
# revision suffix stripped) names an integration branch
is_int(){
  local n=${1//[\"\']/}; n=${n#+}; n=${n#refs/heads/}; n=${n#refs/remotes/*/}; n=${n#origin/}
  ( shopt -s nocasematch; [[ $n =~ ^${INTNAME}${REV}$ ]] )
}
# segs <subcommand-regex> — every `git [globalopts] <sub> …` segment at command position, one per line
segs(){ printf '%s' "$CMD" | grep -Eo "${CB}${WRAP}${GIT}($1)([[:space:]][^;&|]*)?" ; }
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
printf '%s' "$CMD" | grep -Eiq "${CB}${WRAP}${GIT}(checkout|switch)[[:space:]]([^;&|]*[[:space:]])?(-[bBcC]|--create|--force-create)[[:space:]]+[^;&|]*[[:space:]]${DEVRE}${REV}${END}" \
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
