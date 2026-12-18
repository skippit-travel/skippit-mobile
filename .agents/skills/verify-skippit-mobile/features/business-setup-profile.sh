# Set up a listing, step 2: your photo, description, gallery, and the places you depart from and cruise around.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/profile-step.tsx src/components/business/setup/setup-form.tsx src/components/business/listing-gallery.tsx src/components/business/listing-section.tsx src/components/settings/user-photo.tsx src/components/general/photo-buttons.tsx src/components/general/places-field.tsx src/components/search/place-search-sheet.tsx src/hooks/use-user-photo.ts src/utils/photo.ts
# covers: /business/listings/[id]/setup
# expects: a left step with nothing entered says the photo, the description, a gallery photo and a departure place are required (profile-step.tsx: ProfileStep) -> Show what is missing
# expects: the profile photo is uploaded at once (profile-step.tsx: ProfileStep, user-photo.tsx: UserPhoto) -> Choose the profile photo
# expects: gallery photos show as they upload and can be deleted; a failed upload or deletion says so (listing-gallery.tsx: ListingGallery) -> Fill the gallery
# expects: departure and cruising places are found by typing a name and show with their parent places; with the description and a departure place chosen the step is marked Complete and the draft has them (profile-step.tsx: ProfileStep, places-field.tsx: PlacesField, place-search-sheet.tsx: PlaceSearchSheet, setup-form.tsx: open) -> Complete the step
# deadline: 520

owner=verify-business-setup-profile-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Profile > /dev/null
id=$(api.sh --as "$owner" POST /api/business/listings/skippers | jq -er .id)
listing=/api/business/listings/skippers/$id
cleanup() { fault.sh stop; photo.sh remove; }
saved() { api.sh --as "$owner" GET "$listing" | jq -e ".values | $1" > /dev/null; }
pick() {
  maestro.sh flow step <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Choose a photo$1'
    index: 0
- tapOn:
    text: '^Photo taken on.*'
EOF
}

step "Show what is missing" "Log in, open the setup's Profile step, leave it for Licence and come back; it says which fields are required."
photo.sh add
app.sh reset
maestro.sh flow show-what-is-missing <<EOF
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
- extendedWaitUntil:
    visible:
      text: 'Personal & Security'
    timeout: 20000
EOF
app.sh open "business/listings/$id/setup"
maestro.sh flow show-what-is-missing-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Profile'
- extendedWaitUntil:
    visible:
      text: 'Profile photo'
    timeout: 20000
- tapOn:
    text: 'Licence'
- extendedWaitUntil:
    visible:
      text: 'Licence Type'
    timeout: 20000
- tapOn:
    text: 'Profile, This step has errors'
- extendedWaitUntil:
    visible:
      text: 'The profile photo is required'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'A short description of yourself is required'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Upload at least one photo'
    direction: DOWN
    timeout: 20000
- takeScreenshot: missing
- scrollUntilVisible:
    element:
      text: 'Choose at least one place you depart from'
    direction: DOWN
    timeout: 20000
EOF
mv "$VERIFY_DIR/missing.png" "$EVIDENCE/missing.png"

step "Choose the profile photo" "Choose a photo and crop it; it shows on the step, and the account has it."
maestro.sh flow choose-the-profile-photo <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Profile photo'
    direction: UP
    timeout: 20000
EOF
pick ''
maestro.sh flow choose-the-profile-photo-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Crop'
- extendedWaitUntil:
    visible:
      text: 'Delete photo'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'The profile photo is required'
    timeout: 20000
- takeScreenshot: photo
EOF
mv "$VERIFY_DIR/photo.png" "$EVIDENCE/photo.png"
test "$(api.sh --as "$owner" GET /api/settings/image | jq -r '.original // "none"')" != none

step "Fill the gallery" "Add a photo while the backend fails, then add two, then delete one, the first time while the backend fails; the step says what failed, and one photo is left."
maestro.sh flow fill-the-gallery <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Choose a photo: Photos'
    direction: DOWN
    timeout: 20000
EOF
fault.sh start POST /api/media 500
pick ': Photos'
maestro.sh flow fill-the-gallery-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Choose a photo: Photos'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'The upload failed\\. Please try again\\.'
    direction: DOWN
    timeout: 20000
EOF
pick ': Photos'
maestro.sh flow fill-the-gallery-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Gallery 1'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Choose a photo: Photos'
    direction: DOWN
    timeout: 20000
EOF
pick ': Photos'
maestro.sh flow fill-the-gallery-4 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Gallery 2'
    timeout: 20000
- takeScreenshot: gallery
EOF
mv "$VERIFY_DIR/gallery.png" "$EVIDENCE/gallery.png"
fault.sh start DELETE /api/media/ 500
maestro.sh flow fill-the-gallery-5 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete photo 1'
- scrollUntilVisible:
    element:
      text: 'The image could not be deleted\\. Please try again\\.'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Gallery 2'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Delete photo 1'
- extendedWaitUntil:
    notVisible:
      text: 'Gallery 2'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Gallery 1'
    timeout: 20000
EOF
saved '.galleryPhotos | length == 1'

step "Complete the step" "Enter the description, add Lavrio as a departure place and the Cyclades as a cruising place, and choose Next; Profile is marked Complete and the draft has the values."
maestro.sh flow complete-the-step <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Description'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Description'
- eraseText: 50
- inputText: 'Ten years in the Cyclades'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Add a departure area'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Add a departure area'
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: 'Lavr'
- takeScreenshot: departure-search
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Lavrio, Attica, Greece'
- extendedWaitUntil:
    visible:
      text: 'Remove Lavrio'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Attica, Greece'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Choose at least one place you depart from'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Add a cruising area'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Add a cruising area'
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: 'Cycl'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Cyclades, Greece'
- extendedWaitUntil:
    visible:
      text: 'Remove Cyclades'
    timeout: 20000
- takeScreenshot: areas
- scrollUntilVisible:
    element:
      text: 'Next'
    direction: DOWN
    timeout: 20000
- takeScreenshot: filled
- tapOn:
    text: 'Next'
- extendedWaitUntil:
    visible:
      text: 'Profile, Complete'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Licence Type'
    timeout: 20000
EOF
mv "$VERIFY_DIR/departure-search.png" "$EVIDENCE/departure-search.png"
mv "$VERIFY_DIR/areas.png" "$EVIDENCE/areas.png"
mv "$VERIFY_DIR/filled.png" "$EVIDENCE/filled.png"
saved '.bio == "Ten years in the Cyclades" and [.departureAreas[].name] == ["Lavrio"] and [.cruisingAreas[].name] == ["Cyclades"]'
