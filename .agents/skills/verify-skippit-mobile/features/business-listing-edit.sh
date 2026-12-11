# Edit the profile of your listing: its description, languages, regions, phone and date of birth.
# touches: src/app/business/listings/[id]/index.tsx src/app/business/listings/[id]/edit/[field].tsx src/components/business/listing-editors.tsx src/components/business/listing-screen.tsx src/components/settings/settings-row.tsx src/components/general/select-field.tsx src/components/general/phone-field.tsx src/components/general/birthday-field.tsx src/utils/listing.ts
# covers: /business/listings/[id], /business/listings/[id]/edit/[field], /profiles/[id]
# expects: a profile that fails to load says so, and Try again loads it (listing-screen.tsx: ListingScreen) -> Load the profile
# expects: the name, licence types and qualifications are shown without an editor, with the address to write to (listings/[id]/index.tsx: Profile) -> Load the profile
# expects: an empty description is refused, a failed save says so and keeps the text, and a saved one shows on the profile and to guests (listing-editors.tsx: FieldEditor, BioEditor) -> Change the description
# expects: the languages and the regions are chosen from lists, and at least one is required (listing-editors.tsx: LanguagesEditor, RegionsEditor) -> Change languages and regions
# expects: a wrong phone and an age under 18 are refused, and right ones are saved (listing-editors.tsx: PhoneEditor, BirthEditor) -> Change phone and birthday
# deadline: 300

s=verify-business-listing-edit
owner=$s-owner@example.com
cleanup() {
  fault.sh stop
  skipper.sh delete "$s" > /dev/null || true
}
id=$(skipper.sh create "$s" | jq -er .skipperId)
listing=/api/business/listings/skippers/$id
saved() { api.sh --as "$owner" GET "$listing" | jq -e ".values | $1" > /dev/null; }

step "Load the profile" "Log in and open Edit on the listing while the backend fails; it says so, and Try again shows the profile, with no editor for the name."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$owner"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh wait 'desc=Personal & Security' > /dev/null
app.sh open business/listings
ui.sh wait 'text=Edit' > /dev/null
fault.sh start GET "$listing" 500
ui.sh tap 'text=Edit'
ui.sh tap 'text=Try again'
ui.sh wait 'desc~=^Photos' 'desc~=^Description' 'desc~=^Speaks, (Greek, English|English, Greek)$' 'desc=Travels to, Cyclades' 'desc=Phone, +30 6912345678' 'desc=Date of Birth, 20 May 1985' > /dev/null
ui.sh shot "$EVIDENCE/profile.png"
ui.sh scroll 'text=To change your name, licence types or qualifications, write to support@skippit.com.' > /dev/null
ui.sh wait 'desc~=^Licence Types, (Sailboat, Motorboat|Motorboat, Sailboat)$' > /dev/null
ui.sh shot "$EVIDENCE/fixed.png"

step "Change the description" "Clear the description and save, which is refused; enter one and save while the backend fails, then save; it shows on the profile and on the page guests see."
ui.sh scroll 'desc~=^Description' 8 up > /dev/null
ui.sh tap 'desc~=^Description, '
ui.sh type 'desc=Description' ''
ui.sh tap 'desc=Save'
ui.sh wait 'text=A short description of yourself is required' > /dev/null
ui.sh type 'desc=Description' 'Calm seas and good food'
fault.sh start PUT "$listing/bio" 500
ui.sh tap 'desc=Save'
ui.sh wait 'text=Your change could not be saved. Please try again.' > /dev/null
ui.sh shot "$EVIDENCE/not-saved.png"
ui.sh tap 'desc=Save'
ui.sh wait 'desc=Description, Calm seas and good food' > /dev/null
app.sh open "profiles/$id"
ui.sh wait 'text=Calm seas and good food' 'text=About me' > /dev/null
ui.sh shot "$EVIDENCE/guest.png"
adb shell input keyevent KEYCODE_BACK

step "Change languages and regions" "Take Greek off the languages and save; then take the only region off, which is refused, and choose it again."
ui.sh tap 'desc~=^Speaks, '
ui.sh tap 'desc=Select language, English, Greek'
ui.sh tap 'desc=Greek'
ui.sh tap 'desc=Done'
ui.sh wait 'desc=Select language, English' > /dev/null
ui.sh tap 'desc=Save'
ui.sh tap 'desc=Travels to, Cyclades'
ui.sh tap 'desc~=^Select regions'
ui.sh tap 'desc=Cyclades'
ui.sh tap 'desc=Done'
ui.sh wait 'desc=Select regions, Choose' > /dev/null
ui.sh tap 'desc=Save'
ui.sh wait 'text=Choose at least one region' > /dev/null
ui.sh shot "$EVIDENCE/region-required.png"
ui.sh tap 'desc=Select regions, Choose'
ui.sh tap 'desc=Cyclades'
ui.sh tap 'desc=Done'
ui.sh tap 'desc=Save'
ui.sh wait 'desc=Speaks, English' 'desc=Travels to, Cyclades' > /dev/null
saved '[.languages[].description] == ["English"] and [.regions[].name] == ["Cyclades"]'

step "Change phone and birthday" "Save a phone with three digits and a birthday in 2020, which are refused, then right ones; the profile shows them."
ui.sh tap 'desc=Phone, +30 6912345678'
ui.sh type 'desc=Phone' 123
ui.sh tap 'desc=Save'
ui.sh wait 'text=Phone is not valid' > /dev/null
ui.sh shot "$EVIDENCE/phone-refused.png"
ui.sh type 'desc=Phone' 6987654321
ui.sh tap 'desc=Save'
ui.sh wait 'desc=Phone, +30 6987654321' > /dev/null
ui.sh tap 'desc=Date of Birth, 20 May 1985'
ui.sh type 'desc=Year' 2020
ui.sh tap 'desc=Save'
ui.sh wait 'text=You should be at least 18 years old' > /dev/null
ui.sh type 'desc=Year' 1990
ui.sh tap 'desc=Save'
ui.sh wait 'desc=Date of Birth, 20 May 1990' > /dev/null
ui.sh shot "$EVIDENCE/changed.png"
saved '.phone.rawValue == "6987654321" and .birthday == "1990-05-20"'
