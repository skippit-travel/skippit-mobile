#!/usr/bin/env bash
# clock.sh ahead <seconds>: move the emulator's clock that far past the host's time, with automatic time off, so the app
#   sees its tokens as expired (the access token lives 600 s). Needs adbd as root, which launch.sh sets.
# clock.sh reset: set the clock back to the host's time and turn automatic time on again. Recipes call it from cleanup().
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
usage='usage: clock.sh ahead <seconds> | reset'
case ${1:?$usage} in
  ahead)
    adb shell settings put global auto_time 0
    adb shell date "@$((EPOCHSECONDS + ${2:?$usage}))" > /dev/null
    ;;
  reset)
    adb shell date "@$EPOCHSECONDS" > /dev/null
    adb shell settings put global auto_time 1
    ;;
  *) echo "clock.sh: unknown command $1; $usage" >&2; exit 2 ;;
esac
