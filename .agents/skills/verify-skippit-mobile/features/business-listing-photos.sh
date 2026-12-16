# Add and delete the gallery photos of your listing.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/listing-editors.tsx src/components/business/listing-gallery.tsx src/components/general/photo-buttons.tsx src/app/business/listings/[id]/index.tsx src/app/business/listings/[id]/edit/[field].tsx src/utils/photo.ts
# covers: /business/listings/[id]/edit/[field], /business/listings/[id]
# expects: a photo added from the library shows in the gallery; a failed upload says so (listing-gallery.tsx: ListingGallery, listing-editors.tsx: PhotosEditor) -> Add a photo
# expects: a deleted photo is gone, and the profile counts the photos left; a failed deletion says so (listing-gallery.tsx: ListingGallery, listings/[id]/index.tsx: Profile) -> Delete a photo
# expects: a link to an editor that does not exist opens the profile (edit/[field].tsx: EditListingScreen) -> Follow a wrong link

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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
app.sh open "business/listings/$id"
ui.sh tap 'desc=Photos, 1 photo'
ui.sh wait 'desc=Gallery 1' > /dev/null
fault.sh start POST /api/media 500
ui.sh tap 'desc=Choose a photo: Photos'
ui.sh tap 'desc~=^Photo taken on'
ui.sh wait 'text=The upload failed. Please try again.' > /dev/null
ui.sh tap 'desc=Choose a photo: Photos'
ui.sh tap 'desc~=^Photo taken on'
ui.sh wait 'desc=Gallery 1' 'desc=Gallery 2' > /dev/null
ui.sh shot "$EVIDENCE/added.png"

step "Delete a photo" "Delete the first photo while the backend fails, then again; the second time it is gone, and the profile shows one photo."
fault.sh start DELETE /api/media/ 500
ui.sh tap 'desc=Delete photo 1'
ui.sh wait 'text=The image could not be deleted. Please try again.' 'desc=Gallery 2' > /dev/null
ui.sh tap 'desc=Delete photo 1'
ui.sh gone 'desc=Gallery 2' > /dev/null
ui.sh shot "$EVIDENCE/deleted.png"
ui.sh tap 'desc=Navigate up'
ui.sh wait 'desc=Photos, 1 photo' > /dev/null

step "Follow a wrong link" "Open a link to an editor that does not exist; the listing's profile shows."
app.sh open "business/listings/$id/edit/nothing"
ui.sh wait 'text=Listing' 'desc=Photos, 1 photo' > /dev/null
