# Submit a listing again when the answer to the first try got lost on the way.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/listings/[id]/setup.tsx src/components/business/setup/identity-card-sheet.tsx src/components/business/setup/setup-form.tsx
# covers: /business/listings/[id]/setup, /business/listings/[id]/availability
# expects: a try whose answer does not come within 30 seconds counts as failed (identity-card-sheet.tsx: IdentityCardForm) -> Lose the answer
# expects: sending a listing that was sent already goes on as sent, in place of saying something is missing (setup.tsx: SetupScreen) -> Send again
# expects: closing the sheet of a listing that was sent already leaves the setup too (setup-form.tsx: closeIdentity) -> Close the sheet
# deadline: 300

s=verify-business-setup-again
owner=$s-owner@example.com
cleanup() {
  fault.sh stop
  photo.sh remove
  skipper.sh delete "$s" > /dev/null || true
}
id=$(skipper.sh draft "$s" | jq -er .skipperId)
listing=/api/business/listings/skippers/$id
is_pending() { test "$(db.sh "select status from skp_product where id = $id")" = PENDING; }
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

step "Lose the answer" "Log in, open the complete draft's last step, choose Submit for Review and both photos, and submit while the answer takes longer than the app waits; the sheet says the upload failed, but the listing is under review."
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
pick_both
fault.sh start POST "$listing" +32
ui.sh tap 'desc=Submit'
wait_for 60 is_pending > /dev/null # slow: the proxy holds the upload request for 32 s
ui.sh scroll 'text=The upload failed. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/lost.png"

step "Send again" "Choose Submit again; the listing's availability opens."
ui.sh tap 'desc=Submit'
ui.sh wait 'text=Availability' 'desc=Next month' > /dev/null
ui.sh shot "$EVIDENCE/availability.png"

step "Close the sheet" "Open the sheet for the listing as a draft again in a restarted app, then send it behind the app's back and close the sheet; the availability opens."
db.sh "update skp_product set status = 'DRAFT' where id = $id" > /dev/null
app.sh restart
app.sh open business/listings
ui.sh tap 'text=Edit'
ui.sh wait 'desc=First name' > /dev/null
ui.sh tap 'desc~=^Company Details'
ui.sh wait 'text=Company details' > /dev/null
submit
db.sh "update skp_product set status = 'PENDING' where id = $id" > /dev/null
ui.sh tap 'desc=Close'
ui.sh wait 'text=Availability' 'desc=Next month' > /dev/null
