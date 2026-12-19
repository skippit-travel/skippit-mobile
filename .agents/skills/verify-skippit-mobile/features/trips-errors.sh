# Trips and a trip when the backend fails: a failed first load, and a failed refresh over loaded trips.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/trips.tsx src/app/trips/[id].tsx src/components/booking/booking-screen.tsx src/components/general/paged-list.tsx
# covers: /trips, /trips/[id]
# expects: when the trips fail to load, Try again loads them (paged-list.tsx: PagedList) -> List load fails
# expects: a pull to refresh that fails keeps the trips and says so above them, and Try again loads them (paged-list.tsx: PagedList) -> List refresh fails
# expects: when the trip fails to load, Try again shows it (booking-screen.tsx: BookingScreen) -> Trip load fails
# expects: a pull to refresh of the trip that fails keeps the trip and says so above it, and Try again loads it (booking-screen.tsx: BookingScreen) -> Trip refresh fails
# deadline: 220

s=verify-trips-errors
client=$s-client@example.com
failed='Something went wrong\. Please try again\.'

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
maestro.sh flow list-load-fails <<EOF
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
- tapOn:
    text: 'Email'
- eraseText: 50
- inputText: '$client'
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
      text: 'Log out'
    timeout: 20000
EOF
fault.sh start GET /api/user/bookings 500
maestro.sh flow list-load-fails-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Trips'
- extendedWaitUntil:
    visible:
      text: '$failed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- takeScreenshot: list-load-failed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: '$name #$booking'
    timeout: 20000
EOF
mv "$VERIFY_DIR/list-load-failed.png" "$EVIDENCE/list-load-failed.png"

step "List refresh fails" "Pull Trips down while the trips fail to load once; the trip stays with the failure above it, and Try again removes the failure."
fault.sh start GET /api/user/bookings 500
maestro.sh flow list-refresh-fails <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: '$name #$booking'
    timeout: 20000
- swipe:
    from:
      text: '$name #$booking'
    direction: DOWN
    duration: 400
- extendedWaitUntil:
    visible:
      text: '$failed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name #$booking'
    timeout: 20000
- takeScreenshot: list-refresh-failed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    notVisible:
      text: '$failed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name #$booking'
    timeout: 20000
EOF
mv "$VERIFY_DIR/list-refresh-failed.png" "$EVIDENCE/list-refresh-failed.png"

step "Trip load fails" "Open the trip while it fails to load once; the failure shows, and Try again shows the trip."
fault.sh start GET "/api/bookings/$booking" 500
app.sh open "trips/$booking"
maestro.sh flow trip-load-fails <<EOF
- extendedWaitUntil:
    visible:
      text: '$failed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- takeScreenshot: trip-load-failed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Pending approval'
    timeout: 20000
EOF
mv "$VERIFY_DIR/trip-load-failed.png" "$EVIDENCE/trip-load-failed.png"

step "Trip refresh fails" "Pull the trip down while it fails to load once; the trip stays with the failure above it, and Try again removes the failure."
fault.sh start GET "/api/bookings/$booking" 500
maestro.sh flow trip-refresh-fails <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
- swipe:
    from:
      text: 'Booking #$booking'
    direction: DOWN
    duration: 400
- extendedWaitUntil:
    visible:
      text: '$failed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
- takeScreenshot: trip-refresh-failed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    notVisible:
      text: '$failed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
EOF
mv "$VERIFY_DIR/trip-refresh-failed.png" "$EVIDENCE/trip-refresh-failed.png"
