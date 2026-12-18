#!/usr/bin/env bash
# dates.sh <check-in> <check-out>: in the open "Choose your dates" sheet, page the calendar to each day's month with
#   Next month or Previous month and tap the day (dates as YYYY-MM-DD), as a person picks a range. It reads the month the
#   calendar shows first, so it works from any month. Done stays for the recipe to tap.
# Example: dates.sh 2027-06-07 2027-06-10
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
export LC_ALL=C
month_index() { echo $(($(date -d "$1" +%Y) * 12 + 10#$(date -d "$1" +%m))); }

pick() {
  local day=$1 shown months i taps=''
  shown=$("$VERIFY_SKILL/bin/ui.sh" text 'text~=^(January|February|March|April|May|June|July|August|September|October|November|December) [0-9]{4}$')
  months=$(($(month_index "$day") - $(month_index "1 $shown")))
  for ((i = 0; i < months; i++)); do taps+=$'- tapOn:\n    text: \'Next month\'\n'; done
  for ((i = 0; i > months; i--)); do taps+=$'- tapOn:\n    text: \'Previous month\'\n'; done
  "$VERIFY_SKILL/bin/maestro.sh" flow "dates-$day" > /dev/null <<EOT
$taps- tapOn:
    text: '^$(date -d "$day" '+%A, %B %-d, %Y')(,.*)?'
EOT
}

pick "${1:?usage: dates.sh <check-in> <check-out>}"
pick "${2:?usage: dates.sh <check-in> <check-out>}"
