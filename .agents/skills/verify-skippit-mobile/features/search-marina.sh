# Narrow the yacht search on Explore to a place found by typing its name: a region covers every marina inside it.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/index.tsx src/components/search/place-sheet.tsx src/components/search/place-search-sheet.tsx src/hooks/use-place-search.ts src/utils/search.ts src/utils/place.ts src/utils/shapes/place-def.ts
# covers: /
# expects: Where searches the places with yachts, each with its parent places, offers Anywhere while the search is empty, and says No place matches when none fits (place-sheet.tsx: PlaceList; place-search-sheet.tsx: PlaceSearchSheet; use-place-search.ts: usePlaceSearch) -> Search places
# expects: choosing a region shows it in Where and Show results sends its ref as place, which finds the yachts at marinas inside it only (index.tsx: ExploreScreen, search.ts: searchQuery) -> Filter by region
# expects: Anywhere clears the place and the search sends no place (place-sheet.tsx: PlaceList, search.ts: searchQuery) -> Anywhere
# expects: without dates the search leaves the dates open (index.tsx: ExploreScreen, search.ts: searchQuery) -> Open yachts

a=verify-search-marina-a
b=verify-search-marina-b
window=(--from "$(date -d yesterday +%F)" --to "$(date -d '+20 days' +%F)")
attica=$(place.sh ref Attica)

cleanup() {
  yacht.sh delete "$a" > /dev/null || true
  yacht.sh delete "$b" > /dev/null || true
}

yacht.sh create "$a" "${window[@]}" > /dev/null
yacht.sh create "$b" --departure 'Kos Marina' "${window[@]}" > /dev/null

step "Open yachts" "Open Explore and choose Yachts; with no dates the search sends no from or to, and both yachts free today show."
app.sh reset
fault.sh start
ui.sh tap 'desc=Yachts'
wait_for 10 grep -q 'GET /api/search/yachts?sort=insertedAt%3AASC&guests=1&page=0 -> 200' "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh scroll "desc=$a" 16 > /dev/null
ui.sh scroll "desc=$b" 16 > /dev/null

step "Search places" "Open Where; it offers Anywhere and Attica with its country, zzz shows No place matches, and att leaves Attica without Anywhere."
ui.sh scroll 'desc=Edit search' 16 up > /dev/null
ui.sh tap 'desc=Edit search'
ui.sh tap 'desc=Where'
ui.sh wait 'desc=Search islands, regions and marinas' 'desc=Anywhere' 'desc=Attica, Greece' > /dev/null
ui.sh type 'desc=Search islands, regions and marinas' zzz
ui.sh wait 'text=No place matches' > /dev/null
ui.sh gone 'desc=Attica, Greece' > /dev/null
ui.sh type 'desc=Search islands, regions and marinas' att
ui.sh wait 'desc=Attica, Greece' > /dev/null
ui.sh gone 'desc=Anywhere' > /dev/null
ui.sh shot "$EVIDENCE/where-sheet.png"

step "Filter by region" "Choose Attica; the sheet closes, Where shows Attica, and the search sends its place ref, which only the yacht at Olympic Marina matches."
fault.sh start
ui.sh tap 'desc=Attica, Greece'
ui.sh gone 'desc=Search islands, regions and marinas' > /dev/null
ui.sh tap 'desc=Show results'
ui.sh wait 'text=Attica' > /dev/null
ui.sh scroll "desc=$a" 16 > /dev/null
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&place=${attica/:/%3A}&guests=1&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
api.sh GET "/api/search/yachts?sort=insertedAt:ASC&place=$attica&page=0" | tee "$EVIDENCE/attica.json" | jq -e --arg a "$a" '[.content[].name | select(startswith("verify-search-marina-"))] == [$a]' > /dev/null
ui.sh shot "$EVIDENCE/attica-results.png"

step "Anywhere" "Open Where and choose Anywhere; Where shows its placeholder again, the search sends no place and the other yacht is back."
ui.sh scroll 'desc=Edit search' 16 up > /dev/null
ui.sh tap 'desc=Edit search'
ui.sh tap 'desc=Where'
ui.sh wait 'desc=Anywhere' > /dev/null
fault.sh start
ui.sh tap 'desc=Anywhere'
ui.sh tap 'desc=Show results'
ui.sh wait 'text=Anywhere' > /dev/null
wait_for 10 grep -q 'GET /api/search/yachts?sort=insertedAt%3AASC&guests=1&page=0 -> 200' "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh scroll "desc=$b" 16 > /dev/null
test "$(grep -c 'place=' "$VERIFY_RUN_DIR/fault-proxy.log" || true)" = 0
