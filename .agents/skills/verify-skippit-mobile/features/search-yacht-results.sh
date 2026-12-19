# See yacht results for dates on Explore: cards with photo, name, boat type, guests, departure and trip total, refresh and errors.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/i18n/lang/i18n.en.ts src/app/(tabs)/index.tsx src/components/search/result-card.tsx src/hooks/use-search-results.ts src/utils/money.ts src/actions/swr-config.ts
# covers: /
# deadline: 300
# expects: a yacht card shows its main photo, its name, its boat type, guests, cabins and departure, and the trip total for the dates in euros (index.tsx: ExploreScreen, result-card.tsx: ResultCard, money.ts: offerInEuros) -> Open results
# expects: a yacht without a main photo shows the placeholder (result-card.tsx: ResultCard) -> Open results
# expects: the first request asks for page 0 (use-search-results.ts: useSearchResults) -> Open results
# expects: without dates a yacht that takes only shorter stays shows its from price as a weekly equivalent with the nights and total of its shortest stay (index.tsx: ExploreScreen, result-card.tsx: ResultCard) -> Weekly equivalent
# expects: pulling the list down fetches the results again (use-search-results.ts: refresh) -> Pull to refresh
# expects: a failed search shows Something went wrong and Try again in place of the results (index.tsx: ExploreScreen) -> Show error
# expects: Try again searches again and shows the yachts leaving from the place (index.tsx: ExploreScreen, use-search-results.ts: retry) -> Retry

prefix=verify-search-yacht-results
names=("$prefix-a" "$prefix-b" "$prefix-c")
a=${names[0]} b=${names[1]} c=${names[2]}
export LC_ALL=C
from=$(date -d '+42 days' +%F)
to=$(date -d '+45 days' +%F)
money() { python3 -c 'import sys; print("€{:,.2f}".format(int(sys.argv[1]) / 100))' "$1"; }

cleanup() {
  local name
  fault.sh stop
  for name in "${names[@]}"; do yacht.sh delete "$name" > /dev/null || true; done
}

yacht.sh create "$a" --images 1 --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" > /dev/null
for name in "${names[@]:1}"; do yacht.sh create "$name" --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" > /dev/null; done
id_a=$(yacht.sh id "$a")
db.sh "update skp_yacht set main_image = '$(api.sh GET "/api/product/yachts/$id_a" | jq -er '.images[0].medium')' where id = $id_a" > /dev/null
search=$(api.sh GET "/api/search/yachts?from=$from&to=$to&page=0")
echo "$search" > "$EVIDENCE/yacht-search.json"
total=$(money "$(jq -er --arg a "$a" '.content[] | select(.name == $a) | .offer.total' <<< "$search")")
details=$(jq -er --arg a "$a" '.content[] | select(.name == $a) | [.category.name, "\(.maxPersons) guests", (if (.cabins // 0) > 0 then "\(.cabins) " + (if .cabins == 1 then "cabin" else "cabins" end) else empty end)] | join(" · ")' <<< "$search")

step "Open results" "Search yachts for three nights; the first card shows its photo, name, boat type, guests, departure and trip total, the second the placeholder photo, and the search asked for page 0 with one guest."
app.sh reset
maestro.sh flow open-results <<EOF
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
fault.sh start
dates.sh "$from" "$to"
maestro.sh flow open-results-2 <<EOF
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
      text: '$a'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '$total'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$a'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$total'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'trip total'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$details'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina'
    timeout: 20000
EOF
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=1&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow open-results-3 <<EOF
- takeScreenshot: yacht-card
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$b'
    direction: DOWN
    timeout: 20000
- takeScreenshot: placeholder-card
EOF
mv "$VERIFY_DIR/yacht-card.png" "$EVIDENCE/yacht-card.png"
mv "$VERIFY_DIR/placeholder-card.png" "$EVIDENCE/placeholder-card.png"

step "Pull to refresh" "Scroll back to the top and pull the list down; the first page is fetched again."
maestro.sh flow pull-to-refresh <<EOF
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
EOF
fault.sh start
maestro.sh flow pull-to-refresh-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'Yachts'
    timeout: 20000
- swipe:
    from:
      text: 'Yachts'
    direction: DOWN
    duration: 400
EOF
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=1&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null

step "Show error" "With the next yacht search failing, search Where for Kos Marina and choose it; Something went wrong and Try again show in place of the results."
fault.sh start GET /api/search/yachts 500
maestro.sh flow show-error <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit search'
- tapOn:
    text: 'Where'
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: 'Kos'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Kos Marina, Kos, Dodecanese, Greece'
- tapOn:
    text: 'Show results'
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- takeScreenshot: search-error
EOF
mv "$VERIFY_DIR/search-error.png" "$EVIDENCE/search-error.png"

step "Retry" "Tap Try again; the search now succeeds and shows the Nausys stub's yacht at Kos Marina, without the run's yachts at Olympic Marina."
maestro.sh flow retry <<EOF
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
      text: 'Stub Kos'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '$a'
    timeout: 20000
- takeScreenshot: search-retried
EOF
mv "$VERIFY_DIR/search-retried.png" "$EVIDENCE/search-retried.png"

step "Weekly equivalent" "Without dates, a third yacht that takes only 3-night stays shows from its weekly equivalent, labelled so, with its 3-night stay and that stay's total."
id_c=$(yacht.sh id "$c")
db.sh "update skp_availability set min_days = 3, max_days = 3 where product_fk = $id_c" > /dev/null
undated=$(api.sh GET "/api/search/yachts?size=100")
jq -e --argjson id "$id_c" '.content[] | select(.id == $id) | .priceBasis == "FROM_PER_WEEK_EQUIVALENT" and .stay.nights == 3' <<< "$undated" > /dev/null
week_c=$(money "$(jq -er --argjson id "$id_c" '.content[] | select(.id == $id) | .offer.total' <<< "$undated")")
stay_c=$(money "$(jq -er --argjson id "$id_c" '.content[] | select(.id == $id) | .stay.offer.total' <<< "$undated")")
app.sh reset
maestro.sh flow weekly-equivalent <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Yachts'
- scrollUntilVisible:
    element:
      text: '$c'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Shortest stay: 3 nights for $stay_c'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$week_c'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'per week, as a weekly equivalent'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Shortest stay: 3 nights for $stay_c'
    timeout: 20000
- takeScreenshot: weekly-equivalent-card
EOF
mv "$VERIFY_DIR/weekly-equivalent-card.png" "$EVIDENCE/weekly-equivalent-card.png"
