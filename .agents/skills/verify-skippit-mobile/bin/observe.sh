#!/usr/bin/env bash
# observe.sh <path prefix>: save the app's state for a failed step: <prefix>.png (screenshot), <prefix>.xml (screen tree),
# and <prefix>.txt with the last backend response api.sh received and the app's JavaScript log lines from logcat.
set -uo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
: "${VERIFY_DIR:=$VERIFY_SKILL/.cache/manual}"
export ANDROID_SERIAL=emulator-5554
out=${1:?usage: observe.sh <path prefix>}
mkdir -p "$(dirname "$out")"
"$VERIFY_SKILL/bin/ui.sh" shot "$out.png" > /dev/null 2>&1
"$VERIFY_SKILL/bin/ui.sh" dump "$out.xml" > /dev/null 2>&1
{
  [[ -f $VERIFY_DIR/api-last.txt ]] && { echo "last api.sh response:"; cat "$VERIFY_DIR/api-last.txt"; echo; }
  echo "app log (ReactNativeJS, last 60 lines):"
  timeout 20 adb logcat -d -s ReactNativeJS:V 2> /dev/null | tail -n 60
} > "$out.txt"
exit 0
