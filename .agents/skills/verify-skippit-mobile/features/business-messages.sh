# Read your guests' conversations on the business side's Messages, and answer a booking request from its chat.
# alone: the emulator's screen and the app's data (one emulator per environment)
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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Dashboard' > /dev/null
ui.sh tap 'desc=Dashboard'
ui.sh tap 'desc=Messages'
ui.sh wait 'text=Can we sail at night?' 'desc=Listings' 'desc=Leave the business side' > /dev/null
test "$(ui.sh selected 'desc=Messages')" = true
ui.sh shot "$EVIDENCE/messages.png"
ui.sh tap 'desc~=, Unread$'
ui.sh wait 'text=Can we sail at night?' 'desc=Write a message' > /dev/null

step "Approve in the chat" "Open the Booking sheet and choose Reject while the backend fails; the sheet says so. Choose Approve; it asks first. Approve; the sheet shows Approved and Cancel booking alone."
ui.sh tap 'desc=Booking'
ui.sh wait "text=Booking #$id" 'text=Pending approval' 'desc=Approve' 'desc=Reject' > /dev/null
ui.sh shot "$EVIDENCE/sheet.png"
fault.sh start PUT /api/bookings 500
ui.sh tap 'desc=Reject'
ui.sh tap 'text=REJECT'
ui.sh wait 'text=The booking could not be rejected. Please try again.' 'desc=Approve' > /dev/null
ui.sh shot "$EVIDENCE/failed.png"
ui.sh tap 'desc=Approve'
ui.sh wait 'text=You are about to approve this book request. Are you sure?' > /dev/null
ui.sh shot "$EVIDENCE/confirm.png"
ui.sh tap 'text=APPROVE'
ui.sh wait 'text=Approved' 'desc=Cancel booking' > /dev/null
test "$(ui.sh has 'desc~=^(Approve|Reject)$' && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/approved.png"
test "$(status)" = APPROVED

step "View booking" "Tap View booking; the request opens with the client and Approved, and Back returns to the chat without the sheet."
ui.sh scroll 'desc=View booking' 4 > /dev/null
ui.sh tap 'desc=View booking'
ui.sh wait "text=Booking #$id" 'text=Client' 'text=Approved' 'desc=Message' > /dev/null
ui.sh shot "$EVIDENCE/request.png"
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'text=Can we sail at night?' 'desc=Write a message' > /dev/null
ui.sh gone "text=Booking #$id" > /dev/null

step "Cancel in the chat" "Open the Booking sheet again and cancel the booking; the sheet shows Cancelled and nothing more to choose."
ui.sh tap 'desc=Booking'
ui.sh tap 'desc=Cancel booking'
ui.sh tap 'text=CANCEL BOOKING'
ui.sh wait 'text=Cancelled' > /dev/null
test "$(ui.sh has 'desc=Cancel booking' && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/cancelled.png"
test "$(status)" = CANCELED
