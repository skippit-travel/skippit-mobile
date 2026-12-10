#!/usr/bin/env bash
# app.sh launch: stop the app and open it on the run's Metro (the dev client's deep link, with its onboarding screen,
#   tools button and dev menu off); returns when the tab bar shows.
# app.sh reset: clear the app's data (signed out, nothing in its secure store), grant the notification permission (so the
#   permission dialog the app shows after a sign-in stays out of the way), then launch it.
# app.sh reset-unasked: the same, with the notification permission left unanswered, so the app asks for it.
# app.sh restart: stop the app and launch it again with its data kept, as a person reopening it.
# app.sh stop: stop the app.
# app.sh open <path>: open skippit://<path> in the running app, as a link from an email would (auth/verify/<token>).
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
package=gr.skippit.app
usage='usage: app.sh launch|reset|reset-unasked|restart|stop|open <path>'

launch() {
  local url
  url="skippit://?__expo_url=$(jq -rn --arg u "$METRO" '$u | @uri')&__expo_disable_onboarding=1&__expo_disable_fab=1&__expo_disable_auto_launch=1"
  adb shell am force-stop "$package"
  adb shell "am start -a android.intent.action.VIEW -d '$url' $package" > /dev/null
  "$VERIFY_SKILL/bin/ui.sh" wait 'desc=Explore' 90 > /dev/null # slow: the first launch after Metro starts bundles the app
}

case ${1:?$usage} in
  launch | restart) launch ;;
  reset)
    adb shell pm clear "$package" > /dev/null
    adb shell pm grant "$package" android.permission.POST_NOTIFICATIONS
    launch
    ;;
  reset-unasked)
    adb shell pm clear "$package" > /dev/null
    launch
    ;;
  stop) adb shell am force-stop "$package" ;;
  open) adb shell "am start -a android.intent.action.VIEW -d 'skippit://${2:?$usage}' $package" > /dev/null ;;
  *) echo "app.sh: unknown command $1; $usage" >&2; exit 2 ;;
esac
