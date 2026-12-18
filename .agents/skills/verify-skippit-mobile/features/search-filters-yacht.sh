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
ui.sh tap 'desc=Yachts'
fault.sh start
ui.sh tap 'desc=Filters'
ui.sh tap 'desc=Sailing yacht'
ui.sh scroll 'desc=Max (€)' > /dev/null
ui.sh type 'desc=Min (€)' 0
ui.sh type 'desc=Max (€)' 500
ui.sh tap 'desc=Show results'
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&guests=1&categories=$sailing&priceTo=50000&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh wait 'text=2' > /dev/null

step "Price basis" "Choose dates; the price per week is cleared, the boat type stays, and Filters now asks for the trip total."
ui.sh tap 'desc=Edit search'
dates.sh "$from" "$to"
ui.sh tap 'desc=Show results'
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=1&categories=$sailing&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh wait 'text=1' > /dev/null
ui.sh tap 'desc=Filters'
ui.sh wait 'text=Trip total' > /dev/null
test "$(ui.sh checked 'desc=Sailing yacht')" = true
ui.sh shot "$EVIDENCE/trip-total-filter.png"
ui.sh tap 'desc=Close'
