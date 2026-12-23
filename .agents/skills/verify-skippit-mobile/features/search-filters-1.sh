# Filter and sort the skipper results on Explore: sort by price, a price range, boat types and languages, and Clear all.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 300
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

card_top() {
  jq --arg name "$1" 'first(.. | objects | select(.accessibilityText? == $name) | .bounds | capture("^\\[[0-9]+,(?<top>[0-9]+)\\]").top | tonumber) // 100000' "$VERIFY_DIR/sorted.json"
}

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
maestro.sh flow sort-by-price <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit search'
EOF
dates.sh "$from" "$to"
maestro.sh flow sort-by-price-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show results'
- tapOn:
    text: 'Filters'
- extendedWaitUntil:
    visible:
      text: 'Sort by'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Type of boat'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Languages'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Default'
      checked: true
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Trip total'
    direction: DOWN
    timeout: 20000
EOF
fault.sh start
maestro.sh flow sort-by-price-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Price expensive first'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Price expensive first'
- tapOn:
    text: 'Show results'
EOF
wait_for 10 grep -q "$crew=price%3ADESC&from=$from&to=$to&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow sort-by-price-4 <<EOF
- extendedWaitUntil:
    visible:
      text: '$name_b'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '1'
    timeout: 20000
- takeScreenshot: sorted
EOF
mv "$VERIFY_DIR/sorted.png" "$EVIDENCE/sorted.png"
ui.sh dump "$VERIFY_DIR/sorted.json"
test "$(card_top "$name_b")" -lt "$(card_top "$name_a")"

step "Price range" "Set Max (€) between the two skippers' trip totals; the search asks for that maximum in cents and only the cheaper skipper shows."
maestro.sh flow price-range <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Filters'
- scrollUntilVisible:
    element:
      text: 'Max \\(€\\)'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Max \\(€\\)'
- eraseText: 50
- inputText: '$ceiling'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show results'
EOF
wait_for 10 grep -q "$crew=price%3ADESC&from=$from&to=$to&types=SKIPPER&priceTo=$((ceiling * 100))&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow price-range-2 <<EOF
- extendedWaitUntil:
    visible:
      text: '$name_a'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '2'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '$name_b'
    timeout: 20000
EOF

step "Boat and language" "Tick Motorboat and Spanish; both reach the search and, with no skipper speaking Spanish, the list says no one is free."
maestro.sh flow boat-and-language <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Filters'
- tapOn:
    text: 'Motorboat'
- scrollUntilVisible:
    element:
      text: 'Spanish'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Spanish'
- extendedWaitUntil:
    visible:
      text: 'Spanish'
      checked: true
    timeout: 20000
- tapOn:
    text: 'Show results'
EOF
wait_for 10 grep -q "$crew=price%3ADESC&from=$from&to=$to&types=SKIPPER&licenceTypes=POWERBOAT&languages=lang.spanish&priceTo=$((ceiling * 100))&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow boat-and-language-2 <<EOF
- extendedWaitUntil:
    visible:
      text: '$none'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '4'
    timeout: 20000
- takeScreenshot: no-match
EOF
mv "$VERIFY_DIR/no-match.png" "$EVIDENCE/no-match.png"

step "Clear all" "Open Filters and tap Clear all, then Show results; the default search comes back with both skippers and no badge."
maestro.sh flow clear-all <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Filters'
- tapOn:
    text: 'Clear all'
- tapOn:
    text: 'Show results'
EOF
wait_for 10 grep -q "$crew=insertedAt%3AASC&from=$from&to=$to&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow clear-all-2 <<EOF
- extendedWaitUntil:
    visible:
      text: '$name_a'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '4'
    timeout: 20000
EOF
