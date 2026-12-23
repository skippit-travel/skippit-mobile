# Which filters Explore offers: sort, boat type and price for yachts, and no Languages group when the languages list fails.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 240
# touches: src/components/search/filters-sheet.tsx src/hooks/use-search-options.ts src/components/general/sheet.tsx src/utils/search.ts src/app/(tabs)/index.tsx
# covers: /
# expects: for yachts the filters offer sort, the boat types and a price per week without dates, and no licence or language filters (filters-sheet.tsx: FiltersSheet, filters-sheet.tsx: FiltersForm, use-search-options.ts: useSearchOptions) -> Yacht filters
# expects: the sheet closes with Close without applying (sheet.tsx: Sheet) -> Yacht filters
# expects: a blank maximum price means no limit: the badge goes off and no maximum of 0 is sent (search.ts: searchQuery, activeFilterCount) -> Blank maximum
# expects: when the languages list fails to load the Languages group is left out, and opening Filters again loads it (use-search-options.ts: useSearchOptions, reload) -> Languages unavailable

prefix=verify-search-filters-options

cleanup() {
  fault.sh stop
  yacht.sh delete "$prefix" > /dev/null || true
}

yacht.sh create "$prefix" > /dev/null


step "Yacht filters" "Open Yachts and its Filters; Sort by, Boat type and Price per week show, without Type of boat or Languages. Close leaves the search unchanged."
app.sh reset
maestro.sh flow yacht-filters <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Yachts'
- tapOn:
    text: 'Filters'
- extendedWaitUntil:
    visible:
      text: 'Sort by'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Boat type'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sailing yacht'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Price per week'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Type of boat'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Languages'
    timeout: 20000
- takeScreenshot: yacht-filters
EOF
mv "$VERIFY_DIR/yacht-filters.png" "$EVIDENCE/yacht-filters.png"
fault.sh start
maestro.sh flow yacht-filters-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Price cheap first'
- tapOn:
    text: 'Close'
- extendedWaitUntil:
    notVisible:
      text: 'Sort by'
    timeout: 20000
EOF
test "$(grep -c "GET /api/search/yachts?sort=price" "$VERIFY_RUN_DIR/fault-proxy.log")" = 0

step "Blank maximum" "Set Max (€) to 500, then empty it; the badge counts the maximum and goes away again, and no search asks for a maximum of 0."
maestro.sh flow blank-maximum <<EOF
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
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&guests=1&priceTo=50000&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow blank-maximum-2 <<EOF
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
- scrollUntilVisible:
    element:
      text: 'Max \\(€\\)'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Max \\(€\\)'
- eraseText: 50
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show results'
- extendedWaitUntil:
    notVisible:
      text: '1'
    timeout: 20000
EOF
test "$(grep -c "priceTo=0" "$VERIFY_RUN_DIR/fault-proxy.log")" = 0

step "Languages unavailable" "With the languages list failing at start and when Filters opens, Type of boat shows and Languages does not; opening Filters again loads it."
fault.sh start GET /api/commons/languages 500 GET /api/commons/languages 500
app.sh reset
maestro.sh flow languages-unavailable <<EOF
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
      text: 'Type of boat'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Sailboat'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Languages'
    timeout: 20000
EOF
test "$(grep -c "GET /api/commons/languages -> 500" "$VERIFY_RUN_DIR/fault-proxy.log")" = 2
maestro.sh flow languages-unavailable-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Close'
- tapOn:
    text: 'Filters'
- extendedWaitUntil:
    visible:
      text: 'Languages'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'English'
    timeout: 20000
EOF
