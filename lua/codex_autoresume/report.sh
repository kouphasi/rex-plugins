#!/bin/sh

uuid_pattern='[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}'

process_info() {
  /bin/ps -p "$1" -o ppid=,pgid=,tpgid=,tty=,comm= 2>/dev/null
}

foreground_codex() (
  owner=$1
  while [ "$owner" -gt 1 ]; do
    info=$(process_info "$owner") || return 1
    read -r parent group foreground tty command <<EOF_INFO
$info
EOF_INFO
    case ${command##*/} in
      codex)
        [ "$group" = "$foreground" ] || return 1
        printf '%s\n' "$tty" | grep -Eq '^(ttys[0-9]+|pts/[0-9]+)$' || return 1
        printf '%s %s\n' "$owner" "$tty"
        return
        ;;
    esac
    owner=$parent
  done
  return 1
)

launch_info() {
  LC_ALL=C /bin/ps -ww -p "$1" -o lstart=,args= 2>/dev/null
}

startup_conversation() (
  owner=$1
  tty=$(printf '%s' "$2" | tr / -)
  event_id=$3
  launch=$(launch_info "$owner") || return 1
  read -r weekday month day clock year args <<EOF_LAUNCH
$launch
EOF_LAUNCH
  identity=$(printf '%s:%s:%s' "$OSC7577_TOKEN" "$owner" "$weekday $month $day $clock $year" | shasum -a 256) || return 1
  identity=${identity%% *}
  directory=${CODEX_HOME:-"$HOME/.codex"}/rex-codex-resume
  umask 077
  mkdir -p "$directory" || return 1
  state=$directory/$tty.$owner.$identity
  if [ ! -f "$state" ]; then
    explicit=$(printf '%s\n' "$args" |
      sed -nE "s|^(/[^[:cntrl:]]*/)?codex +resume +($uuid_pattern)( .*)?$|\\2|p")
    pending=$(mktemp "$directory/.pending.XXXXXXXX") || return 1
    trap 'rm -f "$pending"' EXIT
    trap 'exit 1' HUP INT TERM
    printf '%s\n' "${explicit:-$event_id}" > "$pending" || return 1
    ln "$pending" "$state" 2>/dev/null || [ -f "$state" ] || return 1

    for old in "$directory/$tty".*.*; do
      [ "$old" != "$state" ] && [ -f "$old" ] || continue
      old_owner=${old#"$directory/$tty."}
      old_owner=${old_owner%%.*}
      case $old_owner in
        ''|*[!0-9]*) continue ;;
      esac
      kill -0 "$old_owner" 2>/dev/null || rm -f "$old"
    done
  fi
  cat "$state"
)

resume_report() (
  body="pid=$1:time=$(date +%s):argv=$(printf '%s' codex | base64),$(printf '%s' resume | base64),$(printf '%s' "$2" | base64)"
  mac=$(printf '%s:%s' "$body" "$OSC7577_TOKEN" | shasum -a 256) || return 1
  printf '\033]7577;%s:mac=%s\007' "$body" "${mac%% *}"
)

main() (
  [ -n "${OSC7577_TOKEN:-}" ] || return 0
  event=$(cat) || return 0
  session_id=$(printf '%s' "$event" | jq -er '
    select(type == "object")
    | select(.hook_event_name == "SessionStart" or .hook_event_name == "UserPromptSubmit" or .hook_event_name == "Stop")
    | .session_id | strings
  ' 2>/dev/null) || return 0
  [ "${#session_id}" -eq 36 ] || return 0
  printf '%s\n' "$session_id" | grep -Eq "^$uuid_pattern$" || return 0
  foreground=$(foreground_codex "$PPID") || return 0
  read -r owner tty <<EOF_OWNER
$foreground
EOF_OWNER
  startup=$(startup_conversation "$owner" "$tty" "$session_id") || return 0
  [ "$startup" = "$session_id" ] || return 0
  transcript=$(printf '%s' "$event" | jq -er '.transcript_path | strings' 2>/dev/null) || return 0
  [ -f "$transcript" ] || return 0
  resume_report "$owner" "$session_id" > "/dev/$tty"
)

case ${0##*/} in
  report.sh) main ;;
esac
