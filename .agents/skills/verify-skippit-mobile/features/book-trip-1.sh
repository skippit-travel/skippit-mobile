# Book a yacht with a skipper from its marina as one trip: choose the skipper and send one request for both.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/book/[product]/[id].tsx src/components/booking/skipper-picker.tsx src/hooks/use-search-results.ts
# covers: /book/[product]/[id], /payments/bank
# expects: booking a yacht lists the skippers free on the dates at its departure, with No skipper chosen first (skipper-picker.tsx: SkipperPicker) -> Choose a skipper
# expects: the trip total stays next to the request action and opening the selected skipper’s profile keeps the quote on return (skipper-picker.tsx: SkipperPicker, book/[product]/[id].tsx: BookScreen) -> Choose a skipper
# expects: choosing a skipper adds the skipper's price, the trip total of both and the paired explanation (book/[product]/[id].tsx: BookScreen) -> Choose a skipper
# expects: the trip's prices come from one server quote of the yacht and the chosen skipper (book/[product]/[id].tsx: BookScreen) -> Choose a skipper, Price changes
# expects: a trip quote with no answer keeps the chosen skipper with Request to book off, says so and offers Try again, which fetches the quote again, so a retry cannot book the yacht alone (book/[product]/[id].tsx: BookScreen, isRefused) -> Choose a skipper
# expects: a skipper's price that changed since the quote shows the old and new trip totals: when the quote is fetched again before a request, also in the chosen skipper's row, and when Request to book is refused with nothing booked; Request to book then books at the new total (book/[product]/[id].tsx: BookScreen, onRequest, changeNotice; skipper-picker.tsx: SkipperPicker) -> Price changes, Send the trip
# expects: Request to book sends one trip request that stores both bookings, and opens the yacht's payment first (book/[product]/[id].tsx: send) -> Send the trip

s=verify-book-trip-1
client=$s-client@example.com
from=2027-07-10
to=2027-07-13
export LC_ALL=C
money() { python3 -I -c 'import sys; print(f"€{int(sys.argv[1]) / 100:,.2f}")' "$1"; }
row_texts() { ui.sh dump "$EVIDENCE/$1.xml" > /dev/null; python3 -I -c 'import sys, xml.etree.ElementTree as E; [print(t.get("text")) for n in E.parse(sys.argv[1]).iter("node") if n.get("content-desc") == sys.argv[2] for t in n.iter("node") if t.get("text")]' "$EVIDENCE/$1.xml" "$2"; }
mine="select b.id from skp_booking b join skp_user u on u.id = b.user_fk where u.email = '$client'"

cleanup() {
  db.sh "delete from skp_booking where id in ($mine)" > /dev/null || true
  skipper.sh delete "$s" > /dev/null || true
  yacht.sh delete "$s" > /dev/null || true
}

yacht=$(yacht.sh create "$s" --from 2027-07-01 --to 2027-07-20 | jq -er .yachtId)
skipper=$(skipper.sh create "$s" --from 2027-07-01 --to 2027-07-20 --amount 150 | jq -er .skipperId)
account.sh create "$client" user Verify Tripper > /dev/null
marina=$(place.sh ref 'Olympic Marina')
crew=$(api.sh --as "$client" GET "/api/product/yachts/$yacht/skippers?departure=$marina&from=$from&to=$to&guests=4&size=5" | tee "$EVIDENCE/skippers.json")
jq -e --argjson k "$skipper" '[.content[].id] == [$k]' <<< "$crew" > /dev/null
skipper_name=$(jq -er '.content[0].name' <<< "$crew")
skipper_total=$(jq -er '.content[0].offer.total' <<< "$crew")
yacht_total=$(api.sh --as "$client" GET "/api/bookings/overview?product=$yacht&from=$from&to=$to&guests=4&departure=$marina" | tee "$EVIDENCE/overview.json" | jq -er .offer.total)
link="book/yachts/$yacht?from=$from&to=$to&guests=4&departure=${marina/:/%3A}"

step "Choose a skipper" "Log in and open the yacht's booking step; the skipper free at Olympic Marina is listed after No skipper. Their first two trip quotes get no answer (a 503): the skipper stays chosen with Request to book off and the page says the request failed; Try again fetches the quote and the page adds their price and the trip total of both."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$client"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Log out' > /dev/null
app.sh open "$link"
ui.sh wait 'text=Trip total' "text=$(money "$yacht_total")" > /dev/null
ui.sh scroll 'text=Add a skipper' > /dev/null
ui.sh scroll "desc=$skipper_name" > /dev/null
ui.sh wait 'text=These skippers sail from Olympic Marina and are free on your dates.' 'desc=No skipper' > /dev/null
test "$(ui.sh checked 'desc=No skipper')" = true
fault.sh start GET /api/bookings/overview 503 GET /api/bookings/overview 503
ui.sh tap "desc=$skipper_name"
test "$(ui.sh checked "desc=$skipper_name")" = true
test "$(ui.sh enabled 'desc=Request to book')" = false
ui.sh wait 'text=Something went wrong. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/quote-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait 'text=Trip total' > /dev/null
ui.sh wait "text=$(money $((yacht_total + skipper_total)))" 30 > /dev/null
fault.sh log | tee "$EVIDENCE/quote-retry.log" | grep -q 'GET /api/bookings/overview.*skipper=.* -> 503'
ui.sh scroll "desc=$skipper_name" > /dev/null
test "$(ui.sh checked "desc=$skipper_name")" = true
ui.sh scroll "text=Meet $skipper_name →" > /dev/null
ui.sh shot "$EVIDENCE/trip-total.png"
ui.sh tap "text=Meet $skipper_name →"
ui.sh wait "text=$skipper_name" 'text=New member' > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'text=Trip total' "text=$(money $((yacht_total + skipper_total)))" > /dev/null
ui.sh scroll 'text=Your trip is confirmed once the charter company and the skipper both accept, within 24 hours.' > /dev/null

step "Price changes" "The skipper raises their days by 20 €. Choosing No skipper and the skipper again fetches the trip's quote again, and the page shows the trip total going up before any request, with the skipper's new price in their row. The skipper raises them again: Request to book is refused, nothing is booked, and the page shows the next total."
raise() { db.sh "update skp_availability_date set amount = amount + 2000 where date between '$from' and '2027-07-12' and availability_fk = (select id from skp_availability where product_fk = $skipper)" > /dev/null; }
quoted() { api.sh --as "$client" GET "/api/bookings/overview?product=$yacht&from=$from&to=$to&guests=4&departure=$marina&skipper=$skipper" | jq -er '.offer.total + .skipperOffer.total'; }
first=$((yacht_total + skipper_total))
test "$(quoted)" = "$first"
raise
second=$(quoted)
test "$second" -gt "$first"
ui.sh scroll 'desc=No skipper' 8 up > /dev/null
ui.sh tap 'desc=No skipper'
ui.sh tap "desc=$skipper_name"
ui.sh wait "text=The price changed from $(money "$first") to $(money "$second"). Check the updated details and book again to accept them." 30 > /dev/null
ui.sh shot "$EVIDENCE/price-refreshed.png"
skipper_quoted=$(api.sh --as "$client" GET "/api/bookings/overview?product=$yacht&from=$from&to=$to&guests=4&departure=$marina&skipper=$skipper" | jq -er '.skipperOffer.total')
row_texts picker-refreshed "$skipper_name" | grep -qxF "$(money "$skipper_quoted")"
raise
third=$(quoted)
fault.sh start
ui.sh tap 'desc=Request to book'
ui.sh wait "text=The price changed from $(money "$second") to $(money "$third"). Check the updated details and book again to accept them." 30 > /dev/null
fault.sh log | grep -q 'POST /api/bookings/trips -> 409'
test "$(db.sh "select count(*) from skp_booking where id in ($mine)")" = 0
ui.sh shot "$EVIDENCE/price-changed.png"

step "Send the trip" "Tap Request to book again; one trip request stores, at the new total, the yacht and skipper bookings for the same dates, and the yacht's payment opens first."
fault.sh start
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Payment 1 of 2: the yacht' 30 > /dev/null
test "$(fault.sh log | grep -c 'POST /api/bookings/trips -> 201')" = 1
test "$(db.sh "select sum(total) from skp_booking where id in ($mine)")" = "$third"
test "$(fault.sh log | grep -c 'POST /api/bookings -> ' || true)" = 0
yacht_booking=$(db.sh "$mine and b.product_fk = $yacht")
skipper_booking=$(db.sh "$mine and b.product_fk = $skipper")
api.sh --as "$client" GET "/api/bookings/$yacht_booking" | tee "$EVIDENCE/yacht-booking.json" | jq -e --argjson k "$skipper_booking" --arg d "$marina" \
  '.companion.id == $k and .companion.endsWithThisBooking and .departure.ref == $d and .guests == 4 and (.actions | index("PAY"))' > /dev/null
ui.sh shot "$EVIDENCE/payment-yacht.png"
