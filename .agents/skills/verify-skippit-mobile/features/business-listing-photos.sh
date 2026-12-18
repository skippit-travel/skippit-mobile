# Add and delete the gallery photos of your listing.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/listing-editors.tsx src/components/business/listing-gallery.tsx src/components/general/photo-buttons.tsx src/app/business/listings/[id]/index.tsx src/app/business/listings/[id]/edit/[field].tsx src/utils/photo.ts
# covers: /business/listings/[id]/edit/[field], /business/listings/[id]
# expects: a photo added from the library shows in the gallery; a failed upload says so (listing-gallery.tsx: ListingGallery, listing-editors.tsx: PhotosEditor) -> Add a photo
# expects: a deleted photo is gone, and the profile counts the photos left; a failed deletion says so (listing-gallery.tsx: ListingGallery, listings/[id]/index.tsx: Profile) -> Delete a photo
# expects: a link to an editor that does not exist opens the profile (edit/[field].tsx: EditListingScreen) -> Follow a wrong link
# deadline: 240

s=verify-business-listing-photos
owner=$s-owner@example.com
cleanup() {
  fault.sh stop
  photo.sh remove
  skipper.sh delete "$s" > /dev/null || true
}
id=$(skipper.sh create "$s" | jq -er .skipperId)

step "Add a photo" "Log in and open Photos on the listing's profile; add a photo while the upload fails, then again. The second time it shows next to the first one."
photo.sh add
app.sh reset
maestro.sh flow add-a-photo <<EOF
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
app.sh open "business/listings/$id"
maestro.sh flow add-a-photo-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Photos, 1 photo'
- extendedWaitUntil:
    visible:
      text: 'Gallery 1'
    timeout: 20000
EOF
fault.sh start POST /api/media 500
maestro.sh flow add-a-photo-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Choose a photo: Photos'
- tapOn:
    text: '^Photo taken on.*'
- extendedWaitUntil:
    visible:
      text: 'The upload failed\\. Please try again\\.'
    timeout: 20000
- tapOn:
    text: 'Choose a photo: Photos'
- tapOn:
    text: '^Photo taken on.*'
- extendedWaitUntil:
    visible:
      text: 'Gallery 1'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Gallery 2'
    timeout: 20000
- takeScreenshot: added
EOF
mv "$VERIFY_DIR/added.png" "$EVIDENCE/added.png"

step "Delete a photo" "Delete the first photo while the backend fails, then again; the second time it is gone, and the profile shows one photo."
fault.sh start DELETE /api/media/ 500
maestro.sh flow delete-a-photo <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete photo 1'
- extendedWaitUntil:
    visible:
      text: 'The image could not be deleted\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Gallery 2'
    timeout: 20000
- tapOn:
    text: 'Delete photo 1'
- extendedWaitUntil:
    notVisible:
      text: 'Gallery 2'
    timeout: 20000
- takeScreenshot: deleted
- tapOn:
    text: 'Navigate up'
- extendedWaitUntil:
    visible:
      text: 'Photos, 1 photo'
    timeout: 20000
EOF
mv "$VERIFY_DIR/deleted.png" "$EVIDENCE/deleted.png"

step "Follow a wrong link" "Open a link to an editor that does not exist; the listing's profile shows."
app.sh open "business/listings/$id/edit/nothing"
maestro.sh flow follow-a-wrong-link <<EOF
- extendedWaitUntil:
    visible:
      text: 'Listing'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Photos, 1 photo'
    timeout: 20000
EOF
