# Search yachts by guests and without dates on Explore: more guests than any yacht takes empties the list, and without dates a card shows a from price per week.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/index.tsx src/components/search/result-card.tsx src/utils/search.ts src/components/general/dates-sheet.tsx src/components/general/guests-field.tsx
# covers: /
# expects: the yacht search sends the guests, and with more guests than any yacht takes the list says no yachts match the filters (search.ts: searchQuery, index.tsx: ExploreScreen) -> Too many guests
# expects: Clear dates removes the dates, and without dates a card shows a from price per week (dates-sheet.tsx: DatesPicker, index.tsx: ExploreScreen, result-card.tsx: ResultCard, search.ts: priceBasisOf) -> No dates

y=verify-search-yacht-guests
export LC_ALL=C
from=$(date -d '+42 days' +%F)
to=$(date -d '+45 days' +%F)
none='No yachts match your dates and filters.'
money() { python3 -c 'import sys; print("€{:,.2f}".format(int(sys.argv[1]) / 100))' "$1"; }

cleanup() {
  fault.sh stop
  yacht.sh delete "$y" > /dev/null || true
}

yacht.sh create "$y" --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" > /dev/null
guests=$(api.sh GET "/api/search/yachts?from=$from&to=$to&page=0&size=100" | jq -er '[.content[].maxPersons] | max')
undated=$(api.sh GET "/api/search/yachts?place=$(place.sh ref 'Olympic Marina')&page=0" | tee "$EVIDENCE/undated.json")
weekly=$(money "$(jq -er --arg y "$y" '.content[] | select(.name == $y) | select(.priceBasis == "FROM_PER_WEEK") | .offer.total' <<< "$undated")")

step "Too many guests" "Search yachts for three nights and raise the guests above the most any yacht takes; the search sends that count and the list says no yachts match the filters."
app.sh reset
maestro.sh flow too-many-guests <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Yachts'
- tapOn:
    text: 'Edit search'
EOF
dates.sh "$from" "$to"
maestro.sh flow too-many-guests-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show results'
- extendedWaitUntil:
    visible:
      text: 'trip total'
    timeout: 20000
EOF
fault.sh start
maestro.sh flow too-many-guests-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit search'
EOF
for ((n = 1; n <= guests; n++)); do ui.sh tap 'desc=More guests'; done
maestro.sh flow too-many-guests-4 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show results'
EOF
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=$((guests + 1))&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow too-many-guests-5 <<EOF
- extendedWaitUntil:
    visible:
      text: '$none'
    timeout: 20000
- takeScreenshot: too-many-guests
EOF
mv "$VERIFY_DIR/too-many-guests.png" "$EVIDENCE/too-many-guests.png"

step "No dates" "Go back to one guest, choose Olympic Marina and clear the dates; the yacht's card shows a from price per week."
maestro.sh flow no-dates <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit search'
EOF
for ((n = 1; n <= guests; n++)); do ui.sh tap 'desc=Fewer guests'; done
maestro.sh flow no-dates-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Where'
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: 'Olympic'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Olympic Marina, Lavrio, Attica, Greece'
- tapOn:
    text: 'Clear dates'
- tapOn:
    text: 'Show results'
- extendedWaitUntil:
    visible:
      text: '$y'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$weekly'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'from'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'per week'
    timeout: 20000
- takeScreenshot: from-price
EOF
mv "$VERIFY_DIR/from-price.png" "$EVIDENCE/from-price.png"
