# Give a company its logo: a logo chosen first makes a draft company, which the form completes later.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/company-form.tsx src/components/business/company-editor.tsx src/app/business/companies/index.tsx src/components/general/photo-buttons.tsx src/utils/photo.ts src/actions/refresh.ts
# covers: /business/companies, /business/companies/add, /business/companies/[id]
# expects: a logo that cannot be uploaded says so (company-form.tsx: CompanyForm, company-editor.tsx: CompanyEditor) -> Start with the logo
# expects: a logo on a new company makes a draft that the list shows as Company # (company-form.tsx: CompanyForm, companies/index.tsx: CompaniesScreen) -> Start with the logo
# expects: Save waits for a logo that is uploading (company-form.tsx: CompanyForm, company-editor.tsx: CompanyEditor) -> Start with the logo
# expects: a draft opens titled Companies, with its logo, and saving its details completes it with the logo kept (company-editor.tsx: CompanyEditor) -> Complete the draft
# expects: Delete photo removes the logo at once and keeps the rest of the company (company-form.tsx: onDeleteLogo) -> Delete the logo
# deadline: 600

owner=verify-logo-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Logo > /dev/null
cleanup() { fault.sh stop; photo.sh remove; }
company() { api.sh --as "$owner" GET /api/companies | jq -er ".[0] | $1"; }
field() {
  cat <<YAML
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$1'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: '$1'
- eraseText: 50
- inputText: '$2'
YAML
}
pick() {
  cat <<YAML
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
YAML
}

step "Start with the logo" "Log in and add a company by choosing a logo, first while the upload fails, then again. Save is off during the upload. The logo shows, and the list has the draft as Company #."
photo.sh add
app.sh reset
maestro.sh flow start-with-the-logo <<EOF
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
      text: 'Dashboard'
    timeout: 20000
EOF
app.sh open business/companies
maestro.sh flow start-with-the-logo-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Add company'
- scrollUntilVisible:
    element:
      text: 'Choose a photo: Logo'
    direction: DOWN
    timeout: 20000
EOF
fault.sh start POST /api/companies/logo 500
maestro.sh flow start-with-the-logo-3 <<EOF
$(pick)
- extendedWaitUntil:
    visible:
      text: 'Choose a photo: Logo'
    timeout: 20000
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
EOF
fault.sh start POST /api/companies/logo +8
maestro.sh flow start-with-the-logo-4 <<EOF
$(pick)
- extendedWaitUntil:
    visible:
      text: 'Choose a photo: Logo'
    timeout: 20000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Save'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Save'
      enabled: false
    timeout: 20000
EOF
wait_for 20 ui.sh has 'desc=Logo' > /dev/null
maestro.sh flow start-with-the-logo-5 <<EOF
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
- scrollUntilVisible:
    element:
      text: 'Save'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Save'
      enabled: true
    timeout: 20000
- takeScreenshot: logo
EOF
mv "$VERIFY_DIR/logo.png" "$EVIDENCE/logo.png"
id=$(company .id)
test "$(company '"\(.status)|\(.logo != null)"')" = 'DRAFT|true'
maestro.sh flow start-with-the-logo-6 <<EOF
- back
- extendedWaitUntil:
    visible:
      text: 'Company #$id'
    timeout: 20000
- takeScreenshot: draft
EOF
mv "$VERIFY_DIR/draft.png" "$EVIDENCE/draft.png"

step "Complete the draft" "Open the draft; its title is Companies. Fill its details and save; the list shows its name, and the company is active with its logo."
maestro.sh flow complete-the-draft <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Company #$id'
- extendedWaitUntil:
    visible:
      text: 'Companies'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Registered name'
    timeout: 20000
EOF
maestro.sh flow complete-the-draft-2 <<EOF
$(field 'Registered name' 'Logo Sailing Ltd')
$(field 'Brand name' 'Logo Sailing')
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
$(field City Athens)
$(field 'Zip code' 10431)
$(field 'Main address' '1 Harbour Street')
$(field Phone 6912345678)
$(field Email office@example.com)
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
      text: 'Save'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Logo Sailing Ltd'
    timeout: 20000
EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: 'Save'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Logo Sailing Ltd'
    timeout: 20000
EOF
test "$(company '"\(.id)|\(.status)|\(.logo != null)"')" = "$id|ACTIVE|true"

step "Delete the logo" "Open the company and delete its logo; it is gone from the form and the company, and the rest stays."
maestro.sh flow delete-the-logo <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Logo Sailing Ltd'
- scrollUntilVisible:
    element:
      text: 'Delete photo'
    direction: DOWN
    timeout: 20000
- takeScreenshot: stored-logo
- tapOn:
    text: 'Delete photo'
- extendedWaitUntil:
    notVisible:
      text: 'Delete photo'
    timeout: 20000
EOF
mv "$VERIFY_DIR/stored-logo.png" "$EVIDENCE/stored-logo.png"
test "$(ui.sh text 'desc=Director name')" = 'Nikos Sailor'
test "$(company '"\(.logo == null)|\(.registeredName)"')" = 'true|Logo Sailing Ltd'
