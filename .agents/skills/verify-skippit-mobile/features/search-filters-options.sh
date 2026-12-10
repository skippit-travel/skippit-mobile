# Which filters Explore offers: sort and price only for yachts, and no Languages group when the languages list fails.
# touches: src/components/search/filters-sheet.tsx src/hooks/use-search-options.ts src/components/general/sheet.tsx
# covers: /
# expects: for yachts the filters offer sort and price only (filters-sheet.tsx: FiltersSheet) -> Yacht filters
# expects: the sheet closes with Close without applying (sheet.tsx: Sheet) -> Yacht filters
# expects: when the languages list fails to load the Languages group is left out (use-search-options.ts: useSearchOptions) -> Languages unavailable

cleanup() {
  fault.sh stop
}

step "Yacht filters" "Open Yachts and its Filters; only Sort by and Price per day show. Close leaves the search unchanged."
app.sh reset
ui.sh tap 'desc=Yachts'
ui.sh tap 'desc=Filters'
ui.sh wait 'text=Sort by' 'text=Price per day' > /dev/null
ui.sh gone 'text=Type of boat' > /dev/null
ui.sh gone 'text=Languages' > /dev/null
ui.sh shot "$EVIDENCE/yacht-filters.png"
fault.sh start
ui.sh tap 'desc=Price cheap first'
ui.sh tap 'desc=Close'
ui.sh gone 'text=Sort by' > /dev/null
test "$(grep -c "GET /api/search/yachts?sort=price" "$VERIFY_RUN_DIR/fault-proxy.log")" = 0

step "Languages unavailable" "With the languages list failing, reopen the app and open Filters; Type of boat shows and Languages does not."
fault.sh start GET /api/commons/languages 500
app.sh reset
ui.sh tap 'desc=Filters'
ui.sh wait 'text=Type of boat' 'desc=Sailboat' > /dev/null
ui.sh gone 'text=Languages' > /dev/null
wait_for 10 grep -q "GET /api/commons/languages -> 500" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
