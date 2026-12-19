# List your own yacht: start a draft from Profile with List your yacht and fill its details, photos, departure and calendar.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/(tabs)/profile.tsx src/hooks/use-create-yacht.ts src/hooks/use-owner-action.ts src/app/business/(tabs)/listings.tsx src/components/general/paged-list.tsx src/components/business/yachts/owner-yachts.tsx src/components/business/yachts/yacht-card.tsx src/components/business/yachts/yacht-badges.tsx src/components/business/yachts/yacht-screen.tsx
# touches: src/app/business/yachts/[id]/index.tsx src/app/business/yachts/[id]/details.tsx src/app/business/yachts/[id]/photos.tsx src/app/business/yachts/[id]/departures.tsx src/app/business/yachts/[id]/calendar.tsx src/app/business/yachts/[id]/preview.tsx src/components/product/yacht-profile.tsx src/hooks/use-yacht-trip.ts src/actions/paths.ts src/actions/refresh.ts src/i18n/lang/i18n.en.ts
# covers: /profile, /business/yachts/[id], /business/yachts/[id]/details, /business/yachts/[id]/photos, /business/yachts/[id]/departures, /business/yachts/[id]/calendar, /business/yachts/[id]/preview, /business/listings
# expects: a signed-in user without a business listing chooses List your yacht on Profile, which gives them the business role and opens a new draft showing the status Draft and what it still misses (profile.tsx: ProfileScreen; use-create-yacht.ts: useCreateYacht; index.tsx: Overview, OwnerYachtScreen; yacht-screen.tsx: YachtScreen) -> List your yacht
# expects: Listings shows the owner's yachts with their status above the crew listings (owner-yachts.tsx: OwnerYachts; yacht-card.tsx: YachtCard; paged-list.tsx: PagedList) -> List your yacht
# expects: Save refuses a draft without its name, category, builder and model, and then stores the name, category, builder, model, guests, cabins and description (details.tsx: Details, onSave, missingOf) -> Save details
# expects: photos upload from the library, Move later and Move earlier reorder them, Delete photo removes one, and the backend keeps that order (photos.tsx: Photos, move, remove) -> Add photos
# expects: a departure from a marina chosen by search with its check-in days is added, a wrong time is refused, and the departure is stored (departures.tsx: Departures, onAdd, toDto) -> Add a departure
# expects: a rate for a chosen range, blocked dates and the trip length are stored and listed, and blocked dates can be unblocked (calendar.tsx: Calendar, onRate, onBlock) -> Set the calendar
# expects: a backend refusal shows its reason on the screen (use-owner-action.ts: useOwnerAction) -> Set the calendar
# expects: Preview listing shows the unpublished draft as guests will see it, with a preview note (index.tsx: Overview; preview.tsx: OwnerYachtPreviewScreen; yacht-profile.tsx: YachtProfile; use-yacht-trip.ts: useYachtTrip) -> Preview
# deadline: 1000

s=verify-business-yacht-editor
owner=$s-${EPOCHSECONDS: -5}@example.com
yacht() { api.sh --as "$owner" GET "/api/business/listings/yachts/$yid"; }
cleanup() {
  photo.sh remove
  db.sh "update skp_product set status = 'DELETED' where user_fk = (select id from skp_user where email = '$owner')" > /dev/null || true
}
account.sh create "$owner" user Verify Owner > /dev/null

step "List your yacht" "Log in as a user with no business listing and choose List your yacht on Profile; a new draft opens with the status Draft and what it still misses, and Listings shows it."
app.sh reset
maestro.sh flow list-your-yacht <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- tapOn:
    text: 'Log in'
- tapOn:
    text: 'Email'
- eraseText: 50
- inputText: '$owner'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Password'
- eraseText: 50
- inputText: '$PASSWORD'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Log in'
- tapOn:
    text: 'List your yacht'
- extendedWaitUntil:
    visible:
      text: 'Unnamed yacht'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Draft'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Still missing: name, category, guests, description, photos, departures, rates'
    timeout: 20000
EOF
yid=$(api.sh --as "$owner" GET /api/business/listings/yachts | jq -er '.[0].id')
yacht | jq -e '.status == "DRAFT" and .review.state == "DRAFT"' > /dev/null
maestro.sh flow list-your-yacht-2 <<EOF
- takeScreenshot: draft
EOF
mv "$VERIFY_DIR/draft.png" "$EVIDENCE/draft.png"
app.sh open business/listings
maestro.sh flow list-your-yacht-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Unnamed yacht'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Draft'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Crew'
    timeout: 20000
EOF

step "Save details" "Open Details and choose Save with every field empty, which asks for the name; fill the name, category Sailing yacht, builder, model, 6 guests, 3 cabins and an English description and save; the overview shows them and the backend stores them."
app.sh open "business/yachts/$yid"
maestro.sh flow save-details <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '^Details.*'
- scrollUntilVisible:
    element:
      text: 'Save'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Save'
- scrollUntilVisible:
    element:
      text: 'Name'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Fill this in'
    timeout: 20000
- tapOn:
    text: 'Name'
- eraseText: 50
- inputText: 'Verify Meltemi'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '^Category.*'
- tapOn:
    text: 'Sailing yacht'
- tapOn:
    text: 'Builder'
- eraseText: 50
- inputText: 'Verify Yards'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Model'
- eraseText: 50
- inputText: 'Verify 38'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Guests'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Guests'
- eraseText: 50
- inputText: '6'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Cabins'
- eraseText: 50
- inputText: '3'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Description in English'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Description in English'
- eraseText: 50
- inputText: 'A calm boat for a week in the Cyclades.'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Save'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Verify Meltemi'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Details, Sailing yacht.*'
    timeout: 20000
EOF
yacht | jq -e '.name == "Verify Meltemi" and .builder == "Verify Yards" and .model == "Verify 38" and .maxPersons == 6 and .cabins == 3 and .descriptionEn == "A calm boat for a week in the Cyclades."' > /dev/null

step "Add photos" "Open Photos and add the library photo twice; Move later on the first and Move earlier on the second swap them each time, and Delete photo 2 leaves the photo uploaded second."
photo.sh add
maestro.sh flow add-photos <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '^Photos.*'
- tapOn:
    text: 'Choose a photo: Add a photo'
- tapOn:
    text: '^Photo taken on.*'
- extendedWaitUntil:
    visible:
      text: 'Photo 1'
    timeout: 20000
- tapOn:
    text: 'Choose a photo: Add a photo'
- tapOn:
    text: '^Photo taken on.*'
- extendedWaitUntil:
    visible:
      text: 'Photo 2'
    timeout: 20000
EOF
first=$(yacht | jq -er '.photos[0].id')
second=$(yacht | jq -er '.photos[1].id')
order_is() { test "$(yacht | jq -c '[.photos[].id]')" = "[$1,$2]"; }
maestro.sh flow add-photos-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Move later'
    index: 0
EOF
wait_for 15 order_is "$second" "$first"
maestro.sh flow add-photos-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Move earlier'
    index: 1
EOF
wait_for 15 order_is "$first" "$second"
maestro.sh flow add-photos-4 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Move later'
    index: 0
EOF
wait_for 15 order_is "$second" "$first"
maestro.sh flow add-photos-5 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete photo 2'
- extendedWaitUntil:
    notVisible:
      text: 'Photo 2'
    timeout: 20000
EOF
test "$(yacht | jq -c '[.photos[].id]')" = "[$second]"
maestro.sh flow add-photos-6 <<EOF
- takeScreenshot: photos
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Navigate up'
EOF
mv "$VERIFY_DIR/photos.png" "$EVIDENCE/photos.png"

step "Add a departure" "Open Departures, choose Olympic Marina by search and Saturday as the check-in day, enter a wrong check-in time, which is refused, then 17:00, and add the departure; it is listed and stored."
maestro.sh flow add-a-departure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '^Departures.*'
- tapOn:
    text: '^Departure point.*'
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
    text: '^Olympic Marina.*'
- extendedWaitUntil:
    visible:
      text: 'Departure point, Olympic Marina'
    timeout: 20000
- tapOn:
    text: '^Check-in days.*'
- tapOn:
    text: 'Saturday'
- tapOn:
    text: 'Done'
- tapOn:
    text: 'Check-in time'
- eraseText: 50
- inputText: '25:00'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Enter a time like 17:00'
    direction: DOWN
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Check-in time'
- eraseText: 50
- inputText: '17:00'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Minimum nights'
- eraseText: 50
- inputText: '7'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Add departure'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Add departure'
- scrollUntilVisible:
    element:
      text: 'Olympic Marina'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'in Saturday, out Saturday, at least 7 nights'
    timeout: 20000
EOF
yacht | jq -e '.schedules | length == 1 and .[0].departure.name == "Olympic Marina" and .[0].checkInDays == ["SATURDAY"] and .[0].checkInTime == "17:00:00" and .[0].minNights == 7' > /dev/null
maestro.sh flow add-a-departure-2 <<EOF
- takeScreenshot: departure
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Navigate up'
EOF
mv "$VERIFY_DIR/departure.png" "$EVIDENCE/departure.png"

step "Set the calendar" "Open Calendar, choose 5 to 26 June 2027 and set 250 EUR a night; choose 12 to 19 June and block them, then unblock them; a minimum trip of 9 days and a maximum of 8 are refused with the backend's reason, then 7 and 14 are saved."
maestro.sh flow set-the-calendar <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '^Calendar, .*'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: '^Calendar, .*'
EOF
dates.sh 2027-06-05 2027-06-26
maestro.sh flow set-the-calendar-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Price per night \\(EUR\\)'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Price per night \\(EUR\\)'
- eraseText: 50
- inputText: '250'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Set rate'
- scrollUntilVisible:
    element:
      text: '5 Jun 2027 – 26 Jun 2027: €250\\.00'
    direction: DOWN
    timeout: 20000
EOF
yacht | jq -e '.rates == [{"from":"2027-06-05","to":"2027-06-26","amount":25000}]' > /dev/null
maestro.sh flow set-the-calendar-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Next month'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Saturday, June 12, 2027.*'
- tapOn:
    text: 'Saturday, June 19, 2027.*'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Block dates'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Block dates'
- scrollUntilVisible:
    element:
      text: '12 Jun 2027 – 19 Jun 2027'
    direction: DOWN
    timeout: 20000
EOF
yacht | jq -e '.blocks | length == 1 and .[0].from == "2027-06-12" and .[0].to == "2027-06-19"' > /dev/null
maestro.sh flow set-the-calendar-5 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Unblock from 12 Jun 2027'
- scrollUntilVisible:
    element:
      text: 'No blocked dates\\.'
    direction: DOWN
    timeout: 20000
EOF
yacht | jq -e '.blocks == []' > /dev/null
maestro.sh flow set-the-calendar-6 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Save: Trip length'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Shortest trip \\(days\\)'
- eraseText: 50
- inputText: '9'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Longest trip \\(days\\)'
- eraseText: 50
- inputText: '8'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save: Trip length'
- scrollUntilVisible:
    element:
      text: 'The shortest trip is longer than the longest'
    direction: UP
    timeout: 20000
EOF
yacht | jq -e '.minDays == null' > /dev/null
maestro.sh flow set-the-calendar-7 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Save: Trip length'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Shortest trip \\(days\\)'
- eraseText: 50
- inputText: '7'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Longest trip \\(days\\)'
- eraseText: 50
- inputText: '14'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save: Trip length'
EOF
wait_for 15 sh -c "api.sh --as '$owner' GET /api/business/listings/yachts/$yid | jq -e '.minDays == 7 and .maxDays == 14' > /dev/null"
maestro.sh flow set-the-calendar-8 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Navigate up'
- extendedWaitUntil:
    notVisible:
      text: '^Still missing.*'
    timeout: 20000
- takeScreenshot: overview
EOF
mv "$VERIFY_DIR/overview.png" "$EVIDENCE/overview.png"

step "Preview" "Choose Preview listing on the overview of the draft: the yacht shows as guests will see it, with a preview note, its name, Olympic Marina and the Saturday check-in."
maestro.sh flow preview <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Preview listing'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Preview listing'
- extendedWaitUntil:
    visible:
      text: 'Preview: this is how guests see your listing\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Verify Meltemi'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Olympic Marina.*'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Saturday'
    direction: DOWN
    timeout: 20000
- takeScreenshot: preview
EOF
mv "$VERIFY_DIR/preview.png" "$EVIDENCE/preview.png"
