# See the bookings of your listings on the business side's Dashboard, by state.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/(tabs)/index.tsx src/components/business/business-booking-card.tsx src/components/general/paged-list.tsx src/components/booking/booking-tabs.tsx src/components/booking/departure-date.tsx src/components/booking/booking-badges.tsx src/utils/date.ts
# covers: /business, /business/listings/[id]/availability
# expects: the dashboard opens on the bookings pending approval, and says Nothing to show when there are none (index.tsx: DashboardScreen) -> Empty
# expects: Availability opens the calendar of the only skipper listing (index.tsx: Availability) -> Open availability
# expects: pull to refresh loads new bookings; a card shows the client, the dates, the guests, the departure, the listing, the booking and payment status, the total and the booking number (business-booking-card.tsx: BusinessBookingCard, paged-list.tsx: PagedList) -> New booking
# expects: Currently on trip, Upcoming and All show the bookings in that state (index.tsx: DashboardScreen) -> Filter bookings
# expects: when the bookings fail to load, Try again loads them (paged-list.tsx: PagedList) -> Load fails
# deadline: 240

s=verify-business-dashboard
owner=$s-owner@example.com
client=$s-client@example.com
cleanup() {
  fault.sh stop
  db.sh "delete from skp_booking where user_fk = (select id from skp_user where email = '$client')" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
}
skipper.sh create "$s" --from "$(date -d '+120 days' +%F)" --to "$(date -d '+160 days' +%F)" > /dev/null
account.sh create "$client" user Verify Client > /dev/null

step "Empty" "Log in as a business account without bookings and open Dashboard; Pending approval is chosen and there is nothing to show."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Dashboard'
ui.sh wait 'text=Nothing to show' 'desc=Currently on trip' 'desc=Upcoming' > /dev/null
test "$(ui.sh selected 'desc=Pending approval')" = true
ui.sh shot "$EVIDENCE/empty.png"

step "Open availability" "Tap Availability from the dashboard, check that the calendar opens and return to the requests."
ui.sh tap 'desc=Availability'
ui.sh wait 'desc=Next month' > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'text=Nothing to show' > /dev/null

step "New booking" "A guest requests three bookings; a pull shows them, with the client, the dates, the guests, the listing, the statuses, the total and the number."
ids=()
for offset in 0 2 4; do ids+=("$(booking.sh create "$s" --offset "$offset" | jq -er .bookingId)"); done
booking=$(api.sh --as "$owner" GET '/api/business/bookings?quickFilter=all' | jq -ec --argjson id "${ids[2]}" '.content[] | select(.id == $id)')
echo "$booking" > "$EVIDENCE/booking.json"
total=$(jq -er .offer.total <<< "$booking" | awk '{ printf "€%.2f", $1 / 100 }')
dates="$(LC_ALL=C date -d "$(jq -r .from <<< "$booking")" '+%-d %b') – $(LC_ALL=C date -d "$(jq -r .to <<< "$booking")" '+%-d %b %Y') · 2 guests · $(jq -r .departure.name <<< "$booking")"
ui.sh swipe 'text=Nothing to show' down
ui.sh wait 'text=Requests (3)' 'text=Verify C.' "text=$dates" "text=$(jq -r .product.name <<< "$booking")" 'text=Pending payment' "text=$total" "text=#${ids[2]}" > /dev/null
ui.sh scroll "text=#${ids[1]}" > /dev/null
ui.sh scroll "text=#${ids[0]}" > /dev/null
ui.sh shot "$EVIDENCE/pending.png"

step "Filter bookings" "One booking is approved and one is on trip; each filter shows the bookings of its state, and All shows the three."
db.sh "update skp_booking set book_status = 'APPROVED' where id in (${ids[1]}, ${ids[2]}); update skp_booking set date_from = current_date - 1, date_to = current_date + 2 where id = ${ids[2]}" > /dev/null
ui.sh tap 'desc=Upcoming'
ui.sh wait "text=#${ids[1]}" 'text=Approved' > /dev/null
test "$(ui.sh has "text=#${ids[2]}" && echo shown || echo absent)" = absent
ui.sh tap 'desc=Currently on trip'
ui.sh wait "text=#${ids[2]}" > /dev/null
test "$(ui.sh has "text=#${ids[1]}" && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/on-trip.png"
if ! ui.sh has 'desc=All'; then ui.sh swipe 'desc=Currently on trip' left; fi
ui.sh tap 'desc=All'
ui.sh wait "text=#${ids[2]}" > /dev/null
ui.sh scroll "text=#${ids[1]}" > /dev/null
ui.sh scroll "text=#${ids[0]}" > /dev/null
ui.sh shot "$EVIDENCE/all.png"

step "Load fails" "Reopen the dashboard while the backend fails; it says so, and Try again shows the pending booking."
app.sh restart
fault.sh start GET /api/business/bookings 500
app.sh open business
ui.sh wait 'text=Something went wrong. Please try again.' 'text=Try again' > /dev/null
ui.sh tap 'text=Try again'
ui.sh wait "text=#${ids[0]}" > /dev/null
