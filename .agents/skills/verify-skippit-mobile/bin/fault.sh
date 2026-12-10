#!/usr/bin/env bash
# fault.sh start <METHOD> <path prefix> <status>: start bin/fault-proxy.py, which answers the first matching request with
#   that status once and forwards everything else to the backend, and point the emulator's API port at it with adb reverse.
# fault.sh log: print the proxy's request log ("<METHOD> <path> -> <status>").
# fault.sh stop: point the API port back at the backend and stop the proxy. Recipes call it from cleanup().
# Example: fault.sh start POST /authentication/forgot 500
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/common.sh"
source "$VERIFY_SKILL/bin/env.sh"
usage='usage: fault.sh start <METHOD> <path prefix> <status> | log | stop'
pid_file=$RUN/fault-proxy.pid log_file=$RUN/fault-proxy.log

case ${1:?$usage} in
  start)
    [[ $# == 4 ]] || { echo "$usage" >&2; exit 2; }
    "$0" stop
    port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
    : > "$log_file"
    (exec env "$MARKER=$VERIFY_RUN_ID" setsid python3 "$VERIFY_SKILL/bin/fault-proxy.py" "$port" "$API_PORT" "$log_file" "$2" "$3" "$4" \
      > "$LOGS/fault-proxy.out" 2>&1 < /dev/null &
      echo "$! $(proc_start $!)" > "$pid_file")
    probe "fault proxy on port $port" curl -s -o /dev/null "http://127.0.0.1:$port/" > /dev/null
    adb reverse "tcp:$API_PORT" "tcp:$port" > /dev/null
    ;;
  log) cat "$log_file" ;;
  stop)
    adb reverse "tcp:$API_PORT" "tcp:$API_PORT" > /dev/null
    if [[ -f $pid_file ]]; then
      if alive "$pid_file"; then kill "$(cut -d' ' -f1 "$pid_file")"; fi
      rm -f "$pid_file"
    fi
    ;;
  *) echo "fault.sh: unknown command $1; $usage" >&2; exit 2 ;;
esac
