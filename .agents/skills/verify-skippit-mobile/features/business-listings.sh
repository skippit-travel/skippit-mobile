# See your listing on the business side's Listings with its state, hide it and show it again, preview it and delete it.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/(tabs)/listings.tsx src/components/business/listing-card.tsx src/utils/confirm.ts src/hooks/use-create-listing.ts src/hooks/use-saving.ts src/actions/refresh.ts src/components/general/paged-list.tsx
# covers: /business/listings, /business/listings/[id]/setup, /profiles/[id]
# expects: a listing guests see has its switch on; turning it off asks first, and Cancel keeps it (listing-card.tsx: ListingCard) -> Hide the listing
# expects: when the state cannot be saved, the card says so and the switch keeps its state (listing-card.tsx: ListingCard) -> Show failure
# expects: a hidden listing can be shown again (listing-card.tsx: ListingCard) -> Show it again
# expects: Preview listing opens the profile guests see, and Edit the listing's profile (listing-card.tsx: ListingCard) -> Preview the listing
# expects: pull to refresh shows what an admin decided: a listing under review, refused or disabled has its state in place of the switch, and the first two say why (listing-card.tsx: ListingCard) -> Follow the review
# expects: Delete listing asks first, says so when it fails, and leaves No listings yet with Create a listing, which opens a new setup (listing-card.tsx: ListingCard, listings.tsx: NoListings) -> Delete the listing
# deadline: 480

s=verify-business-listings
owner=$s-owner@example.com
cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
}
id=$(skipper.sh create "$s" | jq -er .skipperId)
listing=/api/business/listings/skippers/$id
status() { db.sh "select status from skp_product where id = $id"; }

step "Hide the listing" "Log in and open Listings; the listing shows as Active. Turn its switch off and choose Cancel, then turn it off and confirm; it shows as Hidden."
app.sh reset
maestro.sh flow hide-the-listing <<EOF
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
maestro.sh flow hide-the-listing-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Edit'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Availability'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Preview listing'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Delete listing'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Active'
      checked: true
    timeout: 20000
- takeScreenshot: active
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Active'
- extendedWaitUntil:
    visible:
      text: 'Are you sure you want to hide this listing\\?'
    timeout: 20000
- takeScreenshot: confirm-hide
- tapOn:
    text: 'CANCEL'
- extendedWaitUntil:
    visible:
      text: 'Active'
      checked: true
    timeout: 20000
EOF
mv "$VERIFY_DIR/active.png" "$EVIDENCE/active.png"
mv "$VERIFY_DIR/confirm-hide.png" "$EVIDENCE/confirm-hide.png"
test "$(status)" = ACTIVE
maestro.sh flow hide-the-listing-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Active'
- tapOn:
    text: 'CONFIRM'
- extendedWaitUntil:
    visible:
      text: 'Hidden'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Hidden'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Hidden'
      checked: true
    timeout: 20000
- takeScreenshot: hidden
EOF
test "$(status)" = HIDDEN
mv "$VERIFY_DIR/hidden.png" "$EVIDENCE/hidden.png"

step "Show failure" "Turn the switch on while the backend fails; the card says something went wrong and stays Hidden."
fault.sh start PUT "$listing/status" 500
maestro.sh flow show-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Hidden'
- extendedWaitUntil:
    visible:
      text: 'Are you sure you want to make this listing online\\?'
    timeout: 20000
- tapOn:
    text: 'CONFIRM'
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Hidden'
    timeout: 20000
EOF
test "$(status)" = HIDDEN

step "Show it again" "Turn the switch on again; the listing is Active."
maestro.sh flow show-it-again <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Hidden'
- tapOn:
    text: 'CONFIRM'
- extendedWaitUntil:
    visible:
      text: 'Active'
    timeout: 20000
EOF
test "$(status)" = ACTIVE

step "Preview the listing" "Open Preview listing; the profile guests see shows. Go back and open Edit; the listing's profile shows."
maestro.sh flow preview-the-listing <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Preview listing'
EOF
ui.sh wait "text~=^$s" 'text=Available from €150.00' > /dev/null || ui.sh wait "text~=$s skipper bio" > /dev/null
maestro.sh flow preview-the-listing-2 <<EOF
- takeScreenshot: preview
- back
- tapOn:
    text: 'Edit'
- extendedWaitUntil:
    visible:
      text: 'Listing'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Description.*'
    timeout: 20000
- back
EOF
mv "$VERIFY_DIR/preview.png" "$EVIDENCE/preview.png"

step "Follow the review" "An admin puts the listing under review, refuses it and disables it; a pull shows Pending confirmation, Rejected and Disabled, each without a switch, and the first two with an explanation."
for state in PENDING REJECTED DISABLED; do
  db.sh "update skp_product set status = '$state' where id = $id" > /dev/null
  case $state in
    PENDING) shown=("Pending confirmation" 'We are reviewing your listing\. Guests see it once we approve it\.') ;;
    REJECTED) shown=("Rejected" 'We could not approve this listing\. Write to support@skippit\.com to find out why\.') ;;
    DISABLED) shown=("Disabled") ;;
  esac
  maestro.sh flow follow-the-review <<EOF
- extendedWaitUntil:
    visible:
      text: 'Edit'
    timeout: 20000
- swipe:
    start: 50%,26%
    end: 50%,68%
    duration: 400
$(for text in "${shown[@]}"; do printf "%s\n" "- extendedWaitUntil:" "    visible:" "      text: '$text'" "    timeout: 20000"; done)
- extendedWaitUntil:
    notVisible:
      text: 'Active'
    timeout: 20000
- takeScreenshot: ${state,,}
EOF
  mv "$VERIFY_DIR/${state,,}.png" "$EVIDENCE/${state,,}.png"
done

step "Delete the listing" "Choose Delete listing and Cancel, then delete it while the backend fails, then delete it; no listing is left, and Create a listing opens the setup of a new one."
maestro.sh flow delete-the-listing <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete listing'
- extendedWaitUntil:
    visible:
      text: 'Are you sure you want to delete this listing\\?'
    timeout: 20000
- takeScreenshot: confirm-delete
- tapOn:
    text: 'CANCEL'
- extendedWaitUntil:
    visible:
      text: 'Delete listing'
    timeout: 20000
EOF
mv "$VERIFY_DIR/confirm-delete.png" "$EVIDENCE/confirm-delete.png"
fault.sh start DELETE "$listing" 500
maestro.sh flow delete-the-listing-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete listing'
- tapOn:
    text: 'DELETE LISTING'
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
EOF
test "$(status)" = DISABLED
maestro.sh flow delete-the-listing-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete listing'
- tapOn:
    text: 'DELETE LISTING'
- extendedWaitUntil:
    visible:
      text: 'No listings yet\\.'
    timeout: 20000
- takeScreenshot: deleted
EOF
mv "$VERIFY_DIR/deleted.png" "$EVIDENCE/deleted.png"
test "$(status)" = DELETED
maestro.sh flow delete-the-listing-4 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Create a listing'
- extendedWaitUntil:
    visible:
      text: 'Personal Details'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'First name'
    timeout: 20000
EOF
