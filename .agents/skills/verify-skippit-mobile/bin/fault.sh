#!/usr/bin/env bash
# fault.sh start [<METHOD> <path prefix> <status | +seconds>]...: give the run's fault proxy (bin/fault-proxy.py, which launch.sh puts
#   between the emulator and the backend) these rules, answered in order, each once, and empty its request log. With no
#   rules it only empties the log, so a recipe can read which requests the app sent from then on.
# fault.sh log: print the proxy's request log ("<METHOD> <path> -> <status>").
# fault.sh stop: remove the rules, so every request reaches the backend. Recipes call it from cleanup().
# Example: fault.sh start POST /authentication/forgot 500
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/common.sh"
usage='usage: fault.sh start [<METHOD> <path prefix> <status>]... | log | stop'
rules=$RUN/fault-rules log_file=$RUN/fault-proxy.log

case ${1:?$usage} in
  start)
    shift
    (($# % 3 == 0)) || { echo "$usage" >&2; exit 2; }
    : > "$log_file"
    (($#)) && printf '%s %s %s\n' "$@" > "$rules.new" || : > "$rules.new"
    mv "$rules.new" "$rules"
    ;;
  log) cat "$log_file" ;;
  stop) : > "$rules" ;;
  *) echo "fault.sh: unknown command $1; $usage" >&2; exit 2 ;;
esac
