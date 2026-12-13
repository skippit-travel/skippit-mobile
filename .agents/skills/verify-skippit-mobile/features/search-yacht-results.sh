# See yacht results for dates on Explore: cards with photo, name, boat type, guests, departure and trip total, refresh and errors.
# touches: src/app/(tabs)/index.tsx src/components/search/result-card.tsx src/hooks/use-search-results.ts src/utils/money.ts src/actions/swr-config.ts
# covers: /
# expects: a yacht card shows its main photo, its name, its boat type, guests and departure, and the trip total for the dates in euros (index.tsx: ExploreScreen, result-card.tsx: ResultCard, money.ts: offerInEuros) -> Open results
# expects: a yacht without a main photo shows the placeholder (result-card.tsx: ResultCard) -> Open results
# expects: the first request asks for page 0 (use-search-results.ts: useSearchResults) -> Open results
# expects: pulling the list down fetches the results again (use-search-results.ts: refresh) -> Pull to refresh
# expects: a failed search shows Something went wrong and Try again in place of the results (index.tsx: ExploreScreen) -> Show error
# expects: Try again searches again and shows the yachts leaving from the place (index.tsx: ExploreScreen, use-search-results.ts: retry) -> Retry

prefix=verify-search-yacht-results
names=("$prefix-a" "$prefix-b")
a=${names[0]} b=${names[1]}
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
details=$(jq -er --arg a "$a" '.content[] | select(.name == $a) | [.category.name, "\(.maxPersons) guests", (.departures | map(.name) | join(", "))] | join(" · ")' <<< "$search")

step "Open results" "Search yachts for three nights; the first card shows its photo, name, boat type, guests, departure and trip total, the second the placeholder photo, and the search asked for page 0 with one guest."
app.sh reset
ui.sh tap 'desc=Yachts'
ui.sh tap 'desc=Check-in'
fault.sh start
dates.sh "$from" "$to"
ui.sh tap 'desc=Done'
ui.sh scroll "desc=$a" > /dev/null
ui.sh scroll "text=$details" 2 > /dev/null
ui.sh wait "text=$a" "text=$total" 'text=trip total' "text=$details" > /dev/null
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=1&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh shot "$EVIDENCE/yacht-card.png"
ui.sh scroll "desc=$b" > /dev/null
ui.sh shot "$EVIDENCE/placeholder-card.png"

step "Pull to refresh" "Scroll back to the top and pull the list down; the first page is fetched again."
ui.sh scroll 'desc=Yachts' 14 up > /dev/null
fault.sh start
ui.sh swipe 'desc=Yachts' down
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=1&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null

step "Show error" "With the next yacht search failing, search Where for Kos Marina and choose it; Something went wrong and Try again show in place of the results."
fault.sh start GET /api/search/yachts 500
ui.sh tap 'desc=Where'
ui.sh type 'desc=Search islands, regions and marinas' Kos
ui.sh tap 'desc=Kos Marina, Kos, Dodecanese, Greece'
ui.sh wait 'text=Something went wrong. Please try again.' 'text=Try again' > /dev/null
ui.sh shot "$EVIDENCE/search-error.png"

step "Retry" "Tap Try again; the search now succeeds and shows the Nausys stub's yacht at Kos Marina, without the run's yachts at Olympic Marina."
ui.sh tap 'text=Try again'
ui.sh wait 'desc=Stub Kos' > /dev/null
ui.sh gone 'text=Something went wrong. Please try again.' > /dev/null
ui.sh gone "desc=$a" > /dev/null
ui.sh shot "$EVIDENCE/search-retried.png"
