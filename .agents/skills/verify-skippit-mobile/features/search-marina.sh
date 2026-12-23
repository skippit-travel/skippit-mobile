# Narrow the yacht search on Explore to a place found by typing its name: a region covers every marina inside it.
# deadline: 450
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
maestro.sh flow open-yachts <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Yachts'
EOF
wait_for 30 grep -q 'GET /api/search/yachts?sort=insertedAt%3AASC&guests=1&page=0 -> 200' "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow open-yachts-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$a'
    direction: DOWN
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- scrollUntilVisible:
    element:
      text: '$b'
    direction: DOWN
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
EOF

step "Search places" "Open Where; it offers Anywhere and Attica with its country, zzz shows No place matches, and att leaves Attica without Anywhere."
maestro.sh flow search-places <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Edit search'
    direction: UP
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- tapOn:
    text: 'Edit search'
- tapOn:
    text: 'Where'
- extendedWaitUntil:
    visible:
      text: 'Search islands, regions and marinas'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- extendedWaitUntil:
    visible:
      text: 'Anywhere'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- extendedWaitUntil:
    visible:
      text: 'Attica, Greece'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: 'zzz'
- extendedWaitUntil:
    visible:
      text: 'No place matches'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- extendedWaitUntil:
    notVisible:
      text: 'Attica, Greece'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: 'att'
- extendedWaitUntil:
    visible:
      text: 'Attica, Greece'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- extendedWaitUntil:
    notVisible:
      text: 'Anywhere'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- takeScreenshot: where-sheet
EOF
mv "$VERIFY_DIR/where-sheet.png" "$EVIDENCE/where-sheet.png"

step "Filter by region" "Choose Attica; the sheet closes, Where shows Attica, and the search sends its place ref, which only the yacht at Olympic Marina matches."
fault.sh start
maestro.sh flow filter-by-region <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Attica, Greece'
- extendedWaitUntil:
    notVisible:
      text: 'Search islands, regions and marinas'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- tapOn:
    text: 'Show results'
- extendedWaitUntil:
    visible:
      text: 'Attica'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- scrollUntilVisible:
    element:
      text: '$a'
    direction: DOWN
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
EOF
wait_for 30 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&place=${attica/:/%3A}&guests=1&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
api.sh GET "/api/search/yachts?sort=insertedAt:ASC&place=$attica&page=0" | tee "$EVIDENCE/attica.json" | jq -e --arg a "$a" '[.content[].name | select(startswith("verify-search-marina-"))] == [$a]' > /dev/null
maestro.sh flow filter-by-region-2 <<EOF
- takeScreenshot: attica-results
EOF
mv "$VERIFY_DIR/attica-results.png" "$EVIDENCE/attica-results.png"

step "Anywhere" "Open Where and choose Anywhere; Where shows its placeholder again, the search sends no place and the other yacht is back."
maestro.sh flow anywhere <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Edit search'
    direction: UP
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- tapOn:
    text: 'Edit search'
- tapOn:
    text: 'Where'
- extendedWaitUntil:
    visible:
      text: 'Anywhere'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
EOF
fault.sh start
maestro.sh flow anywhere-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Anywhere'
- extendedWaitUntil:
    notVisible:
      text: 'Search islands, regions and marinas'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- tapOn:
    text: 'Show results'
- extendedWaitUntil:
    notVisible:
      text: 'Show results'
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
- scrollUntilVisible:
    element:
      text: 'Anywhere'
    direction: UP
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
EOF
wait_for 30 grep -q 'GET /api/search/yachts?sort=insertedAt%3AASC&guests=1&page=0 -> 200' "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow anywhere-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$b'
    direction: DOWN
    timeout: 60000 # slow: the software-GPU emulator draws and answers late beside other environments
EOF
test "$(grep -c 'place=' "$VERIFY_RUN_DIR/fault-proxy.log" || true)" = 0
