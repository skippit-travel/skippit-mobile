#!/usr/bin/env bash
# photo.sh add: put one 3000x2000 photo in the emulator's photo library, so the app's photo picker offers exactly it
#   (`desc~=^Photo taken on`).
# photo.sh remove: take it out again. Recipes call it from cleanup().
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
photo=/sdcard/Pictures/verify-photo.png
scan() { adb shell content call --uri content://media --method scan_volume --arg external_primary > /dev/null; }

case ${1:?usage: photo.sh add | remove} in
  add)
    file=$VERIFY_SKILL/.cache/verify-photo.png
    [[ -s $file ]] || {
      temporary=$VERIFY_SKILL/.cache/verify-photo.$$.png
      python3 -I "$VERIFY_SKILL/bin/png.py" "$temporary" 3000 2000 cc3604 0b6cff
      mv "$temporary" "$file"
    }
    adb push "$file" "$photo" > /dev/null
    scan
    ;;
  remove)
    adb shell rm -f "$photo"
    scan
    ;;
  *) echo "usage: photo.sh add | remove" >&2; exit 2 ;;
esac
