# Submit a listing again when the answer to the first try got lost on the way.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/listings/[id]/setup.tsx src/components/business/setup/identity-card-sheet.tsx src/components/business/setup/setup-form.tsx
# covers: /business/listings/[id]/setup, /business/listings/[id]/availability
# expects: a try whose answer does not come within 30 seconds counts as failed (identity-card-sheet.tsx: IdentityCardForm) -> Lose the answer
# expects: sending a listing that was sent already goes on as sent, in place of saying something is missing (setup.tsx: SetupScreen) -> Send again
# expects: closing the sheet of a listing that was sent already leaves the setup too (setup-form.tsx: closeIdentity) -> Close the sheet
# deadline: 450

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

step "Lose the answer" "Log in, open the complete draft's last step, choose Submit for Review and both photos, and submit while the answer takes longer than the app waits; the sheet says the upload failed, but the listing is under review."
photo.sh add
app.sh reset
maestro.sh flow lose-the-answer <<EOF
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
maestro.sh flow lose-the-answer-2 <<EOF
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
pick_both
fault.sh start POST "$listing" +32
maestro.sh flow lose-the-answer-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Submit'
EOF
wait_for 60 is_pending > /dev/null # slow: the proxy holds the upload request for 32 s
maestro.sh flow lose-the-answer-4 <<EOF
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
- takeScreenshot: lost
EOF
mv "$VERIFY_DIR/lost.png" "$EVIDENCE/lost.png"

step "Send again" "Choose Submit again; the listing's availability opens."
maestro.sh flow send-again <<EOF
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

step "Close the sheet" "Open the sheet for the listing as a draft again in a restarted app, then send it behind the app's back and close the sheet; the availability opens."
db.sh "update skp_product set status = 'DRAFT' where id = $id" > /dev/null
app.sh restart
app.sh open business/listings
maestro.sh flow close-the-sheet <<EOF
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
      text: 'Company details'
    timeout: 20000
EOF
submit
db.sh "update skp_product set status = 'PENDING' where id = $id" > /dev/null
maestro.sh flow close-the-sheet-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Close'
- extendedWaitUntil:
    visible:
      text: 'Availability'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Next month'
    timeout: 20000
EOF
