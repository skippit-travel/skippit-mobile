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
# deadline: 500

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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=List your yacht'
ui.sh wait 'text=Unnamed yacht' 'text=Draft' 'text=Still missing: name, category, guests, description, photos, departures, rates' > /dev/null
yid=$(api.sh --as "$owner" GET /api/business/listings/yachts | jq -er '.[0].id')
yacht | jq -e '.status == "DRAFT" and .review.state == "DRAFT"' > /dev/null
ui.sh shot "$EVIDENCE/draft.png"
app.sh open business/listings
ui.sh wait 'desc=Unnamed yacht' 'text=Draft' 'text=Crew' > /dev/null

step "Save details" "Open Details and choose Save with every field empty, which asks for the name; fill the name, category Sailing yacht, builder, model, 6 guests, 3 cabins and an English description and save; the overview shows them and the backend stores them."
app.sh open "business/yachts/$yid"
ui.sh tap 'desc~=^Details'
ui.sh scroll 'desc=Save' > /dev/null
ui.sh tap 'desc=Save'
ui.sh scroll 'desc=Name' '' up > /dev/null
ui.sh wait 'text=Fill this in' > /dev/null
ui.sh type 'desc=Name' 'Verify Meltemi'
ui.sh tap 'desc~=^Category'
ui.sh tap 'desc=Sailing yacht'
ui.sh type 'desc=Builder' 'Verify Yards'
ui.sh type 'desc=Model' 'Verify 38'
ui.sh scroll 'desc=Guests' > /dev/null
ui.sh type 'desc=Guests' '6'
ui.sh type 'desc=Cabins' '3'
ui.sh scroll 'desc=Description in English' > /dev/null
ui.sh type 'desc=Description in English' 'A calm boat for a week in the Cyclades.'
ui.sh hide-keyboard
ui.sh scroll 'desc=Save' > /dev/null
ui.sh tap 'desc=Save'
ui.sh wait 'text=Verify Meltemi' 'desc~=^Details, Sailing yacht' > /dev/null
yacht | jq -e '.name == "Verify Meltemi" and .builder == "Verify Yards" and .model == "Verify 38" and .maxPersons == 6 and .cabins == 3 and .descriptionEn == "A calm boat for a week in the Cyclades."' > /dev/null

step "Add photos" "Open Photos and add the library photo twice; Move later on the first and Move earlier on the second swap them each time, and Delete photo 2 leaves the photo uploaded second."
photo.sh add
ui.sh tap 'desc~=^Photos'
ui.sh tap 'desc=Choose a photo: Add a photo'
ui.sh tap 'desc~=^Photo taken on'
ui.sh wait 'desc=Photo 1' > /dev/null
ui.sh tap 'desc=Choose a photo: Add a photo'
ui.sh tap 'desc~=^Photo taken on'
ui.sh wait 'desc=Photo 2' > /dev/null
first=$(yacht | jq -er '.photos[0].id')
second=$(yacht | jq -er '.photos[1].id')
order_is() { test "$(yacht | jq -c '[.photos[].id]')" = "[$1,$2]"; }
ui.sh tap 'desc=Move later@1'
wait_for 15 order_is "$second" "$first"
ui.sh tap 'desc=Move earlier@2'
wait_for 15 order_is "$first" "$second"
ui.sh tap 'desc=Move later@1'
wait_for 15 order_is "$second" "$first"
ui.sh tap 'desc=Delete photo 2'
ui.sh gone 'desc=Photo 2' > /dev/null
test "$(yacht | jq -c '[.photos[].id]')" = "[$second]"
ui.sh shot "$EVIDENCE/photos.png"
ui.sh tap 'desc=Navigate up'

step "Add a departure" "Open Departures, choose Olympic Marina by search and Saturday as the check-in day, enter a wrong check-in time, which is refused, then 17:00, and add the departure; it is listed and stored."
ui.sh tap 'desc~=^Departures'
ui.sh tap 'desc~=^Departure point'
ui.sh type 'desc=Search islands, regions and marinas' Olympic
ui.sh tap 'desc~=^Olympic Marina'
ui.sh wait 'desc=Departure point, Olympic Marina' > /dev/null
ui.sh tap 'desc~=^Check-in days'
ui.sh tap 'desc=Saturday'
ui.sh tap 'desc=Done'
ui.sh type 'desc=Check-in time' '25:00'
ui.sh wait 'text=Enter a time like 17:00' > /dev/null
ui.sh type 'desc=Check-in time' '17:00'
ui.sh type 'desc=Minimum nights' '7'
ui.sh hide-keyboard
ui.sh scroll 'desc=Add departure' > /dev/null
ui.sh tap 'desc=Add departure'
ui.sh scroll 'text=Olympic Marina' '' up > /dev/null
ui.sh wait 'text=in Saturday, out Saturday, at least 7 nights' > /dev/null
yacht | jq -e '.schedules | length == 1 and .[0].departure.name == "Olympic Marina" and .[0].checkInDays == ["SATURDAY"] and .[0].checkInTime == "17:00:00" and .[0].minNights == 7' > /dev/null
ui.sh shot "$EVIDENCE/departure.png"
ui.sh tap 'desc=Navigate up'

step "Set the calendar" "Open Calendar, choose 5 to 26 June 2027 and set 250 EUR a night; choose 12 to 19 June and block them, then unblock them; a minimum trip of 9 days and a maximum of 8 are refused with the backend's reason, then 7 and 14 are saved."
ui.sh scroll 'desc~=^Calendar, ' > /dev/null
ui.sh tap 'desc~=^Calendar, '
dates.sh 2027-06-05 2027-06-26
ui.sh scroll 'desc=Price per night (EUR)' > /dev/null
ui.sh type 'desc=Price per night (EUR)' '250'
ui.sh hide-keyboard
ui.sh tap 'desc=Set rate'
ui.sh scroll 'text=5 Jun 2027 – 26 Jun 2027: €250.00' > /dev/null
yacht | jq -e '.rates == [{"from":"2027-06-05","to":"2027-06-26","amount":25000}]' > /dev/null
ui.sh scroll 'desc=Next month' '' up > /dev/null
dates.sh 2027-06-12 2027-06-19
ui.sh scroll 'desc=Block dates' > /dev/null
ui.sh tap 'desc=Block dates'
ui.sh scroll 'text=12 Jun 2027 – 19 Jun 2027' > /dev/null
yacht | jq -e '.blocks | length == 1 and .[0].from == "2027-06-12" and .[0].to == "2027-06-19"' > /dev/null
ui.sh tap 'desc=Unblock from 12 Jun 2027'
ui.sh scroll 'text=No blocked dates.' > /dev/null
yacht | jq -e '.blocks == []' > /dev/null
ui.sh scroll 'desc=Save: Trip length' > /dev/null
ui.sh type 'desc=Shortest trip (days)' '9'
ui.sh type 'desc=Longest trip (days)' '8'
ui.sh hide-keyboard
ui.sh tap 'desc=Save: Trip length'
ui.sh scroll 'text=The shortest trip is longer than the longest' '' up > /dev/null
yacht | jq -e '.minDays == null' > /dev/null
ui.sh scroll 'desc=Save: Trip length' > /dev/null
ui.sh type 'desc=Shortest trip (days)' '7'
ui.sh type 'desc=Longest trip (days)' '14'
ui.sh hide-keyboard
ui.sh tap 'desc=Save: Trip length'
wait_for 15 sh -c "api.sh --as '$owner' GET /api/business/listings/yachts/$yid | jq -e '.minDays == 7 and .maxDays == 14' > /dev/null"
ui.sh tap 'desc=Navigate up'
ui.sh gone 'text~=^Still missing' > /dev/null
ui.sh shot "$EVIDENCE/overview.png"

step "Preview" "Choose Preview listing on the overview of the draft: the yacht shows as guests will see it, with a preview note, its name, Olympic Marina and the Saturday check-in."
ui.sh scroll 'text=Preview listing' > /dev/null
ui.sh tap 'text=Preview listing'
ui.sh wait 'text=Preview: this is how guests see your listing.' 'text=Verify Meltemi' 'text~=^Olympic Marina' > /dev/null
ui.sh scroll 'text=Saturday' > /dev/null
ui.sh shot "$EVIDENCE/preview.png"
