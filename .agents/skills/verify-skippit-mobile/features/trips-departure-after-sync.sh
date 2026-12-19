# A trip of a Nausys yacht and a skipper keeps the marina it was booked from after a later sync withdraws the yacht's listing: the skipper's approval push opens the trip, and the trips and the skipper's chat name that marina.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/push/notifications.ts src/app/+native-intent.tsx src/app/trips/[id].tsx src/components/booking/booking-screen.tsx src/components/messages/booking-details.tsx src/app/messages/[id].tsx
# covers: /trips/[id], /messages/[id]
# expects: after a later Nausys sync withdraws the booked yacht's listing, both bookings of the trip still name the marina they were booked from (booking-screen.tsx: BookingScreen) -> After the sync
# expects: an approval push of the trip opens its booking, which names the booked marina, as does the trip's other side (notifications.ts: pushPath; +native-intent.tsx: redirectSystemPath; trips/[id].tsx: TripScreen) -> Push opens the trip
# expects: the skipper's chat Booking sheet names the booked marina too (booking-details.tsx: BookingDetails; messages/[id].tsx: Conversation) -> Booking in the chat

s=verify-departure-sync
client=$s-client@example.com
admin=$s-admin@example.com
mine="select b.id from skp_booking b join skp_user u on u.id = b.user_fk where u.email = '$client'"
connection=$(db.sh "select id from skp_provider_connection where provider = 'NAUSYS' and account = 'default' order by id limit 1")
sync() { api.sh --as "$admin" POST "/api/admin/yacht-connections/$connection/imports" '{"mode":"SYNC","manager":"SKIPPIT"}' > /dev/null; }

cleanup() {
  nausys-stub.sh post reset > /dev/null || true
  sync || true
  api.sh --as "$admin" POST "/api/admin/yacht-connections/$connection/occupancy" > /dev/null || true
  db.sh "delete from skp_push_device where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  convs=$(db.sh "select conversation_fk from skp_booking where id in ($mine) and conversation_fk is not null" || true)
  db.sh "update skp_booking set companion_fk = null where id in ($mine)" > /dev/null || true
  db.sh "delete from skp_supplier_operation where booking_fk in ($mine); delete from skp_nausys_reservation where booking_id in ($mine); delete from skp_booking where id in ($mine)" > /dev/null || true
  for c in $convs; do conversation.sh delete "$c" || true; done
  skipper.sh delete "$s" > /dev/null || true
}

account.sh create "$client" user Verify Sailor > /dev/null
account.sh create "$admin" admin Verify Admin > /dev/null
nausys-stub.sh post reset > /dev/null
api.sh --as "$admin" POST "/api/admin/yacht-connections/$connection/occupancy" > /dev/null
breeze=$(yacht.sh id 'Stub Breeze')
alimos=$(place.sh ref 'Alimos Marina')
arrival=$(api.sh GET "/api/product/yachts/$breeze/calendar?departure=$alimos&from=2027-06-12" | jq -er '[.arrivals[] | select(. >= "2027-06-12")][0]')
return=$(api.sh GET "/api/product/yachts/$breeze/calendar?departure=$alimos&from=$arrival" | jq -er '.returns[0]')
listing=$(skipper.sh create "$s" --from 2027-06-01 --to 2027-06-30 --area 'Alimos Marina')
skipper=$(jq -er .skipperId <<< "$listing")
owner=$(jq -er .ownerEmail <<< "$listing")
quote=$(api.sh --as "$client" GET "/api/bookings/overview?product=$breeze&from=$arrival&to=$return&guests=4&departure=$alimos&skipper=$skipper" | jq -er .quote.id)
created=$(api.sh --as "$client" POST /api/bookings/trips "$(jq -nc --argjson y "$breeze" --argjson k "$skipper" --arg f "$arrival" --arg t "$return" --arg d "$alimos" --arg q "$quote" '{yacht: $y, skipper: $k, from: $f, to: $t, guests: 4, departure: $d, quote: $q, message: "See you at the marina"}')")
yacht_booking=$(jq -er .yachtBookingId <<< "$created")
skipper_booking=$(jq -er .skipperBookingId <<< "$created")
conversation=$(db.sh "select conversation_fk from skp_booking where id = $skipper_booking")
test -n "$conversation"
registered() { test "$(push.sh devices "$client")" = "$PUSH_TOKEN"; }
pushed() { push.sh sent "$PUSH_TOKEN" | jq -e --argjson id "$skipper_booking" 'any(.[]; .data.bookingId == $id and .data.status == "APPROVED")' > /dev/null; }
notified() { adb shell dumpsys notification --noredact | grep -qF "android.text=String ($1)"; }
departs() { api.sh --as "$client" GET "/api/bookings/$1" | jq -e --arg d "$alimos" '.departure.ref == $d and .departure.name == "Alimos Marina"' > /dev/null; }

step "After the sync" "Log in; the admin accepts the Stub Breeze side of a trip from Alimos Marina and the skipper accepts theirs, which pushes the approval. Then Nausys stops returning Stub Breeze and a yachts sync withdraws its listing; both bookings still depart from Alimos Marina."
app.sh reset
maestro.sh flow after-the-sync <<EOF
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
push.sh reset
api.sh --as "$admin" PUT "/api/bookings/$yacht_booking/approve" > /dev/null
api.sh --as "$owner" PUT "/api/bookings/$skipper_booking/approve" > /dev/null
wait_for 20 pushed
nausys-stub.sh post hide/4001 > /dev/null
sync
test "$(db.sh "select p.status || ':' || coalesce(y.paused, 'selling') from skp_product p join skp_yacht y on y.id = p.id where p.id = $breeze")" = "ACTIVE:WITHDRAWN_BY_SOURCE"
departs "$yacht_booking"
departs "$skipper_booking"
api.sh --as "$client" GET "/api/bookings/$skipper_booking" > "$EVIDENCE/skipper-booking-after-sync.json"

step "Push opens the trip" "Send the app to the background and deliver the newest approval push of the trip; tapping it opens that booking, approved and departing from Alimos Marina, and the other side of the trip departs from there too."
adb shell input keyevent KEYCODE_HOME
push.sh deliver "$PUSH_TOKEN" booking > "$EVIDENCE/push.json"
opened=$(jq -er .data.bookingId "$EVIDENCE/push.json")
[[ $opened == "$yacht_booking" || $opened == "$skipper_booking" ]]
other=$([[ $opened == "$yacht_booking" ]] && echo "$skipper_booking" || echo "$yacht_booking")
body=$(jq -er .body "$EVIDENCE/push.json")
wait_for 10 notified "$body"
adb shell cmd statusbar expand-notifications
maestro.sh flow push-opens-the-trip <<EOF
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
      text: 'Booking #$opened'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Approved'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Alimos Marina, Athens'
    direction: DOWN
    timeout: 20000
- takeScreenshot: pushed-trip-after-sync
EOF
mv "$VERIFY_DIR/pushed-trip-after-sync.png" "$EVIDENCE/pushed-trip-after-sync.png"
app.sh open "trips/$other"
maestro.sh flow push-opens-the-trip-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Booking #$other'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Alimos Marina, Athens'
    direction: DOWN
    timeout: 20000
- takeScreenshot: other-trip-after-sync
EOF
mv "$VERIFY_DIR/other-trip-after-sync.png" "$EVIDENCE/other-trip-after-sync.png"

step "Booking in the chat" "Open the skipper's conversation and its Booking sheet; it names Alimos Marina."
app.sh open "messages/$conversation"
maestro.sh flow booking-in-the-chat <<EOF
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
- scrollUntilVisible:
    element:
      text: 'Alimos Marina, Athens'
    direction: DOWN
    timeout: 20000
- takeScreenshot: chat-booking-after-sync
EOF
mv "$VERIFY_DIR/chat-booking-after-sync.png" "$EVIDENCE/chat-booking-after-sync.png"
