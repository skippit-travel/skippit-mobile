# See the bookings of your listings on the business side's Dashboard, by state.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/(tabs)/index.tsx src/components/business/business-booking-card.tsx src/components/general/paged-list.tsx src/components/booking/booking-tabs.tsx src/components/booking/departure-date.tsx src/components/booking/booking-badges.tsx src/utils/date.ts
# covers: /business, /business/listings/[id]/availability
# expects: the dashboard opens on the bookings pending approval, and says Nothing to show when there are none (index.tsx: DashboardScreen) -> Empty
# expects: Availability opens the calendar of the only skipper listing (index.tsx: Availability) -> Open availability
# expects: pull to refresh loads new bookings; a card shows the client, the dates, the guests, the departure, the listing, the booking and payment status, the total and the booking number (business-booking-card.tsx: BusinessBookingCard, paged-list.tsx: PagedList) -> New booking
# expects: Currently on trip, Upcoming and All show the bookings in that state (index.tsx: DashboardScreen, booking-tabs.tsx: BookingTabs) -> Filter bookings
# expects: when the bookings fail to load, Try again loads them (paged-list.tsx: PagedList) -> Load fails
# deadline: 300

s=verify-business-dashboard
owner=$s-owner@example.com
client=$s-client@example.com
cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
}
skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null
account.sh create "$client" user Verify Client > /dev/null

step "Empty" "Log in as a business account without bookings and open Dashboard; Pending approval is chosen and there is nothing to show."
app.sh reset
maestro.sh flow empty <<EOF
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
- tapOn:
    text: 'Dashboard'
- extendedWaitUntil:
    visible:
      text: 'Nothing to show'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Currently on trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Upcoming'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Pending approval'
      selected: true
    timeout: 20000
- takeScreenshot: empty
EOF
mv "$VERIFY_DIR/empty.png" "$EVIDENCE/empty.png"

step "Open availability" "Tap Availability from the dashboard, check that the calendar opens and return to the requests."
maestro.sh flow open-availability <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Availability'
- extendedWaitUntil:
    visible:
      text: 'Next month'
    timeout: 20000
- back
- extendedWaitUntil:
    visible:
      text: 'Nothing to show'
    timeout: 20000
EOF

step "New booking" "A guest requests three bookings; a pull shows them, with the client, the dates, the guests, the listing, the statuses, the total and the number."
ids=()
for offset in 0 2 4; do ids+=("$(booking.sh create "$s" --offset "$offset" | jq -er .bookingId)"); done
booking=$(api.sh --as "$owner" GET '/api/business/bookings?quickFilter=all' | jq -ec --argjson id "${ids[2]}" '.content[] | select(.id == $id)')
echo "$booking" > "$EVIDENCE/booking.json"
total=$(jq -er .offer.total <<< "$booking" | awk '{ printf "€%.2f", $1 / 100 }')
dates="$(LC_ALL=C date -d "$(jq -r .from <<< "$booking")" '+%-d %b') – $(LC_ALL=C date -d "$(jq -r .to <<< "$booking")" '+%-d %b %Y') · 2 guests · $(jq -r .departure.name <<< "$booking")"
maestro.sh flow new-booking <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'Nothing to show'
    timeout: 20000
- swipe:
    from:
      text: 'Nothing to show'
    direction: DOWN
    duration: 400
- extendedWaitUntil:
    visible:
      text: 'Requests \\(3\\)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Verify C\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$dates'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(jq -r .product.name <<< "$booking")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Pending payment'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$total'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '#${ids[2]}'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '#${ids[1]}'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '#${ids[0]}'
    direction: DOWN
    timeout: 20000
- takeScreenshot: pending
EOF
mv "$VERIFY_DIR/pending.png" "$EVIDENCE/pending.png"

step "Filter bookings" "One booking is approved and one is on trip; each filter shows the bookings of its state, and All shows the three."
db.sh "update skp_booking set book_status = 'APPROVED' where id in (${ids[1]}, ${ids[2]}); update skp_booking set date_from = current_date - 1, date_to = current_date + 2 where id = ${ids[2]}" > /dev/null
maestro.sh flow filter-bookings <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Upcoming'
- extendedWaitUntil:
    visible:
      text: '#${ids[1]}'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
EOF
test "$(ui.sh has "text=#${ids[2]}" && echo shown || echo absent)" = absent
maestro.sh flow filter-bookings-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Currently on trip'
- extendedWaitUntil:
    visible:
      text: '#${ids[2]}'
    timeout: 20000
EOF
test "$(ui.sh has "text=#${ids[1]}" && echo shown || echo absent)" = absent
maestro.sh flow filter-bookings-3 <<EOF
- takeScreenshot: on-trip
EOF
mv "$VERIFY_DIR/on-trip.png" "$EVIDENCE/on-trip.png"
if ! ui.sh has 'desc=All'; then ui.sh swipe 'desc=Currently on trip' left; fi
maestro.sh flow filter-bookings-4 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'All'
- extendedWaitUntil:
    visible:
      text: '#${ids[2]}'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '#${ids[1]}'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '#${ids[0]}'
    direction: DOWN
    timeout: 20000
- takeScreenshot: all
EOF
mv "$VERIFY_DIR/all.png" "$EVIDENCE/all.png"

step "Load fails" "Reopen the dashboard while the backend fails; it says so, and Try again shows the pending booking."
app.sh restart
fault.sh start GET /api/business/bookings 500
app.sh open business
maestro.sh flow load-fails <<EOF
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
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
      text: '#${ids[0]}'
    timeout: 20000
EOF
