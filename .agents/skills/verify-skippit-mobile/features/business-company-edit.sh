# Change a company's details and delete it, from the business side's Settings.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/companies/index.tsx src/app/business/companies/[id].tsx src/components/business/company-editor.tsx src/components/business/settings-list.tsx src/hooks/use-companies.ts src/actions/refresh.ts src/utils/confirm.ts
# covers: /business/companies, /business/companies/[id]
# expects: a company opens with its name and its stored details; saving a change shows its new name in the list (companies/[id].tsx: CompanyScreen, company-editor.tsx: CompanyEditor) -> Change the company
# expects: when the company fails to load, Try again opens it (companies/[id].tsx: CompanyScreen) -> Change the company
# expects: a change or a deletion that fails says so and changes nothing (company-editor.tsx: onSave, settings-list.tsx: onDelete) -> Change the company, Delete the company
# expects: deleting a company asks first and keeps the others (settings-list.tsx: onDelete) -> Delete the company
# deadline: 270

owner=verify-company-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Company > /dev/null
cleanup() { fault.sh stop; }
companies() { api.sh --as "$owner" GET /api/companies; }
add() {
  api.sh --as "$owner" POST /api/companies "$(jq -nc --arg n "$1" '{registeredName: $n, brandName: "Aegean Sailing", country: {id: 1}, city: "Athens", zip: "10431", address: "1 Harbour Street",
    phone: {dialCode: "30", rawValue: "6912345678", value: "306912345678"}, email: "office@example.com", vatCode: "EL", vatNumber: "123456789", directorName: "Nikos Sailor"}')"
}
id=$(add 'Aegean Sailing Ltd' | jq -er .id)

step "Change the company" "Log in and open a company while the backend fails and choose Try again; it shows its details. Change its name and save, first while the backend fails; the list shows the new name and the rest is kept."
app.sh reset
maestro.sh flow change-the-company <<EOF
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
fault.sh start GET "/api/companies/$id" 500
maestro.sh flow change-the-company-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Aegean Sailing Ltd'
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: 'Aegean Sailing Ltd'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Registered name'
    timeout: 20000
EOF
test "$(ui.sh text 'desc=Brand name')" = 'Aegean Sailing'
maestro.sh flow change-the-company-3 <<EOF
- takeScreenshot: stored
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Registered name'
- eraseText: 50
- inputText: 'Ionian Sailing Ltd'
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
EOF
mv "$VERIFY_DIR/stored.png" "$EVIDENCE/stored.png"
fault.sh start PUT /api/companies 500
maestro.sh flow change-the-company-4 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'The company could not be saved\\. Check the details and try again\\.'
    timeout: 20000
- takeScreenshot: not-saved
- scrollUntilVisible:
    element:
      text: 'Save'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Ionian Sailing Ltd'
    timeout: 20000
EOF
mv "$VERIFY_DIR/not-saved.png" "$EVIDENCE/not-saved.png"
companies | jq -e --argjson id "$id" 'length == 1 and (.[0] | .id == $id and .registeredName == "Ionian Sailing Ltd" and .vatNumber == "123456789" and .country.name == "Greece")' > /dev/null

step "Delete the company" "With a second company, delete the first: choose Cancel, then delete it, first while the backend fails; the second one stays."
add 'Second Company' > /dev/null
app.sh restart
app.sh open business/companies
maestro.sh flow delete-the-company <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete Ionian Sailing Ltd'
- extendedWaitUntil:
    visible:
      text: 'DELETE'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Delete Ionian Sailing Ltd'
    timeout: 20000
- takeScreenshot: confirm-delete
- tapOn:
    text: 'CANCEL'
EOF
mv "$VERIFY_DIR/confirm-delete.png" "$EVIDENCE/confirm-delete.png"
fault.sh start DELETE "/api/companies/$id" 500
maestro.sh flow delete-the-company-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete Ionian Sailing Ltd'
- tapOn:
    text: 'DELETE'
- extendedWaitUntil:
    visible:
      text: 'Something went wrong\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Ionian Sailing Ltd'
    timeout: 20000
- takeScreenshot: not-deleted
- tapOn:
    text: 'Delete Ionian Sailing Ltd'
- tapOn:
    text: 'DELETE'
- extendedWaitUntil:
    notVisible:
      text: 'Ionian Sailing Ltd'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Second Company'
    timeout: 20000
- takeScreenshot: deleted
EOF
mv "$VERIFY_DIR/not-deleted.png" "$EVIDENCE/not-deleted.png"
mv "$VERIFY_DIR/deleted.png" "$EVIDENCE/deleted.png"
test "$(companies | jq -r '[.[] | select(.status == "ACTIVE") | .registeredName] | join(",")')" = 'Second Company'
