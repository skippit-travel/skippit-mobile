# Add a company from the business side's Settings.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/companies/index.tsx src/app/business/companies/add.tsx src/components/business/company-editor.tsx src/components/business/company-form.tsx src/components/business/settings-list.tsx src/hooks/use-companies.ts src/app/business/(tabs)/settings.tsx src/actions/refresh.ts src/components/general/phone-field.tsx src/components/general/select-field.tsx
# covers: /business/settings, /business/companies, /business/companies/add
# expects: an owner without companies sees No companies yet (companies/index.tsx: CompaniesScreen, settings-list.tsx: SettingsList) -> Refuse an empty company
# expects: an empty form says what each required field needs and saves nothing (company-editor.tsx: missingFields) -> Refuse an empty company
# expects: a message goes once its field is filled; when the company cannot be saved, the form says so and stays open (company-editor.tsx: onChange, onSave) -> Add a company
# expects: saving stores every field and returns to the list, which shows the company (company-editor.tsx: onSave) -> Add a company
# deadline: 540

owner=verify-companies-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Companies > /dev/null
cleanup() { fault.sh stop; }
companies() { api.sh --as "$owner" GET /api/companies; }
field() {
  printf '%s' "- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '$1'
    direction: ${3:-DOWN}
    timeout: 20000
- waitForAnimationToEnd
- tapOn:
    text: '$1'
    index: ${4:-1}
- eraseText: 50
- inputText: '$2'
"
}

step "Refuse an empty company" "Log in, open Companies from the business side's Settings and save an empty company; every required field says what it needs, and nothing is stored."
app.sh reset
maestro.sh flow refuse-an-empty-company <<EOF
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
- tapOn:
    text: 'Dashboard'
- tapOn:
    text: 'Settings'
- tapOn:
    text: '^Companies,.*'
- extendedWaitUntil:
    visible:
      text: 'No companies yet\\.'
    timeout: 20000
- takeScreenshot: empty
- tapOn:
    text: 'Add company'
- scrollUntilVisible:
    element:
      text: 'Save'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Enter the VAT country code'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Enter the VAT number'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Enter the director’s name'
    timeout: 20000
- takeScreenshot: empty-form-end
EOF
mv "$VERIFY_DIR/empty.png" "$EVIDENCE/empty.png"
mv "$VERIFY_DIR/empty-form-end.png" "$EVIDENCE/empty-form-end.png"
errors=
for error in 'Enter an email address' 'Phone is required' 'Company address is required' 'Enter the postcode' 'Enter the city' 'Choose a country' 'Enter the brand name' 'Enter the registered name'; do
  errors+="- scrollUntilVisible:
    element:
      text: '$error'
    direction: UP
    timeout: 20000
"
done
maestro.sh flow refuse-an-empty-company-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
$errors- takeScreenshot: empty-form
EOF
mv "$VERIFY_DIR/empty-form.png" "$EVIDENCE/empty-form.png"
test "$(companies | jq length)" = 0

step "Add a company" "Fill the form and save it while the backend fails, then again; the form says the company could not be saved, then the list shows it with every field stored."
maestro.sh flow add-a-company <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
$(field 'Registered name' 'Aegean Sailing Ltd' UP)
- extendedWaitUntil:
    notVisible:
      text: 'Enter the registered name'
    timeout: 20000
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
$(field City Athens)
$(field 'Zip code' 10431)
$(field 'Main address' '1 Harbour Street')
$(field Phone 6912345678)
$(field Email office@example.com)
$(field Website example.com)
$(field 'VAT code' EL)
$(field 'VAT number' 123456789)
$(field 'Director name' 'Nikos Sailor' DOWN 2)
EOF
fault.sh start POST /api/companies 500
maestro.sh flow add-a-company-2 <<EOF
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
- scrollUntilVisible:
    element:
      text: 'The company could not be saved\\. Check the details and try again\\.'
    direction: DOWN
    timeout: 20000
- takeScreenshot: failed
- scrollUntilVisible:
    element:
      text: 'Save'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Companies'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Aegean Sailing Ltd'
    timeout: 20000
- takeScreenshot: added
EOF
mv "$VERIFY_DIR/failed.png" "$EVIDENCE/failed.png"
mv "$VERIFY_DIR/added.png" "$EVIDENCE/added.png"
companies | tee "$EVIDENCE/companies.json" | jq -e '.[0] | [.status, .registeredName, .brandName, .country.name, .city, .zip, .address, .phone.rawValue, .email, .website, .vatCode, .vatNumber, .directorName]
  == ["ACTIVE", "Aegean Sailing Ltd", "Aegean Sailing", "Greece", "Athens", "10431", "1 Harbour Street", "6912345678", "office@example.com", "example.com", "EL", "123456789", "Nikos Sailor"]' > /dev/null
