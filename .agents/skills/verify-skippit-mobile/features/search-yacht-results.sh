# See yacht results for dates on Explore: cards with photo, name and total price, more on scrolling, refresh and errors.
# touches: src/app/(tabs)/index.tsx src/components/search/result-card.tsx src/hooks/use-search-results.ts src/components/general/guests-field.tsx src/utils/money.ts src/actions/swr-config.ts
# covers: /
# expects: a yacht card shows its main photo, its name and the total price for the dates in euros with "total" (index.tsx: ExploreScreen, result-card.tsx: ResultCard, money.ts: offerInEuros) -> Open results
# expects: a yacht without a main photo shows the placeholder (result-card.tsx: ResultCard) -> Open results
# expects: the first request asks for page 0 (use-search-results.ts: useSearchResults) -> Open results
# expects: pulling the list down fetches the results again (use-search-results.ts: refresh) -> Pull to refresh
# expects: a failed search shows Something went wrong and Try again in place of the results (index.tsx: ExploreScreen) -> Show error
# expects: Try again searches again, and with no free yacht the list says No one is free for these dates (index.tsx: ExploreScreen, use-search-results.ts: retry) -> Retry to empty
# expects: scrolling to the end of a full page loads page 1 below it (use-search-results.ts: loadMore, isLastPage) -> Next page
# expects: a failed next page says something went wrong below the cards, and Try again loads it (index.tsx: ExploreScreen, use-search-results.ts: retry) -> Next page
# expects: More guests counts up and Fewer guests stops at one (guests-field.tsx: GuestsField) -> Next page
# expects: a card opens the yacht with the dates and guests of the search (index.tsx: ExploreScreen) -> Open a yacht

prefix=verify-search-yacht-results
names=("$prefix-a" "$prefix-b" $(printf "$prefix-c%s " 1 2 3 4 5 6 7 8 9))
a=${names[0]} b=${names[1]} last=${names[10]}
export LC_ALL=C
from=$(date -d '+42 days' +%F)
to=$(date -d '+45 days' +%F)
none='No one is free for these dates. Try other dates or fewer filters.'
money() { python3 -c 'import sys; print("€{:,.2f}".format(int(sys.argv[1]) / 100))' "$1"; }

cleanup() {
  local name
  fault.sh stop
  for name in "${names[@]}"; do yacht.sh delete "$name" > /dev/null || true; done
}

yacht.sh create "$a" --images 1 --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" > /dev/null
for name in "${names[@]:1}"; do yacht.sh create "$name" --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" > /dev/null; done
id_a=$(db.sh "select id from skp_yacht where name = '$a'")
db.sh "update skp_yacht set main_image = '$(api.sh GET "/api/product/yachts/$id_a" | jq -er '.images[0].medium')' where id = $id_a" > /dev/null
search=$(api.sh GET "/api/search/yachts?from=$from&to=$to&page=0")
echo "$search" > "$EVIDENCE/yacht-search.json"
jq -e '.page.totalElements == 11 and .page.totalPages == 2' <<< "$search" > /dev/null
total=$(money "$(jq -er --arg a "$a" '.content[] | select(.name == $a) | .offer.total' <<< "$search")")

step "Open results" "Search yachts for three nights; the first card shows its photo, name and total, the second the placeholder photo, and the search asked for page 0."
app.sh reset
ui.sh tap 'desc=Yachts'
ui.sh tap 'desc=Check-in'
fault.sh start
dates.sh "$from" "$to"
ui.sh tap 'desc=Done'
ui.sh scroll "text=$total" > /dev/null
ui.sh wait "text=$a" "text=$total" 'text=total' > /dev/null
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh shot "$EVIDENCE/yacht-card.png"
ui.sh scroll "desc=$b" > /dev/null
ui.sh shot "$EVIDENCE/placeholder-card.png"

step "Pull to refresh" "Scroll back to the top and pull the list down; the first page is fetched again."
ui.sh scroll 'desc=Yachts' 8 up > /dev/null
fault.sh start
ui.sh swipe 'desc=Yachts' down
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null

step "Show error" "With the next yacht search failing, search Where for Alimos Marina and choose it; Something went wrong and Try again show in place of the results."
fault.sh start GET /api/search/yachts 500
ui.sh tap 'desc=Where'
ui.sh type 'desc=Search islands, regions and marinas' Alimos
ui.sh tap 'desc=Alimos Marina, Athens, Attica, Greece'
ui.sh wait 'text=Something went wrong. Please try again.' 'text=Try again' > /dev/null
ui.sh shot "$EVIDENCE/search-error.png"

step "Retry to empty" "Tap Try again; the search now succeeds and, with only the Nausys stub's yachts at Alimos Marina, none free on these dates, says no one is free."
ui.sh tap 'text=Try again'
ui.sh wait "text=$none" > /dev/null
ui.sh gone 'text=Something went wrong. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/search-empty.png"

step "Next page" "Choose Anywhere, set two guests (Fewer guests stops at one), and scroll to the end while page 1 fails once; Try again loads the eleventh yacht from page 1."
ui.sh tap 'desc=Where'
ui.sh tap 'desc=Anywhere'
test "$(ui.sh enabled 'desc=Fewer guests')" = false
ui.sh tap 'desc=More guests'
ui.sh tap 'desc=More guests'
ui.sh tap 'desc=Fewer guests'
ui.sh wait 'desc=2 guests' > /dev/null
fault.sh start GET "/api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&page=1" 500
ui.sh fling 8
ui.sh wait 'text=Something went wrong. Please try again.' > /dev/null
ui.sh scroll 'text=Try again' 4 > /dev/null
ui.sh tap 'text=Try again'
ui.sh scroll "desc=$last" 10 > /dev/null
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&page=1 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh shot "$EVIDENCE/next-page.png"

step "Open a yacht" "Tap the last card; its profile opens with the search's dates in the price bar and two guests."
ui.sh tap "desc=$last"
ui.sh wait "text=$last" "text=$(date -d "$from" '+%-d %b') – $(date -d "$to" '+%-d %b')" > /dev/null
ui.sh fling 3
ui.sh scroll 'desc=2 guests' 6 > /dev/null
