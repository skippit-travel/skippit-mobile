# A skipper who departs from a whole region is found in Explore at a marina an admin adds to that region later.
# deadline: 240
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/index.tsx src/components/search/place-search-sheet.tsx src/components/product/product-screen.tsx src/hooks/use-place-search.ts
# covers: /, /profiles/[id]
# expects: a marina added under a region a skipper departs from is offered by Where at once, and choosing it lists that skipper (index.tsx: ExploreScreen; place-search-sheet.tsx: PlaceSearchSheet) -> Find at the new marina
# expects: the profile opened from that search has the new marina as its only departure inside the searched place (product-screen.tsx: ProductScreen; use-place-search.ts: useDepartures) -> Find at the new marina

s=verify-search-new-place
admin=$s-admin@example.com
marina=$s-marina-$((EPOCHSECONDS % 100000))
attica=$(place.sh ref Attica)
from=$(date -d '+40 days' +%F)
to=$(date -d '+43 days' +%F)

cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
  db.sh "delete from skp_place where kind = 'DEPARTURE_POINT' and name->>'textEN' like '$s-marina-%'" > /dev/null || true
}

step "Add a marina to a covered region" "A skipper departs from Attica as a whole; an admin then adds a new marina directly under Attica; the skipper's departures include it at once."
cleanup
account.sh create "$admin" admin Verify Admin > /dev/null
id=$(skipper.sh create "$s" --area Attica | jq -er .skipperId)
point=$(api.sh --as "$admin" POST /api/admin/places "$(jq -nc --arg n "$marina" --arg p "$attica" '{status: "ACTIVE", kind: "DEPARTURE_POINT", parent: $p, nameTranslations: {textEN: $n}, aliases: []}')" | jq -er .ref)
api.sh GET "/api/product/crew/$id/departures" | tee "$EVIDENCE/departures.json" | jq -e --arg r "$point" 'any(.ref == $r)' > /dev/null
name=$(api.sh GET "/api/search/crew?from=$from&to=$to&place=${point/:/%3A}&types=SKIPPER" | tee "$EVIDENCE/search.json" | jq -er --argjson id "$id" '.content[] | select(.id == $id) | .name')

step "Find at the new marina" "In Explore, pick dates the skipper is free, search Where for the new marina and choose it; the crew search asks for its ref and lists the skipper, whose profile shows the new marina as departure."
fault.sh start
app.sh reset
maestro.sh flow find-at-the-new-marina <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit search'
EOF
dates.sh "$from" "$to"
maestro.sh flow find-at-the-new-marina-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Where'
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: '$marina'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '$marina, Attica, Greece'
- tapOn:
    text: 'Show results'
EOF
wait_for 10 grep -q "GET /api/search/crew?sort=insertedAt%3AASC&from=$from&to=$to&place=${point/:/%3A}&types=SKIPPER&page=0 -> 200" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow find-at-the-new-marina-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$name'
    direction: DOWN
    timeout: 20000
- takeScreenshot: results
- tapOn:
    text: '$name'
- extendedWaitUntil:
    visible:
      text: 'Navigate up'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '$marina, Attica'
    direction: DOWN
    timeout: 20000
- takeScreenshot: profile-new-marina
EOF
mv "$VERIFY_DIR/results.png" "$EVIDENCE/results.png"
mv "$VERIFY_DIR/profile-new-marina.png" "$EVIDENCE/profile-new-marina.png"
