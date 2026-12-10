#!/usr/bin/env bash
# server-errors.sh <epoch seconds>: print the errors logged since that time, each with its stack trace: the backend's `app`
# container (ERROR lines), and Metro's log (its last 200 lines when it changed since: bundling errors and the app's
# uncaught JavaScript errors). Prints nothing when there are none.
set -uo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/common.sh"
since=${1:?usage: server-errors.sh <epoch seconds>}
errors_of() {
  awk -v pattern="$1" -v source="$2" '
    $0 ~ pattern { if (open) print ""; print "[" source "] " $0; open = 1; next }
    open && /^([[:space:]]|Caused by|\.\.\. )/ { print; next }
    { open = 0 }'
}
project=$(recorded backend-project)
if [[ -n $project ]]; then
  container=$(docker ps -aq --filter "label=com.docker.compose.project=$project" --filter "label=com.docker.compose.service=app" | head -n 1)
  [[ -n $container ]] && docker logs --since "$since" "$container" 2>&1 | errors_of ' ERROR |Exception in thread' backend
fi
if [[ -f $LOGS/metro.log && $(stat -c %Y "$LOGS/metro.log") -ge $since ]]; then
  tail -n 200 "$LOGS/metro.log" | errors_of 'ERROR|Error:|Unable to resolve' metro
fi
exit 0
