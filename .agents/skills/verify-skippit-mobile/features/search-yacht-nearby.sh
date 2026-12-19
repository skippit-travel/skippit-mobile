# Choose an available trip or browse yachts without dates when a search has no matches.
# deadline: 330
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/index.tsx src/actions/paths.ts src/utils/shapes/api-types.d.ts src/i18n/lang/i18n.en.ts
# covers: /
# expects: an empty dated search offers other available dates and browsing without dates, each keeping the departure (index.tsx: ExploreScreen, chooseDates) -> Nearby dates

a=verify-search-yacht-nearby-trip
export LC_ALL=C
cleanup() { yacht.sh delete "$a" > /dev/null; }
yacht.sh create "$a" --from "$(date -d '+40 days' +%F)" --to "$(date -d '+55 days' +%F)" > /dev/null

step "Nearby dates" "Search just before Olympic Marina has a yacht. Tap a suggested trip and find the yacht, then browse the same marina without dates."
app.sh reset
maestro.sh flow nearby-dates <<EOF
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
- tapOn:
    text: 'Where'
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: 'Olympic'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Olympic Marina, Lavrio, Attica, Greece'
- tapOn:
    text: 'Show results'
EOF
early=$(date -d '+30 days' +%F)
end=$(date -d '+33 days' +%F)
early_search() {
  maestro.sh flow nearby-dates-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit search'
EOF
  dates.sh "$early" "$end"
  maestro.sh flow nearby-dates-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show results'
- extendedWaitUntil:
    visible:
      text: 'Available on nearby dates'
    timeout: 20000
EOF
}
early_search
suggested="$(date -d '+40 days' '+%a, %-d %b %Y') – $(date -d '+43 days' '+%a, %-d %b %Y')"
maestro.sh flow nearby-dates-4 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$suggested'
    direction: DOWN
    timeout: 20000
- takeScreenshot: nearby
- tapOn:
    text: '$suggested'
- extendedWaitUntil:
    visible:
      text: '$a'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'trip total'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina'
    timeout: 20000
EOF
mv "$VERIFY_DIR/nearby.png" "$EVIDENCE/nearby.png"
early_search
maestro.sh flow nearby-dates-5 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Browse without dates'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Browse without dates'
- extendedWaitUntil:
    visible:
      text: '$a'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'per week'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina'
    timeout: 20000
EOF
