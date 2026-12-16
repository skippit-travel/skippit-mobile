# Scroll yacht results on Explore past the first page, with a failed next page, and open a yacht at its departure with the search's dates and guests.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/index.tsx src/hooks/use-search-results.ts src/components/general/guests-field.tsx
# covers: /
# expects: scrolling to the end of a full page loads page 1 below it (use-search-results.ts: loadMore, isLastPage) -> Next page
# expects: a failed next page says something went wrong below the cards, and Try again loads it (index.tsx: ExploreScreen, use-search-results.ts: retry) -> Next page
# expects: More guests counts up and Fewer guests stops at one (guests-field.tsx: GuestsField) -> Next page
# expects: a card opens the yacht with the dates and guests of the search, at its one departure (index.tsx: ExploreScreen) -> Open a yacht

prefix=verify-search-yacht-pages
names=($(printf "$prefix-%s " 1 2 3 4 5 6 7 8 9 10 11))
last=${names[10]}
export LC_ALL=C
from=$(date -d '+42 days' +%F)
to=$(date -d '+45 days' +%F)

cleanup() {
  local name
  fault.sh stop
  for name in "${names[@]}"; do yacht.sh delete "$name" > /dev/null || true; done
}

for name in "${names[@]}"; do yacht.sh create "$name" --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" > /dev/null; done
api.sh GET "/api/search/yachts?from=$from&to=$to&guests=2&page=0" | tee "$EVIDENCE/yacht-search.json" | jq -e '.page.totalElements >= 11 and .page.totalPages >= 2' > /dev/null

step "Next page" "Search yachts for three nights, set two guests (Fewer guests stops at one), and scroll to the end while page 1 fails once; Try again loads the eleventh yacht from page 1."
app.sh reset
ui.sh tap 'desc=Yachts'
ui.sh tap 'desc=Edit search'
dates.sh "$from" "$to"
test "$(ui.sh enabled 'desc=Fewer guests')" = false
ui.sh tap 'desc=More guests'
ui.sh tap 'desc=More guests'
ui.sh tap 'desc=Fewer guests'
ui.sh wait 'desc=2 guests' > /dev/null
ui.sh tap 'desc=Show results'
fault.sh start GET "/api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=2&page=1" 500
ui.sh fling 8
ui.sh scroll 'text=Something went wrong. Please try again.' 14 > /dev/null
ui.sh scroll 'text=Try again' 4 > /dev/null
ui.sh tap 'text=Try again'
ui.sh scroll "desc=$last" 10 > /dev/null
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=2&page=1 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh shot "$EVIDENCE/next-page.png"

step "Open a yacht" "Tap the last card; its profile opens at Olympic Marina with the search's dates in the price bar and two guests."
ui.sh tap "desc=$last"
ui.sh wait "text=$last" 'text=Olympic Marina, Lavrio, Attica, Greece' "text=$(date -d "$from" '+%-d %b') – $(date -d "$to" '+%-d %b')" > /dev/null
ui.sh fling 3
ui.sh scroll 'desc=2 guests' 6 > /dev/null
