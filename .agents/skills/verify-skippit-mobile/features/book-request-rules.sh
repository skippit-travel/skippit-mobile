# The booking step's rules: log in first, no request for your own listing or for dates that are taken, a failed price, a yacht request and skipped payment.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 360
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
maestro.sh flow log-in-to-book <<EOF
- extendedWaitUntil:
    visible:
      text: 'Request to book'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log in to send your booking request\\.'
    timeout: 20000
- takeScreenshot: signed-out
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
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
      text: 'Your trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Request to book'
      enabled: false
    timeout: 20000
- takeScreenshot: owner
EOF
mv "$VERIFY_DIR/signed-out.png" "$EVIDENCE/signed-out.png"
mv "$VERIFY_DIR/owner.png" "$EVIDENCE/owner.png"

step "Not available" "Leave the booking step, let another guest take its dates and open it again; Not available replaces the price shown before and Request to book stays disabled. A link without guests is not available either, and one without a departure keeps Request to book disabled."
maestro.sh flow not-available <<EOF
- back
- extendedWaitUntil:
    notVisible:
      text: 'Your trip'
    timeout: 20000
EOF
api.sh --as "$client" POST /api/bookings "$(jq -nc --arg d "$marina" --argjson p "$id" --arg f "$from" --arg t "$to" '{product: $p, from: $f, to: $t, guests: 2, departure: $d}')" > /dev/null
app.sh open "book/skippers/$id?from=$from&to=$to&guests=2&departure=${marina/:/%3A}"
maestro.sh flow not-available-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Not available'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Your trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Request to book'
      enabled: false
    timeout: 20000
- takeScreenshot: not-available
EOF
mv "$VERIFY_DIR/not-available.png" "$EVIDENCE/not-available.png"
app.sh open "book/skippers/$id?from=$(date -d '+132 days' +%F)&to=$(date -d '+133 days' +%F)&departure=${marina/:/%3A}"
maestro.sh flow not-available-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Not available'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Your trip'
    timeout: 20000
EOF
app.sh open "book/skippers/$id?from=$(date -d '+132 days' +%F)&to=$(date -d '+133 days' +%F)&guests=2"
maestro.sh flow not-available-4 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Your trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '1 day trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Request to book'
      enabled: false
    timeout: 20000
EOF

step "Price fails" "Open the booking step while the price fails once; Something went wrong shows, and Try again shows the trip."
fault.sh start GET /api/bookings/overview 500
app.sh open "book/skippers/$id?from=$(date -d '+130 days' +%F)&to=$(date -d '+131 days' +%F)&guests=2&departure=${marina/:/%3A}"
maestro.sh flow price-fails <<EOF
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- takeScreenshot: price-failed
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: 'Your trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '1 day trip'
    timeout: 20000
EOF
mv "$VERIFY_DIR/price-failed.png" "$EVIDENCE/price-failed.png"

step "Review yacht" "Open the yacht's booking step for three guests; it shows the trip from the yacht's marina, Olympic Marina, Lavrio, the yacht as Yacht and no message field."
app.sh open "book/yachts/$yacht?from=2027-07-05&to=2027-07-08&guests=3"
maestro.sh flow review-yacht <<EOF
- extendedWaitUntil:
    visible:
      text: 'Mon, 5 Jul 2027, 17:00'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Thu, 8 Jul 2027, 09:00'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '3'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Departure'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina, Lavrio'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$s-yacht'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Yacht'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Trip total'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Message your skipper'
    timeout: 20000
- takeScreenshot: yacht
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '3 days trip'
    direction: DOWN
    timeout: 20000
EOF
mv "$VERIFY_DIR/yacht.png" "$EVIDENCE/yacht.png"

step "Quote changed" "The yacht's price quote expires while its booking step is open. Request to book says the price or availability of this trip changed, books nothing and loads a fresh quote."
db.sh "update skp_quote set expires_at = now() - interval '1 minute' where product_fk = $yacht" > /dev/null
maestro.sh flow quote-changed <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'The price or availability of this trip changed\\. Check the updated details and try again\\.'
    timeout: 20000
- takeScreenshot: quote-changed
EOF
mv "$VERIFY_DIR/quote-changed.png" "$EVIDENCE/quote-changed.png"
test "$(db.sh "select count(*) from skp_booking where product_fk = $yacht")" = 0
wait_for 20 sh -c "test \"\$(db.sh \"select count(*) from skp_quote where product_fk = $yacht and expires_at > now()\")\" -gt 0"

step "Skip payment" "With payment skipped in the settings, send the yacht request; Request sent shows without the payment step, and the booking has no conversation and keeps the quote the screen sent."
api.sh --as "$admin" PUT /api/admin/settings "$(jq -c '.skipPayment = true' <<< "$settings")" > /dev/null
maestro.sh flow skip-payment <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'Request sent'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'View your trip'
    timeout: 30000
- takeScreenshot: skipped-payment
EOF
mv "$VERIFY_DIR/skipped-payment.png" "$EVIDENCE/skipped-payment.png"
test "$(db.sh "select guests || ' ' || coalesce(conversation_fk::text, 'none') || ' ' || (quote_fk is not null) from skp_booking where product_fk = $yacht")" = '3 none true'

step "Outside redirect" "Signed out, open the login with a redirect to a website and log in; the app stays open on its tabs."
app.sh reset
app.sh open 'auth/login?redirect=https%3A%2F%2Fexample.com%2F'
maestro.sh flow outside-redirect <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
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
      text: 'Explore'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Profile'
    timeout: 20000
EOF
adb shell dumpsys window | grep mCurrentFocus | grep -q gr.skippit.app
maestro.sh flow outside-redirect-2 <<EOF
- takeScreenshot: outside-redirect
EOF
mv "$VERIFY_DIR/outside-redirect.png" "$EVIDENCE/outside-redirect.png"
