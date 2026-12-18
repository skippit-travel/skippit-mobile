# Open a yacht's profile: its details, equipment, times, location and specifications, and the price for the dates the calendar allows.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/yachts/[id].tsx src/components/product/yacht-profile.tsx src/components/product/product-screen.tsx src/components/product/offer-breakdown.tsx src/components/product/location-map.tsx src/components/product/fact-list.tsx src/components/product/product-intro.tsx src/components/product/yacht-equipment.tsx src/components/product/yacht-dimensions.tsx src/hooks/use-yacht-trip.ts src/utils/date.ts src/components/product/product-section.tsx app.config.ts src/utils/config.ts
# covers: /yachts/[id]
# expects: an unknown yacht says the listing could not be found (product-screen.tsx: ProductLoading) -> Unknown yacht
# expects: the profile shows the name, the departure marina with its parent places, the boat type, the charter type and the guests, cabins, berths and bathrooms (yacht-profile.tsx: YachtProfile) -> Open yacht
# expects: equipment opens and closes by category (yacht-equipment.tsx: Group) -> Open yacht
# expects: check-in and check-out show the departure's times in 12-hour form and whether both allow every day (yacht-profile.tsx: YachtProfile, date.ts: formatTime, fact-list.tsx: FactList) -> Open yacht
# expects: on Android without a Google Maps key the location of a departure with coordinates shows the marina name in place of the map (yacht-profile.tsx: YachtProfile, location-map.tsx: LocationMap) -> Open yacht
# expects: with a Google Maps key Android shows the marina on a map (location-map.tsx: LocationMap) -> not driven: needs a Google Maps Android API key, which the run does not have
# expects: iOS shows the marina on an Apple map (location-map.tsx: LocationMap) -> not driven: needs an iOS simulator, which this Linux box cannot run
# expects: the illustration gives length in metres and the specifications include units for dimensions, engine and tanks (yacht-profile.tsx: YachtProfile, yacht-dimensions.tsx: YachtDimensions) -> Open yacht
# expects: with dates the price shows the days, the Skippit fees, the VAT and the total of the yacht's trip from its departure, and the bar shows the total and the dates (product-screen.tsx: ProductScreen, offer-breakdown.tsx: OfferBreakdown, use-yacht-trip.ts: useYachtTrip) -> Open yacht
# expects: the calendar offers only the days the yacht can leave its departure, and new dates update the price (product-screen.tsx: ProductScreen, use-yacht-trip.ts: isDayDisabled) -> Change dates
# expects: dates the yacht is not free on show Not available and keep Request to book disabled (product-screen.tsx: ProductScreen) -> Not available
# expects: a yacht that fails to load says something went wrong, and Try again loads it (product-screen.tsx: ProductLoading) -> Open yacht

y=verify-profiles-yacht-1
marina=$(place.sh ref 'Olympic Marina')
export LC_ALL=C
from=$(date -d '+42 days' +%F)
to=$(date -d '+45 days' +%F)
gap=$(date -d '+47 days' +%F)
from2=$(date -d '+44 days' +%F)
to2=$(date -d '+46 days' +%F)
money() { python3 -c 'import sys; print("€{:,.2f}".format(int(sys.argv[1]) / 100))' "$1"; }
range() { echo "$(date -d "$1" '+%-d %b') – $(date -d "$2" '+%-d %b')"; }

cleanup() {
  db.sh "update skp_place set latitude = null, longitude = null where id = ${marina#place:}" > /dev/null || true
  fault.sh stop
  yacht.sh delete "$y" > /dev/null || true
}

id=$(yacht.sh create "$y" --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" | jq -er .yachtId)
db.sh "delete from skp_availability_date where date = '$gap' and availability_fk in (select id from skp_availability where product_fk = $id)" > /dev/null
trip() { api.sh GET "/api/product/yachts/$id?from=$1&to=$2" | jq -c '.trips[0].offer'; }
offer=$(trip "$from" "$to")
offer2=$(trip "$from2" "$to2")
test "$(trip "$gap" "$(date -d '+48 days' +%F)")" = null
echo "$offer $offer2" > "$EVIDENCE/offers.json"

db.sh "update skp_place set latitude = 37.7097, longitude = 24.0547 where id = ${marina#place:}" > /dev/null

step "Unknown yacht" "Open a yacht link with an id no yacht has; the screen says the listing could not be found."
app.sh reset
app.sh open "yachts/999999999"
ui.sh wait 'text=We could not find this listing.' > /dev/null

step "Open yacht" "Open the yacht with three nights and two guests while its first load fails; Try again loads it, and it shows details, equipment, times, the marina name for the map, specifications and the price breakdown."
fault.sh start GET "/api/product/yachts/$id" 500
app.sh open "yachts/$id?from=$from&to=$to&guests=2"
ui.sh wait 'text=Something went wrong. Please try again.' 'text=Try again' > /dev/null
ui.sh tap 'text=Try again'
ui.sh wait "text=$y" 'text=Olympic Marina, Lavrio, Attica, Greece' 'text~=(?i)^Sailing yacht / Bareboat$' 'text=8 guests' 'text=3 cabins' 'text=8 berths' 'text=2 baths' > /dev/null
ui.sh wait "text=$(money "$(jq -r .total <<< "$offer")")" "text=$(range "$from" "$to")" > /dev/null
ui.sh shot "$EVIDENCE/yacht-top.png"
ui.sh scroll 'text=Length · 12 m' > /dev/null
ui.sh wait 'text=Beam' 'text=Engine' 'text=40 hp' > /dev/null
ui.sh scroll 'text=Full batten' > /dev/null
ui.sh wait 'text=150 L' 'text=Water tank' 'text=300 L' > /dev/null
ui.sh shot "$EVIDENCE/specs.png"
ui.sh scroll 'desc=Navigation' > /dev/null
ui.sh wait 'text=Equipment on board' 'text=GPS' > /dev/null
ui.sh tap 'desc=Navigation'
ui.sh gone 'text=GPS' > /dev/null
ui.sh tap 'desc=Navigation'
ui.sh wait 'text=GPS' > /dev/null
ui.sh scroll 'text=Every day@2' > /dev/null
ui.sh wait 'text=Departure & return' 'text=Olympic Marina' 'text=5:00 pm' 'text=9:00 am' 'text=Every day@2' > /dev/null
ui.sh shot "$EVIDENCE/map-fallback.png"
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
ui.sh scroll 'desc=Check-in' > /dev/null
ui.sh wait 'text=Not available@2' > /dev/null
test "$(ui.sh enabled 'desc=Request to book')" = false
ui.sh shot "$EVIDENCE/not-available.png"
