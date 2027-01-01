#!/usr/bin/env bash
# secret-guard.sh - Blocks commits containing potential secrets
# Hook event: PreToolUse, matcher Bash|PowerShell (registered in hooks/hooks.json)
#
# Scans what the commit will actually contain for patterns that indicate
# hardcoded secrets: API keys, tokens, passwords, connection strings, private
# keys. That is the staged content, plus what the command itself puts into the
# commit: files of a `git add` in front of it, every tracked modification with
# -a / --all, and files named in the commit. The hook runs before the command, so
# it cannot see a file that the same command writes. Placeholders, such as
# password = "${DB_PASSWORD}", pass.
# Exits 2 to block the commit if secrets are found (exit 1 would not block).

set -euo pipefail

source "${BASH_SOURCE[0]%/*}/lib/git-commands.sh"

read_call PreToolUse commit || exit 0
if [ "$NO_JQ" -eq 1 ]; then
  # stdout on exit 0 only reaches the debug log, so a plain echo would tell
  # nobody the guard is off. `systemMessage` is the documented way to show the
  # user a message. https://code.claude.com/docs/en/hooks#json-output
  printf '%s\n' '{"systemMessage":"secret-guard: jq is not on PATH, so this hook cannot read its input. Install jq to enable the guard."}'
  exit 0
fi

# Patterns that indicate hardcoded secrets. These are POSIX EREs for grep -E:
# use [[:space:]] rather than \s, which is literal `\` and `s` inside a bracket
# expression, and a real ' rather than \x27, which grep -E does not decode.
PATTERNS=(
  'AKIA[0-9A-Z]{16}'                    # AWS access key
  'sk-[a-zA-Z0-9]{20,}'                 # OpenAI/Stripe secret key
  'sk-(proj|svcacct|admin)-[a-zA-Z0-9_-]{20,}'  # OpenAI project/service key
  'sk-ant-[a-zA-Z0-9_-]{20,}'           # Anthropic API key
  'ghp_[a-zA-Z0-9]{36}'                 # GitHub personal access token
  'gho_[a-zA-Z0-9]{36}'                 # GitHub OAuth token
  'github_pat_[a-zA-Z0-9_]{22,}'        # GitHub fine-grained token
  'glpat-[a-zA-Z0-9-]{20}'              # GitLab personal access token
  'xox[bpors]-[a-zA-Z0-9-]+'            # Slack token
  "password[[:space:]]*=[[:space:]]*[\"'][^\"']+[\"']?"  # password = "..." or '...'
  "secret[[:space:]]*=[[:space:]]*[\"'][^\"']+[\"']?"    # secret = "..." or '...'
  'PRIVATE KEY-----'                     # Private key block
  'mongodb(\+srv)?://[^/[:space:]]+:[^/[:space:]]+@'  # MongoDB URI with creds
  'postgres(ql)?://[^/[:space:]]+:[^/[:space:]]+@'    # Postgres URI with creds
)

# What may stand where a password would: a variable, or a word that says itself
# that it is none. Always compared with the whole value, never with a part of it.
VARIABLE='\$\{(env:)?[A-Za-z_][][A-Za-z0-9_.]*(:[-?])?\}|\$[A-Z_][A-Z0-9_]*|\$?\{\{[][[:space:]A-Za-z0-9_.]+\}\}'
WORD='postgres|password|PASSWORD|passwd|pass|changeme|CHANGEME|change-me|example|placeholder|<[A-Za-z][A-Za-z_ -]*>|your[-_][a-z_-]+|x{3,}|X{3,}|\*{3,}'
EXAMPLE_URI="^[a-z+]+://([^:@\$]+|$VARIABLE):($VARIABLE|$WORD)@\$"
EXAMPLE_VALUE="^($VARIABLE|$WORD)\$"

# Sets WIDE to the same pattern for UTF-16, which Out-File writes in Windows
# PowerShell: there a NUL byte follows every character.
widen() {
  local rest="$1"
  local character='^(\[([^][]|\[:[a-z]+:\])+\]|\\.|[^(){}*+?|])' operator='^(\{[0-9,]+\}|.)'
  WIDE=""
  while [ -n "$rest" ]; do
    if [[ "$rest" =~ $character ]]; then
      WIDE+="(${BASH_REMATCH[1]}[^[:print:]])"
    else
      [[ "$rest" =~ $operator ]]
      WIDE+="${BASH_REMATCH[1]}"
    fi
    rest="${rest:${#BASH_REMATCH[1]}}"
  done
}

ANY_PATTERN=()
WIDE_PATTERNS=()
for pattern in "${PATTERNS[@]}"; do
  widen "$pattern"
  WIDE_PATTERNS+=("$WIDE")
  ANY_PATTERN+=(-e "$pattern" -e "$WIDE")
done

COMMITS=0   # commits seen so far
FOUND=""    # one line per file and pattern, for the commits seen so far
ADDED=""    # the same for files of a `git add` that no commit has taken yet
TAKEN=""    # files the command stages again, so their staged copy is replaced
FILES=()    # files to look at, as paths from the top of the repository
LINES=""    # what scan found in them
NEW_TOP=""  # the folder of a repository that the command itself creates
NEW_GIT=""  # an empty one that stands in for it
NO_REPO=0   # 1 once there was no repository to look at

# Whether the text that a pattern matched is a placeholder.
placeholder() {
  local value quote
  case "$1" in
    AKIA*) [[ "$1" == *EXAMPLE ]] ;; # the keys in the AWS documentation
    *://*) [[ "$1" =~ $EXAMPLE_URI ]] ;;
    *[\"\']*)
      value="${1#*[\"\']}"
      quote="${1:${#1}-${#value}-1:1}"
      [[ "$value" == *"$quote" && "${value%?}" =~ $EXAMPLE_VALUE ]]
      ;;
    *) return 1 ;;
  esac
}

# Adds a line to LINES for each pattern that finds a secret in TEXT.
judge() {
  local label="$1" file="$2" text="$3" i line known=0
  for i in "${!PATTERNS[@]}"; do
    [[ "$text" =~ ${PATTERNS[i]} ]] || continue
    known=1
    if placeholder "${BASH_REMATCH[0]}"; then continue; fi
    line="  $file ($label) matches: ${PATTERNS[i]}$NL"
    [[ "$LINES" == *"$line"* ]] || LINES+="$line"
  done
  # git grep matched it, but bash cannot read it, such as Latin-1 in a UTF-8 shell.
  [ "$known" -eq 1 ] || LINES+="  $file ($label) matches a secret pattern$NL"
}

# scan LABEL OPTION...: looks for the patterns in FILES and writes LINES. The
# options tell git grep which copy to read: --cached is the staged one.
# One git grep reads many files, and a second pass reads the matches only when the
# first one found something, so a big commit stays well inside the timeout.
scan() {
  local label="$1" file="" text="" last="" part size=0 left=${#FILES[@]}
  local -a grep batch=() hits=()
  shift
  grep=("${GIT[@]}" grep -zaE --full-name --no-color --no-line-number --no-column --no-heading \
    --no-recurse-submodules "$@")
  LINES=""
  [ "$left" -gt 0 ] || return 0
  for part in "${FILES[@]}"; do
    batch+=(":(top,literal)$part")
    size=$((size + ${#part} + 20))
    left=$((left - 1))
    # A command line holds 32,767 characters on Windows.
    [ "$size" -gt 20000 ] || [ "$left" -eq 0 ] || continue
    while IFS= read -r -d '' part; do
      hits+=(":(top,literal)$part")
    done < <("${grep[@]}" -l "${ANY_PATTERN[@]}" -- "${batch[@]}" 2>/dev/null)
    batch=() size=0
    [ ${#hits[@]} -gt 0 ] || continue

    # The brackets keep git from searching the rest of the file for every pattern
    # after each match, which takes half a minute for 10,000 of them.
    # Each match is FILE, a NUL, the text and a newline. UTF-16 text has NULs of
    # its own, and only the newline ends it.
    file="" text="" last=""
    while IFS= read -r -d '' part || [ -n "$part" ]; do
      if [ -z "$file" ]; then
        file="$part"
      elif [[ "$part" == *"$NL"* ]]; then
        text+="${part%%"$NL"*}"
        if [ "$file$NL$text" != "$last" ]; then judge "$label" "$file" "$text"; fi
        last="$file$NL$text" text="" file="${part#*"$NL"}"
      else
        text+="$part"
      fi
    done < <("${grep[@]}" -o \( "${ANY_PATTERN[@]}" \) -- "${hits[@]}" 2>/dev/null)
    # A git too old for -o (before 2.19) names no match, so the files themselves count.
    if [ -z "$last" ]; then LINES+="  ${#hits[@]} file(s) ($label) match a secret pattern$NL"; fi
    hits=()
  done
}

# Sets FILES to what `git ls-files` lists for these arguments.
list_files() {
  local file
  FILES=()
  while IFS= read -r -d '' file; do
    [[ "$file" != */ ]] || continue # a repository inside this one
    FILES+=("$file")
    TAKEN+="/$DIR//$file//"
  done < <("${GIT[@]}" ls-files -z --full-name "$@" 2>/dev/null)
}

on_git() {
  if [ -n "$NEW_TOP" ] && [[ "$(cd "$DIR" && pwd -P)/" == "${NEW_TOP%/}/"* ]]; then
    GIT+=("--git-dir=$NEW_GIT/.git" "--work-tree=$NEW_TOP")
  fi
  case "$1" in
    init) on_init "${@:2}" ;;
    add | stage) on_add "${@:2}" ;;
    commit) on_commit "${@:2}" ;;
  esac
}

# After a `git init` the files belong to a repository that is not there yet. An
# empty one outside the folder answers for it, so that nothing is created here.
on_init() {
  local top="$DIR"
  while [ $# -gt 0 ]; do
    case "$1" in
      --bare) return 0 ;;
      -b | --initial-branch | --separate-git-dir | --object-format | --ref-format) shift ;;
      -*) ;;
      /* | [A-Za-z]:*) top="$1" ;;
      *) top="$DIR/$1" ;;
    esac
    [ $# -eq 0 ] || shift
  done
  if [ "$MISSING" -eq 1 ] || [ ! -d "$top" ]; then
    NO_REPO=1
  elif [ ! -e "$top/.git" ] && [ -z "$NEW_GIT" ]; then
    if NEW_GIT=$(mktemp -d); then
      trap 'rm -rf "$NEW_GIT"' EXIT
      if git init -q --template= "$NEW_GIT" &>/dev/null; then NEW_TOP=$(cd "$top" && pwd -P); fi
    fi
  fi
}

# A `git add` stages its files after this hook has run, so read them now.
on_add() {
  local everything=0
  local -a paths=() untracked=(-o --exclude-standard)
  while [ $# -gt 0 ]; do
    case "$1" in
      --) paths+=("${@:2}"); break ;;
      --all | --no-ignore-removal) everything=1 ;;
      --update) everything=1 untracked=() ;;
      --force) untracked=(-o) ;;
      --dry-run) return 0 ;;
      --pathspec-from-file*) paths+=("$UNKNOWN") ;;
      --*) ;;
      -*)
        [[ "$1" != *n* ]] || return 0
        [[ "$1" != *[Au]* ]] || everything=1
        [[ "$1" != *f* ]] || untracked=(-o)
        [[ "$1" != *u* ]] || untracked=()
        ;;
      *) paths+=("$1") ;;
    esac
    shift
  done
  # A path that only the shell can work out may be any changed file.
  [[ "${paths[*]-}" != *"$UNKNOWN"* ]] || paths=(:/)
  if [ ${#paths[@]} -eq 0 ]; then
    [ "$everything" -eq 1 ] || return 0
    paths=(:/)
  fi
  list_files -m ${untracked[@]+"${untracked[@]}"} -- "${paths[@]}"
  scan "added by this command" --untracked --no-exclude-standard
  ADDED+="$LINES"
}

on_commit() {
  local all=0 include=0 flags file
  local -a paths=() only=()
  while [ $# -gt 0 ]; do
    case "$1" in
      --) paths+=("${@:2}"); break ;;
      --all | --patch | --interactive | --pathspec-from-file=*) all=1 ;;
      --include) include=1 ;;
      --pathspec-from-file) all=1; shift ;;
      --message | --file | --reedit-message | --reuse-message | --author | --date | \
        --template | --cleanup | --fixup | --squash | --trailer) shift ;;
      --*) ;;
      -*)
        # Short flags can be bundled. The rest of the word, or the next one, is
        # the value of -m, -F, -c, -C and -t; -S and -u take only the rest.
        flags="${1#-}"
        while [ -n "$flags" ]; do
          case "$flags" in
            [ap]*) all=1 ;;
            i*) include=1 ;;
            [mFcCt]) shift; break ;;
            [mFcCtSu]*) break ;;
          esac
          flags="${flags#?}"
        done
        ;;
      *) paths+=("$1") ;;
    esac
    [ $# -eq 0 ] || shift
  done
  if [[ "${paths[*]-}" == *"$UNKNOWN"* ]]; then
    all=1
    paths=()
  fi

  COMMITS=$((COMMITS + 1))
  FOUND+="$ADDED"
  ADDED=""

  # Files the commit stages by itself come from the working tree.
  if [ "$all" -eq 1 ]; then
    list_files -m -- :/
    scan "unstaged, staged by -a" --untracked --no-exclude-standard
    FOUND+="$LINES"
  elif [ ${#paths[@]} -gt 0 ]; then
    list_files -m -- "${paths[@]}"
    scan "unstaged, named in the commit" --untracked --no-exclude-standard
    FOUND+="$LINES"
    # `git commit <path>` leaves everything else that is staged out.
    if [ "$include" -eq 0 ] && "${GIT[@]}" ls-files --error-unmatch -- "${paths[@]}" &>/dev/null; then
      only=(-- "${paths[@]}")
    fi
  fi

  # Scan the staged blobs, not the working tree: a secret that was staged and then
  # edited out of the working copy still lands in the commit. Filenames arrive
  # NUL-separated so paths containing spaces survive.
  FILES=()
  while IFS= read -r -d '' file; do
    [[ "$TAKEN" == *"/$DIR//$file//"* ]] || FILES+=("$file")
  done < <("${GIT[@]}" diff --cached -z --name-only --diff-filter=d ${only[@]+"${only[@]}"} 2>/dev/null)
  if [ ${#FILES[@]} -eq 0 ] && [ -z "$TAKEN" ] && ! "${GIT[@]}" rev-parse --git-dir &>/dev/null; then
    NO_REPO=1
  fi
  scan "staged" --cached
  FOUND+="$LINES"
}

each_git on_git

if [ -n "$FOUND" ]; then
  # stderr is what Claude Code surfaces as the reason a call was blocked.
  {
    echo "BLOCKED: Potential secrets detected in the content this commit would include:"
    echo ""
    printf '%s\n' "$FOUND"
    echo "Remove secrets from these files before committing."
    echo "Use environment variables or .env files (gitignored) instead."
  } >&2
  exit 2
fi

if [ "$COMMITS" -gt 0 ] && [ "$LOST" -eq 1 ]; then
  printf '%s\n' '{"systemMessage":"secret-guard: this command changes to a folder that is only known when it runs, so its commit may not have been checked. Write the folder out to have it checked."}'
elif [ "$COMMITS" -gt 0 ] && [ "$NO_REPO" -eq 1 ]; then
  printf '%s\n' '{"systemMessage":"secret-guard: there is no repository yet in the folder of this commit, so the commit was not checked. Create the repository and its files in a command of their own to have it checked."}'
fi

exit 0
