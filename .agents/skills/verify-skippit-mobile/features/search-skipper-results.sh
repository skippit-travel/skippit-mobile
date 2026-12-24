# See skipper results for dates and a marina on Explore: cards with photo, name, trips, member line and total, opening the profile.
# deadline: 330
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/index.tsx src/components/search/result-card.tsx src/components/search/place-search-sheet.tsx src/utils/search.ts src/utils/date.ts
# covers: /
# expects: Explore opens on Skippers with no dates and available skippers (index.tsx: ExploreScreen) -> Open results
# expects: undated skipper results show a from price per day (result-card.tsx: ResultCard) -> Open results
# expects: a skipper card shows the photo, the name, the completed trips or New member, the member-since month and the total for the dates (index.tsx: ExploreScreen, result-card.tsx: ResultCard, date.ts: formatMonthYear) -> Open results
# expects: the crew search always asks for the skipper type, with the dates and page 0 (search.ts: searchQuery) -> Open results
# expects: choosing a place sends its ref to the crew search and keeps the skippers that depart from inside it (search.ts: searchQuery, place-search-sheet.tsx: PlaceSearchSheet) -> Choose a place
# expects: switching to Yachts and back to Skippers shows the skipper cards again (index.tsx: ExploreScreen) -> Switch product
# expects: a skipper card opens the profile with the search's dates and guests, and the skipper's only marina inside the searched place as departure (index.tsx: ExploreScreen) -> Open a profile

a=verify-search-skipper-results-a
b=verify-search-skipper-results-b
export LC_ALL=C
from=$(date -d '+40 days' +%F)
to=$(date -d '+43 days' +%F)
since=$(date +'%b %Y')
lavrio=$(place.sh ref Lavrio)
span="$(date -d "$from" '+%-d %b') – $(date -d "$to" '+%-d %b')"
money() { python3 -c 'import sys; print("€{:,.2f}".format(int(sys.argv[1]) / 100))' "$1"; }

cleanup() {
  skipper.sh delete "$a" > /dev/null || true
  skipper.sh delete "$b" > /dev/null || true
}

booking=$(booking.sh create "$a")
db.sh "update skp_booking set book_status = 'APPROVED', payment_status = 'PAYMENT_CONFIRMED', date_from = current_date - 3, date_to = current_date - 2 where id = $(jq -er .bookingId <<< "$booking")" > /dev/null
id_a=$(skipper.sh create "$a" --from "$(date -d '+39 days' +%F)" --to "$(date -d '+45 days' +%F)" --amount 120 | jq -er .skipperId)
id_b=$(skipper.sh create "$b" --from "$(date -d '+39 days' +%F)" --to "$(date -d '+45 days' +%F)" --amount 200 | jq -er .skipperId)
search=$(api.sh GET "/api/search/crew?from=$from&to=$to&types=SKIPPER")
echo "$search" > "$EVIDENCE/crew-search.json"
jq -e '.content | length == 2' <<< "$search" > /dev/null
name_a=$(jq -er --argjson id "$id_a" '.content[] | select(.id == $id) | .name' <<< "$search")
name_b=$(jq -er --argjson id "$id_b" '.content[] | select(.id == $id) | .name' <<< "$search")
total_a=$(money "$(jq -er --argjson id "$id_a" '.content[] | select(.id == $id) | .offer.total' <<< "$search")")
total_b=$(money "$(jq -er --argjson id "$id_b" '.content[] | select(.id == $id) | .offer.total' <<< "$search")")

step "Open results" "Explore opens on Skippers; search three nights only the two new skippers are free; both cards show photo, name, trips line and total."
fault.sh start
app.sh reset
maestro.sh flow open-results <<EOF
- extendedWaitUntil:
    visible:
      text: 'Skippers'
      selected: true
    timeout: 20000
EOF
wait_for 10 grep -q "GET /api/search/crew?sort=insertedAt%3AASC&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow open-results-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'from'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'per day'
    timeout: 20000
- takeScreenshot: skipper-undated
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit search'
EOF
mv "$VERIFY_DIR/skipper-undated.png" "$EVIDENCE/skipper-undated.png"
dates.sh "$from" "$to"
maestro.sh flow open-results-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show results'
- scrollUntilVisible:
    element:
      text: '1 completed trip · Member since $since'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name_a'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$total_a'
    timeout: 20000
EOF
wait_for 10 grep -q "GET /api/search/crew?sort=insertedAt%3AASC&from=$from&to=$to&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow open-results-4 <<EOF
- takeScreenshot: skipper-card
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'New member · Member since $since'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name_b'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$total_b'
    timeout: 20000
- takeScreenshot: new-member-card
EOF
mv "$VERIFY_DIR/skipper-card.png" "$EVIDENCE/skipper-card.png"
mv "$VERIFY_DIR/new-member-card.png" "$EVIDENCE/new-member-card.png"

step "Choose a place" "Search Where for Lavrio and choose it; the crew search asks for its place ref and both skippers, who depart from Olympic Marina in Lavrio, still show."
maestro.sh flow choose-a-place <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Edit search'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Edit search'
- tapOn:
    text: 'Where'
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: 'Lavr'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Lavrio, Attica, Greece'
- tapOn:
    text: 'Show results'
EOF
wait_for 10 grep -q "GET /api/search/crew?sort=insertedAt%3AASC&from=$from&to=$to&place=${lavrio/:/%3A}&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow choose-a-place-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$name_b'
    direction: DOWN
    timeout: 20000
EOF

step "Switch product" "Tap Yachts, then Skippers; the skipper cards show again."
maestro.sh flow switch-product <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Yachts'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Yachts'
- extendedWaitUntil:
    notVisible:
      text: '$name_a'
    timeout: 20000
- tapOn:
    text: 'Skippers'
- scrollUntilVisible:
    element:
      text: '$name_a'
    direction: DOWN
    timeout: 20000
EOF

step "Open a profile" "Set two guests and tap the second skipper; the profile shows the dates, two guests and Olympic Marina, Lavrio as departure."
maestro.sh flow open-a-profile <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Edit search'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Edit search'
- tapOn:
    text: 'More guests'
- extendedWaitUntil:
    visible:
      text: '2 guests'
    timeout: 20000
- tapOn:
    text: 'Show results'
- scrollUntilVisible:
    element:
      text: '$name_b'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: '$name_b'
- extendedWaitUntil:
    visible:
      text: 'Navigate up'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name_b'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$span'
    timeout: 20000
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- scrollUntilVisible:
    element:
      text: '2 guests'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina, Lavrio'
    timeout: 20000
- takeScreenshot: profile-trip
EOF
mv "$VERIFY_DIR/profile-trip.png" "$EVIDENCE/profile-trip.png"
