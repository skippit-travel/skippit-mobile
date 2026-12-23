# A trip request that may have gone through, or a refusal while the chosen skipper is still free, keeps the skipper chosen, so trying again cannot book the yacht alone.
# deadline: 210
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/book/[product]/[id].tsx src/components/booking/skipper-picker.tsx
# covers: /book/[product]/[id]
# expects: a trip request with no answer (a 502) says to check the trips and keeps the chosen skipper, so a retry cannot book the yacht alone (book/[product]/[id].tsx: onRequest) -> No answer
# expects: a refused trip whose skipper is still free keeps that skipper chosen (book/[product]/[id].tsx: BookScreen) -> Refused while free

s=verify-trip-unsure
client=$s-client@example.com
from=2027-07-10
to=2027-07-13
mine="select b.id from skp_booking b join skp_user u on u.id = b.user_fk where u.email = '$client'"

cleanup() {
  db.sh "delete from skp_booking where id in ($mine)" > /dev/null || true
  skipper.sh delete "$s-taken" > /dev/null || true
  skipper.sh delete "$s-free" > /dev/null || true
  yacht.sh delete "$s" > /dev/null || true
}

yacht=$(yacht.sh create "$s" --from 2027-07-01 --to 2027-07-20 | jq -er .yachtId)
taken=$(skipper.sh create "$s-taken" --from 2027-07-01 --to 2027-07-20 --amount 150 | jq -er .skipperId)
free=$(skipper.sh create "$s-free" --from 2027-07-01 --to 2027-07-20 --amount 160 | jq -er .skipperId)
account.sh create "$client" user Verify Tripper > /dev/null
marina=$(place.sh ref 'Olympic Marina')
crew=$(api.sh --as "$client" GET "/api/product/yachts/$yacht/skippers?departure=$marina&from=$from&to=$to&guests=4&size=5" | tee "$EVIDENCE/skippers.json")
taken_name=$(jq -er --argjson k "$taken" '.content[] | select(.id == $k) | .name' <<< "$crew")
free_name=$(jq -er --argjson k "$free" '.content[] | select(.id == $k) | .name' <<< "$crew")
link="book/yachts/$yacht?from=$from&to=$to&guests=4&departure=${marina/:/%3A}"

step "No answer" "Choose a skipper and Request to book while the server gives no answer (a 502); the page says to check the trips, nothing is booked, and the skipper stays chosen."
app.sh reset
maestro.sh flow no-answer <<EOF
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
app.sh open "$link"
maestro.sh flow no-answer-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Add a skipper'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '$taken_name'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$free_name'
    timeout: 20000
- tapOn:
    text: '$taken_name'
- extendedWaitUntil:
    visible:
      text: '$taken_name'
      checked: true
    timeout: 20000
EOF
fault.sh start POST /api/bookings/trips 502
maestro.sh flow no-answer-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Request to book'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Request to book'
    index: 1
- scrollUntilVisible:
    element:
      text: 'We couldn’t confirm your booking request\\. Check your trips before you try again\\.'
    direction: DOWN
    timeout: 20000
EOF
test "$(db.sh "select count(*) from ($mine) b")" = 0
maestro.sh flow no-answer-4 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$taken_name'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$taken_name'
      checked: true
    timeout: 20000
- takeScreenshot: unconfirmed
EOF
mv "$VERIFY_DIR/unconfirmed.png" "$EVIDENCE/unconfirmed.png"

step "Refused while free" "Request to book again while the server refuses with a 400 not about the skipper; the error shows and the skipper, still free, stays chosen."
fault.sh start POST /api/bookings/trips 400
maestro.sh flow refused-while-free <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Request to book'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Request to book'
    index: 1
- scrollUntilVisible:
    element:
      text: 'We could not send your booking request\\. Please try again\\.'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '$taken_name'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$taken_name'
      checked: true
    timeout: 20000
- takeScreenshot: refused-while-free
EOF
mv "$VERIFY_DIR/refused-while-free.png" "$EVIDENCE/refused-while-free.png"
