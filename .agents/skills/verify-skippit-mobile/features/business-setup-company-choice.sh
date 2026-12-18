# Set up a listing, step 4, for an owner with a company: use the approved company, or add another.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/company-step.tsx src/components/business/setup/setup-form.tsx src/components/business/company-form.tsx src/components/product/fact-list.tsx src/hooks/use-companies.ts src/utils/listing.ts
# covers: /business/listings/[id]/setup
# expects: an owner with an approved company chooses it from a list, without those they deleted, and sees its details without a form (company-step.tsx: CompanyStep) -> Choose the approved company
# expects: Add new company opens an empty form, and the draft keeps the new company (company-step.tsx: CompanyStep, listing.ts: draftOf) -> Add another company
# expects: the approved company can be chosen again in place of the new one (company-step.tsx: CompanyStep) -> Choose it again
# expects: the step says when the companies cannot load, with a way to try again (company-step.tsx: CompanyStep) -> Choose the approved company
# expects: a company deleted since is no longer the draft's company (setup-form.tsx: SetupForm) -> Drop a deleted company
# expects: what is wrong with the approved company shows below its details (company-step.tsx: CompanyStep) -> Name the company's error
# deadline: 360

s=verify-business-company-${EPOCHSECONDS: -5}
owner=$s-owner@example.com
cleanup() { fault.sh stop; skipper.sh delete "$s" > /dev/null || true; }
skipper.sh create "$s" > /dev/null
skipper.sh delete "$s" > /dev/null
id=$(api.sh --as "$owner" POST /api/business/listings/skippers | jq -er .id)
deleted=$(api.sh --as "$owner" POST /api/companies '{"brandName":"Deleted Sailing","phone":{"dialCode":"30","rawValue":"6912345678","value":"306912345678"}}' | jq -er .id)
api.sh --as "$owner" DELETE "/api/companies/$deleted" > /dev/null
company() { api.sh --as "$owner" GET "/api/business/listings/skippers/$id" | jq -r '.values.company | "\(.registeredName)|\(.status)"'; }

step "Choose the approved company" "Log in and open the setup's Company Details step; the companies do not load at first, and Try again brings them. Choose the approved company. Its details show, with no field to change them, and Save & Exit keeps it."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
app.sh open business/listings
fault.sh start GET /api/companies 500 GET /api/companies 500
ui.sh tap 'text=Edit'
ui.sh tap 'desc=Company Details'
ui.sh wait 'text=Try again' > /dev/null
ui.sh shot "$EVIDENCE/companies-failed.png"
fault.sh stop
ui.sh tap 'text=Try again'
ui.sh tap 'desc=Company, Select a company'
ui.sh wait "desc=$s Sailing" > /dev/null
test "$(ui.sh has 'desc=Deleted Sailing' && echo shown || echo absent)" = absent
ui.sh tap "desc=$s Sailing"
ui.sh wait 'text=Company details' "text=$s Sailing Ltd" 'text=1 Harbour Street' 'text=+30 6912345678' > /dev/null
test "$(ui.sh has 'desc=Registered name' && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/approved.png"
ui.sh scroll 'desc=Save & Exit' > /dev/null
ui.sh tap 'desc=Save & Exit'
ui.sh wait 'text=Draft' > /dev/null
test "$(company)" = "$s Sailing Ltd|ACTIVE"

step "Add another company" "Open the step again and choose Add new company; an empty form shows. Enter a name and leave with Save & Exit; the draft has the new company."
ui.sh tap 'text=Edit'
ui.sh tap 'desc~=^Company Details'
ui.sh wait "desc=Company, $s Sailing" > /dev/null
ui.sh tap 'desc=Add new company'
ui.sh wait 'desc=Registered name' > /dev/null
test "$(ui.sh text 'desc=Registered name')" = ''
test "$(ui.sh has 'desc=Add new company' && echo shown || echo absent)" = absent
ui.sh type 'desc=Registered name' 'Second Company'
ui.sh shot "$EVIDENCE/new.png"
ui.sh scroll 'desc=Save & Exit' 12 > /dev/null
ui.sh tap 'desc=Save & Exit'
ui.sh wait 'text=Draft' > /dev/null
test "$(company)" = 'Second Company|DRAFT'
second=$(api.sh --as "$owner" GET /api/companies | jq -er '.[] | select(.registeredName == "Second Company") | .id')

step "Choose it again" "Open the step again; the new company's form shows. Choose the approved company; its details take the form's place."
ui.sh tap 'text=Edit'
ui.sh tap 'desc~=^Company Details'
ui.sh wait 'desc=Company, Second Company' 'desc=Registered name' > /dev/null
test "$(ui.sh text 'desc=Registered name')" = 'Second Company'
ui.sh tap 'desc=Company, Second Company'
ui.sh tap "desc=$s Sailing"
ui.sh wait 'text=Company details' > /dev/null

step "Drop a deleted company" "Go back without saving, delete the new company elsewhere and open the step again; no company is chosen and no form shows. Choose the approved company and leave with Save & Exit; the draft has it."
ui.sh tap 'desc=Navigate up'
ui.sh wait 'text=Draft' > /dev/null
api.sh --as "$owner" DELETE "/api/companies/$second" > /dev/null
ui.sh tap 'text=Edit'
ui.sh tap 'desc~=^Company Details'
ui.sh wait 'desc=Company, Select a company' > /dev/null
test "$(ui.sh has 'desc=Registered name' && echo shown || echo absent)" = absent
ui.sh shot "$EVIDENCE/dropped.png"
ui.sh tap 'desc=Company, Select a company'
ui.sh tap "desc=$s Sailing"
ui.sh scroll 'desc=Save & Exit' > /dev/null
ui.sh tap 'desc=Save & Exit'
ui.sh wait 'text=Draft' > /dev/null
test "$(company)" = "$s Sailing Ltd|ACTIVE"

step "Name the company's error" "Give the approved company a phone with three digits elsewhere, open the step again and choose Submit for Review; the step says the phone is not valid."
approved=$(api.sh --as "$owner" GET /api/companies | jq -ec '.[] | select(.status == "ACTIVE") | .phone = {dialCode: "30", rawValue: "123", value: "30123"}')
api.sh --as "$owner" PUT /api/companies "$approved" > /dev/null
ui.sh tap 'text=Edit'
ui.sh tap 'desc~=^Company Details'
ui.sh scroll 'desc=Submit for Review' > /dev/null
ui.sh tap 'desc=Submit for Review'
ui.sh wait 'text=Something is missing. Open the steps marked with “!” to complete them.' 'text=Phone is not valid' > /dev/null
ui.sh shot "$EVIDENCE/company-error.png"
