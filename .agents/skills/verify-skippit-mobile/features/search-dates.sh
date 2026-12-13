# Search yachts for a check-in and check-out date picked on Explore's calendar.
# touches: src/app/(tabs)/index.tsx src/components/general/dates-sheet.tsx src/components/general/date-range-calendar.tsx src/components/general/field-button.tsx src/utils/search.ts src/utils/date.ts
# covers: /
# expects: Explore opens on Skippers with an empty Where, Check-in, Check-out, one guest and Filters (index.tsx: ExploreScreen) -> Open Explore
# expects: Check-in opens the calendar on the current month, whose previous month and past days cannot be chosen (date-range-calendar.tsx: DateRangeCalendar) -> Choose dates
# expects: the first tapped day is the check-in and a later one the check-out, shown in the sheet as d MMM yyyy (date-range-calendar.tsx: nextRange, dates-sheet.tsx: DatesPicker) -> Choose dates
# expects: Done fills Check-in and Check-out and the search sends from and to as yyyy-MM-dd (index.tsx: ExploreScreen, search.ts: searchQuery) -> Choose dates
# expects: a day tapped after a full range, or one on or before a lone check-in, becomes the new check-in (date-range-calendar.tsx: nextRange) -> Clear dates
# expects: Done cannot be chosen with a check-in alone (dates-sheet.tsx: DatesPicker) -> Clear dates
# expects: Clear dates and Done empty both dates and the search sends no from or to (dates-sheet.tsx: DatesPicker, search.ts: searchQuery) -> Clear dates

a=verify-search-dates-a
export LC_ALL=C
from=$(date -d '+38 days' +%F)
if ((10#${from:8:2} < 3)); then from=$(date -d "$from + 3 days" +%F); fi
to=$(date -d "$from + 3 days" +%F)
label() { date -d "$1" '+%A, %B %-d, %Y'; }
short() { date -d "$1" '+%-d %b %Y'; }

cleanup() { yacht.sh delete "$a" > /dev/null || true; }

yacht.sh create "$a" --from "$(date -d '+35 days' +%F)" --to "$(date -d '+50 days' +%F)" > /dev/null

step "Open Explore" "Open the app; Explore shows Skippers chosen, Where with its placeholder, both dates empty, one guest and Filters."
app.sh reset
ui.sh wait 'desc=Skippers' 'desc=Yachts' 'desc=Where' 'text=Anywhere or a place you choose' 'desc=Check-in' 'desc=Check-out' 'text=Add date@2' 'desc=1 guest' 'desc=Filters' > /dev/null
test "$(ui.sh selected 'desc=Skippers')" = true
test "$(ui.sh selected 'desc=Yachts')" = false
ui.sh shot "$EVIDENCE/explore.png"

step "Choose dates" "Choose Yachts, open Check-in, pick a check-in and a check-out five weeks ahead and Done; both fields show the dates and the yacht search sends them."
ui.sh tap 'desc=Yachts'
ui.sh tap 'desc=Check-in'
ui.sh wait 'text=Choose your dates' "text=$(date '+%B %Y')" > /dev/null
test "$(ui.sh enabled 'desc=Previous month')" = false
yesterday=$(date -d yesterday +%F)
if [[ ${yesterday:0:7} == $(date +%Y-%m) ]]; then test "$(ui.sh enabled "desc=$(label "$yesterday")")" = false; fi
fault.sh start
dates.sh "$from" "$to"
ui.sh wait "text=$(short "$from")" "text=$(short "$to")" > /dev/null
ui.sh shot "$EVIDENCE/dates-sheet.png"
ui.sh tap 'desc=Done'
ui.sh wait "text=$(short "$from")" "text=$(short "$to")" 'desc=Where' > /dev/null
ui.sh scroll "desc=$a" > /dev/null
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=1&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh shot "$EVIDENCE/dates-results.png"

step "Clear dates" "Reopen the dates and tap the day before the check-in, then the day before that; each becomes the check-in alone and Done is off; Done after Clear dates empties both dates."
fault.sh start
earlier=$(date -d "$from - 1 day" +%F)
earliest=$(date -d "$from - 2 days" +%F)
ui.sh scroll 'desc=Check-in' 8 up > /dev/null
ui.sh tap 'desc=Check-in'
ui.sh tap "desc=$(label "$earlier")"
ui.sh wait "text=$(short "$earlier")" 'text=Add date' > /dev/null
ui.sh tap "desc=$(label "$earliest")"
ui.sh wait "text=$(short "$earliest")" 'text=Add date' > /dev/null
test "$(ui.sh enabled 'desc=Done')" = false
ui.sh tap 'desc=Clear dates'
ui.sh wait 'text=Add date@2' > /dev/null
test "$(ui.sh enabled 'desc=Done')" = true
ui.sh tap 'desc=Done'
ui.sh wait 'desc=Check-in' 'text=Add date@2' > /dev/null
wait_for 10 grep -q 'GET /api/search/yachts?sort=insertedAt%3AASC&guests=1&page=0 -> 200' "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
