# Book a yacht with a skipper from its marina as one trip: choose the skipper, pay both, see the paired trip and cancel it whole.
# touches: src/app/book/[product]/[id].tsx src/components/booking/skipper-picker.tsx src/app/payments/bank.tsx src/app/book/success.tsx src/components/booking/companion-booking.tsx src/components/booking/trip-actions.tsx src/components/booking/booking-screen.tsx src/hooks/use-search-results.ts
# covers: /book/[product]/[id], /payments/bank, /book/success, /trips/[id]
# expects: booking a yacht lists the skippers free on the dates at its departure, with No skipper chosen first (skipper-picker.tsx: SkipperPicker) -> Choose a skipper
# expects: choosing a skipper adds the skipper's price, the trip total of both and the paired explanation (book/[product]/[id].tsx: BookScreen) -> Choose a skipper
# expects: Request to book sends one trip request that stores both bookings, and opens the yacht's payment first (book/[product]/[id].tsx: send) -> Send the trip
# expects: paying the yacht opens the skipper's payment, and paying that shows Request sent with both bookings and the paired reply text (bank.tsx: PaymentScreen, success.tsx: BookSuccessScreen) -> Pay both
# expects: the yacht trip shows the departure, the skipper's booking under Also on this trip with its status and the ends-together note, and a link to it (booking-screen.tsx: BookingScreen, companion-booking.tsx: CompanionBooking) -> Paired trip
# expects: a trip the server lets the guest cancel offers Cancel booking, which asks to cancel the whole trip and cancels both bookings (trip-actions.tsx: TripActions) -> Cancel the trip
# expects: a trip the server lets the guest pay offers Pay now, which opens its payment (trip-actions.tsx: TripActions) -> Pay later

s=verify-book-trip
client=$s-client@example.com
from=2027-07-10
to=2027-07-13
export LC_ALL=C
money() { python3 -I -c 'import sys; print(f"€{int(sys.argv[1]) / 100:,.2f}")' "$1"; }
mine="select b.id from skp_booking b join skp_user u on u.id = b.user_fk where u.email = '$client'"

cleanup() {
  db.sh "delete from skp_booking where id in ($mine)" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
  yacht.sh delete "$s" > /dev/null || true
}

yacht=$(yacht.sh create "$s" --from 2027-07-01 --to 2027-07-20 | jq -er .yachtId)
skipper=$(skipper.sh create "$s" --from 2027-07-01 --to 2027-07-20 --amount 150 | jq -er .skipperId)
account.sh create "$client" user Verify Tripper > /dev/null
marina=$(place.sh ref 'Olympic Marina')
crew=$(api.sh --as "$client" GET "/api/product/yachts/$yacht/skippers?departure=$marina&from=$from&to=$to&guests=4&size=5" | tee "$EVIDENCE/skippers.json")
jq -e --argjson k "$skipper" '[.content[].id] == [$k]' <<< "$crew" > /dev/null
skipper_name=$(jq -er '.content[0].name' <<< "$crew")
skipper_total=$(jq -er '.content[0].offer.total' <<< "$crew")
yacht_total=$(api.sh --as "$client" GET "/api/bookings/overview?product=$yacht&from=$from&to=$to&guests=4&departure=$marina" | tee "$EVIDENCE/overview.json" | jq -er .offer.total)
link="book/yachts/$yacht?from=$from&to=$to&guests=4&departure=${marina/:/%3A}"

step "Choose a skipper" "Log in and open the yacht's booking step; the skipper free at Olympic Marina is listed after No skipper, and choosing them adds their price and the trip total of both."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
app.sh open "$link"
ui.sh wait "text=$(money "$yacht_total")" > /dev/null
ui.sh scroll 'text=Add a skipper' > /dev/null
ui.sh scroll "desc=$skipper_name" > /dev/null
ui.sh wait 'text=These skippers sail from Olympic Marina and are free on your dates.' 'desc=No skipper' > /dev/null
test "$(ui.sh checked 'desc=No skipper')" = true
ui.sh tap "desc=$skipper_name"
test "$(ui.sh checked "desc=$skipper_name")" = true
ui.sh scroll 'text=Trip total' > /dev/null
ui.sh wait "text=$(money $((yacht_total + skipper_total)))" > /dev/null
ui.sh shot "$EVIDENCE/trip-total.png"
ui.sh scroll 'text=Your trip is confirmed once the charter company and the skipper both accept, within 24 hours.' > /dev/null

step "Send the trip" "Tap Request to book; one trip request stores the yacht and skipper bookings for the same dates, and the yacht's payment opens first."
fault.sh start
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Payment 1 of 2: the yacht' 30 > /dev/null
test "$(fault.sh log | grep -c 'POST /api/bookings/trips -> 200')" = 1
test "$(fault.sh log | grep -c 'POST /api/bookings -> ' || true)" = 0
yacht_booking=$(db.sh "$mine and b.product_fk = $yacht")
skipper_booking=$(db.sh "$mine and b.product_fk = $skipper")
api.sh --as "$client" GET "/api/bookings/$yacht_booking" | tee "$EVIDENCE/yacht-booking.json" | jq -e --argjson k "$skipper_booking" --arg d "$marina" \
  '.companion.id == $k and .companion.endsWithThisBooking and .departure.ref == $d and .guests == 4 and (.actions | index("PAY"))' > /dev/null
ui.sh shot "$EVIDENCE/payment-yacht.png"

step "Pay both" "Pay the yacht with a good card, then the skipper; Request sent shows both bookings and says the charter company and the skipper both reply."
card.sh 4111111111111111
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=Payment 2 of 2: the skipper' 30 > /dev/null
card.sh 4111111111111111
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=Request sent' "text=#$yacht_booking" 'text=The charter company and the skipper will reply within 24 hours. We’ll email you as soon as both have accepted.' 30 > /dev/null
ui.sh shot "$EVIDENCE/trip-sent.png"
for id in "$yacht_booking" "$skipper_booking"; do
  api.sh --as "$client" GET "/api/bookings/$id" | jq -e '.bookStatus == "APPROVAL_PENDING" and (.actions | index("PAY") | not)' > /dev/null
done

step "Paired trip" "Tap View your trip; the yacht trip shows Olympic Marina, and Also on this trip names the skipper with the pending status and the ends-together note."
ui.sh tap 'desc=View your trip'
ui.sh wait "text=Booking #$yacht_booking" > /dev/null
ui.sh scroll 'text=Also on this trip' > /dev/null
ui.sh wait "text=Skipper: $skipper_name" > /dev/null
ui.sh scroll 'text=Nothing is charged until both the charter company and the skipper accept. Until then, if one of them says no or the trip is canceled, both bookings end.' > /dev/null
ui.sh shot "$EVIDENCE/paired-trip.png"
ui.sh scroll 'text=Olympic Marina' 8 up > /dev/null

step "Cancel the trip" "Tap Cancel booking and confirm; the dialog asks to cancel the whole trip, and both bookings are canceled."
ui.sh scroll 'desc=Cancel booking' > /dev/null
ui.sh gone 'desc=Pay now' > /dev/null
ui.sh tap 'desc=Cancel booking'
ui.sh wait 'text=Cancel the whole trip, both the yacht and the skipper? Your cards will not be charged.' > /dev/null
ui.sh shot "$EVIDENCE/cancel-trip.png"
ui.sh tap 'text=Cancel booking'
canceled() { api.sh --as "$client" GET "/api/bookings/$1" | jq -e '.bookStatus | . == "CANCELED"' > /dev/null; }
wait_for 15 canceled "$yacht_booking"
canceled "$skipper_booking"
ui.sh gone 'desc=Cancel booking' > /dev/null

step "Pay later" "Ask for a skipper alone through the API and leave it unpaid; its trip offers Pay now, which opens its payment."
body=$(jq -nc --arg d "$marina" --argjson p "$skipper" '{product: $p, from: "2027-07-15", to: "2027-07-16", guests: 2, departure: $d}')
later=$(api.sh --as "$client" POST /api/bookings "$body" | jq -er .bookingId)
app.sh open "trips/$later"
ui.sh scroll 'desc=Pay now' > /dev/null
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=Payment' 'id=credit-card-number' 30 > /dev/null
