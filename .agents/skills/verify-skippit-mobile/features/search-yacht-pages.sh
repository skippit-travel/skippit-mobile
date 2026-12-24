# Scroll yacht results on Explore past the first page, with a failed next page, and open a yacht at its departure with the search's dates and guests.
# deadline: 240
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
range="$(date -d "$from" '+%-d %b') – $(date -d "$to" '+%-d %b')"

cleanup() {
  local name
  fault.sh stop
  for name in "${names[@]}"; do yacht.sh delete "$name" > /dev/null || true; done
}

for name in "${names[@]}"; do yacht.sh create "$name" --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" > /dev/null; done
api.sh GET "/api/search/yachts?from=$from&to=$to&guests=2&page=0" | tee "$EVIDENCE/yacht-search.json" | jq -e '.page.totalElements >= 11 and .page.totalPages >= 2' > /dev/null

step "Next page" "Search yachts for three nights, set two guests (Fewer guests stops at one), and scroll to the end while page 1 fails once; Try again loads the eleventh yacht from page 1."
app.sh reset
maestro.sh flow next-page <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Yachts'
- tapOn:
    text: 'Edit search'
EOF
dates.sh "$from" "$to"
maestro.sh flow next-page-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Fewer guests'
      enabled: false
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'More guests'
- tapOn:
    text: 'More guests'
- tapOn:
    text: 'Fewer guests'
- extendedWaitUntil:
    visible:
      text: '2 guests'
    timeout: 20000
- tapOn:
    text: 'Show results'
EOF
fault.sh start GET "/api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=2&page=1" 500
maestro.sh flow next-page-3 <<EOF
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Something went wrong\\. Please try again\\.'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Try again'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Try again'
- scrollUntilVisible:
    element:
      text: '$last'
    direction: DOWN
    timeout: 20000
EOF
wait_for 10 grep -q "GET /api/search/yachts?sort=insertedAt%3AASC&from=$from&to=$to&guests=2&page=1 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow next-page-4 <<EOF
- takeScreenshot: next-page
EOF
mv "$VERIFY_DIR/next-page.png" "$EVIDENCE/next-page.png"

step "Open a yacht" "Tap the last card; its profile opens at Olympic Marina with the search's dates in the price bar and two guests."
maestro.sh flow open-a-yacht <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '$last'
- extendedWaitUntil:
    visible:
      text: 'Navigate up'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$last'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina, Lavrio, Attica, Greece'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$range'
    timeout: 20000
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- swipe:
    start: '50%,80%'
    end: '50%,15%'
    duration: 100
- scrollUntilVisible:
    element:
      text: '2 guests'
    direction: DOWN
    timeout: 20000
EOF
