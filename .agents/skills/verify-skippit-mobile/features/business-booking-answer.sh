# Approve or reject a guest's booking request from the Dashboard, and cancel an approved booking.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/booking-actions.tsx src/components/business/business-booking-card.tsx src/app/business/bookings/[id].tsx src/actions/refresh.ts src/utils/confirm.ts src/hooks/use-saving.ts
# covers: /business, /business/bookings/[id]
# expects: Approve asks first, and Cancel keeps the request pending (booking-actions.tsx: BookingActions) -> Keep it pending
# expects: when the backend refuses, the card says the booking could not be approved or rejected and keeps the request pending (booking-actions.tsx: BookingActions) -> Show failure
# expects: approving charges the guest's authorized card, emails the guest and takes the request off the pending list (booking-actions.tsx: BookingActions, refresh.ts: refreshBooking) -> Approve
# expects: the request's own screen offers Approve and Reject too; Reject asks first, emails the guest and shows the request as rejected, off the list (booking-actions.tsx: BookingActions, booking-screen.tsx: BookingScreen) -> Reject
# expects: an approved booking offers Cancel booking on its request alone, which asks first, says so when it fails, and leaves the booking cancelled with nothing more to choose (booking-actions.tsx: BookingActions, business-booking-card.tsx: BusinessBookingCard) -> Cancel the booking
# deadline: 300

s=verify-business-answer
owner=$s-owner@example.com
client=$s-client@example.com
stub=http://localhost:$BRAINTREE_STUB_PORT
cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
}
skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null
paid=$(booking.sh create "$s" | jq -er .bookingId)
unpaid=$(booking.sh create "$s" --offset 3 | jq -er .bookingId)
api.sh --as "$client" POST "/api/payments/braintree/checkout?bookingId=$paid&nonce=fake-valid-nonce" > /dev/null
status() { db.sh "select book_status from skp_booking where id = $1"; }
mailed() { test "$(mail.sh count "$client")" -gt "$mails"; }

step "Keep it pending" "Log in and open Dashboard; both requests offer Approve and Reject. Approve the older one and choose Cancel; it stays pending."
app.sh reset
maestro.sh flow keep-it-pending <<EOF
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
- extendedWaitUntil:
    visible:
      text: '#$paid'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '#$unpaid'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approve'
      index: 1
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Reject'
      index: 1
    timeout: 20000
- takeScreenshot: requests
- tapOn:
    text: 'Approve'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'You are about to approve this book request\\. Are you sure\\?'
    timeout: 20000
- takeScreenshot: confirm-approve
- tapOn:
    text: 'CANCEL'
- extendedWaitUntil:
    visible:
      text: 'Approve'
      index: 1
    timeout: 20000
EOF
mv "$VERIFY_DIR/requests.png" "$EVIDENCE/requests.png"
mv "$VERIFY_DIR/confirm-approve.png" "$EVIDENCE/confirm-approve.png"
test "$(status "$paid")" = APPROVAL_PENDING

step "Show failure" "Approve, then reject the request while the backend fails; the card says each could not be done, and the request stays pending."
fault.sh start PUT /api/bookings 500 PUT /api/bookings 500
maestro.sh flow show-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Approve'
    index: 1
- tapOn:
    text: 'APPROVE'
- extendedWaitUntil:
    visible:
      text: 'The booking could not be approved\\. Please try again\\.'
    timeout: 20000
- tapOn:
    text: 'Reject'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'You are about to reject this book request\\. If the customer has paid, they get all their money back\\. Are you sure\\?'
    timeout: 20000
- tapOn:
    text: 'REJECT'
- extendedWaitUntil:
    visible:
      text: 'The booking could not be rejected\\. Please try again\\.'
    timeout: 20000
- takeScreenshot: failed
EOF
mv "$VERIFY_DIR/failed.png" "$EVIDENCE/failed.png"
test "$(status "$paid")" = APPROVAL_PENDING

step "Approve" "Approve it; it leaves the list, the guest's card is charged and the guest gets an email."
mails=$(mail.sh count "$client")
maestro.sh flow approve <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Approve'
    index: 1
- tapOn:
    text: 'APPROVE'
- extendedWaitUntil:
    notVisible:
      text: '#$paid'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '#$unpaid'
    timeout: 20000
- takeScreenshot: approved
EOF
mv "$VERIFY_DIR/approved.png" "$EVIDENCE/approved.png"
test "$(db.sh "select book_status || '|' || payment_status from skp_booking where id = $paid")" = 'APPROVED|PAYMENT_CONFIRMED'
transaction=$(db.sh "select braintree_id from skp_booking where id = $paid")
curl -fsS "$stub/settles" | tee "$EVIDENCE/settles.json" | jq -e --arg t "$transaction" 'last == $t' > /dev/null
wait_for 10 mailed

step "Reject" "Open the other request and reject it; it shows as rejected, the list has nothing left to answer, and the guest gets an email."
mails=$(mail.sh count "$client")
maestro.sh flow reject <<EOF
- tapOn:
    text: '.* #$unpaid'
- extendedWaitUntil:
    visible:
      text: 'Booking #$unpaid'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approve'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Reject'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Reject'
- tapOn:
    text: 'REJECT'
- extendedWaitUntil:
    visible:
      text: 'Rejected'
    timeout: 20000
- assertNotVisible:
    text: 'Approve|Reject|Cancel booking'
- takeScreenshot: rejected
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Navigate up'
- extendedWaitUntil:
    visible:
      text: 'Nothing to show'
    timeout: 20000
EOF
mv "$VERIFY_DIR/rejected.png" "$EVIDENCE/rejected.png"
test "$(status "$unpaid")" = REJECTED
wait_for 10 mailed

step "Cancel the booking" "Open the approved booking from Upcoming, whose card has nothing to choose. Cancel it while the backend fails, then again; it shows as cancelled, with nothing more to choose."
maestro.sh flow cancel-the-booking <<EOF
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
      text: '#$paid'
    timeout: 20000
- assertNotVisible:
    text: 'Approve|Reject|Cancel booking'
- tapOn:
    text: '.* #$paid'
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Payment confirmed'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Cancel booking'
    timeout: 20000
- takeScreenshot: approved-request
EOF
mv "$VERIFY_DIR/approved-request.png" "$EVIDENCE/approved-request.png"
fault.sh start PUT /api/bookings 500
maestro.sh flow cancel-the-booking-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Cancel booking'
- extendedWaitUntil:
    visible:
      text: 'You are about to cancel this booking\\. If the customer has paid, they get all their money back\\. Are you sure\\?'
    timeout: 20000
- tapOn:
    text: 'CANCEL BOOKING'
- extendedWaitUntil:
    visible:
      text: 'The booking could not be cancelled\\. Please try again\\.'
    timeout: 20000
- tapOn:
    text: 'Cancel booking'
- tapOn:
    text: 'CANCEL BOOKING'
- extendedWaitUntil:
    visible:
      text: 'Cancelled'
    timeout: 20000
- assertNotVisible:
    text: 'Approve|Reject|Cancel booking'
- takeScreenshot: cancelled
EOF
mv "$VERIFY_DIR/cancelled.png" "$EVIDENCE/cancelled.png"
test "$(status "$paid")" = CANCELED
