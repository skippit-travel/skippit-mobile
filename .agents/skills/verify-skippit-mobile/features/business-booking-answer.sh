# Approve or reject a guest's booking request from the Dashboard, and cancel an approved booking.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/booking-actions.tsx src/components/business/business-booking-card.tsx src/app/business/bookings/[id].tsx src/actions/refresh.ts src/utils/confirm.ts src/hooks/use-saving.ts
# covers: /business, /business/bookings/[id]
# expects: Approve asks first, and Cancel keeps the request pending (booking-actions.tsx: BookingActions) -> Keep it pending
# expects: when the backend refuses, the card says the booking could not be approved or rejected and keeps the request pending (booking-actions.tsx: BookingActions) -> Show failure
# expects: approving charges the guest's authorized card, emails the guest and takes the request off the pending list (booking-actions.tsx: BookingActions, refresh.ts: refreshBooking) -> Approve
# expects: the request's own screen offers Approve and Reject too; Reject asks first, emails the guest and shows the request as rejected, off the list (booking-actions.tsx: BookingActions, booking-screen.tsx: BookingScreen) -> Reject
# expects: an approved booking offers Cancel booking on its request alone, which asks first, says so when it fails, and leaves the booking cancelled with nothing more to choose (booking-actions.tsx: BookingActions, business-booking-card.tsx: BusinessBookingCard) -> Cancel the booking
# deadline: 240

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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Dashboard' > /dev/null
ui.sh tap 'desc=Dashboard'
ui.sh wait "text=#$paid" "text=#$unpaid" 'desc=Approve@2' 'desc=Reject@2' > /dev/null
ui.sh shot "$EVIDENCE/requests.png"
ui.sh tap 'desc=Approve@2'
ui.sh wait 'text=You are about to approve this book request. Are you sure?' > /dev/null
ui.sh shot "$EVIDENCE/confirm-approve.png"
ui.sh tap 'text=CANCEL'
ui.sh wait 'desc=Approve@2' > /dev/null
test "$(status "$paid")" = APPROVAL_PENDING

step "Show failure" "Approve, then reject the request while the backend fails; the card says each could not be done, and the request stays pending."
fault.sh start PUT /api/bookings 500 PUT /api/bookings 500
ui.sh tap 'desc=Approve@2'
ui.sh tap 'text=APPROVE'
ui.sh wait 'text=The booking could not be approved. Please try again.' > /dev/null
ui.sh tap 'desc=Reject@2'
ui.sh wait 'text=You are about to reject this book request. If the customer has paid, they get all their money back. Are you sure?' > /dev/null
ui.sh tap 'text=REJECT'
ui.sh wait 'text=The booking could not be rejected. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/failed.png"
test "$(status "$paid")" = APPROVAL_PENDING

step "Approve" "Approve it; it leaves the list, the guest's card is charged and the guest gets an email."
mails=$(mail.sh count "$client")
ui.sh tap 'desc=Approve@2'
ui.sh tap 'text=APPROVE'
ui.sh gone "text=#$paid" > /dev/null
ui.sh wait "text=#$unpaid" > /dev/null
ui.sh shot "$EVIDENCE/approved.png"
test "$(db.sh "select book_status || '|' || payment_status from skp_booking where id = $paid")" = 'APPROVED|PAYMENT_CONFIRMED'
transaction=$(db.sh "select braintree_id from skp_booking where id = $paid")
curl -fsS "$stub/settles" | tee "$EVIDENCE/settles.json" | jq -e --arg t "$transaction" 'last == $t' > /dev/null
wait_for 10 mailed

step "Reject" "Open the other request and reject it; it shows as rejected, the list has nothing left to answer, and the guest gets an email."
mails=$(mail.sh count "$client")
ui.sh tap "desc~= #$unpaid$"
ui.sh wait "text=Booking #$unpaid" 'desc=Approve' 'desc=Reject' > /dev/null
ui.sh tap 'desc=Reject'
ui.sh tap 'text=REJECT'
ui.sh wait 'text=Rejected' > /dev/null
test "$(ui.sh has 'desc~=^(Approve|Reject|Cancel booking)$' && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/rejected.png"
ui.sh tap 'desc=Navigate up'
ui.sh wait 'text=Nothing to show' > /dev/null
test "$(status "$unpaid")" = REJECTED
wait_for 10 mailed

step "Cancel the booking" "Open the approved booking from Upcoming, whose card has nothing to choose. Cancel it while the backend fails, then again; it shows as cancelled, with nothing more to choose."
ui.sh tap 'desc=Upcoming'
ui.sh wait "text=#$paid" > /dev/null
test "$(ui.sh has 'desc~=^(Approve|Reject|Cancel booking)$' && echo shown || echo absent)" = absent
ui.sh tap "desc~= #$paid$"
ui.sh wait 'text=Approved' 'text=Payment confirmed' 'desc=Cancel booking' > /dev/null
ui.sh shot "$EVIDENCE/approved-request.png"
fault.sh start PUT /api/bookings 500
ui.sh tap 'desc=Cancel booking'
ui.sh wait 'text=You are about to cancel this booking. If the customer has paid, they get all their money back. Are you sure?' > /dev/null
ui.sh tap 'text=CANCEL BOOKING'
ui.sh wait 'text=The booking could not be cancelled. Please try again.' > /dev/null
ui.sh tap 'desc=Cancel booking'
ui.sh tap 'text=CANCEL BOOKING'
ui.sh wait 'text=Cancelled' > /dev/null
test "$(ui.sh has 'desc~=^(Approve|Reject|Cancel booking)$' && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/cancelled.png"
test "$(status "$paid")" = CANCELED
