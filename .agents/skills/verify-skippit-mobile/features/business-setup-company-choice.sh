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
# deadline: 600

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
maestro.sh flow choose-the-approved-company <<EOF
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
fault.sh start GET /api/companies 500 GET /api/companies 500
maestro.sh flow choose-the-approved-company-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit'
- tapOn:
    text: 'Company Details'
- extendedWaitUntil:
    visible:
      text: 'Try again'
    timeout: 20000
- takeScreenshot: companies-failed
EOF
mv "$VERIFY_DIR/companies-failed.png" "$EVIDENCE/companies-failed.png"
fault.sh stop
maestro.sh flow choose-the-approved-company-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Try again'
- tapOn:
    text: 'Company, Select a company'
- extendedWaitUntil:
    visible:
      text: '$s Sailing'
    timeout: 20000
EOF
test "$(ui.sh has 'desc=Deleted Sailing' && echo shown || echo absent)" = absent
maestro.sh flow choose-the-approved-company-4 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '$s Sailing'
- extendedWaitUntil:
    visible:
      text: 'Company details'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$s Sailing Ltd'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '1 Harbour Street'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '\\+30 6912345678'
    timeout: 20000
EOF
test "$(ui.sh has 'desc=Registered name' && echo shown || echo absent)" = absent
maestro.sh flow choose-the-approved-company-5 <<EOF
- takeScreenshot: approved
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
EOF
mv "$VERIFY_DIR/approved.png" "$EVIDENCE/approved.png"
test "$(company)" = "$s Sailing Ltd|ACTIVE"

step "Add another company" "Open the step again and choose Add new company; an empty form shows. Enter a name and leave with Save & Exit; the draft has the new company."
maestro.sh flow add-another-company <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit'
- tapOn:
    text: '^Company Details.*'
- extendedWaitUntil:
    visible:
      text: 'Company, $s Sailing'
    timeout: 20000
- tapOn:
    text: 'Add new company'
- extendedWaitUntil:
    visible:
      text: 'Registered name'
    timeout: 20000
EOF
test "$(ui.sh text 'desc=Registered name')" = ''
test "$(ui.sh has 'desc=Add new company' && echo shown || echo absent)" = absent
maestro.sh flow add-another-company-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Registered name'
- eraseText: 50
- inputText: 'Second Company'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- takeScreenshot: new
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
EOF
mv "$VERIFY_DIR/new.png" "$EVIDENCE/new.png"
test "$(company)" = 'Second Company|DRAFT'
second=$(api.sh --as "$owner" GET /api/companies | jq -er '.[] | select(.registeredName == "Second Company") | .id')

step "Choose it again" "Open the step again; the new company's form shows. Choose the approved company; its details take the form's place."
maestro.sh flow choose-it-again <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit'
- tapOn:
    text: '^Company Details.*'
- extendedWaitUntil:
    visible:
      text: 'Company, Second Company'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Registered name'
    timeout: 20000
EOF
test "$(ui.sh text 'desc=Registered name')" = 'Second Company'
maestro.sh flow choose-it-again-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Company, Second Company'
- tapOn:
    text: '$s Sailing'
- extendedWaitUntil:
    visible:
      text: 'Company details'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$s Sailing Ltd'
    timeout: 20000
EOF

step "Drop a deleted company" "Go back without saving, delete the new company elsewhere and open the step again; no company is chosen and no form shows. Choose the approved company and leave with Save & Exit; the draft has it."
maestro.sh flow drop-a-deleted-company <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Navigate up'
- extendedWaitUntil:
    visible:
      text: 'Draft'
    timeout: 20000
EOF
api.sh --as "$owner" DELETE "/api/companies/$second" > /dev/null
maestro.sh flow drop-a-deleted-company-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit'
- tapOn:
    text: '^Company Details.*'
- extendedWaitUntil:
    visible:
      text: 'Company, Select a company'
    timeout: 20000
EOF
test "$(ui.sh has 'desc=Registered name' && echo shown || echo absent)" = absent
maestro.sh flow drop-a-deleted-company-3 <<EOF
- takeScreenshot: dropped
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Company, Select a company'
- tapOn:
    text: '$s Sailing'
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
EOF
mv "$VERIFY_DIR/dropped.png" "$EVIDENCE/dropped.png"
test "$(company)" = "$s Sailing Ltd|ACTIVE"

step "Name the company's error" "Give the approved company a phone with three digits elsewhere, open the step again and choose Submit for Review; the step says the phone is not valid."
approved=$(api.sh --as "$owner" GET /api/companies | jq -ec '.[] | select(.status == "ACTIVE") | .phone = {dialCode: "30", rawValue: "123", value: "30123"}')
api.sh --as "$owner" PUT /api/companies "$approved" > /dev/null
maestro.sh flow name-the-company-s-error <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit'
- tapOn:
    text: '^Company Details.*'
- scrollUntilVisible:
    element:
      text: 'Submit for Review'
    direction: DOWN
    timeout: 20000
- tapOn:
    text: 'Submit for Review'
- extendedWaitUntil:
    visible:
      text: 'Phone is not valid'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Something is missing\\. Open the steps marked with “!” to complete them\\.'
    direction: DOWN
    timeout: 20000
- takeScreenshot: company-error
EOF
mv "$VERIFY_DIR/company-error.png" "$EVIDENCE/company-error.png"
