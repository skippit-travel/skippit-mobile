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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
marina=$(place.sh ref 'Olympic Marina')
app.sh open "book/skippers/$id?from=$from&to=$to&guests=2&departure=${marina/:/%3A}"
ui.sh wait 'text=Your trip' 'text=Price details' 'text=Total' > /dev/null
test "$(ui.sh enabled 'desc=Request to book')" = true
fault.sh start POST /api/bookings +35
ui.sh tap 'desc=Request to book'
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'text=We couldn’t confirm your booking request. Check your trips before you try again.' 40 > /dev/null
ui.sh shot "$EVIDENCE/request-timed-out.png"
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'desc=Explore' > /dev/null
wait_for 20 sh -c "test \"\$(db.sh 'select count(*) from skp_booking where product_fk = $id')\" = 1"
