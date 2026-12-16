# Change a company's details and delete it, from the business side's Settings.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/companies/index.tsx src/app/business/companies/[id].tsx src/components/business/company-editor.tsx src/components/business/settings-list.tsx src/hooks/use-companies.ts src/actions/refresh.ts src/utils/confirm.ts
# covers: /business/companies, /business/companies/[id]
# expects: a company opens with its name and its stored details; saving a change shows its new name in the list (companies/[id].tsx: CompanyScreen, company-editor.tsx: CompanyEditor) -> Change the company
# expects: when the company fails to load, Try again opens it (companies/[id].tsx: CompanyScreen) -> Change the company
# expects: a change or a deletion that fails says so and changes nothing (company-editor.tsx: onSave, settings-list.tsx: onDelete) -> Change the company, Delete the company
# expects: deleting a company asks first and keeps the others (settings-list.tsx: onDelete) -> Delete the company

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
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Dashboard' > /dev/null
app.sh open business/companies
fault.sh start GET "/api/companies/$id" 500
ui.sh tap 'desc=Aegean Sailing Ltd'
ui.sh tap 'text=Try again'
ui.sh wait 'text=Aegean Sailing Ltd' 'desc=Registered name' > /dev/null
test "$(ui.sh text 'desc=Brand name')" = 'Aegean Sailing'
ui.sh shot "$EVIDENCE/stored.png"
ui.sh type 'desc=Registered name' 'Ionian Sailing Ltd'
ui.sh scroll 'desc=Save' 12 > /dev/null
fault.sh start PUT /api/companies 500
ui.sh tap 'desc=Save'
ui.sh wait 'text=The company could not be saved. Check the details and try again.' > /dev/null
ui.sh shot "$EVIDENCE/not-saved.png"
ui.sh scroll 'desc=Save' > /dev/null
ui.sh tap 'desc=Save'
ui.sh wait 'desc=Ionian Sailing Ltd' > /dev/null
companies | jq -e --argjson id "$id" 'length == 1 and (.[0] | .id == $id and .registeredName == "Ionian Sailing Ltd" and .vatNumber == "123456789" and .country.name == "Greece")' > /dev/null

step "Delete the company" "With a second company, delete the first: choose Cancel, then delete it, first while the backend fails; the second one stays."
add 'Second Company' > /dev/null
app.sh restart
app.sh open business/companies
ui.sh tap 'desc=Delete Ionian Sailing Ltd'
ui.sh wait 'text=Delete Ionian Sailing Ltd' > /dev/null
ui.sh shot "$EVIDENCE/confirm-delete.png"
ui.sh tap 'text=CANCEL'
fault.sh start DELETE "/api/companies/$id" 500
ui.sh tap 'desc=Delete Ionian Sailing Ltd'
ui.sh tap 'text=DELETE'
ui.sh wait 'text=Something went wrong. Please try again.' 'desc=Ionian Sailing Ltd' > /dev/null
ui.sh shot "$EVIDENCE/not-deleted.png"
ui.sh tap 'desc=Delete Ionian Sailing Ltd'
ui.sh tap 'text=DELETE'
ui.sh gone 'desc=Ionian Sailing Ltd' > /dev/null
ui.sh wait 'desc=Second Company' > /dev/null
ui.sh shot "$EVIDENCE/deleted.png"
test "$(companies | jq -r '[.[] | select(.status == "ACTIVE") | .registeredName] | join(",")')" = 'Second Company'
