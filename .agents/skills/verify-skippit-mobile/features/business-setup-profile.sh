# Set up a listing, step 2: your photo, description, gallery, and the places you depart from and cruise around.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/profile-step.tsx src/components/business/setup/setup-form.tsx src/components/business/listing-gallery.tsx src/components/business/listing-section.tsx src/components/settings/user-photo.tsx src/components/general/photo-buttons.tsx src/components/general/places-field.tsx src/components/search/place-search-sheet.tsx src/hooks/use-user-photo.ts src/utils/photo.ts
# covers: /business/listings/[id]/setup
# expects: a left step with nothing entered says the photo, the description, a gallery photo and a departure place are required (profile-step.tsx: ProfileStep) -> Show what is missing
# expects: the profile photo is uploaded at once (profile-step.tsx: ProfileStep, user-photo.tsx: UserPhoto) -> Choose the profile photo
# expects: gallery photos show as they upload and can be deleted; a failed upload or deletion says so (listing-gallery.tsx: ListingGallery) -> Fill the gallery
# expects: departure and cruising places are found by typing a name and show with their parent places; with the description and a departure place chosen the step is marked Complete and the draft has them (profile-step.tsx: ProfileStep, places-field.tsx: PlacesField, place-search-sheet.tsx: PlaceSearchSheet, setup-form.tsx: open) -> Complete the step
# deadline: 300

owner=verify-business-setup-profile-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Profile > /dev/null
id=$(api.sh --as "$owner" POST /api/business/listings/skippers | jq -er .id)
listing=/api/business/listings/skippers/$id
cleanup() { fault.sh stop; photo.sh remove; }
saved() { api.sh --as "$owner" GET "$listing" | jq -e ".values | $1" > /dev/null; }
pick() {
  ui.sh tap "desc=Choose a photo$1"
  ui.sh tap 'desc~=^Photo taken on'
}

step "Show what is missing" "Log in, open the setup's Profile step, leave it for Licence and come back; it says which fields are required."
photo.sh add
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
app.sh open "business/listings/$id/setup"
ui.sh tap 'desc=Profile'
ui.sh wait 'text=Profile photo' > /dev/null
ui.sh tap 'desc=Licence'
ui.sh wait 'text=Licence Type' > /dev/null
ui.sh tap 'desc=Profile, This step has errors'
ui.sh wait 'text=The profile photo is required' > /dev/null
ui.sh scroll 'text=A short description of yourself is required' > /dev/null
ui.sh scroll 'text=Upload at least one photo' > /dev/null
ui.sh shot "$EVIDENCE/missing.png"
ui.sh scroll 'text=Choose at least one place you depart from' > /dev/null

step "Choose the profile photo" "Choose a photo and crop it; it shows on the step, and the account has it."
ui.sh scroll 'desc=Choose a photo' 8 up > /dev/null
pick ''
ui.sh tap 'desc=Crop'
ui.sh wait 'desc=Delete photo' > /dev/null
ui.sh gone 'text=The profile photo is required' > /dev/null
ui.sh shot "$EVIDENCE/photo.png"
test "$(api.sh --as "$owner" GET /api/settings/image | jq -r '.original // "none"')" != none

step "Fill the gallery" "Add a photo while the backend fails, then add two, then delete one, the first time while the backend fails; the step says what failed, and one photo is left."
ui.sh scroll 'desc=Choose a photo: Photos' > /dev/null
fault.sh start POST /api/media 500
pick ': Photos'
ui.sh wait 'desc=Choose a photo: Photos' > /dev/null
ui.sh scroll 'text=The upload failed. Please try again.' > /dev/null
pick ': Photos'
ui.sh wait 'desc=Gallery 1' > /dev/null
ui.sh scroll 'desc=Choose a photo: Photos' > /dev/null
pick ': Photos'
ui.sh wait 'desc=Gallery 2' > /dev/null
ui.sh shot "$EVIDENCE/gallery.png"
fault.sh start DELETE /api/media/ 500
ui.sh tap 'desc=Delete photo 1'
ui.sh wait 'text=The image could not be deleted. Please try again.' 'desc=Gallery 2' > /dev/null
ui.sh tap 'desc=Delete photo 1'
ui.sh gone 'desc=Gallery 2' > /dev/null
ui.sh wait 'desc=Gallery 1' > /dev/null
saved '.galleryPhotos | length == 1'

step "Complete the step" "Enter the description, add Lavrio as a departure place and the Cyclades as a cruising place, and choose Next; Profile is marked Complete and the draft has the values."
ui.sh scroll 'desc=Description' 8 up > /dev/null
ui.sh type 'desc=Description' 'Ten years in the Cyclades'
ui.sh scroll 'desc=Add a departure area' > /dev/null
ui.sh tap 'desc=Add a departure area'
ui.sh type 'desc=Search islands, regions and marinas' Lavr
ui.sh shot "$EVIDENCE/departure-search.png"
ui.sh tap 'desc=Lavrio, Attica, Greece'
ui.sh wait 'desc=Remove Lavrio' 'text=Attica, Greece' > /dev/null
ui.sh gone 'text=Choose at least one place you depart from' > /dev/null
ui.sh scroll 'desc=Add a cruising area' > /dev/null
ui.sh tap 'desc=Add a cruising area'
ui.sh type 'desc=Search islands, regions and marinas' Cycl
ui.sh tap 'desc=Cyclades, Greece'
ui.sh wait 'desc=Remove Cyclades' > /dev/null
ui.sh shot "$EVIDENCE/areas.png"
ui.sh scroll 'desc=Next' > /dev/null
ui.sh shot "$EVIDENCE/filled.png"
ui.sh tap 'desc=Next'
ui.sh wait 'desc=Profile, Complete' 'text=Licence Type' > /dev/null
saved '.bio == "Ten years in the Cyclades" and [.departureAreas[].name] == ["Lavrio"] and [.cruisingAreas[].name] == ["Cyclades"]'
