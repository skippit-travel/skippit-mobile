# A trip whose skipper was taken while the booking step was open is refused: nothing is booked, the choice goes back to No skipper, and the list no longer offers that skipper. A trip request that may have gone through keeps the choice.
# touches: src/app/book/[product]/[id].tsx src/components/booking/skipper-picker.tsx
# covers: /book/[product]/[id]
# expects: a refused trip request shows the error, keeps the booking step, books nothing, and puts the choice back on No skipper (book/[product]/[id].tsx: onRequest) -> Refused
# expects: a trip request with no answer (a 502) says to check the trips and keeps the chosen skipper, so a retry cannot book the yacht alone (book/[product]/[id].tsx: onRequest) -> Unconfirmed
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

step "Unconfirmed" "Choose a skipper and Request to book while the server gives no answer (a 502); the page says to check the trips and the skipper stays chosen."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
app.sh open "$link"
ui.sh scroll 'text=Add a skipper' > /dev/null
ui.sh scroll "desc=$taken_name" > /dev/null
ui.sh wait "desc=$free_name" > /dev/null
ui.sh tap "desc=$taken_name"
test "$(ui.sh checked "desc=$taken_name")" = true
fault.sh start POST /api/bookings/trips 502
ui.sh scroll 'desc=Request to book' > /dev/null
ui.sh tap 'desc=Request to book'
ui.sh scroll 'text=We couldn’t confirm your booking request. Check your trips before you try again.' > /dev/null
test "$(db.sh "select count(*) from ($mine) b")" = 0
ui.sh scroll "desc=$taken_name" 8 up > /dev/null
test "$(ui.sh checked "desc=$taken_name")" = true
ui.sh shot "$EVIDENCE/unconfirmed.png"

step "Refused" "Now the chosen skipper's days are taken, and Request to book again is refused: the error shows, nothing is booked, No skipper is chosen again, and only the other skipper is offered."
db.sh "delete from skp_availability_date where availability_fk = (select id from skp_availability where product_fk = $taken)" > /dev/null
fault.sh start
ui.sh scroll 'desc=Request to book' > /dev/null
ui.sh tap 'desc=Request to book'
ui.sh scroll 'text=We could not send your booking request. Please try again.' > /dev/null
fault.sh log | tee "$EVIDENCE/requests.log" | grep -q 'POST /api/bookings/trips -> 4'
test "$(db.sh "select count(*) from ($mine) b")" = 0
ui.sh scroll 'desc=No skipper' 8 up > /dev/null
test "$(ui.sh checked 'desc=No skipper')" = true
ui.sh wait "desc=$free_name" > /dev/null
ui.sh gone "desc=$taken_name" 5
test "$(fault.sh log | grep -c "GET /api/product/yachts/$yacht/skippers?.* -> 200")" -ge 1
ui.sh shot "$EVIDENCE/refused.png"
