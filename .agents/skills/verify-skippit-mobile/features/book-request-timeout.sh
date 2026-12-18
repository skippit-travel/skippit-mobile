# Send a booking request the backend does not answer in time.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/actions/backend-client.ts src/app/book/[product]/[id].tsx
# covers: /book/[product]/[id]
# expects: a request the backend leaves unanswered for 30 s ends: the booking step says the request could not be confirmed and Back leaves it again (backend-client.ts: backendFetch, book/[product]/[id].tsx: onRequest) -> Backend never answers

s=verify-book-request-timeout
client=$s-client@example.com
from=$(date -d '+145 days' +%F)
to=$(date -d '+147 days' +%F)

cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
}

id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
account.sh create "$client" user Verify Client > /dev/null

step "Backend never answers" "Log in, open the booking step and send the request while the backend holds it for 35 s, pressing Back meanwhile; after 30 s the step says the request could not be confirmed, Back leaves it, and the held request still made the booking."
app.sh reset
maestro.sh flow backend-never-answers <<EOF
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
marina=$(place.sh ref 'Olympic Marina')
app.sh open "book/skippers/$id?from=$from&to=$to&guests=2&departure=${marina/:/%3A}"
maestro.sh flow backend-never-answers-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Your trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Price details'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Total'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Request to book'
      enabled: true
      index: 1
    timeout: 20000
EOF
fault.sh start POST /api/bookings +35
maestro.sh flow backend-never-answers-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
    index: 1
- back
- extendedWaitUntil:
    visible:
      text: 'We couldn’t confirm your booking request\\. Check your trips before you try again\\.'
    timeout: 40000 # slow: the client gives up on a request the backend holds after 30 s
- takeScreenshot: request-timed-out
- back
- extendedWaitUntil:
    visible:
      text: 'Explore'
    timeout: 20000
EOF
mv "$VERIFY_DIR/request-timed-out.png" "$EVIDENCE/request-timed-out.png"
wait_for 20 sh -c "test \"\$(db.sh 'select count(*) from skp_booking where product_fk = $id')\" = 1"
