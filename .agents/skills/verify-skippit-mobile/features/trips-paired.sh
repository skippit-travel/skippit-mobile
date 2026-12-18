# Manage a yacht-and-skipper trip: the trip shows the other booking and the departure, Pay now while unpaid, and Cancel booking ends both.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/booking/companion-booking.tsx src/components/booking/trip-actions.tsx src/components/booking/booking-screen.tsx src/app/trips/[id].tsx src/utils/shapes/booking-def.ts
# covers: /trips/[id], /payments/bank
# expects: the yacht trip shows the departure, the skipper's booking under Also on this trip with its status and the ends-together note, and a link to it (booking-screen.tsx: BookingScreen, companion-booking.tsx: CompanionBooking) -> Paired trip
# expects: a trip the server lets the guest pay offers Pay now, which opens its payment (trip-actions.tsx: TripActions) -> Pay now
# expects: a trip the server lets the guest cancel offers Cancel booking, which asks to cancel the whole trip and cancels both bookings (trip-actions.tsx: TripActions, cancelMessage) -> Cancel the trip

s=verify-trips-paired
export LC_ALL=C
client=$s-client@example.com
from=2027-07-10
to=2027-07-13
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
skipper_name=$(api.sh --as "$client" GET "/api/product/yachts/$yacht/skippers?departure=$marina&from=$from&to=$to&guests=4" | jq -er '.content[0].name')
quote=$(api.sh --as "$client" GET "/api/bookings/overview?product=$yacht&from=$from&to=$to&guests=4&departure=$marina&skipper=$skipper" | jq -er .quote.id)
created=$(api.sh --as "$client" POST /api/bookings/trips "$(jq -nc --argjson y "$yacht" --argjson k "$skipper" --arg d "$marina" --arg q "$quote" '{yacht: $y, skipper: $k, from: "2027-07-10", to: "2027-07-13", guests: 4, departure: $d, quote: $q}')" | tee "$EVIDENCE/trip.json")
yacht_booking=$(jq -er .yachtBookingId <<< "$created")
skipper_booking=$(jq -er .skipperBookingId <<< "$created")

login() {
  app.sh reset
  ui.sh tap 'desc=Profile'
  ui.sh tap 'desc=Log in'
  ui.sh type 'desc=Email' "$client"
  ui.sh type 'desc=Password' "$PASSWORD"
  ui.sh tap 'desc=Log in'
  ui.sh wait 'desc=Log out' > /dev/null
}

step "Paired trip" "Log in and open the yacht trip; it shows Olympic Marina, and Also on this trip names the skipper with the pending status and the ends-together note, linking to the skipper's trip."
login
app.sh open "trips/$yacht_booking"
ui.sh wait "text=Booking #$yacht_booking" > /dev/null
ui.sh scroll 'text=Also on this trip' > /dev/null
ui.sh scroll 'text=Nothing is charged until both the charter company and the skipper accept. Until then, if one of them says no or the trip is canceled, both bookings end.' > /dev/null
ui.sh wait "text=Skipper: $skipper_name" > /dev/null
ui.sh shot "$EVIDENCE/paired-trip.png"
ui.sh tap "text=Skipper: $skipper_name"
ui.sh wait "text=Booking #$skipper_booking" > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh wait "text=Booking #$yacht_booking" > /dev/null

step "Pay now" "The unpaid trip offers Pay now; it opens the trip's payment."
ui.sh scroll 'desc=Pay now' > /dev/null
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=Payment' 'id=credit-card-number' 30 > /dev/null
adb shell input keyevent KEYCODE_BACK

step "Cancel the trip" "Tap Cancel booking and confirm; the dialog asks to cancel the whole trip, and both bookings are canceled."
ui.sh scroll 'desc=Cancel booking' > /dev/null
ui.sh tap 'desc=Cancel booking'
ui.sh wait 'text=Cancel the whole trip, both the yacht and the skipper? Your cards will not be charged.' > /dev/null
ui.sh shot "$EVIDENCE/cancel-trip.png"
ui.sh tap 'text=CANCEL BOOKING'
canceled() { api.sh --as "$client" GET "/api/bookings/$1" | jq -e '.bookStatus == "CANCELED"' > /dev/null; }
wait_for 15 canceled "$yacht_booking"
canceled "$skipper_booking"
ui.sh gone 'desc=Cancel booking' > /dev/null
ui.sh gone 'desc=Pay now' > /dev/null
