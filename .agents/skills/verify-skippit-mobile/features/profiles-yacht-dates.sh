# A yacht's profile without coordinates or dates, a failed price for new dates, and the way to booking.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 300
# touches: src/app/yachts/[id].tsx src/components/product/yacht-profile.tsx src/components/product/product-screen.tsx src/hooks/use-yacht-trip.ts src/app/book/[product]/[id].tsx
# covers: /yachts/[id], /book/[product]/[id]
# expects: a departure without coordinates shows its name in the departure section (yacht-profile.tsx: YachtProfile) -> Add dates
# expects: a failed price for new dates says something went wrong and keeps Request to book disabled, and Try again checks again (product-screen.tsx: ProductScreen, use-yacht-trip.ts: useYachtTrip) -> Price check fails
# expects: without dates the bar offers Add dates, which opens the calendar (product-screen.tsx: ProductScreen, product-screen.tsx: openDates) -> Add dates
# expects: a link whose return is before its arrival, or whose guests are not a positive whole number, asks for the details without them, so the yacht still shows (use-yacht-trip.ts: useYachtTrip) -> Add dates
# expects: Request to book opens the booking step, which asks a signed-out visitor to log in (product-screen.tsx: ProductScreen, product-screen.tsx: onBook, book/[product]/[id].tsx: BookScreen) -> Request to book
# expects: a yacht that sails from two marinas offers a Departure choice listing both, and picking one shows it (product-screen.tsx: ProductScreen, use-yacht-trip.ts: useYachtTrip) -> Two departures

y=verify-profiles-yacht-dates
export LC_ALL=C
from=$(date -d '+42 days' +%F)
to=$(date -d '+45 days' +%F)
range() { echo "$(date -d "$1" '+%-d %b') – $(date -d "$2" '+%-d %b')"; }

cleanup() {
  fault.sh stop
  yacht.sh delete "$y" > /dev/null || true
}

id=$(yacht.sh create "$y" --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" | jq -er .yachtId)
api.sh GET "/api/product/yachts/$id" | tee "$EVIDENCE/yacht.json" | jq -e '.departures[0].departure | .name == "Olympic Marina" and .latitude == null' > /dev/null

step "Price check fails" "Open the yacht with dates, then pick other dates while their price fails once; Something went wrong shows, Request to book stays disabled, and Try again shows the price."
app.sh reset
app.sh open "yachts/$id?from=$from&to=$to"
fault.sh start GET "/api/product/yachts/$id?from=$(date -d '+50 days' +%F)" 500
maestro.sh flow price-check-fails <<EOF
- extendedWaitUntil:
    visible:
      text: '$(range "$from" "$to")'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Check-in'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Check-in'
- extendedWaitUntil:
    visible:
      text: 'Choose your dates'
    timeout: 20000
EOF
dates.sh "$(date -d '+50 days' +%F)" "$(date -d '+52 days' +%F)"
failed_range=$(range "$(date -d '+50 days' +%F)" "$(date -d '+52 days' +%F)")
maestro.sh flow price-check-fails-2 <<EOF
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
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Request to book'
      enabled: false
    timeout: 20000
- takeScreenshot: check-failed
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: '$failed_range'
    timeout: 20000
EOF
mv "$VERIFY_DIR/check-failed.png" "$EVIDENCE/check-failed.png"
fault.sh stop

step "Add dates" "Open the yacht, whose Olympic Marina has no coordinates, from a link whose return is before its arrival and whose guests are abc, then from one whose arrival is a day that does not exist; the details are asked without them, the departure section shows its name, and the bar offers Add dates, which opens the calendar."
fault.sh start
app.sh open "yachts/$id?from=$to&to=$from&guests=abc"
maestro.sh flow add-dates <<EOF
- extendedWaitUntil:
    visible:
      text: 'Add dates'
    timeout: 20000
EOF
fault.sh log | tee "$EVIDENCE/bad-link.log" | grep -q "GET /api/product/yachts/$id -> 200"
test "$(grep -c "GET /api/product/yachts/$id?" "$EVIDENCE/bad-link.log" || true)" = 0
fault.sh start
app.sh open "yachts/$id?from=2027-02-31&to=2027-03-02"
maestro.sh flow add-dates-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Add dates'
    timeout: 20000
EOF
fault.sh log > "$EVIDENCE/no-such-day.log"
test "$(grep -c "2027-02-31" "$EVIDENCE/no-such-day.log" || true)" = 0
maestro.sh flow add-dates-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Olympic Marina, Lavrio, Attica, Greece'
    direction: UP
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Departure & return'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Add dates'
      enabled: true
    timeout: 20000
- tapOn:
    text: 'Add dates'
- extendedWaitUntil:
    visible:
      text: 'Choose your dates'
    timeout: 20000
- tapOn:
    text: 'Close'
EOF

step "Request to book" "Open the yacht with dates and two guests and tap Request to book; the booking step asks to log in."
app.sh open "yachts/$id?from=$from&to=$to&guests=2"
maestro.sh flow request-to-book <<EOF
- extendedWaitUntil:
    visible:
      text: '$(range "$from" "$to")'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
- extendedWaitUntil:
    visible:
      text: 'Request to book'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log in to send your booking request\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log in'
    timeout: 20000
- takeScreenshot: book
EOF
mv "$VERIFY_DIR/book.png" "$EVIDENCE/book.png"

step "Two departures" "Open the Nausys stub yacht that sails from Alimos Marina and Kos Marina without dates; Departure lists both marinas, and picking Kos Marina shows it."
drift=$(api.sh GET "/api/search/yachts?size=100" | jq -er 'first(.content[] | select(.name == "Stub Drift")) | .id')
app.sh open "yachts/$drift"
maestro.sh flow two-departures <<EOF
- extendedWaitUntil:
    visible:
      text: 'Stub Drift'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Departure'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Departure'
- extendedWaitUntil:
    visible:
      text: 'Alimos Marina'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Kos Marina'
    timeout: 20000
- takeScreenshot: two-departures
- tapOn:
    text: 'Kos Marina'
- extendedWaitUntil:
    visible:
      text: 'Kos Marina, Kos'
    timeout: 20000
- takeScreenshot: kos-chosen
EOF
mv "$VERIFY_DIR/two-departures.png" "$EVIDENCE/two-departures.png"
mv "$VERIFY_DIR/kos-chosen.png" "$EVIDENCE/kos-chosen.png"
