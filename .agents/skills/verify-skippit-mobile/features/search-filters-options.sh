# Which filters Explore offers: sort, boat type and price for yachts, and no Languages group when the languages list fails.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/search/filters-sheet.tsx src/hooks/use-search-options.ts src/components/general/sheet.tsx src/utils/search.ts src/app/(tabs)/index.tsx
# covers: /
# expects: for yachts the filters offer sort, the boat types and a price per week without dates, and no licence or language filters (filters-sheet.tsx: FiltersSheet, use-search-options.ts: useSearchOptions) -> Yacht filters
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
ui.sh tap 'desc=Yachts'
ui.sh tap 'desc=Filters'
ui.sh wait 'text=Sort by' 'text=Boat type' 'desc=Sailing yacht' 'text=Price per week' > /dev/null
ui.sh gone 'text=Type of boat' > /dev/null
ui.sh gone 'text=Languages' > /dev/null
ui.sh shot "$EVIDENCE/yacht-filters.png"
fault.sh start
ui.sh tap 'desc=Price cheap first'
ui.sh tap 'desc=Close'
ui.sh gone 'text=Sort by' > /dev/null
test "$(grep -c "GET /api/search/yachts?sort=price" "$VERIFY_RUN_DIR/fault-proxy.log")" = 0

step "Blank maximum" "Set Max (€) to 500, then empty it; the badge counts the maximum and goes away again, and no search asks for a maximum of 0."
ui.sh tap 'desc=Filters'
ui.sh scroll 'desc=Max (€)' > /dev/null
ui.sh type 'desc=Max (€)' 500
ui.sh tap 'desc=Show results'
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&guests=1&priceTo=50000&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh wait 'text=1' > /dev/null
ui.sh tap 'desc=Filters'
ui.sh scroll 'desc=Max (€)' > /dev/null
ui.sh type 'desc=Max (€)' ''
ui.sh tap 'desc=Show results'
ui.sh gone 'text=1' > /dev/null
test "$(grep -c "priceTo=0" "$VERIFY_RUN_DIR/fault-proxy.log")" = 0

step "Languages unavailable" "With the languages list failing at start and when Filters opens, Type of boat shows and Languages does not; opening Filters again loads it."
fault.sh start GET /api/commons/languages 500 GET /api/commons/languages 500
app.sh reset
ui.sh tap 'desc=Filters'
ui.sh wait 'text=Type of boat' 'desc=Sailboat' > /dev/null
ui.sh gone 'text=Languages' > /dev/null
test "$(grep -c "GET /api/commons/languages -> 500" "$VERIFY_RUN_DIR/fault-proxy.log")" = 2
ui.sh tap 'desc=Close'
ui.sh tap 'desc=Filters'
ui.sh wait 'text=Languages' 'desc=English' > /dev/null
