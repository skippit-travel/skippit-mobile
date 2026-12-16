# Get a push notification when a guest asks to book your listing: the Dashboard updates, and a tap opens the request.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/push/notifications.ts src/app/+native-intent.tsx src/app/trips/[id].tsx src/app/business/bookings/[id].tsx src/actions/refresh.ts src/components/booking/booking-screen.tsx
# covers: /business, /business/bookings/[id], /trips/[id]
# expects: a guest's request pushes to the owner, and the open Dashboard shows it without a pull (notifications.ts: refreshFor, refresh.ts: refreshBooking) -> Dashboard updates
# expects: the owner's tap on the notification opens the request, not the guest's trip, and Back goes to the Dashboard (notifications.ts: pushPath, trips/[id].tsx: TripScreen) -> Tap the notification

s=verify-push-owner
owner=$s-owner@example.com
client=$s-client@example.com
cleanup() {
  db.sh "delete from skp_push_device where user_fk = (select id from skp_user where email = '$owner')" > /dev/null || true
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
}
skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null
registered() { test "$(push.sh devices "$owner")" = "$PUSH_TOKEN"; }
notified() { adb shell dumpsys notification --noredact | grep -qF "android.text=String ($1)"; }
pushed() { push.sh sent "$PUSH_TOKEN" | jq -e 'any(.data.type == "booking")' > /dev/null; }

step "Dashboard updates" "Log in and open the empty Dashboard; a guest asks to book and the push arrives, and the request shows without a pull."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Dashboard' > /dev/null
wait_for 10 registered
ui.sh tap 'desc=Dashboard'
ui.sh wait 'text=Nothing to show' > /dev/null
push.sh reset
id=$(booking.sh create "$s" --offset 20 | jq -er .bookingId)
wait_for 10 pushed
body=$(push.sh deliver "$PUSH_TOKEN" booking | jq -er .body)
ui.sh wait "text=#$id" 'desc=Approve' > /dev/null
wait_for 10 notified "$body"
ui.sh shot "$EVIDENCE/dashboard.png"

step "Tap the notification" "From another app, tap the notification; the request opens with Approve and Reject, and Back shows the Dashboard."
adb shell input keyevent KEYCODE_HOME
adb shell cmd statusbar expand-notifications
ui.sh tap "text=$body"
ui.sh wait "text=Booking #$id" 'text=Client' 'desc=Approve' 'desc=Reject' > /dev/null
ui.sh shot "$EVIDENCE/request.png"
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'desc=Pending approval' "text=#$id" > /dev/null
