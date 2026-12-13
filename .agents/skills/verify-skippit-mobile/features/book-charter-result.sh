# See the success screen of a charter booking by what the charter company decided: Payment received while it is pending, Booking not confirmed when it failed.
# touches: src/app/book/success.tsx
# covers: /book/success
# shares: nausys: the Nausys stub's price and discount, and the days of Stub Breeze
# expects: an approved booking the charter company has not confirmed yet shows Payment received with the pending description (success.tsx: BookSuccessScreen) -> Payment received
# expects: a booking the charter company could not confirm shows Booking not confirmed (success.tsx: BookSuccessScreen) -> Not confirmed

s=verify-book-charter-result
client=$s-client@example.com
admin=verify-fixture-admin@example.com
mine="select b.id from skp_booking b join skp_user u on u.id = b.user_fk where u.email = '$client'"
export LC_ALL=C

money() { python3 -I -c 'import sys; print(f"€{int(sys.argv[1]) / 100:,.2f}")' "$1"; }
overview() { api.sh --as "$client" GET "/api/bookings/overview?product=$breeze&from=2027-06-05&to=2027-06-12&guests=4"; }

cleanup() {
  fault.sh stop
  nausys-stub.sh post reset > /dev/null || true
  db.sh "delete from skp_supplier_operation where booking_fk in ($mine); delete from skp_nausys_reservation where booking_id in ($mine); delete from skp_booking where id in ($mine)" > /dev/null || true
}

cleanup
account.sh create "$client" user Verify Charterer > /dev/null
breeze=$(yacht.sh id 'Stub Breeze')
if [[ -z $breeze ]]; then
  account.sh create "$admin" admin > /dev/null
  nausys=$(api.sh --as "$admin" GET /api/admin/yacht-connections | jq -er 'first(.[] | select(.provider == "NAUSYS")) | .id')
  api.sh --as "$admin" POST "/api/admin/yacht-connections/$nausys/imports" '{"mode":"SYNC","manager":"SKIPPIT"}' > /dev/null
  breeze=$(yacht.sh id 'Stub Breeze')
fi
test -n "$breeze"
overview > "$EVIDENCE/overview.json"
link="book/yachts/$breeze?from=2027-06-05&to=2027-06-12&guests=4"

booking=$(api.sh --as "$client" POST /api/bookings "$(jq -nc --argjson p "$breeze" --arg q "$(jq -er .quote.id "$EVIDENCE/overview.json")" '{product: $p, from: "2027-06-05", to: "2027-06-12", guests: 4, quote: $q}')" | jq -er .bookingId)

step "Payment received" "Open the success screen of the booking while the charter company has not confirmed it; it shows Payment received, not Booking confirmed."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
db.sh "update skp_booking set book_status = 'APPROVED', supplier_status = 'HOLDING' where id = $booking" > /dev/null
app.sh open "book/success?bookingId=$booking"
ui.sh wait 'text=Payment received' "text=#$booking" 30 > /dev/null
ui.sh gone 'text=Booking confirmed' > /dev/null
ui.sh shot "$EVIDENCE/payment-received.png"

step "Not confirmed" "The charter company fails the booking; the success screen shows Booking not confirmed."
db.sh "update skp_booking set book_status = 'CANCELED', supplier_status = 'FAILED' where id = $booking" > /dev/null
app.sh restart
app.sh open "book/success?bookingId=$booking"
ui.sh wait 'text=Booking not confirmed' 30 > /dev/null
ui.sh gone 'text=Payment received' > /dev/null
ui.sh shot "$EVIDENCE/not-confirmed.png"
