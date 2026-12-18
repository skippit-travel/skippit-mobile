# Follow your trips on the Trips tab: the empty state, cards newest first, ten a page with more on scroll, refresh, and a refresh after a failed payment.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/trips.tsx src/components/trips/trip-card.tsx src/components/booking/booking-tabs.tsx src/components/booking/booking-badges.tsx src/components/booking/departure-date.tsx src/actions/refresh.ts src/app/payments/bank.tsx src/components/general/paged-list.tsx
# covers: /trips, /messages/[id]
# expects: a guest without bookings sees No trips yet (paged-list.tsx: PagedList) -> Empty
# expects: pull to refresh loads new bookings, newest first; a card shows the listing, the dates, the guests, the departure, the booking and payment status (also Rejected and Cancelled), the total and the booking number (trips.tsx: onRefresh, trip-card.tsx: TripCard, booking-badges.tsx: BookingBadges) -> Pull to refresh
# expects: the list loads ten trips, and the next ten only when scrolled to the end (paged-list.tsx: PagedList) -> More trips
# expects: Upcoming, Past and Cancelled separate active trips from closed ones, and Message opens the trip’s conversation (trips.tsx: FilteredTrips, trip-card.tsx: TripCard) -> Trip filters
# expects: a payment that fails over the open Trips list loads the list again, so it shows what the payment did (bank.tsx: onMessage) -> Failed payment
# deadline: 260

s=verify-trips-list
client=$s-client@example.com
export LC_ALL=C
log=$VERIFY_RUN_DIR/fault-proxy.log

cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
}

id=$(skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" | jq -er .skipperId)
account.sh create "$client" user Verify Client > /dev/null
order() { ui.sh dump "$EVIDENCE/$1.xml"; grep -o "content-desc=\"$name #[0-9]*\"" "$EVIDENCE/$1.xml" | grep -o '[0-9]*"$' | tr -d '"'; }

step "Empty" "Log in as a guest without bookings and open Trips; No trips yet shows."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
ui.sh tap 'desc=Trips'
ui.sh wait 'text=No trips yet. Your booking requests will show up here.' > /dev/null
ui.sh shot "$EVIDENCE/empty.png"

step "Pull to refresh" "Book twelve nights through the API, mark two of them rejected and cancelled, and pull Trips down; the newest booking comes first, with its listing, dates, guests, statuses, total and number, and the other two show Rejected and Cancelled."
ids=()
marina=$(place.sh ref 'Olympic Marina')
for n in $(seq 0 11); do
  ids+=("$(api.sh --as "$client" POST /api/bookings "$(jq -nc --arg d "$marina" --argjson p "$id" --arg f "$(date -d "+$((121 + n)) days" +%F)" --arg t "$(date -d "+$((122 + n)) days" +%F)" \
    '{product: $p, from: $f, to: $t, guests: 2, departure: $d}')" | jq -er .bookingId)")
done
newest=$(api.sh --as "$client" GET "/api/bookings/${ids[11]}")
name=$(jq -er .product.name <<< "$newest")
total=$(jq -er .offer.total <<< "$newest" | awk '{ printf "€%.2f", $1 / 100 }')
db.sh "update skp_booking set book_status = 'REJECTED' where id = ${ids[10]}" > /dev/null
db.sh "update skp_booking set book_status = 'CANCELED' where id = ${ids[9]}" > /dev/null
fault.sh start
ui.sh swipe 'text=No trips yet. Your booking requests will show up here.' down
ui.sh wait "desc=$name #${ids[11]}" "text=$(date -d '+132 days' '+%-d %b') – $(date -d '+133 days' '+%-d %b %Y')" "text=$(jq -er .departure.name <<< "$newest") · 2 guests" 'text=Pending approval' 'text=Pending payment' "text=$total" "text=#${ids[11]}" > /dev/null
ui.sh shot "$EVIDENCE/trips.png"
order first > "$EVIDENCE/first-order.txt"
test "$(head -1 "$EVIDENCE/first-order.txt")" = "${ids[11]}"
sort -rnc "$EVIDENCE/first-order.txt"
ui.sh scroll "text=#${ids[10]}" > /dev/null
ui.sh wait 'text=Rejected' > /dev/null
ui.sh scroll "text=#${ids[9]}" > /dev/null
ui.sh wait 'text=Cancelled' > /dev/null

step "More trips" "Scroll to the end of Trips; the next page loads only then, and the oldest booking shows last."
test "$(grep -c 'GET /api/user/bookings?page=1 ' "$log" || true)" = 0
ui.sh scroll "desc=$name #${ids[0]}" 20 > /dev/null
ui.sh shot "$EVIDENCE/more-trips.png"
order last > "$EVIDENCE/last-order.txt"
test "$(tail -1 "$EVIDENCE/last-order.txt")" = "${ids[0]}"
sort -rnc "$EVIDENCE/last-order.txt"
test "$(grep -c 'GET /api/user/bookings?page=1 -> 200' "$log")" = 1

step "Trip filters" "Check past and cancelled trips, open the newest upcoming trip’s conversation, then return to All."
ui.sh tap 'desc=Past'
ui.sh wait 'text=No past trips.' > /dev/null
ui.sh tap 'desc=Cancelled'
ui.sh wait "text=#${ids[9]}" > /dev/null
ui.sh gone "text=#${ids[11]}" > /dev/null
ui.sh shot "$EVIDENCE/cancelled.png"
ui.sh tap 'desc=Upcoming'
ui.sh wait "text=#${ids[11]}" 'desc=Trip details' > /dev/null
ui.sh tap 'desc=Message'
ui.sh wait 'desc=Write a message' 'desc=Booking' > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh tap 'desc=All'
ui.sh wait "text=#${ids[11]}" > /dev/null

step "Failed payment" "Open the newest trip's payment step over Trips and pay while the backend fails the payment once; the failure shows and Trips loads its list again."
app.sh open "payments/bank?bookingId=${ids[11]}"
card.sh 4111111111111111
fault.sh start POST /api/payments/braintree/checkout 500
ui.sh tap 'desc=Pay now'
ui.sh wait 'text=We couldn’t confirm the payment. Check your trips before you try again.' 30 > /dev/null
wait_for 10 grep -q '^GET /api/user/bookings?page=0 -> 200' "$log"
