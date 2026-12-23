# Search yachts for a check-in and check-out date picked on Explore's calendar.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 300
# touches: src/app/(tabs)/index.tsx src/components/general/dates-sheet.tsx src/components/general/date-range-calendar.tsx src/components/search/search-sheet.tsx src/utils/search.ts src/utils/date.ts
# covers: /
# expects: Explore opens on Skippers with an empty Where, Check-in, Check-out, one guest and Filters (index.tsx: ExploreScreen) -> Open Explore
# expects: closing search discards guest changes (search-sheet.tsx: SearchForm) -> Open Explore
# expects: Edit search opens the calendar on the current month, whose previous month and past days cannot be chosen (date-range-calendar.tsx: DateRangeCalendar) -> Choose dates
# expects: the first tapped day is the check-in and a later one the check-out, shown in the sheet as d MMM yyyy (date-range-calendar.tsx: tripAfter, dates-sheet.tsx: DatesPicker) -> Choose dates
# expects: Show results updates the summary and the search sends from and to as yyyy-MM-dd (index.tsx: ExploreScreen, search.ts: searchQuery) -> Choose dates
# expects: a day tapped after a full range, or one on or before a lone check-in, becomes the new check-in (date-range-calendar.tsx: tripAfter) -> Clear dates
# expects: Show results cannot be chosen with a check-in alone (dates-sheet.tsx: DatesPicker) -> Clear dates
# expects: Clear dates and Show results empty both dates and the search sends no from or to (dates-sheet.tsx: DatesPicker, dates-sheet.tsx: change, search.ts: searchQuery) -> Clear dates

a=verify-search-dates-a
export LC_ALL=C
from=$(date -d '+38 days' +%F)
if ((10#${from:8:2} < 3)); then from=$(date -d "$from + 3 days" +%F); fi
to=$(date -d "$from + 3 days" +%F)
label() { date -d "$1" '+%A, %B %-d, %Y'; }
short() { date -d "$1" '+%-d %b %Y'; }

cleanup() { yacht.sh delete "$a" > /dev/null || true; }

yacht.sh create "$a" --from "$(date -d '+35 days' +%F)" --to "$(date -d '+50 days' +%F)" > /dev/null

month=$(date '+%B %Y')
from_day=$(date -d "$from" '+%-d %b')

step "Open Explore" "Open the app; Explore shows Skippers chosen, Where with its placeholder, both dates empty, one guest and Filters."
app.sh reset
maestro.sh flow open-explore <<EOF
- extendedWaitUntil:
    visible:
      text: 'Skippers'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Yachts'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Edit search'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Anywhere'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Any dates · 1 guest'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Filters'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Skippers'
      selected: true
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Yachts'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Yachts'
      selected: true
    timeout: 20000
- takeScreenshot: explore
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit search'
- extendedWaitUntil:
    visible:
      text: 'Where'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Add date'
      index: 1
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '1 guest'
    timeout: 20000
- tapOn:
    text: 'More guests'
- tapOn:
    text: 'Close'
- extendedWaitUntil:
    visible:
      text: 'Any dates · 1 guest'
    timeout: 20000
EOF
mv "$VERIFY_DIR/explore.png" "$EVIDENCE/explore.png"

step "Choose dates" "Choose Yachts, open Edit search, pick a check-in and a check-out five weeks ahead and Show results; both fields show the dates and the yacht search sends them."
maestro.sh flow choose-dates <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Yachts'
- tapOn:
    text: 'Edit search'
- extendedWaitUntil:
    visible:
      text: 'Edit search'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$month'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Previous month'
      enabled: false
    timeout: 20000
EOF
yesterday=$(date -d yesterday +%F)
if [[ ${yesterday:0:7} == $(date +%Y-%m) ]]; then test "$(ui.sh enabled "desc=$(label "$yesterday")")" = false; fi
fault.sh start
dates.sh "$from" "$to"
maestro.sh flow choose-dates-2 <<EOF
- extendedWaitUntil:
    visible:
      text: '$(short "$from")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(short "$to")'
    timeout: 20000
- takeScreenshot: dates-sheet
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show results'
- extendedWaitUntil:
    visible:
      text: '$from_day – $(short "$to") · 1 guest'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Edit search'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '$a'
    direction: DOWN
    timeout: 20000
EOF
mv "$VERIFY_DIR/dates-sheet.png" "$EVIDENCE/dates-sheet.png"
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=1&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow choose-dates-3 <<EOF
- takeScreenshot: dates-results
EOF
mv "$VERIFY_DIR/dates-results.png" "$EVIDENCE/dates-results.png"

step "Clear dates" "Reopen the dates and tap the day before the check-in, then the day before that; each becomes the check-in alone and Show results is off; Show results after Clear dates empties both dates."
fault.sh start
earlier=$(date -d "$from - 1 day" +%F)
earliest=$(date -d "$from - 2 days" +%F)
maestro.sh flow clear-dates <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Edit search'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Edit search'
- tapOn:
    text: '$(label "$earlier")'
- extendedWaitUntil:
    visible:
      text: '$(short "$earlier")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Add date'
    timeout: 20000
- tapOn:
    text: '$(label "$earliest")'
- extendedWaitUntil:
    visible:
      text: '$(short "$earliest")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Add date'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Show results'
      enabled: false
    timeout: 20000
- tapOn:
    text: 'Clear dates'
- extendedWaitUntil:
    visible:
      text: 'Add date'
      index: 1
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Show results'
      enabled: true
    timeout: 20000
- tapOn:
    text: 'Show results'
- extendedWaitUntil:
    visible:
      text: 'Edit search'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Any dates · 1 guest'
    timeout: 20000
EOF
wait_for 10 grep -q 'GET /api/search/yachts?sort=insertedAt%3AASC&guests=1&page=0 -> 200' "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
