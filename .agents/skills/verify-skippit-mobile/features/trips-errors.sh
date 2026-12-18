# Trips and a trip when the backend fails: a failed first load, and a failed refresh over loaded trips.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/trips.tsx src/app/trips/[id].tsx src/components/booking/booking-screen.tsx src/components/general/paged-list.tsx
# covers: /trips, /trips/[id]
# expects: when the trips fail to load, Try again loads them (paged-list.tsx: PagedList) -> List load fails
# expects: a pull to refresh that fails keeps the trips and says so above them, and Try again loads them (paged-list.tsx: PagedList) -> List refresh fails
# expects: when the trip fails to load, Try again shows it (booking-screen.tsx: BookingScreen) -> Trip load fails
# expects: a pull to refresh of the trip that fails keeps the trip and says so above it, and Try again loads it (booking-screen.tsx: BookingScreen) -> Trip refresh fails

s=verify-trips-errors
client=$s-client@example.com
failed='text=Something went wrong. Please try again.'

cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
}

id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
account.sh create "$client" user Verify Client > /dev/null
marina=$(place.sh ref 'Olympic Marina')
booking=$(api.sh --as "$client" POST /api/bookings "$(jq -nc --arg d "$marina" --argjson p "$id" --arg f "$(date -d '+150 days' +%F)" --arg t "$(date -d '+151 days' +%F)" \
  '{product: $p, from: $f, to: $t, guests: 2, departure: $d}')" | jq -er .bookingId)
name=$(api.sh --as "$client" GET "/api/bookings/$booking" | jq -er .product.name)

step "List load fails" "Log in and open Trips while the trips fail to load once; the failure shows, and Try again shows the trip."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
fault.sh start GET /api/user/bookings 500
ui.sh tap 'desc=Trips'
ui.sh wait "$failed" 'text=Try again' > /dev/null
ui.sh shot "$EVIDENCE/list-load-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait "desc=$name #$booking" > /dev/null

step "List refresh fails" "Pull Trips down while the trips fail to load once; the trip stays with the failure above it, and Try again removes the failure."
fault.sh start GET /api/user/bookings 500
ui.sh swipe "desc=$name #$booking" down
ui.sh wait "$failed" 'text=Try again' "desc=$name #$booking" > /dev/null
ui.sh shot "$EVIDENCE/list-refresh-failed.png"
ui.sh tap 'text=Try again'
ui.sh gone "$failed" > /dev/null
ui.sh wait "desc=$name #$booking" > /dev/null

step "Trip load fails" "Open the trip while it fails to load once; the failure shows, and Try again shows the trip."
fault.sh start GET "/api/bookings/$booking" 500
app.sh open "trips/$booking"
ui.sh wait "$failed" 'text=Try again' > /dev/null
ui.sh shot "$EVIDENCE/trip-load-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait "text=Booking #$booking" 'text=Pending approval' > /dev/null

step "Trip refresh fails" "Pull the trip down while it fails to load once; the trip stays with the failure above it, and Try again removes the failure."
fault.sh start GET "/api/bookings/$booking" 500
ui.sh swipe "text=Booking #$booking" down
ui.sh wait "$failed" 'text=Try again' "text=Booking #$booking" > /dev/null
ui.sh shot "$EVIDENCE/trip-refresh-failed.png"
ui.sh tap 'text=Try again'
ui.sh gone "$failed" > /dev/null
ui.sh wait "text=Booking #$booking" > /dev/null
