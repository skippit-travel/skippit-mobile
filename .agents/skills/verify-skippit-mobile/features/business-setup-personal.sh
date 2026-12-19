# Set up a listing, step 1: your name, date of birth, phone and languages; leave and come back to the draft.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/setup-form.tsx src/components/business/setup/setup-steps.tsx src/components/business/setup/personal-step.tsx src/components/general/birthday-field.tsx src/components/general/phone-field.tsx src/components/general/select-field.tsx src/components/general/field-frame.tsx src/utils/listing.ts src/app/business/listings/[id]/setup.tsx
# covers: /business/listings/[id]/setup, /business/listings
# expects: Back saves the step and returns to the one before (setup-form.tsx: SetupForm) -> Go back a step
# expects: Edit on a draft opens its setup, the public name follows the name fields, and Save & Exit keeps the draft and goes to Listings (listing-card.tsx: ListingCard, personal-step.tsx: PersonalStep, setup-form.tsx: onExit) -> Save and exit
# expects: when the draft cannot be saved, the step says so and keeps what was entered (setup-form.tsx: open) -> Show save failure
# expects: Next saves and opens the next step; a step with missing fields is marked, and shows what is missing (setup-form.tsx: errorOf, setup-steps.tsx: SetupSteps) -> Show what is missing
# expects: an impossible date, an age under 18 and a wrong phone are refused (birthday-field.tsx: BirthdayField, personal-step.tsx: PersonalStep) -> Refuse wrong values
# expects: with the fields right the step is marked Complete (setup-steps.tsx: SetupSteps, select-field.tsx: SelectField, phone-field.tsx: PhoneField) -> Complete the step
# deadline: 600

owner=verify-business-setup-personal-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Personal > /dev/null
id=$(api.sh --as "$owner" POST /api/business/listings/skippers | jq -er .id)
listing=/api/business/listings/skippers/$id
cleanup() { fault.sh stop; }
saved() { api.sh --as "$owner" GET "$listing" | jq -e ".values | $1" > /dev/null; }

step "Save and exit" "Log in, open Edit on the draft, change the name and leave with Save & Exit; Listings shows and the draft has the name."
app.sh reset
maestro.sh flow save-and-exit <<EOF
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
maestro.sh flow save-and-exit-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Draft'
    timeout: 20000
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
      text: 'Display name on public profile: Verify P\\.'
    timeout: 20000
- tapOn:
    text: 'First name'
- eraseText: 50
- inputText: 'Nikos'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Last name'
- eraseText: 50
- inputText: 'Sailor'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'Display name on public profile: Nikos S\\.'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Save & Exit'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Save & Exit'
- extendedWaitUntil:
    visible:
      text: 'Draft'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Edit'
    timeout: 20000
EOF
saved '.firstName == "Nikos" and .lastName == "Sailor"'

step "Show save failure" "Open it again, change the first name and choose Next while the backend fails; the step says the listing could not be saved and keeps the name."
maestro.sh flow show-save-failure <<EOF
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
      text: 'Display name on public profile: Nikos S\\.'
    timeout: 20000
- tapOn:
    text: 'First name'
- eraseText: 50
- inputText: 'Petros'
EOF
fault.sh start PUT "$listing" 500
maestro.sh flow show-save-failure-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Next'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Next'
- extendedWaitUntil:
    visible:
      text: 'Your listing could not be saved\\. Please try again\\.'
    timeout: 20000
- takeScreenshot: not-saved
- scrollUntilVisible:
    element:
      text: 'First name'
    direction: UP
    timeout: 20000
EOF
mv "$VERIFY_DIR/not-saved.png" "$EVIDENCE/not-saved.png"
test "$(ui.sh text 'desc=First name')" = Petros

step "Show what is missing" "Choose Next; the Profile step opens. Go back to Personal Details, which is marked; it says the date of birth, the phone and the language are required."
maestro.sh flow show-what-is-missing <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Next'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Next'
- extendedWaitUntil:
    visible:
      text: 'Profile photo'
    timeout: 20000
EOF
saved '.firstName == "Petros"'
maestro.sh flow show-what-is-missing-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Personal Details, This step has errors'
- extendedWaitUntil:
    visible:
      text: 'First name'
    timeout: 20000
- takeScreenshot: missing-top
- scrollUntilVisible:
    element:
      text: 'Date of birth is required'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Next'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Phone is required'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Language is required'
    timeout: 20000
- takeScreenshot: missing
EOF
mv "$VERIFY_DIR/missing-top.png" "$EVIDENCE/missing-top.png"
mv "$VERIFY_DIR/missing.png" "$EVIDENCE/missing.png"

step "Refuse wrong values" "Enter 31 February, then a birthday in 2020 and a phone with three digits, and choose Next; the date is called not real at once, and the step then refuses the age and the phone. A year cut short does not keep Next from saving the rest."
maestro.sh flow refuse-wrong-values <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Day'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Day'
- eraseText: 50
- inputText: '31'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Month'
- eraseText: 50
- inputText: '2'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Year'
- eraseText: 50
- inputText: '2020'
- extendedWaitUntil:
    visible:
      text: 'Enter a real date'
    timeout: 20000
- takeScreenshot: not-real
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Day'
- eraseText: 50
- inputText: '20'
- extendedWaitUntil:
    notVisible:
      text: 'Enter a real date'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Phone'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Phone'
- eraseText: 50
- inputText: '123'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Next'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Next'
- extendedWaitUntil:
    visible:
      text: 'Profile photo'
    timeout: 20000
- tapOn:
    text: 'Personal Details, This step has errors'
- scrollUntilVisible:
    element:
      text: 'You should be at least 18 years old'
    direction: DOWN
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Phone is not valid'
    direction: DOWN
    timeout: 20000
- takeScreenshot: refused
- tapOn:
    text: 'Phone'
- eraseText: 50
- inputText: '6912345678'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Year'
    direction: UP
    timeout: 20000
- tapOn:
    text: 'Year'
- eraseText: 50
- inputText: '198'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Next'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Next'
- extendedWaitUntil:
    visible:
      text: 'Profile photo'
    timeout: 20000
EOF
mv "$VERIFY_DIR/not-real.png" "$EVIDENCE/not-real.png"
mv "$VERIFY_DIR/refused.png" "$EVIDENCE/refused.png"
saved '.birthday == "2020-02-20" and .phone.rawValue == "6912345678"'
maestro.sh flow refuse-wrong-values-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Personal Details, This step has errors'
EOF

step "Complete the step" "Correct the year, choose two languages and choose Next; Personal Details is marked Complete and the draft has the values."
maestro.sh flow complete-the-step <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Year'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Year'
- eraseText: 50
- inputText: '1985'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Select language, Choose'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Select language, Choose'
- tapOn:
    text: 'English'
- extendedWaitUntil:
    visible:
      text: 'Select all'
    timeout: 20000
- takeScreenshot: languages
- tapOn:
    text: 'Done'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'Select language, English'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Next'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Next'
- extendedWaitUntil:
    visible:
      text: 'Personal Details, Complete'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Profile photo'
    timeout: 20000
- takeScreenshot: complete
EOF
mv "$VERIFY_DIR/languages.png" "$EVIDENCE/languages.png"
mv "$VERIFY_DIR/complete.png" "$EVIDENCE/complete.png"
saved '.birthday == "1985-02-20" and .phone.rawValue == "6912345678" and [.languages[].description] == ["English"]'

step "Go back a step" "Choose Back on the Profile step with a new description; Personal Details shows, and the draft has the description."
maestro.sh flow go-back-a-step <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Description'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Description'
- eraseText: 50
- inputText: 'Sailing since 2001'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Back'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Back'
- extendedWaitUntil:
    visible:
      text: 'First name'
    timeout: 20000
EOF
saved '.bio == "Sailing since 2001"'
