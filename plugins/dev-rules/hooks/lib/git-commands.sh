#!/usr/bin/env bash
# git-commands.sh - Finds the git commands inside a Bash or PowerShell tool call
#
# Not a hook: the hooks one folder up source it, so that they all read a command
# the same way.
#
#   read_call PreToolUse commit   Reads the tool call from stdin into TOOL and
#                                 CMD. Fails when this is another event or tool,
#                                 or the call never mentions the given word.
#   each_git HANDLER              Calls HANDLER for every git command in CMD, in
#                                 order, with its subcommand and arguments. GIT
#                                 then holds git with the folder of that command.
#
# Words arrive without their quotes, so `"main"` and `main` are the same. What
# only the shell can work out, such as $(...), stays in the word as $UNKNOWN.
# Plain bash and one jq: every process costs 30 ms or more on Windows, and a
# PreToolUse hook that hits its timeout lets the call through unchecked.

UNKNOWN=$'\002' # not \001 or \177: bash 3.2 uses those two inside its own strings
NL=$'\n'
DIR=.         # the folder the command is in, after each `cd`
BEFORE=.      # the one before that, for popd
LOST=0        # 1 once a folder could not be worked out
MISSING=0     # 1 while the command is in a folder that is not there yet
DIRS=()       # the folders to come back to at the end of each ( )

read_call() {
  local event="$1" word="$2" input call
  IFS= read -r -d '' input || true
  # Most calls stop here, before a single process is started.
  [[ "$input" == *"$word"* ]] || return 1

  if ! command -v jq &>/dev/null; then
    NO_JQ=1
    return 0
  fi
  NO_JQ=0
  call=$(jq -r --arg event "$event" \
    'select(.hook_event_name == $event and (.tool_name == "Bash" or .tool_name == "PowerShell"))
     | .tool_name, (.tool_input.command // "")' <<<"$input" 2>/dev/null) || return 1
  # jq ends its lines with CR LF on Windows. A CR left on the last word of a line
  # would make it match nothing ("main\r").
  call="${call//$'\r'/}"
  TOOL="${call%%$'\n'*}"
  CMD="${call#*$'\n'}"
  [ -n "$TOOL" ]
}

each_git() {
  HANDLER="$1"
  drop_bodies
  # A line that ends in \ (in PowerShell in `) goes on in the next one.
  if [ "$TOOL" = PowerShell ]; then
    CMD=${CMD//\`$NL/ }
  else
    CMD=${CMD//\\$NL/}
  fi
  parse "$CMD"
}

# Takes the bodies of heredocs and here-strings out of CMD. They are text, often
# a commit message, and may hold quotes, semicolons and the words "git commit".
# A heredoc that feeds a shell is a script, so that one stays.
drop_bodies() {
  local line="" end="" out=""
  local heredoc='(^|[^<])<<-?[[:blank:]]*["'\'']?([A-Za-z_][A-Za-z0-9_]*)'
  local script='(^|[[:space:];&|(/])(ba|da|z)?sh([[:space:]]|$)'
  local herestring='(^|[[:space:](=,])@(["'\''])[[:blank:]]*$'
  [[ "$CMD" == *'<<'* || "$CMD" == *@[\"\']* ]] || return 0
  while IFS= read -r line; do
    if [ "$TOOL" = PowerShell ]; then
      if [ -z "$end" ]; then
        # An opening that is never closed is text, here and below.
        if [[ "$line" =~ $herestring && "$CMD" == *"$NL${BASH_REMATCH[2]}@"* ]]; then
          end="${BASH_REMATCH[2]}@"
          out+="${line%@*}''"
          continue
        fi
      elif [[ "$line" == "$end"* ]]; then
        line="${line#"$end"}"
        end=""
      else
        continue
      fi
    elif [ -n "$end" ]; then
      [ "${line//[[:blank:]]/}" = "$end" ] && end=""
      continue
    elif [[ "$line" =~ $heredoc ]]; then
      end="${BASH_REMATCH[2]}"
      [[ "$CMD$NL" =~ ${NL}[[:blank:]]*${end}[[:blank:]]*${NL} ]] || end=""
      if [[ "$line" =~ $script ]]; then end=""; fi
    fi
    out+="$line$NL"
  done <<<"$CMD"
  CMD="$out"
}

# --- words ------------------------------------------------------------------
# parse walks over $rest and fills $word and $words. The helpers below it work on
# those same variables: a bash function sees the locals of its caller.

parse() {
  local rest="$1" word="" open=0 skip=0 c
  local -a words=()
  local plain='^[^[:space:];&|()<>"'\''\$`#{},]+'
  local quote="'" single="^'([^']*)'"
  local assign='^\$([A-Za-z_][A-Za-z0-9_]*)([^][:space:];&|()<>"'\''=,{}$`]*)[[:blank:]]*([+*/%?-]*)=[[:blank:]]*(["'\''$]?)'
  local both='^&>+' redirect='^[<>]+[&|]?'
  if [ "$TOOL" = PowerShell ]; then single="^'(([^']|'')*)'"; fi

  while [ -n "$rest" ]; do
    c="${rest:0:1}"
    case "$c" in
      ' ' | $'\t') end_word; take 1 ;;
      ';' | '|' | $'\n') end_command; take 1 ;;
      '&')
        if [[ "$rest" =~ $both ]]; then
          end_word
          skip=1
          take "${#BASH_REMATCH[0]}"
        else
          end_command
          take 1
        fi
        ;;
      '(')
        end_command
        if [ "$TOOL" = Bash ]; then DIRS+=("$DIR"); fi
        take 1
        ;;
      ')')
        end_command
        if [ "$TOOL" = Bash ] && [ ${#DIRS[@]} -gt 0 ]; then
          DIR="${DIRS[${#DIRS[@]} - 1]}"
          unset "DIRS[${#DIRS[@]} - 1]"
        fi
        take 1
        ;;
      '<' | '>')
        # A redirect: the number before it and the file after it are no arguments.
        if [[ "$word" == [0-9*] ]]; then word="" open=0; fi
        end_word
        [[ "$rest" =~ $redirect ]]
        skip=1
        take "${#BASH_REMATCH[0]}"
        ;;
      '#')
        if [ "$open" -eq 1 ]; then
          add "$c" 1
        else
          [[ "$rest" == *"$NL"* ]] || rest=""
          rest="$NL${rest#*"$NL"}"
          take 1
          end_command
        fi
        ;;
      "'")
        if [[ "$rest" =~ $single ]]; then
          c="${BASH_REMATCH[1]}"
          add "" "${#BASH_REMATCH[0]}"
          if [ "$TOOL" = PowerShell ]; then c="${c//$quote$quote/$quote}"; fi
          word+="$c"
        else
          add "$c" 1
        fi
        ;;
      '"') quoted ;;
      "\\" | '`') escape ;;
      '$')
        if [ "$TOOL" = PowerShell ] && [ ${#words[@]} -eq 0 ] && [[ "$word" == "" || "$word" == \[*\] ]] \
          && [[ "$rest" =~ $assign ]]; then
          if [ -n "${BASH_REMATCH[4]}" ] && [ -z "${BASH_REMATCH[2]}${BASH_REMATCH[3]}" ]; then
            # `$dir = 'x'` in PowerShell is `dir=x` in Bash.
            word=""
            add "${BASH_REMATCH[1]}=" $((${#BASH_REMATCH[0]} - 1))
          else
            # `$out = git push`: a command of its own, and nobody knows its output.
            printf -v "VAR_${BASH_REMATCH[1]}" '%s' "$UNKNOWN"
            word="" open=0
            take $((${#BASH_REMATCH[0]} - ${#BASH_REMATCH[4]}))
          fi
        else
          expand
        fi
        ;;
      '{' | '}' | ',')
        if [ "$TOOL" = PowerShell ]; then
          # Script blocks hold commands, and a comma separates arguments.
          if [ "$c" = , ]; then end_word; else end_command; fi
          take 1
        elif [[ "$c" = '{' && "$rest" != '{'[[:space:]]* ]]; then
          add "$UNKNOWN" 1 # {a,b} and {}
        else
          add "$c" 1
        fi
        ;;
      *)
        if [[ "$rest" =~ $plain ]]; then
          add "${BASH_REMATCH[0]}" "${#BASH_REMATCH[0]}"
        else
          add "$c" 1
        fi
        ;;
    esac
  done
  end_command
}

take() {
  rest="${rest:$1}"
}

# Puts text in the current word and moves on by the characters it was read from.
add() {
  word+="$1"
  open=1
  take "$2"
}

end_word() {
  if [ "$open" -eq 1 ] && [ "$skip" -eq 1 ]; then
    skip=0
  elif [ "$open" -eq 1 ]; then
    if [ "$TOOL" = PowerShell ]; then
      word="${word//\\//}"
      if [[ "$word" == @[A-Za-z_]* ]]; then word="$UNKNOWN"; fi # @files holds a list
    fi
    case "$word" in
      '~' | '~/'*) word="$HOME${word#\~}" ;;
      # //host/share: looking there would sign in to that host before anyone has
      # approved the command.
      //*/* | '\\'* | --*=//*/*) word="$UNKNOWN" ;;
    esac
    words+=("$word")
  fi
  word="" open=0
}

end_command() {
  end_word
  skip=0
  if [ ${#words[@]} -gt 0 ]; then run_words "${words[@]}"; fi
  words=()
}

# A double-quoted string, from its opening quote on.
quoted() {
  local text='^[^"\$`]+'
  add "" 1
  while [ -n "$rest" ]; do
    if [[ "$rest" =~ $text ]]; then add "${BASH_REMATCH[0]}" "${#BASH_REMATCH[0]}"; fi
    case "$rest" in
      '""'*) # a quote inside the string in PowerShell, its end in Bash
        if [ "$TOOL" = Bash ]; then take 1; return 0; fi
        add '"' 2
        ;;
      '"'*) take 1; return 0 ;;
      '$'*) expand 1 ;;
      '`'* | "\\"[\"\$\`\\]*) escape ;;
      *) add "\\" 1 ;; # any other character keeps its backslash in a string
    esac
  done
}

# A backslash or a backtick. Each is the escape character of one shell and
# something else in the other.
escape() {
  local inner='^`([^`]*)`'
  case "$TOOL:${rest:0:1}" in
    "Bash:\\" | 'PowerShell:`') add "${rest:1:1}" 2 ;;
    "PowerShell:\\") add "\\" 1 ;;
    *)
      if [[ "$rest" =~ $inner ]]; then
        add "$UNKNOWN" "${#BASH_REMATCH[0]}"
        nested "${BASH_REMATCH[1]}"
      else
        add '`' 1
      fi
      ;;
  esac
}

# A $ and what it stands for. The argument says that it is inside a string.
expand() {
  local name="" value=""
  local variable='^\$((env:)?[A-Za-z_][A-Za-z0-9_]*)' braced='^\$\{((env:)?[A-Za-z_][A-Za-z0-9_]*)\}'
  local braces='^\$\{[^}]*\}' ansi="^\\\$'(([^'\\\\]|\\\\.)*)'"

  if [[ "$rest" == '$('* ]]; then
    take 2
    substitution
    return 0
  elif [[ "$rest" =~ $variable || "$rest" =~ $braced ]]; then
    name="${BASH_REMATCH[1]#env:}"
    value="VAR_$name"
    value="${!value-}"
    case "$name" in
      HOME | USERPROFILE | CLAUDE_PROJECT_DIR) value="${!name-}" ;;
    esac
  elif [[ "$rest" =~ $braces ]]; then
    :
  elif [ "$TOOL" = Bash ] && [ $# -eq 0 ] && [[ "$rest" =~ $ansi ]]; then
    value="${BASH_REMATCH[1]}"
    if [[ "$value" == *\\* ]]; then value=""; fi
  elif [[ "$rest" == '$'[0-9@*#?\$!-]* ]]; then
    add "$UNKNOWN" 2
    return 0
  elif [ "$TOOL" = Bash ] && [ $# -eq 0 ] && [[ "$rest" == '$"'* ]]; then
    add "" 1 # $"..." is a string that gets translated
    return 0
  else
    add '$' 1 # the end of a pattern, as in "\.py$"
    return 0
  fi
  add "${value:-$UNKNOWN}" "${#BASH_REMATCH[0]}"
}

# $( ... ), from behind the bracket on.
substitution() {
  local depth=1 inner="" piece
  local pieces='^([^()"'\''\]+|'\''[^'\'']*'\''|"([^"\]|\\.)*"|\\.|.)'
  while [ -n "$rest" ]; do
    [[ "$rest" =~ $pieces ]]
    piece="${BASH_REMATCH[1]}"
    take "${#piece}"
    case "$piece" in
      '(') depth=$((depth + 1)) ;;
      ')') depth=$((depth - 1)) ;;
    esac
    [ "$depth" -gt 0 ] || break
    inner+="$piece"
  done
  if [[ "$inner" =~ ^[[:space:]]*git[[:space:]]+rev-parse[[:space:]]+--show-toplevel ]]; then
    piece=$(git -C "$DIR" rev-parse --show-toplevel 2>/dev/null || true)
    add "${piece:-$UNKNOWN}" 0
  else
    add "$UNKNOWN" 0
    nested "$inner"
  fi
}

# Commands inside a command run in a shell of their own: a cd there ends there.
nested() {
  local outside="$DIR"
  parse "$1"
  DIR="$outside"
}

# --- commands ---------------------------------------------------------------

# One simple command. Follows cd, looks into `bash -c`, and hands git over.
run_words() {
  local wrapped=0 xargs=0 program
  while [ $# -gt 0 ]; do
    if [[ "$1" =~ ^([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]]; then
      printf -v "VAR_${BASH_REMATCH[1]}" '%s' "${BASH_REMATCH[2]}"
      if [ "$TOOL" = PowerShell ] && [ "$wrapped" -eq 0 ] && [ $# -gt 1 ]; then
        # $files = 'a', 'b' is a list, and $x = 'a' + 'b' something to work out.
        printf -v "VAR_${BASH_REMATCH[1]}" '%s' "$UNKNOWN"
        return 0
      fi
      shift
      continue
    fi
    case "$1" in
      sudo | command | builtin | exec | time | nohup | env | timeout | export | \
        if | then | elif | else | while | until | do | '!' | '{') wrapped=1 ;;
      xargs) wrapped=1 xargs=1 ;;
      -* | [0-9]*) [ "$wrapped" -eq 1 ] || return 0 ;;
      *) break ;;
    esac
    shift
  done
  [ $# -gt 0 ] || return 0

  program="${1##*/}"
  shift
  case "$program" in
    cd | pushd | chdir | sl | [Ss]et-[Ll]ocation | [Pp]ush-[Ll]ocation)
      while [[ "${1:-}" == -?* ]]; do shift; done
      enter "${1:-$HOME}"
      ;;
    popd | [Pp]op-[Ll]ocation) DIR="$BEFORE" ;;
    eval) nested "$*" ;;
    bash | bash.exe | sh | zsh | dash)
      while [ $# -gt 1 ]; do
        if [[ "$1" =~ ^-[a-z]*c$ ]]; then
          local TOOL=Bash
          nested "$2"
          return 0
        fi
        shift
      done
      ;;
    pwsh | pwsh.exe | powershell | powershell.exe)
      while [ $# -gt 1 ]; do
        if [[ "$1" == -[Cc] || "$1" == -[Cc]ommand ]]; then
          local TOOL=PowerShell
          shift
          nested "$*"
          return 0
        fi
        shift
      done
      ;;
    [Gg]it | git.exe)
      # xargs adds arguments that nobody can see here.
      if [ "$xargs" -eq 1 ]; then set -- "$@" "$UNKNOWN"; fi
      git_command "$@"
      ;;
  esac
}

# Moves DIR. A folder that is not there leaves it alone: the cd will fail too.
enter() {
  local to="$1"
  case "$to" in
    *"$UNKNOWN"*)
      LOST=1
      return 0
      ;;
    -) to="$BEFORE" ;;
    /* | [A-Za-z]:*) ;;
    *) to="$DIR/$to" ;;
  esac
  if [ -d "$to" ]; then
    BEFORE="$DIR"
    DIR="$to"
    MISSING=0
  else
    MISSING=1
  fi
}

# Reads the options in front of the subcommand, then calls the handler.
git_command() {
  local outside="$DIR" missing="$MISSING"
  local -a repo=()
  while [ $# -gt 0 ]; do
    case "$1" in
      -C)
        enter "${2:-.}"
        shift
        ;;
      --git-dir | --work-tree)
        repo+=("$1=${2:-}")
        shift
        ;;
      --git-dir=* | --work-tree=*) repo+=("$1") ;;
      -c | --namespace | --config-env) shift ;;
      -*) ;;
      *) break ;;
    esac
    [ $# -eq 0 ] || shift
  done
  # The hook runs before anyone has approved the command, so the repository it
  # names may not start a program of its own through core.fsmonitor.
  GIT=(git -c core.fsmonitor=false -c diff.relative=false -C "$DIR")
  if [ ${#repo[@]} -gt 0 ]; then GIT+=("${repo[@]}"); fi
  if [ $# -gt 0 ]; then "$HANDLER" "$@"; fi
  DIR="$outside" MISSING="$missing"
}
