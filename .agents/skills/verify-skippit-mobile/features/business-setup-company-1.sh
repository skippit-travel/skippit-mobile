# Set up a listing, step 4: the details and logo of your first company, and submitting with something missing.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/company-step.tsx src/components/business/setup/setup-form.tsx src/components/business/company-form.tsx src/components/general/select-field.tsx src/components/general/phone-field.tsx src/components/general/photo-buttons.tsx src/hooks/use-commons.ts src/utils/listing.ts
# covers: /business/listings/[id]/setup
# expects: an owner without a company gets the form at once, with no company to choose (company-step.tsx: CompanyStep) -> Add a logo
# expects: the logo can be added before the company has any details; a failed upload says so (company-form.tsx: CompanyForm) -> Add a logo
# expects: submitting with something missing says so, marks the steps with errors and shows what the company misses (setup-form.tsx: onSubmit, company-step.tsx: CompanyStep) -> Submit too early
# expects: the company's details are saved with the draft (company-form.tsx: CompanyForm, listing.ts: draftOf) -> Fill the company
# expects: Delete photo removes the logo (company-form.tsx: onDeleteLogo) -> Delete the logo
# deadline: 300

owner=verify-business-setup-company-1-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Company > /dev/null
id=$(api.sh --as "$owner" POST /api/business/listings/skippers | jq -er .id)
listing=/api/business/listings/skippers/$id
cleanup() { fault.sh stop; photo.sh remove; }
saved() { api.sh --as "$owner" GET "$listing" | jq -e ".values.company | $1" > /dev/null; }
field() { ui.sh scroll "desc=$1" > /dev/null; ui.sh type "desc=$1" "$2"; }
pick() {
  ui.sh tap 'desc=Choose a photo: Logo'
  ui.sh tap 'desc~=^Photo taken on'
}

step "Add a logo" "Log in and open the setup's Company Details step; its form shows with no company to choose. Choose a logo while the backend fails, then again; the second time it shows."
photo.sh add
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
app.sh open "business/listings/$id/setup"
ui.sh tap 'desc=Company Details'
ui.sh wait 'text=Company Name' 'desc=Registered name' > /dev/null
test "$(ui.sh has 'desc=Add new company' && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/form.png"
ui.sh scroll 'desc=Submit for Review' > /dev/null
fault.sh start POST /api/ 500
pick
ui.sh wait 'desc=Choose a photo: Logo' > /dev/null
ui.sh wait 'text=The upload failed. Please try again.' > /dev/null
pick
ui.sh wait 'desc=Logo' 'desc=Delete photo' > /dev/null
ui.sh shot "$EVIDENCE/logo.png"

step "Submit too early" "Choose Submit for Review; it says something is missing, the other steps are marked, and the company's fields say what they need."
ui.sh scroll 'desc=Submit for Review' > /dev/null
ui.sh tap 'desc=Submit for Review'
ui.sh scroll 'text=Something is missing. Open the steps marked with “!” to complete them.' > /dev/null
ui.sh shot "$EVIDENCE/incomplete.png"
ui.sh scroll 'desc=Personal Details, This step has errors' 12 up > /dev/null
ui.sh wait 'desc=Profile, This step has errors' 'desc=Licence, This step has errors' 'desc=Company Details, This step has errors' 'text=Registered name is required' 'text=Brand name is required' > /dev/null
ui.sh shot "$EVIDENCE/errors.png"
saved '.status == "DRAFT" and .logo != null'

step "Fill the company" "Fill every field and choose Save & Exit; Listings shows, and the draft has the company's details and its logo."
field 'Registered name' 'Aegean Sailing Ltd'
field 'Brand name' 'Aegean Sailing'
ui.sh scroll 'desc=Country, Select a country' > /dev/null
ui.sh tap 'desc=Country, Select a country'
ui.sh tap 'desc=Greece'
field State Attica
field City Athens
field 'Zip code' 10431
field 'Main address' '1 Harbour Street'
field 'Secondary address' 'Floor 2'
field Phone 6912345678
field Email office@example.com
field Website example.com
field 'VAT code' EL
field 'VAT number' 123456789
field 'Director name' 'Nikos Sailor'
ui.sh scroll 'desc=Save & Exit' > /dev/null
ui.sh shot "$EVIDENCE/filled.png"
ui.sh tap 'desc=Save & Exit'
ui.sh wait 'text=Draft' > /dev/null
api.sh --as "$owner" GET "$listing" | jq .values.company > "$EVIDENCE/company.json"
saved '[.registeredName, .brandName, .country.name, .state, .city, .zip, .address, .address2, .phone.rawValue, .email, .website, .vatCode, .vatNumber, .directorName]
  == ["Aegean Sailing Ltd", "Aegean Sailing", "Greece", "Attica", "Athens", "10431", "1 Harbour Street", "Floor 2", "6912345678", "office@example.com", "example.com", "EL", "123456789", "Nikos Sailor"] and .logo != null'

step "Delete the logo" "Open the step again; Company Details is marked Complete. Delete the logo; it is gone from the step and from the company."
ui.sh tap 'text=Edit'
ui.sh tap 'desc=Company Details, Complete'
ui.sh wait 'desc=Registered name' > /dev/null
test "$(ui.sh text 'desc=Registered name')" = 'Aegean Sailing Ltd'
ui.sh scroll 'desc=Delete photo' 12 > /dev/null
ui.sh tap 'desc=Delete photo'
ui.sh gone 'desc=Delete photo' > /dev/null
saved '.logo == null'
