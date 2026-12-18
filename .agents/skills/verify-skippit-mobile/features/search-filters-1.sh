# Filter and sort the skipper results on Explore: sort by price, a price range, boat types and languages, and Clear all.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/search/filters-sheet.tsx src/utils/search.ts src/components/general/checkbox-field.tsx
# covers: /
# expects: Price expensive first sends sort=price:DESC and lists the dearer skipper first, with a badge counting the filter (filters-sheet.tsx: FiltersSheet, search.ts: searchQuery, activeFilterCount) -> Sort by price
# expects: with dates the price filter is the trip total; a maximum in euros is sent in cents and hides the skipper whose total is above it (filters-sheet.tsx: FiltersSheet, search.ts: searchQuery, priceBasisOf) -> Price range
# expects: boat types and languages are sent for skippers, and a language no skipper speaks empties the list (filters-sheet.tsx: FiltersSheet, search.ts: searchQuery) -> Boat and language
# expects: Clear all resets every filter and the search goes back to the default (filters-sheet.tsx: FiltersSheet) -> Clear all

a=verify-search-filters-1-a
b=verify-search-filters-1-b
from=$(date -d '+40 days' +%F)
to=$(date -d '+43 days' +%F)
none='No one is free for these dates. Try other dates or fewer filters.'
crew="GET /api/search/crew?sort"

cleanup() {
  fault.sh stop
  skipper.sh delete "$a" > /dev/null || true
  skipper.sh delete "$b" > /dev/null || true
}

id_a=$(skipper.sh create "$a" --from "$(date -d '+39 days' +%F)" --to "$(date -d '+45 days' +%F)" --amount 120 | jq -er .skipperId)
id_b=$(skipper.sh create "$b" --from "$(date -d '+39 days' +%F)" --to "$(date -d '+45 days' +%F)" --amount 200 | jq -er .skipperId)
search=$(api.sh GET "/api/search/crew?from=$from&to=$to&types=SKIPPER")
jq -e '.content | length == 2' <<< "$search" > /dev/null
name_a=$(jq -er --argjson id "$id_a" '.content[] | select(.id == $id) | .name' <<< "$search")
name_b=$(jq -er --argjson id "$id_b" '.content[] | select(.id == $id) | .name' <<< "$search")
total_a=$(jq -er --argjson id "$id_a" '.content[] | select(.id == $id) | .offer.total' <<< "$search")
total_b=$(jq -er --argjson id "$id_b" '.content[] | select(.id == $id) | .offer.total' <<< "$search")
ceiling=$(( (total_a + total_b) / 200 ))

step "Sort by price" "Search the two skippers' dates, choose Price expensive first; the 200 a day skipper comes first and Filters shows 1."
app.sh reset
ui.sh tap 'desc=Edit search'
dates.sh "$from" "$to"
ui.sh tap 'desc=Show results'
ui.sh tap 'desc=Filters'
ui.sh wait 'text=Sort by' 'text=Type of boat' 'text=Languages' 'text=Trip total' > /dev/null
test "$(ui.sh checked 'desc=Default')" = true
fault.sh start
ui.sh tap 'desc=Price expensive first'
ui.sh tap 'desc=Show results'
wait_for 10 grep -q "$crew=price%3ADESC&from=$from&to=$to&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh wait "desc=$name_b" 'text=1' > /dev/null
ui.sh gone "text=$name_a" > /dev/null
ui.sh shot "$EVIDENCE/sorted.png"

step "Price range" "Set Max (€) between the two skippers' trip totals; the search asks for that maximum in cents and only the cheaper skipper shows."
ui.sh tap 'desc=Filters'
ui.sh scroll 'desc=Max (€)' > /dev/null
ui.sh type 'desc=Max (€)' "$ceiling"
ui.sh tap 'desc=Show results'
wait_for 10 grep -q "$crew=price%3ADESC&from=$from&to=$to&types=SKIPPER&priceTo=$((ceiling * 100))&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh wait "desc=$name_a" 'text=2' > /dev/null
ui.sh gone "desc=$name_b" > /dev/null

step "Boat and language" "Tick Motorboat and Spanish; both reach the search and, with no skipper speaking Spanish, the list says no one is free."
ui.sh tap 'desc=Filters'
ui.sh tap 'desc=Motorboat'
ui.sh scroll 'desc=Spanish' > /dev/null
ui.sh tap 'desc=Spanish'
test "$(ui.sh checked 'desc=Spanish')" = true
ui.sh tap 'desc=Show results'
wait_for 10 grep -q "$crew=price%3ADESC&from=$from&to=$to&types=SKIPPER&licenceTypes=POWERBOAT&languages=lang.spanish&priceTo=$((ceiling * 100))&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh wait "text=$none" 'text=4' > /dev/null
ui.sh shot "$EVIDENCE/no-match.png"

step "Clear all" "Open Filters and tap Clear all, then Show results; the default search comes back with both skippers and no badge."
ui.sh tap 'desc=Filters'
ui.sh tap 'desc=Clear all'
ui.sh tap 'desc=Show results'
wait_for 10 grep -q "$crew=insertedAt%3AASC&from=$from&to=$to&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh wait "desc=$name_a" > /dev/null
ui.sh gone 'text=4' > /dev/null
