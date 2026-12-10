# Open a skipper's profile: photo, facts, bio, photos, languages, licences and qualifications, trips, CV and the departure the booking needs.
# touches: src/app/profiles/[id].tsx src/components/product/product-screen.tsx src/components/product/chip-list.tsx src/components/search/location-sheet.tsx src/hooks/use-check-availability.ts
# covers: /profiles/[id]
# expects: an unknown skipper says the listing could not be found (product-screen.tsx: ProductLoading) -> Unknown skipper
# expects: the profile shows the name and the facts line with the skipper type, New member and the member-since month (profiles/[id].tsx: SkipperProfileScreen) -> Open profile
# expects: About me shows the bio and Photos the skipper's gallery photos (profiles/[id].tsx: SkipperProfileScreen) -> Open profile
# expects: Speaks and Licences list the languages and boat types, and Travels to is left out without area groups (profiles/[id].tsx: SkipperProfileScreen, chip-list.tsx: ChipList) -> Open profile
# expects: Qualifications lists each qualification by title, with no Download CV without a CV (profiles/[id].tsx: SkipperProfileScreen) -> Open profile
# expects: with a completed trip, an area group and a CV the facts count the trip, Travels to names the area and Download CV opens the file outside the app (profiles/[id].tsx: SkipperProfileScreen) -> Trips and CV
# expects: Request to book without a departure opens the departure list, and with one chosen it opens the booking step, which asks to log in and then shows the dates, guests and departure (product-screen.tsx: ProductScreen, location-sheet.tsx: LocationSheet) -> Departure
# expects: after sending the request, Back from the payment step returns to the profile, which now shows the booked dates as Not available (use-check-availability.ts: refreshAvailability) -> Back to the listing

s=verify-profiles-skipper
owner=$s-owner@example.com
export LC_ALL=C
from=$(date -d '+40 days' +%F)
to=$(date -d '+43 days' +%F)
since=$(date +'%b %Y')

guest=$s-guest@example.com

cleanup() {
  skipper.sh delete "$s" > /dev/null || true
}

account.sh create "$guest" user Verify Guest > /dev/null
id=$(skipper.sh create "$s" --from "$(date -d '+39 days' +%F)" --to "$(date -d '+45 days' +%F)" | jq -er .skipperId)
profile=$(api.sh GET "/api/product/crew/$id" | tee "$EVIDENCE/profile.json")
name=$(jq -er .name <<< "$profile")
qualification=$(jq -er '.qualifications[0].qualification.title' <<< "$profile")

step "Unknown skipper" "Open a skipper link with an id no skipper has; the screen says the listing could not be found."
app.sh reset
app.sh open "profiles/999999999"
ui.sh wait 'text=We could not find this listing.' > /dev/null

step "Open profile" "Open the new skipper; it shows the facts, bio, one photo, languages, licences and the qualification, with no Travels to and no Download CV."
app.sh open "profiles/$id"
ui.sh wait "text=$name" "text=Professional Skipper · New member · Member since $since" 'text=About me' "text=$s skipper bio: ten years sailing the Cyclades." > /dev/null
ui.sh shot "$EVIDENCE/profile-top.png"
ui.sh scroll 'text=Photos' > /dev/null
ui.sh wait 'desc=Open photo 1' > /dev/null
ui.sh scroll "text=$qualification" > /dev/null
ui.sh wait 'text=English' 'text=Greek' 'text=Licences' 'text=Sailboat' 'text=Motorboat' 'text=Qualifications' > /dev/null
ui.sh gone 'text=Travels to' > /dev/null
ui.sh gone 'desc=Download CV' > /dev/null
ui.sh shot "$EVIDENCE/profile-details.png"

step "Trips and CV" "After a completed trip, the Main Land area and a CV are added, reopen the profile; it counts one trip, travels to Main Land and Download CV opens the file outside the app."
booking=$(booking.sh create "$s" --offset 3)
db.sh "update skp_booking set book_status = 'APPROVED', payment_status = 'PAYMENT_CONFIRMED', date_from = current_date - 3, date_to = current_date - 2 where id = $(jq -er .bookingId <<< "$booking")" > /dev/null
db.sh "insert into skp_crew_area_group_assoc (crew_fk, area_group_fk) values ($id, 1) on conflict do nothing" > /dev/null
cv=$(mktemp "$EVIDENCE/cv.XXXXXX.pdf")
printf '%%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\ntrailer<</Root 1 0 R>>\n%%%%EOF\n' > "$cv"
curl -fsS --max-time 30 -H "Authorization: Bearer $(account.sh token "$owner")" -H 'Accept: application/json' --form-string 'meta={}' -F uploadType=CV -F "owner=$id" -F "file=@$cv;type=application/pdf" "$API/api/media" > /dev/null
api.sh GET "/api/product/crew/$id" | jq -e '.completedTrips == 1 and (.cv.url | length > 0) and (.areaGroups | length == 1)' > /dev/null
app.sh restart
app.sh open "profiles/$id"
ui.sh wait "text=Professional Skipper · 1 completed trip · Member since $since" > /dev/null
ui.sh scroll 'text=Travels to' > /dev/null
ui.sh wait 'text=Main Land' > /dev/null
ui.sh scroll 'desc=Download CV' > /dev/null
ui.sh shot "$EVIDENCE/trips-cv.png"
ui.sh tap 'desc=Download CV'
wait_for 15 sh -c "adb -s emulator-5554 shell dumpsys window | grep mCurrentFocus | grep -v gr.skippit.app" > /dev/null
ui.sh shot "$EVIDENCE/cv-opened.png"

step "Departure" "Open the skipper with dates and tap Request to book; the departure list opens, and after Lavrio the booking step asks to log in, then shows the dates, two guests and Lavrio."
app.sh open "profiles/$id?from=$from&to=$to&guests=2"
ui.sh wait "text=$(date -d "$from" '+%-d %b') – $(date -d "$to" '+%-d %b')" > /dev/null
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Departure' 'desc=Search marinas' > /dev/null
ui.sh tap 'desc=Lavrio'
ui.sh gone 'desc=Search marinas' > /dev/null
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Request to book' 'text=Log in to send your booking request.' > /dev/null
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$guest"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait "text=$(date -d "$from" '+%a, %-d %b %Y')" "text=$(date -d "$to" '+%a, %-d %b %Y')" 'text=Lavrio' 'text=2' > /dev/null
ui.sh shot "$EVIDENCE/book.png"

step "Back to the listing" "Send the request and press Back on the payment step; the profile shows the booked dates as Not available."
ui.sh tap 'desc=Request to book'
ui.sh wait 'text=Payment' 'desc=Pay now' 30 > /dev/null
adb shell input keyevent KEYCODE_BACK
ui.sh wait 'desc=Download CV' 'text=Not available' > /dev/null
ui.sh shot "$EVIDENCE/listing-booked.png"
