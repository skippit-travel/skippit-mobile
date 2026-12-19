# Open a skipper's profile: photo, facts, bio, photos, languages, licences and qualifications, trips, CV and the departure the booking needs.
# alone: the emulator's screen and the app's data (one emulator per environment)
# deadline: 450
# touches: src/app/profiles/[id].tsx src/components/product/product-screen.tsx src/components/product/product-intro.tsx src/components/product/gallery.tsx src/actions/paths.ts src/components/search/place-sheet.tsx src/hooks/use-place-search.ts src/hooks/use-check-availability.ts src/utils/place.ts
# covers: /profiles/[id]
# expects: an unknown skipper says the listing could not be found (product-screen.tsx: ProductLoading) -> Unknown skipper
# expects: the profile shows the name and facts with the skipper type, New member and the member-since month (profiles/[id].tsx: SkipperProfileScreen) -> Open profile
# expects: the gallery pairs the portrait with a photo above the bio (profiles/[id].tsx: SkipperProfileScreen) -> Open profile
# expects: Speaks and Licences list the languages and boat types, Departs from the places the skipper departs from and Cruises around the places they sail, each with its parent place (profiles/[id].tsx: SkipperProfileScreen, profiles/[id].tsx: Detail) -> Open profile
# expects: Qualifications lists each qualification by title, with no Download CV without a CV (profiles/[id].tsx: SkipperProfileScreen) -> Open profile
# expects: a completed trip with a review shows the guest rating and description (profiles/[id].tsx: Reviews) -> Trips and CV
# expects: with a completed trip and a CV the facts count the trip and Download CV opens the file outside the app (profiles/[id].tsx: SkipperProfileScreen) -> Trips and CV
# expects: Request to book without a departure opens the list of the marinas the skipper departs from, each with its parent places, and with one chosen it opens the booking step, which asks to log in and then shows the dates, guests and departure (product-screen.tsx: ProductScreen, place-sheet.tsx: PlaceSheet, use-place-search.ts: useDepartures) -> Departure
# expects: when the departures fail to load, opening the departure list loads them again (product-screen.tsx: openDeparture, use-place-search.ts: useDepartures) -> Departure
# expects: a skipper who departs from one marina has it chosen as the departure, so Request to book opens the booking step at once (product-screen.tsx: ProductScreen) -> Single departure
# expects: after sending the request, Back from the payment step returns to the profile, which now shows the booked dates as Not available (use-check-availability.ts: refreshAvailability) -> Back to the listing

s=verify-profiles-skipper
owner=$s-owner@example.com
export LC_ALL=C
from=$(date -d '+40 days' +%F)
to=$(date -d '+43 days' +%F)
since=$(date +'%b %Y')

guest=$s-guest@example.com
one=$s-one

cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
  skipper.sh delete "$one" > /dev/null || true
}

account.sh create "$guest" user Verify Guest > /dev/null
id=$(skipper.sh create "$s" --area Attica --from "$(date -d '+39 days' +%F)" --to "$(date -d '+45 days' +%F)" | jq -er .skipperId)
profile=$(api.sh GET "/api/product/crew/$id" | tee "$EVIDENCE/profile.json")
name=$(jq -er .name <<< "$profile")
qualification=$(jq -er '.qualifications[0].qualification.title' <<< "$profile")

step "Unknown skipper" "Open a skipper link with an id no skipper has; the screen says the listing could not be found."
app.sh reset
app.sh open "profiles/999999999"
maestro.sh flow unknown-skipper <<EOF
- extendedWaitUntil:
    visible:
      text: 'We could not find this listing\\.'
    timeout: 20000
EOF

step "Open profile" "Open the new skipper; it shows the facts, bio, one photo, languages, licences, Departs from Attica, Cruises around the Cyclades and the qualification, with no Download CV."
app.sh open "profiles/$id"
maestro.sh flow open-profile <<EOF
- extendedWaitUntil:
    visible:
      text: '$name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Professional Skipper'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'New member'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Member since $since'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Open photo 1'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Open photo 2'
    timeout: 20000
- takeScreenshot: profile-top
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$s skipper bio: ten years sailing the Cyclades\\.'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Cyclades, Greece'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Where I sail'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Departs from'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Attica, Greece'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Cruises around'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Cyclades, Greece'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: '$qualification'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Qualifications'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Licences'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '.*Sailboat.*'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '.*Motorboat.*'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Speaks'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '.*English.*'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '.*Greek.*'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Download CV'
    timeout: 20000
- takeScreenshot: profile-details
EOF
mv "$VERIFY_DIR/profile-top.png" "$EVIDENCE/profile-top.png"
mv "$VERIFY_DIR/profile-details.png" "$EVIDENCE/profile-details.png"

step "Trips and CV" "After a completed trip and a CV are added, add a guest review and reopen the profile; it counts one trip, shows the review and Download CV opens the file outside the app."
booking=$(booking.sh create "$s" --offset 3)
db.sh "update skp_booking set book_status = 'APPROVED', payment_status = 'PAYMENT_CONFIRMED', date_from = current_date - 3, date_to = current_date - 2 where id = $(jq -er .bookingId <<< "$booking")" > /dev/null
api.sh --as "$(jq -er .clientEmail <<< "$booking")" POST /api/reviews "$(jq -nc --argjson crew "$id" --argjson booking "$(jq -er .bookingId <<< "$booking")" '{crew:{id:$crew},booking:{id:$booking},rating:4,description:"Verification guest review"}')" > /dev/null
cv=$(mktemp "$EVIDENCE/cv.XXXXXX.pdf")
printf '%%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\ntrailer<</Root 1 0 R>>\n%%%%EOF\n' > "$cv"
curl -fsS --max-time 30 -H "Authorization: Bearer $(account.sh token "$owner")" -H 'Accept: application/json' --form-string 'meta={}' -F uploadType=CV -F "owner=$id" -F "file=@$cv;type=application/pdf" "$API/api/media" > /dev/null
api.sh GET "/api/product/crew/$id" | jq -e '.completedTrips == 1 and (.cv.url | length > 0)' > /dev/null
app.sh restart
app.sh open "profiles/$id"
maestro.sh flow trips-and-cv <<EOF
- extendedWaitUntil:
    visible:
      text: '1 completed trip'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Member since $since'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Verification guest review'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '4 out of 5'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'From past guests'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Download CV'
    direction: UP
    timeout: 20000
- takeScreenshot: trips-cv
- tapOn:
    text: 'Download CV'
EOF
mv "$VERIFY_DIR/trips-cv.png" "$EVIDENCE/trips-cv.png"
wait_for 15 sh -c "adb shell dumpsys window | grep mCurrentFocus | grep -v gr.skippit.app" > /dev/null
maestro.sh flow trips-and-cv-2 <<EOF
- takeScreenshot: cv-opened
EOF
mv "$VERIFY_DIR/cv-opened.png" "$EVIDENCE/cv-opened.png"

step "Departure" "Open the skipper with dates while its departures fail to load and tap Request to book; the departure list loads them again and offers Alimos Marina and Olympic Marina with their places, and after Olympic Marina the booking step asks to log in, then shows the dates, two guests and Olympic Marina, Lavrio."
span="$(date -d "$from" '+%-d %b') – $(date -d "$to" '+%-d %b')"
fromday=$(date -d "$from" '+%a, %-d %b %Y')
endday=$(date -d "$to" '+%a, %-d %b %Y')
app.sh restart
fault.sh start GET "/api/product/crew/$id/departures" 500
app.sh open "profiles/$id?from=$from&to=$to&guests=2"
maestro.sh flow departure <<EOF
- extendedWaitUntil:
    visible:
      text: '$span'
    timeout: 20000
EOF
wait_for 10 grep -q "GET /api/product/crew/$id/departures -> 500" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
maestro.sh flow departure-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
- extendedWaitUntil:
    visible:
      text: 'Departure'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Search islands, regions and marinas'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Alimos Marina, Athens, Attica, Greece'
    timeout: 20000
- takeScreenshot: departures
- tapOn:
    text: 'Olympic Marina, Lavrio, Attica, Greece'
- extendedWaitUntil:
    notVisible:
      text: 'Search islands, regions and marinas'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Olympic Marina, Lavrio'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Request to book'
- extendedWaitUntil:
    visible:
      text: 'Request to book'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Log in to send your booking request\\.'
    timeout: 20000
- tapOn:
    text: 'Log in'
- tapOn:
    text: 'Email'
- eraseText: 50
- inputText: '$guest'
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
- extendedWaitUntil:
    visible:
      text: '$fromday'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$endday'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina, Lavrio'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '2'
    timeout: 20000
- takeScreenshot: book
EOF
mv "$VERIFY_DIR/departures.png" "$EVIDENCE/departures.png"
mv "$VERIFY_DIR/book.png" "$EVIDENCE/book.png"

step "Back to the listing" "Send the request and press Back on the payment step; the profile shows the booked dates as Not available."
maestro.sh flow back-to-the-listing <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Request to book'
    index: 1
- extendedWaitUntil:
    visible:
      text: 'Payment'
    timeout: 30000
- extendedWaitUntil:
    visible:
      text: 'Pay now'
    timeout: 30000
- back
- extendedWaitUntil:
    visible:
      text: 'Not available'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Download CV'
    direction: UP
    timeout: 20000
- takeScreenshot: listing-booked
EOF
mv "$VERIFY_DIR/listing-booked.png" "$EVIDENCE/listing-booked.png"

step "Single departure" "Open a skipper who departs only from Olympic Marina, with dates; Departure shows Olympic Marina, Lavrio and Request to book opens the booking step at once."
one_id=$(skipper.sh create "$one" --from "$(date -d '+39 days' +%F)" --to "$(date -d '+45 days' +%F)" | jq -er .skipperId)
app.sh open "profiles/$one_id?from=$from&to=$to&guests=2"
maestro.sh flow single-departure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Departure'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Departure'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina, Lavrio'
    timeout: 20000
- takeScreenshot: single-departure
- tapOn:
    text: 'Request to book'
- extendedWaitUntil:
    visible:
      text: '$fromday'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Olympic Marina, Lavrio'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '2'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Search islands, regions and marinas'
    timeout: 20000
EOF
mv "$VERIFY_DIR/single-departure.png" "$EVIDENCE/single-departure.png"
