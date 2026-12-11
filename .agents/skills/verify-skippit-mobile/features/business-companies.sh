# Keep your companies: add one, change its details and delete it, from the business side's Settings.
# touches: src/app/business/companies/index.tsx src/app/business/companies/add.tsx src/app/business/companies/[id].tsx src/components/business/company-editor.tsx src/components/business/company-form.tsx src/components/business/settings-list.tsx src/app/business/(tabs)/settings.tsx src/actions/refresh.ts src/components/general/phone-field.tsx src/components/general/select-field.tsx
# covers: /business/settings, /business/companies, /business/companies/add, /business/companies/[id]
# expects: an owner without companies sees No companies yet (companies/index.tsx: CompaniesScreen, settings-list.tsx: SettingsList) -> Refuse an empty company
# expects: an empty form says what each required field needs and saves nothing (company-editor.tsx: missingFields) -> Refuse an empty company
# expects: a message goes once its field is filled; when the company cannot be saved, the form says so and stays open (company-editor.tsx: onSave) -> Add a company
# expects: saving stores every field and returns to the list, which shows the company (company-editor.tsx: onSave) -> Add a company
# expects: a company opens with its name and its stored details; saving a change shows its new name in the list (companies/[id].tsx: CompanyScreen, company-editor.tsx: CompanyEditor) -> Change the company
# expects: when the company fails to load, Try again opens it (companies/[id].tsx: CompanyScreen) -> Change the company
# expects: deleting a company asks first and keeps the others (settings-list.tsx: onDelete) -> Delete the company
# deadline: 300

owner=verify-companies-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Companies > /dev/null
cleanup() { fault.sh stop; }
companies() { api.sh --as "$owner" GET /api/companies; }
field() { ui.sh scroll "desc=$1" > /dev/null; ui.sh type "desc=$1" "$2"; }

step "Refuse an empty company" "Log in, open Companies from the business side's Settings and save an empty company; every required field says what it needs, and nothing is stored."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Dashboard' > /dev/null
ui.sh tap 'desc=Dashboard'
ui.sh tap 'desc=Settings'
ui.sh tap 'desc~=^Companies,'
ui.sh wait 'text=No companies yet.' > /dev/null
ui.sh shot "$EVIDENCE/empty.png"
ui.sh tap 'desc=Add company'
ui.sh scroll 'desc=Save' 12 > /dev/null
ui.sh tap 'desc=Save'
ui.sh wait 'text=Enter the VAT country code' 'text=Enter the VAT number' 'text=Enter the director’s name' > /dev/null
ui.sh shot "$EVIDENCE/empty-form-end.png"
ui.sh scroll 'text=Phone is required' 8 up > /dev/null
ui.sh wait 'text=Enter an email address' > /dev/null
ui.sh scroll 'text=Choose a country' 8 up > /dev/null
ui.sh wait 'text=Enter the city' 'text=Enter the postcode' 'text=Company address is required' > /dev/null
ui.sh scroll 'text=Enter the registered name' 8 up > /dev/null
ui.sh wait 'text=Enter the brand name' 'text=Add company' > /dev/null
ui.sh shot "$EVIDENCE/empty-form.png"
test "$(companies | jq length)" = 0

step "Add a company" "Fill the form and save it while the backend fails, then again; the form says the company could not be saved, then the list shows it with every field stored."
field 'Registered name' 'Aegean Sailing Ltd'
ui.sh gone 'text=Enter the registered name' > /dev/null
field 'Brand name' 'Aegean Sailing'
ui.sh scroll 'desc=Country, Select a country' > /dev/null
ui.sh tap 'desc=Country, Select a country'
ui.sh tap 'desc=Greece'
field City Athens
field 'Zip code' 10431
field 'Main address' '1 Harbour Street'
field Phone 6912345678
field Email office@example.com
field Website example.com
field 'VAT code' EL
field 'VAT number' 123456789
field 'Director name' 'Nikos Sailor'
fault.sh start POST /api/companies 500
ui.sh scroll 'desc=Save' > /dev/null
ui.sh tap 'desc=Save'
ui.sh scroll 'text=The company could not be saved. Check the details and try again.' > /dev/null
ui.sh shot "$EVIDENCE/failed.png"
ui.sh scroll 'desc=Save' > /dev/null
ui.sh tap 'desc=Save'
ui.sh wait 'text=Companies' 'desc=Aegean Sailing Ltd' > /dev/null
ui.sh shot "$EVIDENCE/added.png"
companies | tee "$EVIDENCE/companies.json" | jq -e '.[0] | [.status, .registeredName, .brandName, .country.name, .city, .zip, .address, .phone.rawValue, .email, .website, .vatCode, .vatNumber, .directorName]
  == ["ACTIVE", "Aegean Sailing Ltd", "Aegean Sailing", "Greece", "Athens", "10431", "1 Harbour Street", "6912345678", "office@example.com", "example.com", "EL", "123456789", "Nikos Sailor"]' > /dev/null
id=$(companies | jq -er '.[0].id')

step "Change the company" "Open the company while the backend fails and choose Try again; it shows its details. Change its name and save; the list shows the new name and the rest is kept."
fault.sh start GET "/api/companies/$id" 500
ui.sh tap 'desc=Aegean Sailing Ltd'
ui.sh tap 'text=Try again'
ui.sh wait 'text=Aegean Sailing Ltd' 'desc=Registered name' > /dev/null
test "$(ui.sh text 'desc=Brand name')" = 'Aegean Sailing'
ui.sh shot "$EVIDENCE/stored.png"
field 'Registered name' 'Ionian Sailing Ltd'
ui.sh scroll 'desc=Save' 12 > /dev/null
ui.sh tap 'desc=Save'
ui.sh wait 'desc=Ionian Sailing Ltd' > /dev/null
companies | jq -e --argjson id "$id" 'length == 1 and (.[0] | .id == $id and .registeredName == "Ionian Sailing Ltd" and .vatNumber == "123456789" and .country.name == "Greece")' > /dev/null

step "Delete the company" "With a second company, delete the first: choose Cancel, then delete it; the second one stays."
api.sh --as "$owner" POST /api/companies '{"registeredName":"Second Company","phone":{"dialCode":"30","rawValue":"6912345678","value":"306912345678"}}' > /dev/null
app.sh restart
app.sh open business/companies
ui.sh tap 'desc=Delete Ionian Sailing Ltd'
ui.sh wait 'text=Delete Ionian Sailing Ltd' > /dev/null
ui.sh shot "$EVIDENCE/confirm-delete.png"
ui.sh tap 'text=CANCEL'
ui.sh tap 'desc=Delete Ionian Sailing Ltd'
ui.sh tap 'text=DELETE'
ui.sh gone 'desc=Ionian Sailing Ltd' > /dev/null
ui.sh wait 'desc=Second Company' > /dev/null
ui.sh shot "$EVIDENCE/deleted.png"
test "$(companies | jq -r '[.[].registeredName] | join(",")')" = 'Second Company'
