# Edit the profile of your listing: its description, languages, the places it departs from and cruises around, phone and date of birth.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/app/business/listings/[id]/index.tsx src/app/business/listings/[id]/edit/[field].tsx src/components/business/listing-editors.tsx src/components/business/listing-screen.tsx src/components/settings/settings-row.tsx src/components/general/select-field.tsx src/components/general/places-field.tsx src/components/general/phone-field.tsx src/components/general/birthday-field.tsx src/utils/listing.ts src/utils/shapes/listing-def.ts
# covers: /business/listings/[id], /business/listings/[id]/edit/[field], /profiles/[id]
# expects: a profile that fails to load says so, and Try again loads it (listing-screen.tsx: ListingScreen) -> Load the profile
# expects: the name, licence types and qualifications are shown without an editor, with the address to write to (listings/[id]/index.tsx: Profile) -> Load the profile
# expects: an empty description is refused, a failed save says so and keeps the text, and a saved one shows on the profile and to guests (listing-editors.tsx: FieldEditor, listing-editors.tsx: onSave, listing-editors.tsx: BioEditor) -> Change the description
# expects: the languages are chosen from a list and at least one is required (listing-editors.tsx: LanguagesEditor) -> Change languages and places
# expects: departure places are added by searching and removed one by one, at least one is required, and the skipper then departs from every marina inside them (listing-editors.tsx: DepartureAreasEditor, places-field.tsx: PlacesField) -> Change languages and places
# expects: cruising places are added by searching, and none is required (listing-editors.tsx: CruisingAreasEditor) -> Change languages and places
# expects: a wrong phone and an age under 18 are refused, and right ones are saved (listing-editors.tsx: PhoneEditor, BirthEditor) -> Change phone and birthday
# deadline: 600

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
maestro.sh flow load-the-profile <<EOF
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
maestro.sh flow load-the-profile-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Edit'
    timeout: 20000
EOF
fault.sh start GET "$listing" 500
maestro.sh flow load-the-profile-3 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Edit'
- tapOn:
    text: 'Try again'
- extendedWaitUntil:
    visible:
      text: '^Photos.*'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Description.*'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Speaks, (Greek, English|English, Greek)\$'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Departs from, Olympic Marina, Lavrio'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Cruises around, Cyclades, Greece'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Phone, \\+30 6912345678'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Date of Birth, 20 May 1985'
    timeout: 20000
- takeScreenshot: profile
- scrollUntilVisible:
    element:
      text: 'To change your name, licence types or qualifications, write to support@skippit\\.com\\.'
    direction: DOWN
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '^Licence Types, (Sailboat, Motorboat|Motorboat, Sailboat)\$'
    timeout: 20000
- takeScreenshot: fixed
EOF
mv "$VERIFY_DIR/profile.png" "$EVIDENCE/profile.png"
mv "$VERIFY_DIR/fixed.png" "$EVIDENCE/fixed.png"

step "Change the description" "Clear the description and save, which is refused; enter one and save while the backend fails, then save; it shows on the profile and on the page guests see."
maestro.sh flow change-the-description <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- scrollUntilVisible:
    element:
      text: '^Description.*'
    direction: UP
    timeout: 20000
- tapOn:
    text: '^Description, .*'
- tapOn:
    text: 'Description'
    index: 1
    point: 95%,95%
- eraseText: 100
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
      text: 'A short description of yourself is required'
    timeout: 20000
- tapOn:
    text: 'Description'
    index: 1
    point: 95%,95%
- eraseText: 100
- inputText: 'Calm seas and good food'
EOF
fault.sh start PUT "$listing/bio" 500
maestro.sh flow change-the-description-2 <<EOF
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
      text: 'Your change could not be saved\\. Please try again\\.'
    timeout: 20000
- takeScreenshot: not-saved
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Description, Calm seas and good food'
    timeout: 20000
EOF
mv "$VERIFY_DIR/not-saved.png" "$EVIDENCE/not-saved.png"
app.sh open "profiles/$id"
maestro.sh flow change-the-description-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Calm seas and good food'
    timeout: 20000
- scrollUntilVisible:
    element:
      text: 'Where I sail'
    direction: DOWN
    timeout: 20000
- takeScreenshot: guest
- back
EOF
mv "$VERIFY_DIR/guest.png" "$EVIDENCE/guest.png"

step "Change languages and places" "Take Greek off the languages and save; take Olympic Marina, the only departure place, off, which is refused, then add the Dodecanese and save; add the Ionian Islands to the cruising places and save. The skipper now departs from the Dodecanese marinas."
maestro.sh flow change-languages-and-places <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: '^Speaks, .*'
- tapOn:
    text: 'Select language, English, Greek'
- tapOn:
    text: 'Greek'
- tapOn:
    text: 'Done'
- extendedWaitUntil:
    visible:
      text: 'Select language, English'
    timeout: 20000
- tapOn:
    text: 'Save'
- tapOn:
    text: 'Departs from, Olympic Marina, Lavrio'
- tapOn:
    text: 'Remove Olympic Marina'
- extendedWaitUntil:
    notVisible:
      text: 'Remove Olympic Marina'
    timeout: 20000
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Choose at least one place you depart from'
    timeout: 20000
- takeScreenshot: departure-required
- tapOn:
    text: 'Add a departure area'
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: 'Dodec'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Dodecanese, Greece'
- extendedWaitUntil:
    visible:
      text: 'Remove Dodecanese'
    timeout: 20000
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: 'Speaks, English'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Departs from, Dodecanese, Greece'
    timeout: 20000
- tapOn:
    text: 'Cruises around, Cyclades, Greece'
- tapOn:
    text: 'Add a cruising area'
- tapOn:
    text: 'Search islands, regions and marinas'
- eraseText: 50
- inputText: 'Ionian'
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Ionian Islands, Greece'
- extendedWaitUntil:
    visible:
      text: 'Remove Cyclades'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Remove Ionian Islands'
    timeout: 20000
- tapOn:
    text: 'Save'
- extendedWaitUntil:
    visible:
      text: '^Cruises around, Cyclades, Greece.+Ionian Islands, Greece\$'
    timeout: 20000
- takeScreenshot: places
EOF
mv "$VERIFY_DIR/departure-required.png" "$EVIDENCE/departure-required.png"
mv "$VERIFY_DIR/places.png" "$EVIDENCE/places.png"
saved '[.languages[].description] == ["English"] and [.departureAreas[].name] == ["Dodecanese"] and [.cruisingAreas[].name] == ["Cyclades", "Ionian Islands"]'
api.sh GET "/api/product/crew/$id/departures" | tee "$EVIDENCE/departures.json" | jq -e '[.[].name] == ["Kos Marina", "Rhodes Marina"]' > /dev/null

step "Change phone and birthday" "Save a phone with three digits and a birthday in 2020, which are refused, then right ones; the profile shows them."
maestro.sh flow change-phone-and-birthday <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Phone, \\+30 6912345678'
- tapOn:
    text: 'Phone'
    index: 1
- eraseText: 50
- inputText: '123'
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
      text: 'Phone is not valid'
    timeout: 20000
- takeScreenshot: phone-refused
- tapOn:
    text: 'Phone'
    index: 1
- eraseText: 50
- inputText: '6987654321'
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
      text: 'Phone, \\+30 6987654321'
    timeout: 20000
- tapOn:
    text: 'Date of Birth, 20 May 1985'
- tapOn:
    text: 'Year'
    index: 1
- eraseText: 50
- inputText: '2020'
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
      text: 'You should be at least 18 years old'
    timeout: 20000
- tapOn:
    text: 'Year'
    index: 1
- eraseText: 50
- inputText: '1990'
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
      text: 'Date of Birth, 20 May 1990'
    timeout: 20000
- takeScreenshot: changed
EOF
mv "$VERIFY_DIR/phone-refused.png" "$EVIDENCE/phone-refused.png"
mv "$VERIFY_DIR/changed.png" "$EVIDENCE/changed.png"
saved '.phone.rawValue == "6987654321" and .birthday == "1990-05-20"'
