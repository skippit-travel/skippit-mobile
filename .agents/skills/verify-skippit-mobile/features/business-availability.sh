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
# deadline: 300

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
label() { date -d "$month-$1" '+desc=%A, %B %-d, %Y'; }
dates() { api.sh --as "$owner" GET "$availability" | jq -r ".dates // [] | $1"; }

step "See the prices" "Log in and open Availability on the listing; next month shows €150 on the days from the 5th to the 20th, and no price on the 21st."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
app.sh open business/listings
ui.sh tap 'text=Availability'
ui.sh tap 'desc=Next month'
ui.sh wait "$(label 05), €150" "$(label 20), €150" "$(label 21)" "$(label 04)" > /dev/null
ui.sh shot "$EVIDENCE/prices.png"

step "Set a price" "Tap the 24th, then the 22nd; the sheet shows both days, with Done off until a price is entered, and off for 1,500, which is no plain price. Enter €200 less 10%; the 22nd to the 24th show €180."
ui.sh tap "$(label 24)"
ui.sh tap "$(label 22)"
ui.sh wait 'text=Daily price' "text=$(date -d "$month-22" '+%-d %b') – $(date -d "$month-24" '+%-d %b %Y')" > /dev/null
test "$(ui.sh enabled 'desc=Done')" = false
ui.sh type 'desc=Amount (€)' 1,500
test "$(ui.sh enabled 'desc=Done')" = false
ui.sh type 'desc=Amount (€)' 200
ui.sh type 'desc=Discount (%)' 10
ui.sh hide-keyboard
ui.sh shot "$EVIDENCE/price-sheet.png"
ui.sh tap 'desc=Done'
ui.sh wait "$(label 22), €180" "$(label 23), €180" "$(label 24), €180" "$(label 25)" > /dev/null
ui.sh shot "$EVIDENCE/priced.png"
test "$(dates "[.[] | select(.date >= \"$month-22\")] | map([.date[8:], .amount, .amountFinal]) | tojson")" = '[["22",20000,18000],["23",20000,18000],["24",20000,18000]]'

step "Show save failure" "Set a price for the 25th while the backend fails; the screen says the change could not be saved, and the 25th has no price."
fault.sh start POST "$availability/dates" 500
ui.sh tap "$(label 25)"
ui.sh tap "$(label 25)"
ui.sh type 'desc=Amount (€)' 100
ui.sh tap 'desc=Done'
ui.sh wait 'text=Your change could not be saved. Please try again.' "$(label 25)" > /dev/null
ui.sh shot "$EVIDENCE/failed.png"

step "Make days unavailable" "Tap the 10th and the 11th and choose Make unavailable; they lose their price, a guest's request for them is refused, and the booking step shows Not available."
ui.sh tap "$(label 10), €150"
ui.sh tap "$(label 11), €150"
ui.sh tap 'desc=Make unavailable'
ui.sh wait "$(label 10)" "$(label 11)" "$(label 09), €150" "$(label 12), €150" > /dev/null
ui.sh shot "$EVIDENCE/unavailable.png"
marina=$(place.sh ref 'Olympic Marina')
request=$(jq -nc --arg d "$marina" --argjson p "$id" --arg m "$month" '{product: $p, from: ($m + "-10"), to: ($m + "-12"), guests: 2, departure: $d}')
API_STATUS_OK=404 api.sh --as "$client" POST /api/bookings "$request" > "$EVIDENCE/refused-booking.json"
jq -e '.status == 404' "$EVIDENCE/refused-booking.json" > /dev/null
app.sh open "book/skippers/$id?from=$month-10&to=$month-12&guests=2&departure=${marina/:/%3A}"
ui.sh wait 'text=Not available' > /dev/null
ui.sh shot "$EVIDENCE/not-available.png"
adb shell input keyevent KEYCODE_BACK

step "Set a whole month" "Choose Select month and enter €120; every day of next month has that price."
ui.sh scroll 'desc=Select month' > /dev/null
ui.sh tap 'desc=Select month'
ui.sh type 'desc=Amount (€)' 120
ui.sh tap 'desc=Done'
ui.sh wait "$(label 01), €120" "$(label 28), €120" > /dev/null
ui.sh shot "$EVIDENCE/month.png"
test "$(dates 'map(select(.amountFinal == 12000)) | length')" = "$(date -d "$month-01 +1 month -1 day" +%-d)"

step "Set the season" "Choose Select season and enter €100; every day from today to this day a year after next month has that price."
ui.sh scroll 'desc=Select season' > /dev/null
ui.sh tap 'desc=Select season'
ui.sh type 'desc=Amount (€)' 100
ui.sh tap 'desc=Done'
ui.sh wait "$(label 01), €100" > /dev/null
first=$(date +%F) last=$(date -d "$(date +%F) +13 months" +%F)
test "$(dates '[.[].date] | min + " " + max')" = "$first $last"
test "$(dates 'map(select(.amountFinal == 10000)) | length')" = $((($(date -ud "$last" +%s) - $(date -ud "$first" +%s)) / 86400 + 1))

step "Clear the calendar" "Choose Clear calendar and Cancel, which keeps the prices, then clear it; no day has a price."
ui.sh scroll 'desc=Clear calendar' > /dev/null
ui.sh tap 'desc=Clear calendar'
ui.sh wait 'text=This will delete all dates. Are you sure?' > /dev/null
ui.sh shot "$EVIDENCE/confirm-clear.png"
ui.sh tap 'text=CANCEL'
ui.sh wait "$(label 01), €100" > /dev/null
ui.sh tap 'desc=Clear calendar'
ui.sh tap 'text=CLEAR CALENDAR'
ui.sh wait "$(label 01)" "$(label 28)" > /dev/null
test "$(dates length)" = 0
