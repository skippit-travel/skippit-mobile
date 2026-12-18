# Read your guests' conversations on the business side's Messages, and answer a booking request from its chat.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 300
# touches: src/app/business/(tabs)/messages.tsx src/app/business/(tabs)/_layout.tsx src/components/messages/booking-details.tsx src/components/business/booking-actions.tsx src/actions/refresh.ts src/app/messages/[id].tsx src/app/(tabs)/messages.tsx
# covers: /business/messages, /messages/[id], /business/bookings/[id]
# expects: the business side's Messages lists the owner's conversations, and a card opens the chat (messages.tsx: MessagesScreen) -> Open a conversation
# expects: the owner's Booking sheet offers Approve and Reject for a request that waits for an answer; when one fails the sheet says so; Approve asks first (booking-details.tsx: BookingDetails, booking-actions.tsx: BookingActions) -> Approve in the chat
# expects: an approval shows in the sheet at once, with Cancel booking in place of Approve and Reject (booking-actions.tsx: BookingActions, refresh.ts: refreshBooking) -> Approve in the chat
# expects: Cancel booking in the sheet cancels the approved booking (booking-actions.tsx: BookingActions) -> Cancel in the chat
# expects: the owner's View booking opens the request on the business side, and Back returns to the chat (booking-details.tsx: BookingDetails) -> View booking

s=verify-business-messages
owner=$s-owner@example.com
client=$s-client@example.com
cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
  skipper.sh delete "$s" > /dev/null || true
}
skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null
booked=$(booking.sh create "$s" --offset 5 --message "Can we sail at night?")
id=$(jq -er .bookingId <<< "$booked")
conversation=$(jq -er .conversationId <<< "$booked")
status() { db.sh "select book_status from skp_booking where id = $id"; }

step "Open a conversation" "Log in, open the business side's Messages and tap the guest's conversation; the chat shows the guest's message."
app.sh reset
maestro.sh flow open-a-conversation <<EOF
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
    text: 'Messages'
- extendedWaitUntil:
    visible:
      text: 'Can we sail at night\\?'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Listings'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Leave the business side'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Messages'
      selected: true
    timeout: 20000
- takeScreenshot: messages
- tapOn:
    text: '.*, Unread\$'
- extendedWaitUntil:
    visible:
      text: 'Can we sail at night\\?'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
EOF
mv "$VERIFY_DIR/messages.png" "$EVIDENCE/messages.png"

step "Approve in the chat" "Open the Booking sheet and choose Reject while the backend fails; the sheet says so. Choose Approve; it asks first. Approve; the sheet shows Approved and Cancel booking alone."
maestro.sh flow approve-in-the-chat <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Booking'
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
      text: 'Approve'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Reject'
    timeout: 20000
- takeScreenshot: sheet
EOF
mv "$VERIFY_DIR/sheet.png" "$EVIDENCE/sheet.png"
fault.sh start PUT /api/bookings 500
maestro.sh flow approve-in-the-chat-2 <<EOF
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
      text: 'The booking could not be rejected\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approve'
    timeout: 20000
- takeScreenshot: failed
- tapOn:
    text: 'Approve'
- extendedWaitUntil:
    visible:
      text: 'You are about to approve this book request\\. Are you sure\\?'
    timeout: 20000
- takeScreenshot: confirm
- tapOn:
    text: 'APPROVE'
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Cancel booking'
    timeout: 20000
EOF
mv "$VERIFY_DIR/failed.png" "$EVIDENCE/failed.png"
mv "$VERIFY_DIR/confirm.png" "$EVIDENCE/confirm.png"
test "$(ui.sh has 'desc~=^(Approve|Reject)$' && echo shown || echo absent)" = absent
maestro.sh flow approve-in-the-chat-3 <<EOF
- takeScreenshot: approved
EOF
mv "$VERIFY_DIR/approved.png" "$EVIDENCE/approved.png"
test "$(status)" = APPROVED

step "View booking" "Tap View booking; the request opens with the client and Approved, and Back returns to the chat without the sheet."
maestro.sh flow view-booking <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'View booking'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'View booking'
- extendedWaitUntil:
    visible:
      text: 'Booking #$id'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Client'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Message'
    timeout: 20000
- takeScreenshot: request
- back
- extendedWaitUntil:
    visible:
      text: 'Can we sail at night\\?'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Write a message'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Booking #$id'
    timeout: 20000
EOF
mv "$VERIFY_DIR/request.png" "$EVIDENCE/request.png"

step "Cancel in the chat" "Open the Booking sheet again and cancel the booking; the sheet shows Cancelled and nothing more to choose."
maestro.sh flow cancel-in-the-chat <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Booking'
- tapOn:
    text: 'Cancel booking'
- tapOn:
    text: 'CANCEL BOOKING'
- extendedWaitUntil:
    visible:
      text: 'Cancelled'
    timeout: 20000
EOF
test "$(ui.sh has 'desc=Cancel booking' && echo shown || echo absent)" = absent
maestro.sh flow cancel-in-the-chat-2 <<EOF
- takeScreenshot: cancelled
EOF
mv "$VERIFY_DIR/cancelled.png" "$EVIDENCE/cancelled.png"
test "$(status)" = CANCELED
