# Open a yacht's profile: its details, equipment, times, location and specifications, and the price for the dates the calendar allows.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 400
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
maestro.sh flow unknown-yacht <<EOF
- extendedWaitUntil:
    visible:
      text: 'We could not find this listing\\.'
    timeout: 20000
EOF

step "Open yacht" "Open the yacht with three nights and two guests while its first load fails; Try again loads it, and it shows details, equipment, times, the marina name for the map, specifications and the price breakdown."
amount=$(money "$(jq -r .amount <<< "$offer")")
commission=$(money "$(jq -r .commission <<< "$offer")")
vat=$(money "$(jq -r .vat <<< "$offer")")
fault.sh start GET "/api/product/yachts/$id" 500
app.sh open "yachts/$id?from=$from&to=$to&guests=2"
maestro.sh flow open-yacht <<EOF
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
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
      text: '$y'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina, Lavrio, Attica, Greece'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sailing yacht / Bareboat'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '8 guests'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '3 cabins'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '8 berths'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '2 baths'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$(jq -r .total <<< "$offer")")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(range "$from" "$to")'
    timeout: 20000
- takeScreenshot: yacht-top
- scrollUntilVisible:
    element:
      text: 'Length · 12 m'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Beam'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: 'Engine'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: '40 hp'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: 'Full batten'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '150 L'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: 'Water tank'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: '300 L'
    direction: DOWN
    timeout: 20000
    centerElement: true
- takeScreenshot: specs
- scrollUntilVisible:
    element:
      text: 'Equipment on board'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: 'Navigation'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: 'GPS'
    direction: DOWN
    timeout: 20000
    centerElement: true
- tapOn:
    text: 'Navigation'
- extendedWaitUntil:
    notVisible:
      text: 'GPS'
    timeout: 20000
- tapOn:
    text: 'Navigation'
- extendedWaitUntil:
    visible:
      text: 'GPS'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Departure & return'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: 'Olympic Marina'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: '5:00 pm'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: '9:00 am'
    direction: DOWN
    timeout: 20000
    centerElement: true
- scrollUntilVisible:
    element:
      text: 'Every day'
      index: 1
    direction: DOWN
    timeout: 20000
    centerElement: true
- takeScreenshot: map-fallback
- scrollUntilVisible:
    element:
      text: 'Price for your dates'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Total'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '3 days trip'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '$amount'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Skippit fees'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '$commission'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'VAT'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '$vat'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: "You won't be charged yet"
    direction: DOWN
    timeout: 20000
- takeScreenshot: price
EOF
mv "$VERIFY_DIR/yacht-top.png" "$EVIDENCE/yacht-top.png"
mv "$VERIFY_DIR/specs.png" "$EVIDENCE/specs.png"
mv "$VERIFY_DIR/map-fallback.png" "$EVIDENCE/map-fallback.png"
mv "$VERIFY_DIR/price.png" "$EVIDENCE/price.png"

step "Change dates" "Tap Check-in and pick two nights next to a day the yacht is not free; that day is disabled and the price is for the new dates."
maestro.sh flow change-dates <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Check-in'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Check-in'
- extendedWaitUntil:
    visible:
      text: 'Choose your dates'
    timeout: 20000
EOF
dates.sh "$from2" "$to2"
if [[ $(date -d "$gap" +%m) != $(date -d "$to2" +%m) ]]; then ui.sh tap 'desc=Next month'; fi
gapday=$(date -d "$gap" '+%A, %B %-d, %Y')
maestro.sh flow change-dates-2 <<EOF
- extendedWaitUntil:
    visible:
      text: '$gapday'
      enabled: false
    timeout: 20000
- takeScreenshot: disabled-day
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Done'
- extendedWaitUntil:
    visible:
      text: '2 days trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(money "$(jq -r .total <<< "$offer2")")'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$(range "$from2" "$to2")'
    timeout: 20000
EOF
mv "$VERIFY_DIR/disabled-day.png" "$EVIDENCE/disabled-day.png"

step "Not available" "Open the yacht for the night of that day; Not available shows and Request to book stays disabled."
app.sh open "yachts/$id?from=$gap&to=$(date -d '+48 days' +%F)"
maestro.sh flow not-available <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Check-in'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Not available'
      index: 1
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Request to book'
      enabled: false
    timeout: 20000
- takeScreenshot: not-available
EOF
mv "$VERIFY_DIR/not-available.png" "$EVIDENCE/not-available.png"
