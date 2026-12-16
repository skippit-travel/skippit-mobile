# Set up a listing, step 1: your name, date of birth, phone and languages; leave and come back to the draft.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/business/setup/setup-form.tsx src/components/business/setup/setup-steps.tsx src/components/business/setup/personal-step.tsx src/components/general/birthday-field.tsx src/components/general/phone-field.tsx src/components/general/select-field.tsx src/components/general/field-frame.tsx src/utils/listing.ts src/app/business/listings/[id]/setup.tsx
# covers: /business/listings/[id]/setup, /business/listings
# expects: Back saves the step and returns to the one before (setup-form.tsx: SetupForm) -> Go back a step
# expects: Edit on a draft opens its setup, the public name follows the name fields, and Save & Exit keeps the draft and goes to Listings (listing-card.tsx: ListingCard, personal-step.tsx: PersonalStep, setup-form.tsx: onExit) -> Save and exit
# expects: when the draft cannot be saved, the step says so and keeps what was entered (setup-form.tsx: open) -> Show save failure
# expects: Next saves and opens the next step; a step with missing fields is marked, and shows what is missing (setup-form.tsx: errorOf, setup-steps.tsx: SetupSteps) -> Show what is missing
# expects: an impossible date, an age under 18 and a wrong phone are refused (birthday-field.tsx: BirthdayField, personal-step.tsx: PersonalStep) -> Refuse wrong values
# expects: with the fields right the step is marked Complete (setup-steps.tsx: SetupSteps, select-field.tsx: SelectField, phone-field.tsx: PhoneField) -> Complete the step
# deadline: 360

owner=verify-business-setup-personal-${EPOCHSECONDS: -5}@example.com
account.sh create "$owner" business Verify Personal > /dev/null
id=$(api.sh --as "$owner" POST /api/business/listings/skippers | jq -er .id)
listing=/api/business/listings/skippers/$id
cleanup() { fault.sh stop; }
saved() { api.sh --as "$owner" GET "$listing" | jq -e ".values | $1" > /dev/null; }

step "Save and exit" "Log in, open Edit on the draft, change the name and leave with Save & Exit; Listings shows and the draft has the name."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
app.sh open business/listings
ui.sh wait 'text=Draft' > /dev/null
ui.sh tap 'text=Edit'
ui.sh wait 'text=Display name on public profile: Verify P.' > /dev/null
ui.sh type 'desc=First name' Nikos
ui.sh type 'desc=Last name' Sailor
ui.sh wait 'text=Display name on public profile: Nikos S.' > /dev/null
ui.sh scroll 'desc=Save & Exit' > /dev/null
ui.sh tap 'desc=Save & Exit'
ui.sh wait 'text=Draft' 'text=Edit' > /dev/null
saved '.firstName == "Nikos" and .lastName == "Sailor"'

step "Show save failure" "Open it again, change the first name and choose Next while the backend fails; the step says the listing could not be saved and keeps the name."
ui.sh tap 'text=Edit'
ui.sh wait 'text=Display name on public profile: Nikos S.' > /dev/null
ui.sh type 'desc=First name' Petros
fault.sh start PUT "$listing" 500
ui.sh scroll 'desc=Next' > /dev/null
ui.sh tap 'desc=Next'
ui.sh wait 'text=Your listing could not be saved. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/not-saved.png"
ui.sh scroll 'desc=First name' 8 up > /dev/null
test "$(ui.sh text 'desc=First name')" = Petros

step "Show what is missing" "Choose Next; the Profile step opens. Go back to Personal Details, which is marked; it says the date of birth, the phone and the language are required."
ui.sh scroll 'desc=Next' > /dev/null
ui.sh tap 'desc=Next'
ui.sh wait 'text=Profile photo' > /dev/null
saved '.firstName == "Petros"'
ui.sh tap 'desc=Personal Details, This step has errors'
ui.sh wait 'desc=First name' > /dev/null
ui.sh shot "$EVIDENCE/missing-top.png"
ui.sh scroll 'text=Date of birth is required' > /dev/null
ui.sh scroll 'desc=Next' > /dev/null
ui.sh wait 'text=Phone is required' 'text=Language is required' > /dev/null
ui.sh shot "$EVIDENCE/missing.png"

step "Refuse wrong values" "Enter 31 February, then a birthday in 2020 and a phone with three digits, and choose Next; the date is called not real at once, and the step then refuses the age and the phone. A year cut short does not keep Next from saving the rest."
ui.sh scroll 'desc=Day' 8 up > /dev/null
ui.sh type 'desc=Day' 31
ui.sh type 'desc=Month' 2
ui.sh type 'desc=Year' 2020
ui.sh wait 'text=Enter a real date' > /dev/null
ui.sh shot "$EVIDENCE/not-real.png"
ui.sh type 'desc=Day' 20
ui.sh gone 'text=Enter a real date' > /dev/null
ui.sh scroll 'desc=Phone' > /dev/null
ui.sh type 'desc=Phone' 123
ui.sh scroll 'desc=Next' > /dev/null
ui.sh tap 'desc=Next'
ui.sh wait 'text=Profile photo' > /dev/null
ui.sh tap 'desc=Personal Details, This step has errors'
ui.sh scroll 'text=You should be at least 18 years old' > /dev/null
ui.sh scroll 'text=Phone is not valid' > /dev/null
ui.sh shot "$EVIDENCE/refused.png"
ui.sh type 'desc=Phone' 6912345678
ui.sh scroll 'desc=Year' 8 up > /dev/null
ui.sh type 'desc=Year' 198
ui.sh scroll 'desc=Next' > /dev/null
ui.sh tap 'desc=Next'
ui.sh wait 'text=Profile photo' > /dev/null
saved '.birthday == "2020-02-20" and .phone.rawValue == "6912345678"'
ui.sh tap 'desc=Personal Details, This step has errors'

step "Complete the step" "Correct the year, choose two languages and choose Next; Personal Details is marked Complete and the draft has the values."
ui.sh scroll 'desc=Year' > /dev/null
ui.sh type 'desc=Year' 1985
ui.sh scroll 'desc=Select language, Choose' > /dev/null
ui.sh tap 'desc=Select language, Choose'
ui.sh tap 'desc=English'
ui.sh wait 'desc=Select all' > /dev/null
ui.sh shot "$EVIDENCE/languages.png"
ui.sh tap 'desc=Done'
ui.sh wait 'desc=Select language, English' > /dev/null
ui.sh scroll 'desc=Next' > /dev/null
ui.sh tap 'desc=Next'
ui.sh wait 'desc=Personal Details, Complete' 'text=Profile photo' > /dev/null
ui.sh shot "$EVIDENCE/complete.png"
saved '.birthday == "1985-02-20" and .phone.rawValue == "6912345678" and [.languages[].description] == ["English"]'

step "Go back a step" "Choose Back on the Profile step with a new description; Personal Details shows, and the draft has the description."
ui.sh scroll 'desc=Description' > /dev/null
ui.sh type 'desc=Description' 'Sailing since 2001'
ui.sh scroll 'desc=Back' 12 > /dev/null
ui.sh tap 'desc=Back'
ui.sh wait 'desc=First name' > /dev/null
saved '.bio == "Sailing since 2001"'
