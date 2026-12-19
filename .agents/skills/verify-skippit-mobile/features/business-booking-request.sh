# Open a guest's booking request from the business side's Dashboard, read it, and write to the guest.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/bookings/[id].tsx src/components/booking/booking-screen.tsx src/components/booking/cancellation-policy.tsx src/i18n/lang/i18n.en.ts src/components/business/business-booking-card.tsx src/components/booking/product-summary.tsx src/components/general/avatar.tsx
# covers: /business/bookings/[id], /messages/[id]
# expects: a card opens its request, with the number, the statuses, the client with their initial, the listing, the dates, the guests, the refund deadlines, partial refund percentage and price (business-booking-card.tsx: BusinessBookingCard, business/bookings/[id].tsx: BusinessBookingScreen, booking-screen.tsx: BookingScreen) -> Open the request
# expects: a request that waits for an answer offers Approve and Reject, and no Cancel booking (booking-actions.tsx: BookingActions) -> Open the request
# expects: Message opens the conversation with the guest, and Back returns to the request (booking-screen.tsx: BookingScreen) -> Message the guest
# expects: when the request fails to load, Try again shows it (booking-screen.tsx: BookingScreen) -> Load fails
# expects: a request for another owner's listing shows We could not find this booking (business/bookings/[id].tsx: BusinessBookingScreen) -> Not yours
# deadline: 200

s=verify-business-request
owner=$s-owner@example.com
client=$s-client@example.com
other=$s-2-client@example.com
export LC_ALL=C
cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk in (select id from skp_user where email in ('$client', '$other'))" > /dev/null || true
  for prefix in "$s" "$s-2"; do skipper.sh delete "$prefix" > /dev/null || true; done
}
for prefix in "$s" "$s-2"; do skipper.sh create "$prefix" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null; done
id=$(booking.sh create "$s" --message "Is there a dinghy?" | jq -er .bookingId)
foreign=$(booking.sh create "$s-2" | jq -er .bookingId)
request=$(api.sh --as "$owner" GET "/api/business/bookings/$id" | tee "$EVIDENCE/request.json")
full=$(date -d "$(jq -er .cancellation.fullRefundDate <<< "$request")" '+%-d %B')
partial=$(date -d "$(jq -er .cancellation.partialRefundDate <<< "$request")" '+%-d %B')
percent=$(jq -er .cancellation.partialRefundPercent <<< "$request")
long() { date -d "$(jq -er "$1" <<< "$request")" '+%a, %-d %b %Y'; }
total=$(jq -r '.offer.total' <<< "$request" | awk '{ printf "€%.2f", $1 / 100 }')

step "Open the request" "Log in and tap the booking on the Dashboard; its request shows the client, the listing, the dates, the guests, the price, and Approve and Reject."
app.sh reset
maestro.sh flow open-the-request <<EOF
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
- extendedWaitUntil:
    visible:
      text: 'Dashboard'
    timeout: 20000
- tapOn:
    text: 'Dashboard'
- tapOn:
    text: 'Verify C.* #$id'
- extendedWaitUntil:
    visible:
      text: 'Booking #$id'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Pending approval'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Verify C\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'V'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Client'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(jq -er .product.name <<< "$request")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approve'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Reject'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Message'
    timeout: 20000
- assertNotVisible:
    text: 'Cancel booking'
- takeScreenshot: request
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$total'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(long .from)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(long .to)'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '2'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Low season'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Full refund until $full'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$percent% refund until $partial'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'No refund after $partial'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Price details'
    timeout: 20000
- takeScreenshot: price
EOF
mv "$VERIFY_DIR/request.png" "$EVIDENCE/request.png"
mv "$VERIFY_DIR/price.png" "$EVIDENCE/price.png"

step "Message the guest" "Tap Message; the conversation shows the guest's message, and Back returns to the request."
maestro.sh flow message-the-guest <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Message'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Message'
- extendedWaitUntil:
    visible:
      text: 'Is there a dinghy\\?'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
- back
- scrollUntilVisible:
    element:
      text: 'Booking #$id'
    direction: UP
    timeout: 20000
EOF

step "Load fails" "Reopen the request while the backend fails; it says so, and Try again shows it."
app.sh restart
fault.sh start GET "/api/business/bookings/$id" 500
app.sh open "business/bookings/$id"
maestro.sh flow load-fails <<EOF
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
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
      text: 'Booking #$id'
    timeout: 20000
EOF

step "Not yours" "Open a request for another owner's listing; it says it could not find this booking."
app.sh open "business/bookings/$foreign"
maestro.sh flow not-yours <<EOF
- extendedWaitUntil:
    visible:
      text: 'We could not find this booking\\.'
    timeout: 20000
- takeScreenshot: not-found
EOF
mv "$VERIFY_DIR/not-found.png" "$EVIDENCE/not-found.png"
