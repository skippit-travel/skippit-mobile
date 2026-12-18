# Choose an available trip or browse yachts without dates when a search has no matches.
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
ui.sh tap 'desc=Yachts'
ui.sh tap 'desc=Edit search'
ui.sh tap 'desc=Where'
ui.sh type 'desc=Search islands, regions and marinas' Olympic
ui.sh tap 'desc=Olympic Marina, Lavrio, Attica, Greece'
ui.sh tap 'desc=Show results'
early=$(date -d '+30 days' +%F)
end=$(date -d '+33 days' +%F)
early_search() {
  ui.sh tap 'desc=Edit search'
  dates.sh "$early" "$end"
  ui.sh tap 'desc=Show results'
  ui.sh wait 'text=Available on nearby dates' > /dev/null
}
early_search
suggested="$(date -d '+40 days' '+%a, %-d %b %Y') – $(date -d '+43 days' '+%a, %-d %b %Y')"
ui.sh scroll "text=$suggested" > /dev/null
ui.sh shot "$EVIDENCE/nearby.png"
ui.sh tap "text=$suggested"
ui.sh wait "desc=$a" 'text=trip total' 'text=Olympic Marina' > /dev/null
early_search
ui.sh scroll 'text=Browse without dates' > /dev/null
ui.sh tap 'text=Browse without dates'
ui.sh wait "desc=$a" 'text=per week' 'text=Olympic Marina' > /dev/null
