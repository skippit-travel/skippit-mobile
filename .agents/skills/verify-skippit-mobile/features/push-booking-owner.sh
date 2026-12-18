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
maestro.sh flow dashboard-updates <<EOF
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
EOF
wait_for 10 registered
maestro.sh flow dashboard-updates-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Dashboard'
- extendedWaitUntil:
    visible:
      text: 'Nothing to show'
    timeout: 20000
EOF
push.sh reset
id=$(booking.sh create "$s" --offset 20 | jq -er .bookingId)
wait_for 10 pushed
body=$(push.sh deliver "$PUSH_TOKEN" booking | jq -er .body)
maestro.sh flow dashboard-updates-3 <<EOF
- extendedWaitUntil:
    visible:
      text: '#$id'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approve'
    timeout: 20000
EOF
wait_for 10 notified "$body"
maestro.sh flow dashboard-updates-4 <<EOF
- takeScreenshot: dashboard
EOF
mv "$VERIFY_DIR/dashboard.png" "$EVIDENCE/dashboard.png"

step "Tap the notification" "From another app, tap the notification; the request opens with Approve and Reject, and Back shows the Dashboard."
adb shell input keyevent KEYCODE_HOME
adb shell cmd statusbar expand-notifications
maestro.sh flow tap-the-notification <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '$body'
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
      text: 'Approve'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Reject'
    timeout: 20000
- takeScreenshot: request
- back
- extendedWaitUntil:
    visible:
      text: 'Pending approval'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '#$id'
    timeout: 20000
EOF
mv "$VERIFY_DIR/request.png" "$EVIDENCE/request.png"
