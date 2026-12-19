# Set up a listing, step 4: the details and logo of your first company, and submitting with something missing.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/company-step.tsx src/components/business/setup/setup-form.tsx src/components/business/company-form.tsx src/components/general/select-field.tsx src/components/general/phone-field.tsx src/components/general/photo-buttons.tsx src/hooks/use-commons.ts src/utils/listing.ts
# covers: /business/listings/[id]/setup
# expects: an owner without a company gets the form at once, with no company to choose (company-step.tsx: CompanyStep) -> Add a logo
# expects: the logo can be added before the company has any details; a failed upload says so (company-form.tsx: CompanyForm) -> Add a logo
# expects: submitting with something missing says so, marks the steps with errors and shows what the company misses (setup-form.tsx: onSubmit, company-step.tsx: CompanyStep) -> Submit too early
# expects: the company's details are saved with the draft (company-form.tsx: CompanyForm, listing.ts: draftOf) -> Fill the company
# expects: Delete photo removes the logo (company-form.tsx: onDeleteLogo) -> Delete the logo
# deadline: 600

owner=verify-business-setup-company-1-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Company > /dev/null
id=$(api.sh --as "$owner" POST /api/business/listings/skippers | jq -er .id)
listing=/api/business/listings/skippers/$id
cleanup() { fault.sh stop; photo.sh remove; }
saved() { api.sh --as "$owner" GET "$listing" | jq -e ".values.company | $1" > /dev/null; }
field() {
  printf -- "- runFlow:\n    when:\n      visible:\n        id: '.*keyboard_holder'\n    commands:\n      - hideKeyboard\n- scrollUntilVisible:\n    element:\n      text: '%s'\n    direction: DOWN\n    timeout: 20000\n- tapOn:\n    text: '%s'\n- eraseText: 50\n- inputText: '%s'\n" "$1" "$1" "$2"
}
pick() {
  maestro.sh flow step <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Choose a photo: Logo'
- tapOn:
    text: '^Photo taken on.*'
EOF
}

step "Add a logo" "Log in and open the setup's Company Details step; its form shows with no company to choose. Choose a logo while the backend fails, then again; the second time it shows."
photo.sh add
app.sh reset
maestro.sh flow add-a-logo <<EOF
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
maestro.sh flow add-a-logo-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Company Details'
- extendedWaitUntil:
    visible:
      text: 'Company Name'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Registered name'
    timeout: 20000
EOF
test "$(ui.sh has 'desc=Add new company' && echo shown || echo absent)" = absent
maestro.sh flow add-a-logo-3 <<EOF
- takeScreenshot: form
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
    timeout: 20000
EOF
mv "$VERIFY_DIR/form.png" "$EVIDENCE/form.png"
fault.sh start POST /api/ 500
pick
maestro.sh flow add-a-logo-4 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Choose a photo: Logo'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'The upload failed\\. Please try again\\.'
    timeout: 20000
EOF
pick
maestro.sh flow add-a-logo-5 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Logo'
    timeout: 20000
- takeScreenshot: logo
- scrollUntilVisible:
    element:
      text: 'Delete photo'
    direction: DOWN
    timeout: 20000
EOF
mv "$VERIFY_DIR/logo.png" "$EVIDENCE/logo.png"

step "Submit too early" "Choose Submit for Review; it says something is missing, the other steps are marked, and the company's fields say what they need."
maestro.sh flow submit-too-early <<EOF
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
    timeout: 20000
- tapOn:
    text: 'Submit for Review'
- scrollUntilVisible:
    element:
      text: 'Something is missing\\. Open the steps marked with “!” to complete them\\.'
    direction: DOWN
    timeout: 20000
- takeScreenshot: incomplete
- scrollUntilVisible:
    element:
      text: 'Personal Details, This step has errors'
    direction: UP
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Profile, This step has errors'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Licence, This step has errors'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Company Details, This step has errors'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Registered name is required'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Brand name is required'
    timeout: 20000
- takeScreenshot: errors
EOF
mv "$VERIFY_DIR/incomplete.png" "$EVIDENCE/incomplete.png"
mv "$VERIFY_DIR/errors.png" "$EVIDENCE/errors.png"
saved '.status == "DRAFT" and .logo != null'

step "Fill the company" "Fill every field and choose Save & Exit; Listings shows, and the draft has the company's details and its logo."
maestro.sh flow fill-the-company <<EOF
$(field 'Registered name' 'Aegean Sailing Ltd')
$(field 'Brand name' 'Aegean Sailing')
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Country, Select a country'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Country, Select a country'
- tapOn:
    text: 'Greece'
$(field State Attica)
$(field City Athens)
$(field 'Zip code' 10431)
$(field 'Main address' '1 Harbour Street')
$(field 'Secondary address' 'Floor 2')
$(field Phone 6912345678)
$(field Email office@example.com)
$(field Website example.com)
$(field 'VAT code' EL)
$(field 'VAT number' 123456789)
$(field 'Director name' 'Nikos Sailor')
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
- takeScreenshot: filled
- tapOn:
    text: 'Save & Exit'
- extendedWaitUntil:
    visible:
      text: 'Draft'
    timeout: 20000
EOF
mv "$VERIFY_DIR/filled.png" "$EVIDENCE/filled.png"
api.sh --as "$owner" GET "$listing" | jq .values.company > "$EVIDENCE/company.json"
saved '[.registeredName, .brandName, .country.name, .state, .city, .zip, .address, .address2, .phone.rawValue, .email, .website, .vatCode, .vatNumber, .directorName]
  == ["Aegean Sailing Ltd", "Aegean Sailing", "Greece", "Attica", "Athens", "10431", "1 Harbour Street", "Floor 2", "6912345678", "office@example.com", "example.com", "EL", "123456789", "Nikos Sailor"] and .logo != null'

step "Delete the logo" "Open the step again; Company Details is marked Complete. Delete the logo; it is gone from the step and from the company."
maestro.sh flow delete-the-logo <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit'
- tapOn:
    text: 'Company Details, Complete'
- extendedWaitUntil:
    visible:
      text: 'Registered name'
    timeout: 20000
EOF
test "$(ui.sh text 'desc=Registered name')" = 'Aegean Sailing Ltd'
maestro.sh flow delete-the-logo-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Delete photo'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Delete photo'
- extendedWaitUntil:
    notVisible:
      text: 'Delete photo'
    timeout: 20000
EOF
saved '.logo == null'
