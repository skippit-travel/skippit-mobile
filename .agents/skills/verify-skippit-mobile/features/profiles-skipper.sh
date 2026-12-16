# Open a skipper's profile: photo, facts, bio, photos, languages, licences and qualifications, trips, CV and the departure the booking needs.
# alone: the emulator's screen and the app's data (one emulator per environment)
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
ui.sh wait 'text=We could not find this listing.' > /dev/null

step "Open profile" "Open the new skipper; it shows the facts, bio, one photo, languages, licences, Departs from Attica, Cruises around the Cyclades and the qualification, with no Download CV."
app.sh open "profiles/$id"
ui.sh wait "text=$name" 'text~=(?i)^Professional Skipper$' 'text=New member' "text=Member since $since" 'desc=Open photo 1' 'desc=Open photo 2' > /dev/null
ui.sh shot "$EVIDENCE/profile-top.png"
ui.sh scroll "text=$s skipper bio: ten years sailing the Cyclades." > /dev/null
ui.sh scroll 'text=Cyclades, Greece' > /dev/null
ui.sh wait 'text=Where I sail' 'text=Departs from' 'text=Attica, Greece' 'text=Cruises around' 'text=Cyclades, Greece' > /dev/null
ui.sh scroll "text=$qualification" > /dev/null
ui.sh wait 'text=Qualifications' 'text=Licences' 'text~=Sailboat' 'text~=Motorboat' > /dev/null
ui.sh scroll 'text=Speaks' > /dev/null
ui.sh wait 'text~=English' 'text~=Greek' > /dev/null
ui.sh gone 'desc=Download CV' > /dev/null
ui.sh shot "$EVIDENCE/profile-details.png"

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
ui.sh wait 'text=1 completed trip' "text=Member since $since" > /dev/null
ui.sh scroll 'text=Verification guest review' > /dev/null
ui.sh wait 'desc=4 out of 5' 'text=From past guests' > /dev/null
ui.sh scroll 'desc=Download CV' 8 up > /dev/null
ui.sh shot "$EVIDENCE/trips-cv.png"
ui.sh tap 'desc=Download CV'
wait_for 15 sh -c "adb shell dumpsys window | grep mCurrentFocus | grep -v gr.skippit.app" > /dev/null
ui.sh shot "$EVIDENCE/cv-opened.png"

step "Departure" "Open the skipper with dates while its departures fail to load and tap Request to book; the departure list loads them again and offers Alimos Marina and Olympic Marina with their places, and after Olympic Marina the booking step asks to log in, then shows the dates, two guests and Olympic Marina, Lavrio."
app.sh restart
fault.sh start GET "/api/product/crew/$id/departures" 500
app.sh open "profiles/$id?from=$from&to=$to&guests=2"
ui.sh wait "text=$(date -d "$from" '+%-d %b') – $(date -d "$to" '+%-d %b')" > /dev/null
wait_for 10 grep -q "GET /api/product/crew/$id/departures -> 500" "$VERIFY_RUN_DIR/fault-proxy.log" > /dev/null
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Departure' 'desc=Search islands, regions and marinas' 'desc=Alimos Marina, Athens, Attica, Greece' > /dev/null
ui.sh shot "$EVIDENCE/departures.png"
ui.sh tap 'desc=Olympic Marina, Lavrio, Attica, Greece'
ui.sh gone 'desc=Search islands, regions and marinas' > /dev/null
ui.sh scroll 'text=Olympic Marina, Lavrio' > /dev/null
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Request to book' 'text=Log in to send your booking request.' > /dev/null
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$guest"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait "text=$(date -d "$from" '+%a, %-d %b %Y')" "text=$(date -d "$to" '+%a, %-d %b %Y')" 'text=Olympic Marina, Lavrio' 'text=2' > /dev/null
ui.sh shot "$EVIDENCE/book.png"

step "Back to the listing" "Send the request and press Back on the payment step; the profile shows the booked dates as Not available."
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Payment' 'desc=Pay now' 30 > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'text=Not available' > /dev/null
ui.sh scroll 'desc=Download CV' 8 up > /dev/null
ui.sh shot "$EVIDENCE/listing-booked.png"

step "Single departure" "Open a skipper who departs only from Olympic Marina, with dates; Departure shows Olympic Marina, Lavrio and Request to book opens the booking step at once."
one_id=$(skipper.sh create "$one" --from "$(date -d '+39 days' +%F)" --to "$(date -d '+45 days' +%F)" | jq -er .skipperId)
app.sh open "profiles/$one_id?from=$from&to=$to&guests=2"
ui.sh scroll 'text=Departure' > /dev/null
ui.sh wait 'text=Departure' 'text=Olympic Marina, Lavrio' > /dev/null
ui.sh shot "$EVIDENCE/single-departure.png"
ui.sh tap 'desc=Request to book'
ui.sh wait "text=$(date -d "$from" '+%a, %-d %b %Y')" 'text=Olympic Marina, Lavrio' 'text=2' > /dev/null
ui.sh gone 'desc=Search islands, regions and marinas' > /dev/null
