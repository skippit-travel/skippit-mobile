# Narrow the yacht search on Explore to a departure marina found by typing its name.
# touches: src/app/(tabs)/index.tsx src/components/search/location-sheet.tsx src/hooks/use-search-options.ts src/utils/search.ts
# covers: /
# expects: Where lists Any marina and the backend's marinas, filtered by the search text, with No marina matches when none fits (location-sheet.tsx: LocationList, use-search-options.ts: useSearchOptions) -> Search marinas
# expects: choosing a marina closes the sheet, shows it in Where and sends its code as locations (index.tsx: ExploreScreen, search.ts: searchQuery) -> Filter by marina
# expects: Any marina clears the marina and the search sends no locations (location-sheet.tsx: LocationList, search.ts: searchQuery) -> Any marina
# expects: without dates the search asks who is free today (index.tsx: ExploreScreen, search.ts: searchQuery) -> Open yachts

a=verify-search-marina-a
b=verify-search-marina-b
window=(--from "$(date -d yesterday +%F)" --to "$(date -d '+20 days' +%F)")

cleanup() {
  yacht.sh delete "$a" > /dev/null || true
  yacht.sh delete "$b" > /dev/null || true
}

yacht.sh create "$a" --location "${window[@]}" > /dev/null
yacht.sh create "$b" "${window[@]}" > /dev/null

step "Open yachts" "Open Explore and choose Yachts; with no dates the search sends no from or to, and both yachts free today show."
app.sh reset
fault.sh start
ui.sh tap 'desc=Yachts'
ui.sh scroll "desc=$a" > /dev/null
ui.sh scroll "desc=$b" > /dev/null
wait_for 10 grep -q 'GET /api/search/yachts?sort=insertedAt%3AASC&page=0 -> 200' "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null

step "Search marinas" "Open Where; it lists Any marina and Lavrio, zzz shows No marina matches, and lav leaves Lavrio alone."
ui.sh scroll 'desc=Where' 8 up > /dev/null
ui.sh tap 'desc=Where'
ui.sh wait 'desc=Search marinas' 'desc=Any marina' 'desc=Lavrio' > /dev/null
ui.sh type 'desc=Search marinas' zzz
ui.sh wait 'text=No marina matches' > /dev/null
ui.sh gone 'desc=Lavrio' > /dev/null
ui.sh type 'desc=Search marinas' lav
ui.sh wait 'desc=Lavrio' > /dev/null
ui.sh gone 'desc=Any marina' > /dev/null
ui.sh shot "$EVIDENCE/where-sheet.png"

step "Filter by marina" "Choose Lavrio; the sheet closes, Where shows Lavrio, and the search sends locations=LAV, which only the yacht in Lavrio matches."
fault.sh start
ui.sh tap 'desc=Lavrio'
ui.sh gone 'desc=Search marinas' > /dev/null
ui.sh wait 'text=Lavrio' > /dev/null
ui.sh scroll "desc=$a" > /dev/null
wait_for 10 grep -q 'GET /api/search/yachts?sort=insertedAt%3AASC&locations=LAV&page=0 -> 200' "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
api.sh GET '/api/search/yachts?sort=insertedAt:ASC&locations=LAV&page=0' | tee "$EVIDENCE/lavrio.json" | jq -e --arg a "$a" '[.content[].name] == [$a]' > /dev/null
ui.sh shot "$EVIDENCE/lavrio-results.png"

step "Any marina" "Open Where and choose Any marina; Where shows its placeholder again, the search sends no locations and the other yacht is back."
fault.sh start
ui.sh scroll 'desc=Where' 8 up > /dev/null
ui.sh tap 'desc=Where'
ui.sh tap 'desc=Any marina'
ui.sh wait 'text=Choose a departure marina' > /dev/null
ui.sh scroll "desc=$b" > /dev/null
test "$(grep -c 'locations=' "$VERIFY_RUN_DIR/fault-proxy.log" || true)" = 0
