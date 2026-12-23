# Book a skipper who needs no approval: the booking step says that paying confirms it, and it does.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 300
# touches: src/app/book/[product]/[id].tsx src/app/book/success.tsx
# covers: /book/[product]/[id], /payments/bank, /book/success
# expects: a listing that takes instant bookings offers Book now, says paying confirms the booking, and never says the card is charged later ([id].tsx: BookScreen) -> Open the booking step
# expects: after the payment Booking confirmed shows, and the booking is approved and paid (success.tsx: BookSuccessScreen) -> Pay
# expects: a booking the backend refuses says it could not be made ([id].tsx: BookScreen) -> Refused

s=verify-book-instant
client=$s-client@example.com
cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk in (select id from skp_user where email = '$client')" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
}
id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
db.sh "update skp_availability set require_approval = false where product_fk = $id" > /dev/null
account.sh create "$client" user Verify Client > /dev/null
day=$((125 + EPOCHSECONDS % 30))
marina=$(place.sh ref 'Olympic Marina')
trip="from=$(date -d "+$day days" +%F)&to=$(date -d "+$((day + 1)) days" +%F)&guests=2&departure=${marina/:/%3A}"

step "Open the booking step" "Log in and open the booking step; it says Book your trip, that paying confirms it, and nothing about a later charge."
app.sh reset
maestro.sh flow open-the-booking-step <<EOF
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
app.sh open "book/skippers/$id?$trip"
maestro.sh flow open-the-booking-step-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Book your trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Book now'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Your booking is confirmed as soon as you pay\\.'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'You won’t be charged until then\\.'
    timeout: 20000
- takeScreenshot: book-now
EOF
mv "$VERIFY_DIR/book-now.png" "$EVIDENCE/book-now.png"

step "Refused" "Tap Book now while the backend refuses once; it says the booking could not be made."
fault.sh start POST /api/bookings 400
maestro.sh flow refused <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Book now'
- extendedWaitUntil:
    visible:
      text: 'We could not make your booking\\. Please try again\\.'
    timeout: 20000
EOF

step "Pay" "Tap Book now and pay with a good card; Booking confirmed shows, and the booking is approved and paid."
maestro.sh flow pay <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Book now'
EOF
card.sh 4111111111111111
maestro.sh flow pay-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Pay now'
- extendedWaitUntil:
    visible:
      text: 'Booking confirmed'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'Your dates are booked\\. You’ll find the details in your trips\\.'
    timeout: 30000
- takeScreenshot: confirmed
EOF
mv "$VERIFY_DIR/confirmed.png" "$EVIDENCE/confirmed.png"
test "$(db.sh "select book_status || ' ' || payment_status from skp_booking where user_fk = (select id from skp_user where email = '$client')")" = 'APPROVED PAYMENT_CONFIRMED'
