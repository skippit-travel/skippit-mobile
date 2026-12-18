# The booking step's rules: log in first, no request for your own listing or for dates that are taken, a failed price, a yacht request and skipped payment.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/book/[product]/[id].tsx src/app/auth/login.tsx src/components/booking/product-summary.tsx
# covers: /book/[product]/[id], /book/success
# expects: signed out, the booking step asks to log in, and logging in comes back to the same booking step (book/[product]/[id].tsx: BookScreen, login.tsx: LoginScreen) -> Log in to book
# expects: the listing's owner sees the request with Request to book disabled (book/[product]/[id].tsx: BookScreen) -> Log in to book
# expects: dates the listing is not free on show Not available and keep Request to book disabled, also when their price showed before they were taken (book/[product]/[id].tsx: BookScreen) -> Not available
# expects: a booking link without guests shows Not available (book/[product]/[id].tsx: BookScreen) -> Not available
# expects: a skipper booking link without a departure shows the price but keeps Request to book disabled (book/[product]/[id].tsx: BookScreen) -> Not available
# expects: a price that fails to load says something went wrong, and Try again loads it (book/[product]/[id].tsx: BookScreen) -> Price fails
# expects: a yacht request shows the yacht's departure marina, has no message field, and names the listing a Yacht (book/[product]/[id].tsx: BookScreen, product-summary.tsx: ProductSummary) -> Review yacht
# expects: a yacht request with an expired price quote says the trip's price or availability changed, books nothing and loads a fresh quote (book/[product]/[id].tsx: onRequest) -> Quote changed
# expects: when payment is skipped, Request to book opens Request sent directly, and a yacht request sends no message but the overview's price quote (book/[product]/[id].tsx: onRequest) -> Skip payment
# expects: a login link whose redirect is not an app path logs in and stays in the app (login.tsx: LoginScreen) -> Outside redirect

s=verify-book-request-rules
owner=$s-owner@example.com
client=$s-client@example.com
admin=verify-fixture-admin@example.com
export LC_ALL=C
from=$(date -d '+125 days' +%F)
to=$(date -d '+127 days' +%F)
settings=$(api.sh --as "$admin" GET /api/admin/settings)

cleanup() {
  fault.sh stop
  api.sh --as "$admin" PUT /api/admin/settings "$(jq -c '.skipPayment = false' <<< "$settings")" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
  db.sh "delete from skp_booking where product_fk = (select y.id from skp_yacht y join skp_vessel v on v.id = y.vessel_fk where v.name = '$s-yacht' and y.is_current)" > /dev/null || true
  yacht.sh delete "$s-yacht" > /dev/null || true
}

id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
yacht=$(yacht.sh create "$s-yacht" --from 2027-07-01 --to 2027-07-20 | jq -er .yachtId)
account.sh create "$client" user Verify Client > /dev/null
marina=$(place.sh ref 'Olympic Marina')
name=$(api.sh --as "$owner" GET "/api/bookings/overview?product=$id&from=$from&to=$to&guests=2&departure=${marina/:/%3A}" | jq -er .product.name)

step "Log in to book" "Open the booking step signed out; it asks to log in, and logging in as the listing's owner comes back to it with Request to book disabled."
app.sh reset
app.sh open "book/skippers/$id?from=$from&to=$to&guests=2&departure=${marina/:/%3A}"
ui.sh wait 'text=Request to book' 'text=Log in to send your booking request.' > /dev/null
ui.sh shot "$EVIDENCE/signed-out.png"
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'text=Your trip' "text=$name" > /dev/null
test "$(ui.sh enabled 'desc=Request to book')" = false
ui.sh shot "$EVIDENCE/owner.png"

step "Not available" "Leave the booking step, let another guest take its dates and open it again; Not available replaces the price shown before and Request to book stays disabled. A link without guests is not available either, and one without a departure keeps Request to book disabled."
adb shell input keyevent KEYCODE_BACK
ui.sh gone 'text=Your trip' > /dev/null
api.sh --as "$client" POST /api/bookings "$(jq -nc --arg d "$marina" --argjson p "$id" --arg f "$from" --arg t "$to" '{product: $p, from: $f, to: $t, guests: 2, departure: $d}')" > /dev/null
app.sh open "book/skippers/$id?from=$from&to=$to&guests=2&departure=${marina/:/%3A}"
ui.sh wait 'text=Not available' > /dev/null
ui.sh gone 'text=Your trip' > /dev/null
test "$(ui.sh enabled 'desc=Request to book')" = false
ui.sh shot "$EVIDENCE/not-available.png"
app.sh open "book/skippers/$id?from=$(date -d '+132 days' +%F)&to=$(date -d '+133 days' +%F)&departure=${marina/:/%3A}"
ui.sh wait 'text=Not available' > /dev/null
ui.sh gone 'text=Your trip' > /dev/null
app.sh open "book/skippers/$id?from=$(date -d '+132 days' +%F)&to=$(date -d '+133 days' +%F)&guests=2"
ui.sh wait 'text=Your trip' 'text=1 day trip' > /dev/null
test "$(ui.sh enabled 'desc=Request to book')" = false

step "Price fails" "Open the booking step while the price fails once; Something went wrong shows, and Try again shows the trip."
fault.sh start GET /api/bookings/overview 500
app.sh open "book/skippers/$id?from=$(date -d '+130 days' +%F)&to=$(date -d '+131 days' +%F)&guests=2&departure=${marina/:/%3A}"
ui.sh wait 'text=Something went wrong. Please try again.' 'text=Try again' > /dev/null
ui.sh shot "$EVIDENCE/price-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait 'text=Your trip' 'text=1 day trip' > /dev/null

step "Review yacht" "Open the yacht's booking step for three guests; it shows the trip from the yacht's marina, Olympic Marina, Lavrio, the yacht as Yacht and no message field."
app.sh open "book/yachts/$yacht?from=2027-07-05&to=2027-07-08&guests=3"
ui.sh wait 'text=Mon, 5 Jul 2027, 17:00' 'text=Thu, 8 Jul 2027, 09:00' 'text=3' 'text=Departure' 'text=Olympic Marina, Lavrio' "text=$s-yacht" 'text=Yacht' 'text=Trip total' > /dev/null
ui.sh gone 'desc=Message your skipper' > /dev/null
ui.sh shot "$EVIDENCE/yacht.png"
ui.sh scroll 'text=3 days trip' > /dev/null

step "Quote changed" "The yacht's price quote expires while its booking step is open. Request to book says the price or availability of this trip changed, books nothing and loads a fresh quote."
db.sh "update skp_quote set expires_at = now() - interval '1 minute' where product_fk = $yacht" > /dev/null
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=The price or availability of this trip changed. Check the updated details and try again.' > /dev/null
ui.sh shot "$EVIDENCE/quote-changed.png"
test "$(db.sh "select count(*) from skp_booking where product_fk = $yacht")" = 0
wait_for 20 sh -c "test \"\$(db.sh \"select count(*) from skp_quote where product_fk = $yacht and expires_at > now()\")\" -gt 0"

step "Skip payment" "With payment skipped in the settings, send the yacht request; Request sent shows without the payment step, and the booking has no conversation and keeps the quote the screen sent."
api.sh --as "$admin" PUT /api/admin/settings "$(jq -c '.skipPayment = true' <<< "$settings")" > /dev/null
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Request sent' 'desc=View your trip' 30 > /dev/null
ui.sh shot "$EVIDENCE/skipped-payment.png"
test "$(db.sh "select guests || ' ' || coalesce(conversation_fk::text, 'none') || ' ' || (quote_fk is not null) from skp_booking where product_fk = $yacht")" = '3 none true'

step "Outside redirect" "Signed out, open the login with a redirect to a website and log in; the app stays open on its tabs."
app.sh reset
app.sh open 'auth/login?redirect=https%3A%2F%2Fexample.com%2F'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Explore' 'desc=Profile' > /dev/null
adb shell dumpsys window | grep mCurrentFocus | grep -q gr.skippit.app
ui.sh shot "$EVIDENCE/outside-redirect.png"
