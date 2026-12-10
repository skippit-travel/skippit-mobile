#!/usr/bin/env bash
# push.sh sent [token]: the messages the backend sent to the Expo push stub of the run's stack (GET /stub/sent), as a JSON
#   array of Expo messages ({"to","title","body","sound","data"}), only those to <token> when given.
# push.sh reset: empty the stub's list (POST /stub/reset).
# push.sh devices <email>: the push tokens the backend holds for that account (skp_push_device), one per line.
# push.sh deliver [token] [type]: hand the newest message the stub got (for <token>, with data.type <type>, when given) to the
#   app on the emulator, shaped as the
#   FCM notification message Expo's push service sends: a root broadcast to the app's Firebase receiver with the notification
#   (title, body, channel: the message's channelId, else "default", Expo's channel for a message without one) and Expo's data
#   keys (title, message, and body: the data as JSON). Firebase shows it itself while the app is in the background, and hands
#   it to expo-notifications in the foreground. The verify build carries a placeholder Firebase config
#   (google-services.stub.json) so that receiver exists; nothing reaches Google. Prints the delivered message.
#   --data-only leaves the notification out, so expo-notifications shows it and keeps a tap's response natively, the way a cold
#   start reads it. A dev build cannot cold-start from a Firebase-shown notification: its dev launcher replaces the launch intent.
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
usage='usage: push.sh sent [token] | reset | devices <email> | deliver [--data-only] [token] [type]'
stub=http://localhost:$EXPO_STUB_PORT

case ${1:?$usage} in
  sent) curl -fsS --max-time 10 "$stub/stub/sent" | jq -c --arg to "${2:-}" '[.[].message | select($to == "" or .to == $to)]' ;;
  reset) curl -fsS --max-time 10 -X POST "$stub/stub/reset" > /dev/null ;;
  devices)
    email=${2:?$usage}
    "$VERIFY_SKILL/bin/db.sh" "select d.token from skp_push_device d join skp_user u on u.id = d.user_fk where u.email = '$email' order by d.token"
    ;;
  deliver)
    shift
    notification=true
    [[ ${1:-} == --data-only ]] && { notification=false; shift; }
    message=$("$0" sent "${1:-}" | jq -ec --arg type "${2:-}" 'map(select($type == "" or .data.type == $type)) | last')
    quoted() { jq -r "$1 | @sh" <<< "$message"; }
    title=$(quoted '.title // ""') body=$(quoted '.body // ""') channel=$(quoted '.channelId // "default"')
    extras="--es title $title --es message $body --es body $(quoted '.data // {} | tojson') --es channelId $channel"
    $notification && extras+=" --es gcm.n.e 1 --es gcm.notification.title $title --es gcm.notification.body $body --es gcm.notification.android_channel_id $channel"
    adb shell "am broadcast -n gr.skippit.app/com.google.firebase.iid.FirebaseInstanceIdReceiver -a com.google.android.c2dm.intent.RECEIVE \
      --es google.message_id verify-$EPOCHREALTIME $extras" |
      grep -q 'Broadcast completed' || { echo "push.sh: the broadcast to the app's Firebase receiver failed" >&2; exit 1; }
    echo "$message"
    ;;
  *) echo "push.sh: unknown command $1; $usage" >&2; exit 2 ;;
esac
