# A trip whose skipper was taken while the booking step was open is refused: nothing is booked, the choice goes back to No skipper, and the list no longer offers that skipper.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/book/[product]/[id].tsx src/components/booking/skipper-picker.tsx
# covers: /book/[product]/[id]
# expects: a refused trip request shows the error, keeps the booking step, books nothing, and puts the choice back on No skipper (book/[product]/[id].tsx: onRequest, BookScreen) -> Refused
# expects: after a refused trip the eligible skippers load again, so the taken skipper is gone and the other one stays (skipper-picker.tsx: useEligibleSkippers) -> Refused

s=verify-book-trip-refused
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

step "Refused" "Choose a skipper; their days are taken before Request to book, which is refused: the error shows, nothing is booked, No skipper is chosen again, and only the other skipper is offered."
app.sh reset
maestro.sh flow refused <<EOF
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
maestro.sh flow refused-2 <<EOF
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
db.sh "delete from skp_availability_date where availability_fk = (select id from skp_availability where product_fk = $taken)" > /dev/null
fault.sh start
maestro.sh flow refused-3 <<EOF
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
EOF
fault.sh log | tee "$EVIDENCE/requests.log" | grep -q 'POST /api/bookings/trips -> 4'
test "$(db.sh "select count(*) from ($mine) b")" = 0
maestro.sh flow refused-4 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'No skipper'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'No skipper'
      checked: true
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$free_name'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '$taken_name'
    timeout: 5000
EOF
test "$(fault.sh log | grep -c "GET /api/product/yachts/$yacht/skippers?.* -> 200")" -ge 1
maestro.sh flow refused-5 <<EOF
- takeScreenshot: refused
EOF
mv "$VERIFY_DIR/refused.png" "$EVIDENCE/refused.png"
