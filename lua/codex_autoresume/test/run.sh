#!/bin/sh
set -eu
cd "$(dirname "$0")"
. ../report.sh

test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT
CODEX_HOME=$test_dir
OSC7577_TOKEN=test-token

assert_equal() {
  if [ "$1" != "$2" ]; then
    printf 'Expected %s, got %s\n' "$2" "$1" >&2
    exit 1
  fi
}

process_info() {
  case $1 in
    50) printf '42 50 0 ?? sh\n' ;;
    42) printf '12 42 42 ttys007 /opt/bin/codex\n' ;;
  esac
}

assert_equal "$(foreground_codex 50)" '42 ttys007'

process_info() {
  case $1 in
    50) printf '42 50 0 ?? codex\n' ;;
    42) printf '12 42 42 ttys007 codex\n' ;;
  esac
}

if foreground_codex 50; then
  printf 'A detached Codex must not use the parent Codex terminal\n' >&2
  exit 1
fi

launch_info() {
  printf 'Wed Dec 16 23:00:00 2026 codex\n'
}

assert_equal "$(startup_conversation 42 ttys007 first)" first
assert_equal "$(startup_conversation 42 ttys007 second)" first
assert_equal "$(startup_conversation 43 ttys007 second)" second

session_id=01234567-89ab-4def-8abc-0123456789ab
launch_info() {
  printf 'Wed Dec 16 23:00:00 2026 /opt/bin/codex resume %s\n' "$session_id"
}

assert_equal "$(startup_conversation 42 ttys008 other)" "$session_id"

date() {
  printf '123\n'
}

wire=$(resume_report 42 "$session_id")
body='pid=42:time=123:argv=Y29kZXg=,cmVzdW1l,MDEyMzQ1NjctODlhYi00ZGVmLThhYmMtMDEyMzQ1Njc4OWFi'
mac=$(printf '%s:%s' "$body" "$OSC7577_TOKEN" | shasum -a 256)
assert_equal "$wire" "$(printf '\033]7577;%s:mac=%s\007' "$body" "${mac%% *}")"
printf 'Codex resume tests passed\n'
