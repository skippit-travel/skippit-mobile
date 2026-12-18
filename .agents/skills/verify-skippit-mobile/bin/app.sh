#!/usr/bin/env bash
# app.sh launch: stop the app and open it on the run's Metro (the dev client's deep link, with its onboarding screen,
#   tools button and dev menu off); returns when the tab bar shows.
# app.sh reset: clear the app's data (signed out, nothing in its secure store), grant the notification permission (so the
#   permission dialog the app shows after a sign-in stays out of the way), then launch it.
# app.sh reset-unasked: the same, with the notification permission left unanswered, so the app asks for it.
# app.sh restart: stop the app and launch it again with its data kept, as a person reopening it.
# app.sh stop: stop the app.
# app.sh connect: open the run's Metro from the dev launcher without stopping the app, as picking the server there does: a dev
#   build that starts cold (from a notification tap) stops at its launcher, while a release build opens the app at once.
# app.sh open <path>: open skippit://<path> in the running app.
# app.sh link <url>: hand the app a web link, as Android does with a link from an email once it knows the site is Skippit's. A
#   local build claims no links, so this names the app's activity.
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
package=gr.skippit.app
usage='usage: app.sh launch|reset|reset-unasked|restart|stop|connect|open <path>|link <url>'

connect() {
  local url
  url="skippit://?__expo_url=$(jq -rn --arg u "$METRO" '$u | @uri')&__expo_disable_onboarding=1&__expo_disable_fab=1&__expo_disable_auto_launch=1"
  adb shell "am start -a android.intent.action.VIEW -d '$url' $package" > /dev/null
}

launch() {
  adb shell am force-stop "$package"
  connect
  # slow: the first launch after Metro starts bundles the app
  "$VERIFY_SKILL/bin/maestro.sh" flow app-launch > /dev/null <<'EOF'
- extendedWaitUntil:
    visible: Explore
    timeout: 90000
EOF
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
  connect) connect ;;
  open) adb shell "am start -a android.intent.action.VIEW -d 'skippit://${2:?$usage}' $package" > /dev/null ;;
  link) adb shell "am start -a android.intent.action.VIEW -c android.intent.category.BROWSABLE -d '${2:?$usage}' -n $package/.MainActivity" > /dev/null ;;
  *) echo "app.sh: unknown command $1; $usage" >&2; exit 2 ;;
esac
