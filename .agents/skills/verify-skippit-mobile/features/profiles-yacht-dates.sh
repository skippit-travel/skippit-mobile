# A yacht's profile without coordinates or dates, a failed price for new dates, and the way to booking.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/yachts/[id].tsx src/components/product/yacht-profile.tsx src/components/product/product-screen.tsx src/hooks/use-yacht-trip.ts src/app/book/[product]/[id].tsx
# covers: /yachts/[id], /book/[product]/[id]
# expects: a departure without coordinates shows its name in the departure section (yacht-profile.tsx: YachtProfile) -> Add dates
# expects: a failed price for new dates says something went wrong and keeps Request to book disabled, and Try again checks again (product-screen.tsx: ProductScreen, use-yacht-trip.ts: useYachtTrip) -> Price check fails
# expects: without dates the bar offers Add dates, which opens the calendar (product-screen.tsx: ProductScreen) -> Add dates
# expects: a link whose return is before its arrival, or whose guests are not a positive whole number, asks for the details without them, so the yacht still shows (use-yacht-trip.ts: useYachtTrip) -> Add dates
# expects: Request to book opens the booking step, which asks a signed-out visitor to log in (product-screen.tsx: ProductScreen, book/[product]/[id].tsx: BookScreen) -> Request to book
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
ui.sh wait "text=$(range "$from" "$to")" > /dev/null
fault.sh start GET "/api/product/yachts/$id?from=$(date -d '+50 days' +%F)" 500
ui.sh scroll 'desc=Check-in' > /dev/null
ui.sh tap 'desc=Check-in'
ui.sh wait 'text=Choose your dates' > /dev/null
dates.sh "$(date -d '+50 days' +%F)" "$(date -d '+52 days' +%F)"
ui.sh tap 'desc=Done'
ui.sh wait 'text=Something went wrong. Please try again.' 'text=Try again' > /dev/null
test "$(ui.sh enabled 'desc=Request to book')" = false
ui.sh shot "$EVIDENCE/check-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait "text=$(range "$(date -d '+50 days' +%F)" "$(date -d '+52 days' +%F)")" > /dev/null
fault.sh stop

step "Add dates" "Open the yacht, whose Olympic Marina has no coordinates, from a link whose return is before its arrival and whose guests are abc, then from one whose arrival is a day that does not exist; the details are asked without them, the departure section shows its name, and the bar offers Add dates, which opens the calendar."
fault.sh start
app.sh open "yachts/$id?from=$to&to=$from&guests=abc"
ui.sh wait 'desc=Add dates' > /dev/null
fault.sh log | tee "$EVIDENCE/bad-link.log" | grep -q "GET /api/product/yachts/$id -> 200"
test "$(grep -c "GET /api/product/yachts/$id?" "$EVIDENCE/bad-link.log" || true)" = 0
fault.sh start
app.sh open "yachts/$id?from=2027-02-31&to=2027-03-02"
ui.sh wait 'desc=Add dates' > /dev/null
fault.sh log > "$EVIDENCE/no-such-day.log"
test "$(grep -c "2027-02-31" "$EVIDENCE/no-such-day.log" || true)" = 0
ui.sh scroll 'text=Olympic Marina, Lavrio, Attica, Greece' 8 up > /dev/null
ui.sh scroll 'text=Departure & return' > /dev/null
ui.sh wait 'text=Olympic Marina' > /dev/null
test "$(ui.sh enabled 'desc=Add dates')" = true
ui.sh tap 'desc=Add dates'
ui.sh wait 'text=Choose your dates' > /dev/null
ui.sh tap 'desc=Close'

step "Request to book" "Open the yacht with dates and two guests and tap Request to book; the booking step asks to log in."
app.sh open "yachts/$id?from=$from&to=$to&guests=2"
ui.sh wait "text=$(range "$from" "$to")" > /dev/null
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Request to book' 'text=Log in to send your booking request.' 'desc=Log in' > /dev/null
ui.sh shot "$EVIDENCE/book.png"

step "Two departures" "Open the Nausys stub yacht that sails from Alimos Marina and Kos Marina without dates; Departure lists both marinas, and picking Kos Marina shows it."
drift=$(api.sh GET "/api/search/yachts?size=100" | jq -er 'first(.content[] | select(.name == "Stub Drift")) | .id')
app.sh open "yachts/$drift"
ui.sh wait 'text=Stub Drift' > /dev/null
ui.sh scroll 'text=Departure' > /dev/null
ui.sh tap 'text=Departure'
ui.sh wait 'text=Alimos Marina' 'text=Kos Marina' > /dev/null
ui.sh shot "$EVIDENCE/two-departures.png"
ui.sh tap 'text=Kos Marina'
ui.sh wait 'text=Kos Marina, Kos' > /dev/null
ui.sh shot "$EVIDENCE/kos-chosen.png"
