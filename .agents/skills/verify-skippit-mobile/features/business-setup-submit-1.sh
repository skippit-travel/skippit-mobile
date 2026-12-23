# Submit a complete listing for review, with both sides of your identity card.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/setup-form.tsx src/components/business/setup/identity-card-sheet.tsx src/components/business/document-field.tsx src/components/general/photo-buttons.tsx src/components/business/listing-card.tsx src/utils/photo.ts src/actions/refresh.ts
# covers: /business/listings/[id]/setup, /business/listings/[id]/availability, /business/listings
# expects: Submit for Review on a complete listing asks for the identity card, and both sides are required (setup-form.tsx: onSubmit, identity-card-sheet.tsx: IdentityCardForm) -> Ask for the identity card
# expects: a failed upload says so and keeps the photos; a listing the backend finds incomplete closes the sheet and says something is missing (identity-card-sheet.tsx: onSubmit, setup-form.tsx: SetupForm) -> Show failures
# expects: the sent listing is under review and its company approved, its availability opens, and Listings shows Pending confirmation (setup-form.tsx: SetupForm, listing-card.tsx: ListingCard) -> Send for review
# deadline: 450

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
  maestro.sh flow step <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Submit for Review'
    direction: DOWN
    speed: 90
    timeout: 40000 # slow: scrolls the whole company form
- tapOn:
    text: 'Submit for Review'
- extendedWaitUntil:
    visible:
      text: 'Upload Identity Card image'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Submit'
    timeout: 20000
EOF
}
pick_both() {
  local side
  for side in Front Back; do
    maestro.sh flow step-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Choose a photo: $side of your identity card'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Choose a photo: $side of your identity card'
- tapOn:
    text: '^Photo taken on.*'
- extendedWaitUntil:
    visible:
      text: '$side of your identity card'
    timeout: 20000
EOF
  done
}

step "Ask for the identity card" "Log in, open the complete draft's last step and choose Submit for Review, then Submit with no photos; the sheet says both sides are required."
photo.sh add
app.sh reset
maestro.sh flow ask-for-the-identity-card <<EOF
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
app.sh open business/listings
maestro.sh flow ask-for-the-identity-card-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit'
- extendedWaitUntil:
    visible:
      text: 'First name'
    timeout: 20000
- tapOn:
    text: '^Company Details.*'
- extendedWaitUntil:
    visible:
      text: 'Registered name'
    timeout: 20000
EOF
submit
maestro.sh flow ask-for-the-identity-card-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Submit'
- extendedWaitUntil:
    visible:
      text: 'Front image of identity card is required'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Back image of identity card is required'
    timeout: 20000
- takeScreenshot: required
EOF
mv "$VERIFY_DIR/required.png" "$EVIDENCE/required.png"

step "Show failures" "Choose both photos and submit while the upload fails; the sheet says so. Submit again while the backend finds the listing incomplete; the sheet closes and the step says something is missing."
pick_both
maestro.sh flow show-failures <<EOF
- takeScreenshot: photos
EOF
mv "$VERIFY_DIR/photos.png" "$EVIDENCE/photos.png"
fault.sh start POST "$listing" 500 POST "$listing" 406
maestro.sh flow show-failures-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Submit'
- scrollUntilVisible:
    element:
      text: 'The upload failed\\. Please try again\\.'
    direction: DOWN
    timeout: 20000
- takeScreenshot: upload-failed
- tapOn:
    text: 'Submit'
- extendedWaitUntil:
    notVisible:
      text: 'Upload Identity Card image'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Something is missing\\. Open the steps marked with “!” to complete them\\.'
    direction: DOWN
    timeout: 20000
EOF
mv "$VERIFY_DIR/upload-failed.png" "$EVIDENCE/upload-failed.png"
test "$(status)" = DRAFT

step "Send for review" "Choose Submit for Review again, both photos and Submit; the listing's availability opens, the listing is under review, and Listings shows Pending confirmation."
submit
pick_both
maestro.sh flow send-for-review <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Submit'
- extendedWaitUntil:
    visible:
      text: 'Availability'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Next month'
    timeout: 20000
- takeScreenshot: availability
EOF
mv "$VERIFY_DIR/availability.png" "$EVIDENCE/availability.png"
test "$(status)" = PENDING
api.sh --as "$owner" GET "$listing" | jq -e '.values.company.status == "ACTIVE"' > /dev/null
maestro.sh flow send-for-review-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Navigate up'
- extendedWaitUntil:
    visible:
      text: 'Pending confirmation'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'We are reviewing your listing\\. Guests see it once we approve it\\.'
    timeout: 20000
- takeScreenshot: pending
EOF
mv "$VERIFY_DIR/pending.png" "$EVIDENCE/pending.png"
