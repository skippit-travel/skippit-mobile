# Submit a complete listing for review, with both sides of your identity card.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/setup-form.tsx src/components/business/setup/identity-card-sheet.tsx src/components/business/document-field.tsx src/components/general/photo-buttons.tsx src/components/business/listing-card.tsx src/utils/photo.ts src/actions/refresh.ts
# covers: /business/listings/[id]/setup, /business/listings/[id]/availability, /business/listings
# expects: Submit for Review on a complete listing asks for the identity card, and both sides are required (setup-form.tsx: onSubmit, identity-card-sheet.tsx: IdentityCardForm) -> Ask for the identity card
# expects: a failed upload says so and keeps the photos; a listing the backend finds incomplete closes the sheet and says something is missing (identity-card-sheet.tsx: onSubmit, setup-form.tsx: SetupForm) -> Show failures
# expects: the sent listing is under review and its company approved, its availability opens, and Listings shows Pending confirmation (setup-form.tsx: SetupForm, listing-card.tsx: ListingCard) -> Send for review
# deadline: 300

s=verify-business-setup-submit-1
owner=$s-owner@example.com
cleanup() {
  fault.sh stop
  photo.sh remove
  skipper.sh delete "$s" > /dev/null || true
}
id=$(skipper.sh draft "$s" | jq -er .skipperId)
listing=/api/business/listings/skippers/$id
status() { db.sh "select status from skp_product where id = $id"; }
submit() {
  ui.sh scroll 'desc=Submit for Review' 12 > /dev/null
  ui.sh tap 'desc=Submit for Review'
  ui.sh wait 'text=Upload Identity Card image' 'desc=Submit' > /dev/null
}
pick_both() {
  local side
  for side in Front Back; do
    ui.sh scroll "desc=Choose a photo: $side of your identity card" > /dev/null
    ui.sh tap "desc=Choose a photo: $side of your identity card"
    ui.sh tap 'desc~=^Photo taken on'
    ui.sh wait "desc=$side of your identity card" > /dev/null
  done
}

step "Ask for the identity card" "Log in, open the complete draft's last step and choose Submit for Review, then Submit with no photos; the sheet says both sides are required."
photo.sh add
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
app.sh open business/listings
ui.sh tap 'text=Edit'
ui.sh wait 'desc=First name' > /dev/null
ui.sh tap 'desc~=^Company Details'
ui.sh wait 'desc=Registered name' > /dev/null
submit
ui.sh tap 'desc=Submit'
ui.sh wait 'text=Front image of identity card is required' 'text=Back image of identity card is required' > /dev/null
ui.sh shot "$EVIDENCE/required.png"

step "Show failures" "Choose both photos and submit while the upload fails; the sheet says so. Submit again while the backend finds the listing incomplete; the sheet closes and the step says something is missing."
pick_both
ui.sh shot "$EVIDENCE/photos.png"
fault.sh start POST "$listing" 500 POST "$listing" 406
ui.sh tap 'desc=Submit'
ui.sh scroll 'text=The upload failed. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/upload-failed.png"
ui.sh tap 'desc=Submit'
ui.sh gone 'text=Upload Identity Card image' > /dev/null
ui.sh scroll 'text=Something is missing. Open the steps marked with “!” to complete them.' > /dev/null
test "$(status)" = DRAFT

step "Send for review" "Choose Submit for Review again, both photos and Submit; the listing's availability opens, the listing is under review, and Listings shows Pending confirmation."
submit
pick_both
ui.sh tap 'desc=Submit'
ui.sh wait 'text=Availability' 'desc=Next month' > /dev/null
ui.sh shot "$EVIDENCE/availability.png"
test "$(status)" = PENDING
api.sh --as "$owner" GET "$listing" | jq -e '.values.company.status == "ACTIVE"' > /dev/null
ui.sh tap 'desc=Navigate up'
ui.sh wait 'text=Pending confirmation' 'text=We are reviewing your listing. Guests see it once we approve it.' > /dev/null
ui.sh shot "$EVIDENCE/pending.png"
