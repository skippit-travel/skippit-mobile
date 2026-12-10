#!/usr/bin/env bash
# push.sh sent [token]: the messages the backend sent to the Expo push stub of the run's stack (GET /stub/sent), as a JSON
#   array of Expo messages ({"to","title","body","sound","data"}), only those to <token> when given.
# push.sh reset: empty the stub's list (POST /stub/reset).
# push.sh devices <email>: the push tokens the backend holds for that account (skp_push_device), one per line.
# The app registers $PUSH_TOKEN in place of a real Expo token: launch.sh starts Metro with SKIPPIT_STUB_PUSH_TOKEN set to it.
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
usage='usage: push.sh sent [token] | reset | devices <email>'
stub=http://localhost:$EXPO_STUB_PORT

case ${1:?$usage} in
  sent) curl -fsS --max-time 10 "$stub/stub/sent" | jq -c --arg to "${2:-}" '[.[].message | select($to == "" or .to == $to)]' ;;
  reset) curl -fsS --max-time 10 -X POST "$stub/stub/reset" > /dev/null ;;
  devices)
    email=${2:?$usage}
    "$VERIFY_SKILL/bin/db.sh" "select d.token from skp_push_device d join skp_user u on u.id = d.user_fk where u.email = '$email' order by d.token"
    ;;
  *) echo "push.sh: unknown command $1; $usage" >&2; exit 2 ;;
esac
