# Give a company its logo: a logo chosen first makes a draft company, which the form completes later.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/company-form.tsx src/components/business/company-editor.tsx src/app/business/companies/index.tsx src/components/general/photo-buttons.tsx src/utils/photo.ts src/actions/refresh.ts
# covers: /business/companies, /business/companies/add, /business/companies/[id]
# expects: a logo that cannot be uploaded says so (company-form.tsx: CompanyForm, company-editor.tsx: CompanyEditor) -> Start with the logo
# expects: a logo on a new company makes a draft that the list shows as Company # (company-form.tsx: CompanyForm, companies/index.tsx: CompaniesScreen) -> Start with the logo
# expects: Save waits for a logo that is uploading (company-form.tsx: CompanyForm, company-editor.tsx: CompanyEditor) -> Start with the logo
# expects: a draft opens titled Companies, with its logo, and saving its details completes it with the logo kept (company-editor.tsx: CompanyEditor) -> Complete the draft
# expects: Delete photo removes the logo at once and keeps the rest of the company (company-form.tsx: onDeleteLogo) -> Delete the logo
# deadline: 240

owner=verify-logo-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Logo > /dev/null
cleanup() { fault.sh stop; photo.sh remove; }
company() { api.sh --as "$owner" GET /api/companies | jq -er ".[0] | $1"; }
field() { ui.sh scroll "desc=$1" > /dev/null; ui.sh type "desc=$1" "$2"; }
pick() {
  ui.sh tap 'desc=Choose a photo: Logo'
  ui.sh tap 'desc~=^Photo taken on'
}

step "Start with the logo" "Log in and add a company by choosing a logo, first while the upload fails, then again. Save is off during the upload. The logo shows, and the list has the draft as Company #."
photo.sh add
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Dashboard' > /dev/null
app.sh open business/companies
ui.sh tap 'desc=Add company'
ui.sh scroll 'desc=Choose a photo: Logo' 12 > /dev/null
fault.sh start POST /api/companies/logo 500
pick
ui.sh wait 'desc=Choose a photo: Logo' > /dev/null
ui.sh scroll 'text=The upload failed. Please try again.' > /dev/null
fault.sh start POST /api/companies/logo +8
pick
ui.sh wait 'desc=Choose a photo: Logo' > /dev/null
ui.sh scroll 'desc=Save' > /dev/null
test "$(ui.sh enabled 'desc=Save')" = false
wait_for 20 ui.sh has 'desc=Logo' > /dev/null
ui.sh scroll 'desc=Delete photo' > /dev/null
ui.sh scroll 'desc=Save' > /dev/null
test "$(ui.sh enabled 'desc=Save')" = true
ui.sh shot "$EVIDENCE/logo.png"
id=$(company .id)
test "$(company '"\(.status)|\(.logo != null)"')" = 'DRAFT|true'
adb shell input keyevent KEYCODE_BACK
ui.sh wait "desc=Company #$id" > /dev/null
ui.sh shot "$EVIDENCE/draft.png"

step "Complete the draft" "Open the draft; its title is Companies. Fill its details and save; the list shows its name, and the company is active with its logo."
ui.sh tap "desc=Company #$id"
ui.sh wait 'text=Companies' 'desc=Registered name' > /dev/null
field 'Registered name' 'Logo Sailing Ltd'
field 'Brand name' 'Logo Sailing'
ui.sh scroll 'desc=Country, Select a country' > /dev/null
ui.sh tap 'desc=Country, Select a country'
ui.sh tap 'desc=Greece'
field City Athens
field 'Zip code' 10431
field 'Main address' '1 Harbour Street'
field Phone 6912345678
field Email office@example.com
field 'VAT code' EL
field 'VAT number' 123456789
field 'Director name' 'Nikos Sailor'
ui.sh scroll 'desc=Save' > /dev/null
ui.sh tap 'desc=Save'
ui.sh wait 'desc=Logo Sailing Ltd' > /dev/null
test "$(company '"\(.id)|\(.status)|\(.logo != null)"')" = "$id|ACTIVE|true"

step "Delete the logo" "Open the company and delete its logo; it is gone from the form and the company, and the rest stays."
ui.sh tap 'desc=Logo Sailing Ltd'
ui.sh scroll 'desc=Delete photo' 12 > /dev/null
ui.sh shot "$EVIDENCE/stored-logo.png"
ui.sh tap 'desc=Delete photo'
ui.sh gone 'desc=Delete photo' > /dev/null
test "$(ui.sh text 'desc=Director name')" = 'Nikos Sailor'
test "$(company '"\(.logo == null)|\(.registeredName)"')" = 'true|Logo Sailing Ltd'
