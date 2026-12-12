# Open a yacht's profile: its details, equipment, times, location and specifications, the price for the dates, and the way to booking.
# touches: src/app/yachts/[id].tsx src/components/product/product-screen.tsx src/components/product/offer-breakdown.tsx src/components/product/location-map.tsx src/components/product/fact-list.tsx src/components/product/chip-list.tsx src/hooks/use-check-availability.ts src/app/book/[product]/[id].tsx src/utils/date.ts src/components/product/product-section.tsx app.config.ts src/utils/config.ts
# covers: /yachts/[id], /book/[product]/[id]
# expects: an unknown yacht says the listing could not be found (product-screen.tsx: ProductLoading) -> Unknown yacht
# expects: the profile shows the name, the departure marina with its parent places and the guests, cabins, berths and bathrooms (yachts/[id].tsx: YachtProfileScreen) -> Open yacht
# expects: equipment is grouped by its category (yachts/[id].tsx: YachtProfileScreen, chip-list.tsx: ChipList) -> Open yacht
# expects: check-in and check-out show the times in 12-hour form and the days by name (yachts/[id].tsx: YachtProfileScreen, date.ts: formatTime, fact-list.tsx: FactList) -> Open yacht
# expects: on Android without a Google Maps key the location shows the marina name in place of the map (location-map.tsx: LocationMap) -> Open yacht
# expects: with a Google Maps key Android shows the marina on a map (location-map.tsx: LocationMap) -> not driven: needs a Google Maps Android API key, which the run does not have
# expects: iOS shows the marina on an Apple map (location-map.tsx: LocationMap) -> not driven: needs an iOS simulator, which this Linux box cannot run
# expects: the specifications list length, beam, draught, sail type, engine and tanks (yachts/[id].tsx: YachtProfileScreen) -> Open yacht
# expects: with dates the price shows the days, the Skippit fees, the VAT and the total from the availability check, and the bar shows the total and the dates (product-screen.tsx: ProductScreen, offer-breakdown.tsx: OfferBreakdown, use-check-availability.ts: useCheckAvailability) -> Open yacht
# expects: the calendar disables the days the yacht is not free, and new dates update the price (product-screen.tsx: ProductScreen) -> Change dates
# expects: dates the yacht is not free on show Not available and keep Request to book disabled (product-screen.tsx: ProductScreen) -> Not available
# expects: a failed price check says something went wrong and keeps Request to book disabled, and Try again checks again (product-screen.tsx: ProductScreen, use-check-availability.ts: useCheckAvailability, retryCheck) -> Price check fails
# expects: a yacht that fails to load says something went wrong, and Try again loads it (product-screen.tsx: ProductLoading) -> Open yacht
# expects: without dates the bar offers Add dates, which opens the calendar (product-screen.tsx: ProductScreen) -> Add dates
# expects: Request to book opens the booking step, which asks a signed-out visitor to log in (product-screen.tsx: ProductScreen, book/[product]/[id].tsx: BookScreen) -> Request to book

y=verify-profiles-yacht
export LC_ALL=C
from=$(date -d '+42 days' +%F)
to=$(date -d '+45 days' +%F)
gap=$(date -d '+47 days' +%F)
from2=$(date -d '+44 days' +%F)
to2=$(date -d '+46 days' +%F)
money() { python3 -c 'import sys; print("€{:,.2f}".format(int(sys.argv[1]) / 100))' "$1"; }
range() { echo "$(date -d "$1" '+%-d %b') – $(date -d "$2" '+%-d %b')"; }

cleanup() {
  fault.sh stop
  yacht.sh delete "$y" > /dev/null || true
}

id=$(yacht.sh create "$y" --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" | jq -er .yachtId)
db.sh "delete from skp_availability_date where date = '$gap' and availability_fk in (select id from skp_availability where product_fk = $id)" > /dev/null
offer=$(api.sh GET "/api/availability/check/$id?from=$from&to=$to" | jq -c .offer)
offer2=$(api.sh GET "/api/availability/check/$id?from=$from2&to=$to2" | jq -c .offer)
test "$(api.sh GET "/api/availability/check/$id?from=$gap&to=$(date -d '+48 days' +%F)" | jq -c .offer)" = null
echo "$offer $offer2" > "$EVIDENCE/offers.json"

step "Unknown yacht" "Open a yacht link with an id no yacht has; the screen says the listing could not be found."
app.sh reset
app.sh open "yachts/999999999"
ui.sh wait 'text=We could not find this listing.' > /dev/null

step "Open yacht" "Open the yacht with three nights and two guests while its first load fails; Try again loads it, and it shows details, equipment, times, the marina name for the map, specifications and the price breakdown."
fault.sh start GET "/api/product/yachts/$id" 500
app.sh open "yachts/$id?from=$from&to=$to&guests=2"
ui.sh wait 'text=Something went wrong. Please try again.' 'text=Try again' > /dev/null
ui.sh tap 'text=Try again'
ui.sh wait "text=$y" 'text=Olympic Marina, Lavrio, Attica, Greece' 'text=8 guests · 3 cabins · 8 berths · 2 bathrooms' 'text=Equipment on board' 'text=Navigation' 'text=GPS' > /dev/null
ui.sh wait "text=$(money "$(jq -r .total <<< "$offer")")" "text=$(range "$from" "$to")" > /dev/null
ui.sh shot "$EVIDENCE/yacht-top.png"
ui.sh scroll 'text=Check-in days' > /dev/null
ui.sh wait 'text=5:00 pm' 'text=9:00 am' 'text=Monday, Tuesday, Wednesday, Thursday, Friday, Saturday, Sunday' > /dev/null
ui.sh scroll 'text=Specifications' > /dev/null
ui.sh wait 'text=Location' 'text=Olympic Marina' > /dev/null
ui.sh shot "$EVIDENCE/map-fallback.png"
ui.sh scroll 'text=Beam' > /dev/null
ui.sh wait 'text=Length' 'text=12' > /dev/null
for detail in 'Full batten' Engine 40 150 'Water tank' 300; do ui.sh scroll "text=$detail" > /dev/null; done
ui.sh scroll 'text=Price for your dates' > /dev/null
ui.sh scroll 'text=Total' > /dev/null
ui.sh wait 'text=3 days trip' "text=$(money "$(jq -r .amount <<< "$offer")")" 'text=Skippit fees' \
  "text=$(money "$(jq -r .commission <<< "$offer")")" 'text=VAT' "text=$(money "$(jq -r .vat <<< "$offer")")" "text=You won't be charged yet" > /dev/null
ui.sh shot "$EVIDENCE/price.png"

step "Change dates" "Tap Check-in and pick two nights next to a day the yacht is not free; that day is disabled and the price is for the new dates."
ui.sh scroll 'desc=Check-in' 8 up > /dev/null
ui.sh tap 'desc=Check-in'
ui.sh wait 'text=Choose your dates' > /dev/null
dates.sh "$from2" "$to2"
if [[ $(date -d "$gap" +%m) != $(date -d "$to2" +%m) ]]; then ui.sh tap 'desc=Next month'; fi
test "$(ui.sh enabled "desc=$(date -d "$gap" '+%A, %B %-d, %Y')")" = false
ui.sh shot "$EVIDENCE/disabled-day.png"
ui.sh tap 'desc=Done'
ui.sh wait 'text=2 days trip' "text=$(money "$(jq -r .total <<< "$offer2")")" "text=$(range "$from2" "$to2")" > /dev/null

step "Not available" "Open the yacht for the night of that day; Not available shows and Request to book stays disabled."
app.sh open "yachts/$id?from=$gap&to=$(date -d '+48 days' +%F)"
ui.sh wait 'text=Not available@2' > /dev/null
test "$(ui.sh enabled 'desc=Request to book')" = false
ui.sh shot "$EVIDENCE/not-available.png"

step "Price check fails" "Open the yacht for other dates while the price check fails once; Something went wrong shows, Request to book stays disabled, and Try again shows the price."
fault.sh start GET /api/availability/check 500
app.sh open "yachts/$id?from=$(date -d '+50 days' +%F)&to=$(date -d '+52 days' +%F)"
ui.sh wait 'text=Something went wrong. Please try again.' 'text=Try again' > /dev/null
test "$(ui.sh enabled 'desc=Request to book')" = false
ui.sh shot "$EVIDENCE/check-failed.png"
ui.sh tap 'text=Try again'
ui.sh wait "text=$(range "$(date -d '+50 days' +%F)" "$(date -d '+52 days' +%F)")" > /dev/null
fault.sh stop

step "Add dates" "Open the yacht without dates; the bar offers Add dates, which opens the calendar."
app.sh open "yachts/$id"
ui.sh wait 'text=Add dates' > /dev/null
test "$(ui.sh enabled 'desc=Request to book')" = false
ui.sh tap 'text=Add dates'
ui.sh wait 'text=Choose your dates' > /dev/null
ui.sh tap 'desc=Close'

step "Request to book" "Open the yacht with dates and two guests and tap Request to book; the booking step asks to log in."
app.sh open "yachts/$id?from=$from&to=$to&guests=2"
ui.sh wait "text=$(range "$from" "$to")" > /dev/null
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Request to book' 'text=Log in to send your booking request.' 'desc=Log in' > /dev/null
ui.sh shot "$EVIDENCE/book.png"
