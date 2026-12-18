# Filter yachts by boat type on Explore, and see the price filter follow the dates: per week without dates, the trip total with them.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/search/filters-sheet.tsx src/hooks/use-search-options.ts src/utils/search.ts src/app/(tabs)/index.tsx
# covers: /
# expects: a ticked boat type is sent as its category id with the guests, and counts on the badge (search.ts: searchQuery, activeFilterCount) -> Boat type
# expects: a minimum of 0 is no filter: it is not sent and not counted (search.ts: minimumOf) -> Boat type
# expects: choosing dates turns the price into the trip total and clears a price set per week, keeping the other filters (index.tsx: chooseDates, search.ts: priceBasisOf) -> Price basis

prefix=verify-search-filters-yacht
from=$(date -d '+42 days' +%F)
to=$(date -d '+45 days' +%F)

cleanup() {
  fault.sh stop
  yacht.sh delete "$prefix" > /dev/null || true
}

yacht.sh create "$prefix" > /dev/null
sailing=$(api.sh GET /api/commons/yacht-categories | jq -er '.[] | select(.name == "Sailing yacht") | .id')

step "Boat type" "Open Yachts and its Filters, tick Sailing yacht, set Min (€) to 0 and Max (€) to 500; the search sends one guest, the category and the maximum but no minimum, and the badge counts 2."
app.sh reset
maestro.sh flow boat-type <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Yachts'
EOF
fault.sh start
maestro.sh flow boat-type-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Filters'
- tapOn:
    text: 'Sailing yacht'
- scrollUntilVisible:
    element:
      text: 'Max \\(€\\)'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Min \\(€\\)'
- eraseText: 50
- inputText: '0'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Max \\(€\\)'
- eraseText: 50
- inputText: '500'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show results'
EOF
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&guests=1&categories=$sailing&priceTo=50000&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow boat-type-3 <<EOF
- extendedWaitUntil:
    visible:
      text: '2'
    timeout: 20000
EOF

step "Price basis" "Choose dates; the price per week is cleared, the boat type stays, and Filters now asks for the trip total."
maestro.sh flow price-basis <<EOF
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
maestro.sh flow price-basis-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show results'
EOF
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=1&categories=$sailing&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow price-basis-3 <<EOF
- extendedWaitUntil:
    visible:
      text: '1'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Filters'
- extendedWaitUntil:
    visible:
      text: 'Trip total'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sailing yacht'
      checked: true
    timeout: 20000
- takeScreenshot: trip-total-filter
- tapOn:
    text: 'Close'
EOF
mv "$VERIFY_DIR/trip-total-filter.png" "$EVIDENCE/trip-total-filter.png"
