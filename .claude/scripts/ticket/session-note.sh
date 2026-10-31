#!/usr/bin/env bash
# session-note.sh — /dev-exit's way to write the `## note` section of work/_session.md (note body on stdin).
# A thin allow-listed entry point over the ONE writer of that file: the SessionEnd hook in --note mode.
_here=${BASH_SOURCE[0]%/*}; [[ "$_here" == "${BASH_SOURCE[0]}" ]] && _here=.
exec bash "$_here/../../hooks/session-handoff-end.sh" --note
