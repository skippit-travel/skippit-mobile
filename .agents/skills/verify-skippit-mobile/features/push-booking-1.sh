# Get a push notification when the host answers a booking request: the open trip updates, and a tap opens the trip.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 300
# touches: src/push/notifications.ts src/app/+native-intent.tsx src/app/messages/[id].tsx
# covers: /trips/[id]
# expects: a host's approval makes the backend push to the guest's device with type booking, the booking id and its status (notifications.ts: pushPath) -> Push sent
# expects: tapping a booking notification with the app in the background opens the trip and loads it again (+native-intent.tsx: legacy_subscribe; notifications.ts: pushPath, refreshFor) -> Tap in the background
# expects: a booking push in the foreground shows a notification and loads the open trip again without a pull (notifications.ts: setNotificationHandler, refreshFor) -> Trip updates
# expects: a notification tap closes the chat's Booking sheet as it opens the trip (messages/[id].tsx: Conversation) -> Tap over the Booking sheet
# expects: a skippit://trips/<id> link opens the trip (+native-intent.tsx: redirectSystemPath) -> Open a link

s=verify-push-booking-1
client=$s-client@example.com

cleanup() {
  fault.sh stop
  db.sh "delete from skp_push_device where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  [[ -z ${conversation:-} ]] || conversation.sh delete "$conversation" || true
  skipper.sh delete "$s" > /dev/null || true
}

skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null
account.sh create "$client" user Verify Client > /dev/null
booked=$(booking.sh create "$s" --offset 11)
booking=$(jq -er .bookingId <<< "$booked")
conversation=$(jq -er .conversationId <<< "$booked")
owner=$(jq -er .ownerEmail <<< "$booked")
api.sh --as "$client" POST "/api/payments/braintree/checkout?bookingId=$booking&nonce=fake-valid-nonce" > /dev/null
registered() { test "$(push.sh devices "$client")" = "$PUSH_TOKEN"; }
notified() { adb shell dumpsys notification --noredact | grep -qF "android.text=String ($1)"; }
fetched() { fault.sh log | grep -q "^GET /api/bookings/$booking -> 200"; }
pushed() { push.sh sent "$PUSH_TOKEN" | jq -e 'last.data.type == "booking"' > /dev/null; }

step "Push sent" "Log in and open the trip, then the host approves; the backend pushes to this device with type booking, the booking id and APPROVED, and the open trip still shows the request pending."
app.sh reset
maestro.sh flow push-sent <<EOF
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
wait_for 10 registered
app.sh open "trips/$booking"
maestro.sh flow push-sent-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Pending approval'
    timeout: 20000
EOF
push.sh reset
api.sh --as "$owner" PUT "/api/bookings/$booking/approve" > /dev/null
wait_for 10 pushed
push.sh sent "$PUSH_TOKEN" | tee "$EVIDENCE/push.json" |
  jq -e --argjson id "$booking" 'last.data == {type: "booking", bookingId: $id, status: "APPROVED"}' > /dev/null
body=$(push.sh sent "$PUSH_TOKEN" | jq -er 'last.body')
maestro.sh flow push-sent-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Pending approval'
    timeout: 20000
EOF

step "Tap in the background" "With the trip open and still pending, send the app to the background and deliver the push; tapping the notification shows the trip approved without a pull."
adb shell input keyevent KEYCODE_HOME
push.sh deliver "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "$body"
adb shell cmd statusbar expand-notifications
maestro.sh flow tap-in-the-background <<EOF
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
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
- takeScreenshot: background-tap
EOF
mv "$VERIFY_DIR/background-tap.png" "$EVIDENCE/background-tap.png"

step "Trip updates" "Deliver the push again while the trip is open; a notification shows and the trip is loaded again without a pull."
fault.sh start
push.sh deliver "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "$body"
wait_for 10 fetched
maestro.sh flow trip-updates <<EOF
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
- takeScreenshot: trip-updated
EOF
mv "$VERIFY_DIR/trip-updated.png" "$EVIDENCE/trip-updated.png"
adb shell cmd statusbar expand-notifications
maestro.sh flow trip-updates-2 <<EOF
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
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
EOF

step "Tap over the Booking sheet" "In the trip's chat, open the Booking sheet and deliver the push; tapping the notification shows the trip, and the sheet is gone."
app.sh open "messages/$conversation"
maestro.sh flow tap-over-the-booking-sheet <<EOF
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
      text: 'View booking'
    timeout: 20000
EOF
push.sh deliver "$PUSH_TOKEN" > /dev/null
wait_for 10 notified "$body"
adb shell cmd statusbar expand-notifications
maestro.sh flow tap-over-the-booking-sheet-2 <<EOF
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
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'View booking'
    timeout: 20000
- takeScreenshot: tap-over-sheet
EOF
mv "$VERIFY_DIR/tap-over-sheet.png" "$EVIDENCE/tap-over-sheet.png"

step "Open a link" "From the Messages tab, open the trip's skippit:// link; the trip opens."
app.sh open /
maestro.sh flow open-a-link <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Messages'
EOF
app.sh open "trips/$booking"
maestro.sh flow open-a-link-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Booking #$booking'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
EOF
