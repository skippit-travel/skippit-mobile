# Set up a listing, step 3: the boats you can skipper, your licences and your qualifications.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/licence-step.tsx src/components/business/setup/setup-form.tsx src/components/business/listing-qualifications.tsx src/components/business/document-field.tsx src/components/general/select-field.tsx src/components/general/checkbox-field.tsx src/hooks/use-commons.ts src/utils/photo.ts
# covers: /business/listings/[id]/setup
# expects: a left step says a licence type and a qualification are required (licence-step.tsx: LicenceStep) -> Show what is missing
# expects: Add stays off until a licence and its photo are chosen; a failed upload says so, and the added licence shows on the step (listing-qualifications.tsx: AddForm, document-field.tsx: DocumentField, licence-step.tsx: store, listing-qualifications.tsx: onAdd, listing-qualifications.tsx: ListingQualifications) -> Add a licence
# expects: closing the sheet before adding leaves the step with nothing added (listing-qualifications.tsx: onClose) -> Add a licence
# expects: searching a list and choosing an entry fills the field and closes the list (select-field.tsx: OptionsList, onClose) -> Add a licence
# expects: a qualification that is not in the list takes a title of its own (listing-qualifications.tsx: AddForm, listing-qualifications.tsx: onAdd) -> Add another qualification
# expects: a removed qualification is gone; a failed removal says so and keeps it (licence-step.tsx: onRemove) -> Remove a qualification
# expects: ticking a boat type chooses it, and it is saved with the step (checkbox-field.tsx: CheckboxField) -> Complete the step
# expects: with a licence type and a qualification the step is marked Complete (licence-step.tsx: LicenceStep) -> Complete the step
# expects: the only qualification can be removed too (licence-step.tsx: onRemove) -> Remove the last qualification
# deadline: 450

owner=verify-business-setup-licence-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Licence > /dev/null
id=$(api.sh --as "$owner" POST /api/business/listings/skippers | jq -er .id)
listing=/api/business/listings/skippers/$id
cleanup() { fault.sh stop; photo.sh remove; }
saved() { api.sh --as "$owner" GET "$listing" | jq -e ".values | $1" > /dev/null; }

step "Show what is missing" "Log in, open the setup's Licence step, leave it for Profile and come back; it says a licence type and a qualification are required."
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
    text: 'Licence'
- extendedWaitUntil:
    visible:
      text: 'Licence Type'
    timeout: 20000
- tapOn:
    text: '^Profile.*'
- extendedWaitUntil:
    visible:
      text: 'Profile photo'
    timeout: 20000
- tapOn:
    text: 'Licence, This step has errors'
- extendedWaitUntil:
    visible:
      text: 'Please select your licence type'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'At least one qualification is required'
    direction: DOWN
    timeout: 20000
- takeScreenshot: missing
EOF
mv "$VERIFY_DIR/missing.png" "$EVIDENCE/missing.png"

step "Add a licence" "Open Add licence and close it, which adds nothing; open it again, where Add is off until a licence and a photo are chosen. Adding it while the backend fails says so; adding it again shows it on the step."
maestro.sh flow add-a-licence <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Add licence'
- extendedWaitUntil:
    visible:
      text: 'Add'
      enabled: false
    timeout: 20000
- tapOn:
    text: 'Close'
- extendedWaitUntil:
    visible:
      text: 'Add licence'
    timeout: 20000
- assertNotVisible:
    text: '^Remove .*'
- tapOn:
    text: 'Add licence'
- tapOn:
    text: 'Licence, Choose one'
- tapOn:
    text: 'Search'
- eraseText: 50
- inputText: 'Coastal'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'RYA/MCA Yachtmaster™ Coastal'
- extendedWaitUntil:
    visible:
      text: 'Licence, RYA/MCA Yachtmaster™ Coastal'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Add'
      enabled: false
    timeout: 20000
- tapOn:
    text: 'Choose a photo: Upload a photo of your licence'
- tapOn:
    text: '^Photo taken on.*'
- extendedWaitUntil:
    visible:
      text: 'Upload a photo of your licence'
    timeout: 20000
- takeScreenshot: add-licence
EOF
mv "$VERIFY_DIR/add-licence.png" "$EVIDENCE/add-licence.png"
fault.sh start POST "$listing/qualifications" 500
maestro.sh flow add-a-licence-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Add'
- extendedWaitUntil:
    visible:
      text: 'The upload failed\\. Please try again\\.'
    timeout: 20000
- tapOn:
    text: 'Add'
- extendedWaitUntil:
    visible:
      text: 'Remove RYA/MCA Yachtmaster™ Coastal'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Add licence'
    timeout: 20000
EOF

step "Add another qualification" "Open Add qualification, choose Other, name it and choose a photo; it shows on the step."
maestro.sh flow add-another-qualification <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Add qualification'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Add qualification'
- tapOn:
    text: 'Qualification, Choose one'
- tapOn:
    text: 'Other'
- tapOn:
    text: 'Custom qualification title'
- eraseText: 50
- inputText: 'Dive guide'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Choose a photo: Upload a photo of your qualification'
- tapOn:
    text: '^Photo taken on.*'
- extendedWaitUntil:
    visible:
      text: 'Upload a photo of your qualification'
    timeout: 20000
- tapOn:
    text: 'Add'
- extendedWaitUntil:
    visible:
      text: 'Remove Dive guide'
    timeout: 20000
- takeScreenshot: qualifications
EOF
mv "$VERIFY_DIR/qualifications.png" "$EVIDENCE/qualifications.png"
saved '[.qualifications[] | .other // .qualification.title] | sort == ["Dive guide", "RYA/MCA Yachtmaster™ Coastal"]'

step "Remove a qualification" "Remove the qualification while the backend fails, then remove it; it stays the first time and is gone the second."
fault.sh start DELETE "$listing/qualifications" 500
maestro.sh flow remove-a-qualification <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Remove Dive guide'
- extendedWaitUntil:
    visible:
      text: 'Your listing could not be saved\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Remove Dive guide'
    timeout: 20000
- tapOn:
    text: 'Remove Dive guide'
- extendedWaitUntil:
    notVisible:
      text: 'Remove Dive guide'
    timeout: 20000
EOF
saved '.qualifications | length == 1'

step "Complete the step" "Choose Sailboat and then Next; Licence is marked Complete and the draft has the type."
maestro.sh flow complete-the-step <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Sailboat'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Sailboat'
- scrollUntilVisible:
    element:
      text: 'Next'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Next'
- extendedWaitUntil:
    visible:
      text: 'Licence, Complete'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Company Name'
    timeout: 20000
- takeScreenshot: complete
EOF
mv "$VERIFY_DIR/complete.png" "$EVIDENCE/complete.png"
saved '.licenceTypes == ["SAILBOAT"]'

step "Remove the last qualification" "Open Licence again and remove the licence; the draft has no qualification left."
maestro.sh flow remove-the-last-qualification <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Licence, Complete'
- scrollUntilVisible:
    element:
      text: 'Remove RYA/MCA Yachtmaster™ Coastal'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Remove RYA/MCA Yachtmaster™ Coastal'
- extendedWaitUntil:
    notVisible:
      text: 'Remove RYA/MCA Yachtmaster™ Coastal'
    timeout: 20000
EOF
saved '.qualifications | length == 0'
