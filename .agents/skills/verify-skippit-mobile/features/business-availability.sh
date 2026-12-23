# Set the days guests can book your listing, with their daily price.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/listings/[id]/availability.tsx src/components/business/daily-price-sheet.tsx src/components/general/date-range-calendar.tsx src/utils/confirm.ts src/utils/date.ts
# covers: /business/listings/[id]/availability, /business/listings, /book/[product]/[id]
# expects: the calendar shows the daily price on each day guests can book (availability.tsx: AvailabilityScreen, date-range-calendar.tsx: DateRangeCalendar) -> See the prices
# expects: a start and an end day, tapped in any order, get a price, less its discount; Done stays off without a plain price (availability.tsx: daysAfter, daily-price-sheet.tsx: DailyPriceSheet) -> Set a price
# expects: a price that cannot be saved says so and leaves the days as they were (availability.tsx: AvailabilityScreen) -> Show save failure
# expects: days made unavailable lose their price, and guests cannot book them (daily-price-sheet.tsx: DailyPriceSheet) -> Make days unavailable
# expects: Select month prices every day of the month shown (availability.tsx: onMonth) -> Set a whole month
# expects: Select season prices every day from today to the same day a year after the month shown (availability.tsx: onSeason) -> Set the season
# expects: Clear calendar asks first, and then no day can be booked (availability.tsx: onClear) -> Clear the calendar
# deadline: 510

s=verify-business-availability
owner=$s-owner@example.com
client=$s-client@example.com
export LC_ALL=C
cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
}
month=$(date -d "$(date +%Y-%m-01) +1 month" +%Y-%m)
id=$(skipper.sh create "$s" --from "$month-05" --to "$month-20" | jq -er .skipperId)
account.sh create "$client" user Verify Client > /dev/null
availability=/api/business/listings/skippers/$id/availability
day() { date -d "$month-$1" '+%A, %B %-d, %Y'; }
dates() { api.sh --as "$owner" GET "$availability" | jq -r ".dates // [] | $1"; }

step "See the prices" "Log in and open Availability on the listing; next month shows €150 on the days from the 5th to the 20th, and no price on the 21st."
app.sh reset
maestro.sh flow see-the-prices <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Log in'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Email'
- eraseText: 50
- inputText: '$owner'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Password'
- eraseText: 50
- inputText: '$PASSWORD'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log in'
- extendedWaitUntil:
    visible:
      text: 'Personal & Security'
    timeout: 20000
EOF
app.sh open business/listings
maestro.sh flow see-the-prices-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Availability'
- tapOn:
    text: 'Next month'
- extendedWaitUntil:
    visible:
      text: '$(day 05), €150'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 20), €150'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 21)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 04)'
    timeout: 20000
- takeScreenshot: prices
EOF
mv "$VERIFY_DIR/prices.png" "$EVIDENCE/prices.png"

step "Set a price" "Tap the 24th, then the 22nd; the sheet shows both days, with Done off until a price is entered, and off for 1,500, which is no plain price. Enter €200 less 10%; the 22nd to the 24th show €180."
maestro.sh flow set-a-price <<EOF
- tapOn:
    text: '$(day 24)'
- tapOn:
    text: '$(day 22)'
- extendedWaitUntil:
    visible:
      text: 'Daily price'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(date -d "$month-22" '+%-d %b') – $(date -d "$month-24" '+%-d %b %Y')'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Done'
      enabled: false
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Amount \\(€\\)'
- eraseText: 50
- inputText: '1,500'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'Done'
      enabled: false
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Amount \\(€\\)'
- eraseText: 50
- inputText: '200'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Discount \\(%\\)'
- eraseText: 50
- inputText: '10'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- takeScreenshot: price-sheet
- tapOn:
    text: 'Done'
- extendedWaitUntil:
    visible:
      text: '$(day 22), €180'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 23), €180'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 24), €180'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 25)'
    timeout: 20000
- takeScreenshot: priced
EOF
mv "$VERIFY_DIR/price-sheet.png" "$EVIDENCE/price-sheet.png"
mv "$VERIFY_DIR/priced.png" "$EVIDENCE/priced.png"
test "$(dates "[.[] | select(.date >= \"$month-22\")] | map([.date[8:], .amount, .amountFinal]) | tojson")" = '[["22",20000,18000],["23",20000,18000],["24",20000,18000]]'

step "Show save failure" "Set a price for the 25th while the backend fails; the screen says the change could not be saved, and the 25th has no price."
fault.sh start POST "$availability/dates" 500
maestro.sh flow show-save-failure <<EOF
- tapOn:
    text: '$(day 25)'
- tapOn:
    text: '$(day 25)'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Amount \\(€\\)'
- eraseText: 50
- inputText: '100'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Done'
- extendedWaitUntil:
    visible:
      text: 'Your change could not be saved\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 25)'
    timeout: 20000
- takeScreenshot: failed
EOF
mv "$VERIFY_DIR/failed.png" "$EVIDENCE/failed.png"

step "Make days unavailable" "Tap the 10th and the 11th and choose Make unavailable; they lose their price, a guest's request for them is refused, and the booking step shows Not available."
maestro.sh flow make-days-unavailable <<EOF
- tapOn:
    text: '$(day 10), €150'
- tapOn:
    text: '$(day 11), €150'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Make unavailable'
- extendedWaitUntil:
    visible:
      text: '$(day 10)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 11)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 09), €150'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 12), €150'
    timeout: 20000
- takeScreenshot: unavailable
EOF
mv "$VERIFY_DIR/unavailable.png" "$EVIDENCE/unavailable.png"
marina=$(place.sh ref 'Olympic Marina')
request=$(jq -nc --arg d "$marina" --argjson p "$id" --arg m "$month" '{product: $p, from: ($m + "-10"), to: ($m + "-12"), guests: 2, departure: $d}')
API_STATUS_OK=404 api.sh --as "$client" POST /api/bookings "$request" > "$EVIDENCE/refused-booking.json"
jq -e '.status == 404' "$EVIDENCE/refused-booking.json" > /dev/null
app.sh open "book/skippers/$id?from=$month-10&to=$month-12&guests=2&departure=${marina/:/%3A}"
maestro.sh flow make-days-unavailable-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Not available'
    timeout: 20000
- takeScreenshot: not-available
- back
EOF
mv "$VERIFY_DIR/not-available.png" "$EVIDENCE/not-available.png"

step "Set a whole month" "Choose Select month and enter €120; every day of next month has that price."
maestro.sh flow set-a-whole-month <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Select month'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Select month'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Amount \\(€\\)'
- eraseText: 50
- inputText: '120'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Done'
- extendedWaitUntil:
    visible:
      text: '$(day 01), €120'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 28), €120'
    timeout: 20000
- takeScreenshot: month
EOF
mv "$VERIFY_DIR/month.png" "$EVIDENCE/month.png"
test "$(dates 'map(select(.amountFinal == 12000)) | length')" = "$(date -d "$month-01 +1 month -1 day" +%-d)"

step "Set the season" "Choose Select season and enter €100; every day from today to this day a year after next month has that price."
maestro.sh flow set-the-season <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Select season'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Select season'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Amount \\(€\\)'
- eraseText: 50
- inputText: '100'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Done'
- extendedWaitUntil:
    visible:
      text: '$(day 01), €100'
    timeout: 20000
EOF
first=$(date +%F) last=$(date -d "$(date +%F) +13 months" +%F)
test "$(dates '[.[].date] | min + " " + max')" = "$first $last"
test "$(dates 'map(select(.amountFinal == 10000)) | length')" = $((($(date -ud "$last" +%s) - $(date -ud "$first" +%s)) / 86400 + 1))

step "Clear the calendar" "Choose Clear calendar and Cancel, which keeps the prices, then clear it; no day has a price."
maestro.sh flow clear-the-calendar <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Clear calendar'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Clear calendar'
- extendedWaitUntil:
    visible:
      text: 'This will delete all dates\\. Are you sure\\?'
    timeout: 20000
- takeScreenshot: confirm-clear
- tapOn:
    text: 'CANCEL'
- extendedWaitUntil:
    visible:
      text: '$(day 01), €100'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Clear calendar'
- tapOn:
    text: 'CLEAR CALENDAR'
- extendedWaitUntil:
    visible:
      text: '$(day 01)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(day 28)'
    timeout: 20000
EOF
mv "$VERIFY_DIR/confirm-clear.png" "$EVIDENCE/confirm-clear.png"
test "$(dates length)" = 0
