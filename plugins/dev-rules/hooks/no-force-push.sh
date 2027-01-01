#!/usr/bin/env bash
# no-force-push.sh - Blocks force pushes to protected branches
# Hook event: PreToolUse, matcher Bash|PowerShell (registered in hooks/hooks.json)
#
# Inspects the branch the push would rewrite, not just the checked-out branch,
# so `git push --force origin main` from a feature branch is caught too. Also
# catches the `+refspec` form, which forces without a --force flag.
# Exits 2 to block (exit 1 would be treated as a non-blocking error).

set -euo pipefail

PROTECTED='^(main|master|production|release)$'

source "${BASH_SOURCE[0]%/*}/lib/git-commands.sh"

read_call PreToolUse push || exit 0
if [ "$NO_JQ" -eq 1 ]; then
  # stdout on exit 0 only reaches the debug log, so a plain echo would tell
  # nobody the guard is off. `systemMessage` is the documented way to show the
  # user a message. https://code.claude.com/docs/en/hooks#json-output
  printf '%s\n' '{"systemMessage":"no-force-push: jq is not on PATH, so this hook cannot read its input. Install jq to enable the guard."}'
  exit 0
fi

# Reports the branch a force push would rewrite, or nothing when the push is
# not forced or not aimed at a protected branch.
protected_target() {
  local force=0 everything=0 skip_value=0 remote_seen=0
  local -a refspecs=()
  local token
  for token in "$@"; do
    if [ "$skip_value" -eq 1 ]; then
      skip_value=0
      continue
    fi
    case "$token" in
      --force | --force-with-lease | --force-with-lease=* | --force-if-includes | -f)
        force=1
        ;;
      --all | --mirror)
        everything=1
        ;;
      -o | --repo | --receive-pack | --exec | --push-option)
        skip_value=1
        ;;
      --*) ;;
      -*)
        # A short-flag bundle such as -fu forces just like -f.
        [[ "$token" == *f* ]] && force=1
        ;;
      *)
        if [ "$remote_seen" -eq 0 ]; then
          remote_seen=1
        else
          refspecs+=("$token")
        fi
        ;;
    esac
  done

  # `git push --force --all` and `--mirror` rewrite every branch, main included.
  if [ "$force" -eq 1 ] && [ "$everything" -eq 1 ]; then
    printf 'every branch on the remote'
    return 0
  fi

  # With no refspec, git pushes the checked-out branch.
  if [ ${#refspecs[@]} -eq 0 ]; then
    if [ "$force" -eq 1 ] && grep -qE "$PROTECTED" <<<"$CURRENT"; then
      printf '%s' "$CURRENT"
    fi
    return 0
  fi

  local refspec dest
  for refspec in "${refspecs[@]}"; do
    # A leading + forces that refspec on its own, with no --force flag.
    local plus=0
    if [[ "$refspec" == +* ]]; then
      plus=1
      refspec="${refspec#+}"
    fi
    [ "$force" -eq 1 ] || [ "$plus" -eq 1 ] || continue
    # src:dst pushes to dst; a bare refspec pushes to the same name.
    dest="${refspec##*:}"
    dest="${dest#refs/heads/}"
    # HEAD and @ name the checked-out branch.
    if [ "$dest" = "HEAD" ] || [ "$dest" = "@" ]; then
      dest="$CURRENT"
    fi
    if grep -qE "$PROTECTED" <<<"$dest"; then
      printf '%s' "$dest"
      return 0
    fi
  done
}

on_git() {
  [ "$1" = push ] || return 0
  shift
  CURRENT=$("${GIT[@]}" branch --show-current 2>/dev/null || echo "")
  TARGET=$(protected_target "$@")
  [ -n "$TARGET" ] || return 0
  # stderr is what Claude Code surfaces as the reason a call was blocked.
  {
    echo "BLOCKED: Force push to $TARGET is not allowed."
    echo "Force pushing to protected branches can destroy team history and break CI."
    echo ""
    echo "If you need to update that branch, use:"
    echo "  git pull --rebase origin <branch>"
  } >&2
  exit 2
}

each_git on_git

exit 0
