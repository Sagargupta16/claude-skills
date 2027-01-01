#!/usr/bin/env bash
# branch-guard.sh - Warns when committing directly to main/master
# Hook event: PreToolUse, matcher Bash|PowerShell (registered in hooks/hooks.json)
#
# Checks the current branch and warns if committing directly to
# main or master instead of a feature branch. Never blocks.

set -euo pipefail

source "${BASH_SOURCE[0]%/*}/lib/git-commands.sh"

read_call PreToolUse commit || exit 0
# Warn-only hook, so stay silent rather than nag when jq is unavailable.
[ "$NO_JQ" -eq 0 ] || exit 0

on_git() {
  [ "$1" = commit ] || return 0
  BRANCH=$("${GIT[@]}" branch --show-current 2>/dev/null || echo "")
  [[ "$BRANCH" =~ ^(main|master)$ ]] || return 0
  # stdout on exit 0 only reaches the debug log, so a plain echo would warn
  # nobody. `systemMessage` is the documented way to show the user a message.
  # https://code.claude.com/docs/en/hooks#json-output
  jq -n --arg msg "branch-guard: you are committing directly to '$BRANCH'. Consider a feature branch instead: git checkout -b feat/your-feature" \
    '{systemMessage: $msg}'
  # One JSON object is all that stdout may hold.
  exit 0
}

each_git on_git

exit 0
