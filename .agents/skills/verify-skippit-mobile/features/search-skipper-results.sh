# See skipper results for dates and a marina on Explore: cards with photo, name, trips, member line and total, opening the profile.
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
test "$(ui.sh selected 'desc=Skippers')" = true
wait_for 10 grep -q "GET /api/search/crew?sort=insertedAt%3AASC&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh wait 'text=from' 'text=per day' > /dev/null
ui.sh shot "$EVIDENCE/skipper-undated.png"
ui.sh tap 'desc=Edit search'
dates.sh "$from" "$to"
ui.sh tap 'desc=Show results'
ui.sh scroll "text=1 completed trip · Member since $since" > /dev/null
ui.sh wait "text=$name_a" "text=$total_a" > /dev/null
wait_for 10 grep -q "GET /api/search/crew?sort=insertedAt%3AASC&from=$from&to=$to&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh shot "$EVIDENCE/skipper-card.png"
ui.sh scroll "text=New member · Member since $since" > /dev/null
ui.sh wait "text=$name_b" "text=$total_b" > /dev/null
ui.sh shot "$EVIDENCE/new-member-card.png"

step "Choose a place" "Search Where for Lavrio and choose it; the crew search asks for its place ref and both skippers, who depart from Olympic Marina in Lavrio, still show."
ui.sh scroll 'desc=Edit search' 8 up > /dev/null
ui.sh tap 'desc=Edit search'
ui.sh tap 'desc=Where'
ui.sh type 'desc=Search islands, regions and marinas' Lavr
ui.sh tap 'desc=Lavrio, Attica, Greece'
ui.sh tap 'desc=Show results'
wait_for 10 grep -q "GET /api/search/crew?sort=insertedAt%3AASC&from=$from&to=$to&place=${lavrio/:/%3A}&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh scroll "desc=$name_b" > /dev/null

step "Switch product" "Tap Yachts, then Skippers; the skipper cards show again."
ui.sh scroll 'desc=Yachts' 8 up > /dev/null
ui.sh tap 'desc=Yachts'
ui.sh gone "desc=$name_a" > /dev/null
ui.sh tap 'desc=Skippers'
ui.sh scroll "desc=$name_a" > /dev/null

step "Open a profile" "Set two guests and tap the second skipper; the profile shows the dates, two guests and Olympic Marina, Lavrio as departure."
ui.sh scroll 'desc=Edit search' 8 up > /dev/null
ui.sh tap 'desc=Edit search'
ui.sh tap 'desc=More guests'
ui.sh wait 'desc=2 guests' > /dev/null
ui.sh tap 'desc=Show results'
ui.sh scroll "desc=$name_b" > /dev/null
ui.sh tap "desc=$name_b"
ui.sh wait "text=$name_b" "text=$(date -d "$from" '+%-d %b') – $(date -d "$to" '+%-d %b')" > /dev/null
ui.sh fling 3
ui.sh scroll 'desc=2 guests' 6 > /dev/null
ui.sh wait 'text=Olympic Marina, Lavrio' > /dev/null
ui.sh shot "$EVIDENCE/profile-trip.png"
