# Set up a listing, step 3: the boats you can skipper, your licences and your qualifications.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/licence-step.tsx src/components/business/setup/setup-form.tsx src/components/business/listing-qualifications.tsx src/components/business/document-field.tsx src/components/general/select-field.tsx src/components/general/checkbox-field.tsx src/hooks/use-commons.ts src/utils/photo.ts
# covers: /business/listings/[id]/setup
# expects: a left step says a licence type and a qualification are required (licence-step.tsx: LicenceStep) -> Show what is missing
# expects: Add stays off until a licence and its photo are chosen; a failed upload says so, and the added licence shows on the step (listing-qualifications.tsx: AddForm, document-field.tsx: DocumentField) -> Add a licence
# expects: a qualification that is not in the list takes a title of its own (listing-qualifications.tsx: AddForm) -> Add another qualification
# expects: a removed qualification is gone; a failed removal says so and keeps it (licence-step.tsx: onRemove) -> Remove a qualification
# expects: with a licence type and a qualification the step is marked Complete (licence-step.tsx: LicenceStep) -> Complete the step
# expects: the only qualification can be removed too (licence-step.tsx: onRemove) -> Remove the last qualification
# deadline: 300

owner=verify-business-setup-licence-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Licence > /dev/null
id=$(api.sh --as "$owner" POST /api/business/listings/skippers | jq -er .id)
listing=/api/business/listings/skippers/$id
cleanup() { fault.sh stop; photo.sh remove; }
saved() { api.sh --as "$owner" GET "$listing" | jq -e ".values | $1" > /dev/null; }

step "Show what is missing" "Log in, open the setup's Licence step, leave it for Profile and come back; it says a licence type and a qualification are required."
photo.sh add
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
app.sh open "business/listings/$id/setup"
ui.sh tap 'desc=Licence'
ui.sh wait 'text=Licence Type' > /dev/null
ui.sh tap 'desc~=^Profile'
ui.sh wait 'text=Profile photo' > /dev/null
ui.sh tap 'desc=Licence, This step has errors'
ui.sh wait 'text=Please select your licence type' > /dev/null
ui.sh scroll 'text=At least one qualification is required' > /dev/null
ui.sh shot "$EVIDENCE/missing.png"

step "Add a licence" "Open Add licence; Add is off until a licence and a photo are chosen. Adding it while the backend fails says so; adding it again shows it on the step."
ui.sh tap 'desc=Add licence'
test "$(ui.sh enabled 'desc=Add')" = false
ui.sh tap 'desc=Licence, Choose one'
ui.sh type 'desc=Search' Coastal
ui.sh tap 'desc=RYA/MCA Yachtmaster™ Coastal'
ui.sh wait 'desc=Licence, RYA/MCA Yachtmaster™ Coastal' > /dev/null
test "$(ui.sh enabled 'desc=Add')" = false
ui.sh tap 'desc=Choose a photo: Upload a photo of your licence'
ui.sh tap 'desc~=^Photo taken on'
ui.sh wait 'desc=Upload a photo of your licence' > /dev/null
ui.sh shot "$EVIDENCE/add-licence.png"
fault.sh start POST "$listing/qualifications" 500
ui.sh tap 'desc=Add'
ui.sh wait 'text=The upload failed. Please try again.' > /dev/null
ui.sh tap 'desc=Add'
ui.sh wait 'desc=Remove RYA/MCA Yachtmaster™ Coastal' 'desc=Add licence' > /dev/null

step "Add another qualification" "Open Add qualification, choose Other, name it and choose a photo; it shows on the step."
ui.sh scroll 'desc=Add qualification' > /dev/null
ui.sh tap 'desc=Add qualification'
ui.sh tap 'desc=Qualification, Choose one'
ui.sh tap 'desc=Other'
ui.sh type 'desc=Custom qualification title' 'Dive guide'
ui.sh tap 'desc=Choose a photo: Upload a photo of your qualification'
ui.sh tap 'desc~=^Photo taken on'
ui.sh wait 'desc=Upload a photo of your qualification' > /dev/null
ui.sh tap 'desc=Add'
ui.sh wait 'desc=Remove Dive guide' > /dev/null
ui.sh shot "$EVIDENCE/qualifications.png"
saved '[.qualifications[] | .other // .qualification.title] | sort == ["Dive guide", "RYA/MCA Yachtmaster™ Coastal"]'

step "Remove a qualification" "Remove the qualification while the backend fails, then remove it; it stays the first time and is gone the second."
fault.sh start DELETE "$listing/qualifications" 500
ui.sh tap 'desc=Remove Dive guide'
ui.sh wait 'text=Your listing could not be saved. Please try again.' 'desc=Remove Dive guide' > /dev/null
ui.sh tap 'desc=Remove Dive guide'
ui.sh gone 'desc=Remove Dive guide' > /dev/null
saved '.qualifications | length == 1'

step "Complete the step" "Choose Sailboat and then Next; Licence is marked Complete and the draft has the type."
ui.sh scroll 'desc=Sailboat' 8 up > /dev/null
ui.sh tap 'desc=Sailboat'
ui.sh scroll 'desc=Next' > /dev/null
ui.sh tap 'desc=Next'
ui.sh wait 'desc=Licence, Complete' 'text=Company Name' > /dev/null
ui.sh shot "$EVIDENCE/complete.png"
saved '.licenceTypes == ["SAILBOAT"]'

step "Remove the last qualification" "Open Licence again and remove the licence; the draft has no qualification left."
ui.sh tap 'desc=Licence, Complete'
ui.sh scroll 'desc=Remove RYA/MCA Yachtmaster™ Coastal' > /dev/null
ui.sh tap 'desc=Remove RYA/MCA Yachtmaster™ Coastal'
ui.sh gone 'desc=Remove RYA/MCA Yachtmaster™ Coastal' > /dev/null
saved '.qualifications | length == 0'
