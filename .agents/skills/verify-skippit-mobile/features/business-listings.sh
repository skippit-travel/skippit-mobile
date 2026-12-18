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
# deadline: 240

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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
app.sh open business/listings
ui.sh wait 'text=Edit' 'text=Availability' 'text=Preview listing' 'text=Delete listing' > /dev/null
test "$(ui.sh checked 'desc=Active')" = true
ui.sh shot "$EVIDENCE/active.png"
ui.sh tap 'desc=Active'
ui.sh wait 'text=Are you sure you want to hide this listing?' > /dev/null
ui.sh shot "$EVIDENCE/confirm-hide.png"
ui.sh tap 'text=CANCEL'
test "$(ui.sh checked 'desc=Active')" = true
test "$(status)" = ACTIVE
ui.sh tap 'desc=Active'
ui.sh tap 'text=CONFIRM'
ui.sh wait 'desc=Hidden' > /dev/null
test "$(ui.sh checked 'desc=Hidden')" = false
test "$(status)" = HIDDEN
ui.sh shot "$EVIDENCE/hidden.png"

step "Show failure" "Turn the switch on while the backend fails; the card says something went wrong and stays Hidden."
fault.sh start PUT "$listing/status" 500
ui.sh tap 'desc=Hidden'
ui.sh wait 'text=Are you sure you want to make this listing online?' > /dev/null
ui.sh tap 'text=CONFIRM'
ui.sh wait 'text=Something went wrong. Please try again.' 'desc=Hidden' > /dev/null
test "$(status)" = HIDDEN

step "Show it again" "Turn the switch on again; the listing is Active."
ui.sh tap 'desc=Hidden'
ui.sh tap 'text=CONFIRM'
ui.sh wait 'desc=Active' > /dev/null
test "$(status)" = ACTIVE

step "Preview the listing" "Open Preview listing; the profile guests see shows. Go back and open Edit; the listing's profile shows."
ui.sh tap 'text=Preview listing'
ui.sh wait "text~=^$s" 'text=Available from €150.00' > /dev/null || ui.sh wait "text~=$s skipper bio" > /dev/null
ui.sh shot "$EVIDENCE/preview.png"
adb shell input keyevent KEYCODE_BACK
ui.sh tap 'text=Edit'
ui.sh wait 'text=Listing' 'desc~=^Description' > /dev/null
adb shell input keyevent KEYCODE_BACK

step "Follow the review" "An admin puts the listing under review, refuses it and disables it; a pull shows Pending confirmation, Rejected and Disabled, each without a switch, and the first two with an explanation."
for state in PENDING REJECTED DISABLED; do
  db.sh "update skp_product set status = '$state' where id = $id" > /dev/null
  ui.sh wait 'text=Edit' > /dev/null
  adb shell input swipe 540 500 540 1300 400
  case $state in
    PENDING) ui.sh wait 'text=Pending confirmation' 'text=We are reviewing your listing. Guests see it once we approve it.' > /dev/null ;;
    REJECTED) ui.sh wait 'text=Rejected' 'text=We could not approve this listing. Write to support@skippit.com to find out why.' > /dev/null ;;
    DISABLED) ui.sh wait 'text=Disabled' > /dev/null ;;
  esac
  test "$(ui.sh has 'desc=Active' && echo shown || echo absent)" = absent
  ui.sh shot "$EVIDENCE/${state,,}.png"
done

step "Delete the listing" "Choose Delete listing and Cancel, then delete it while the backend fails, then delete it; no listing is left, and Create a listing opens the setup of a new one."
ui.sh tap 'text=Delete listing'
ui.sh wait 'text=Are you sure you want to delete this listing?' > /dev/null
ui.sh shot "$EVIDENCE/confirm-delete.png"
ui.sh tap 'text=CANCEL'
ui.sh wait 'text=Delete listing' > /dev/null
fault.sh start DELETE "$listing" 500
ui.sh tap 'text=Delete listing'
ui.sh tap 'text=DELETE LISTING'
ui.sh wait 'text=Something went wrong. Please try again.' > /dev/null
test "$(status)" = DISABLED
ui.sh tap 'text=Delete listing'
ui.sh tap 'text=DELETE LISTING'
ui.sh wait 'text=No listings yet.' > /dev/null
ui.sh shot "$EVIDENCE/deleted.png"
test "$(status)" = DELETED
ui.sh tap 'desc=Create a listing'
ui.sh wait 'text=Personal Details' 'desc=First name' > /dev/null
