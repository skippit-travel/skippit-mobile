# Set your profile photo from the photo library, replace it and delete it.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/settings/user-photo.tsx src/components/general/photo-buttons.tsx src/hooks/use-user-photo.ts src/utils/photo.ts src/actions/backend-client.ts
# covers: /settings/personal, /profile
# expects: closing the photo picker changes nothing (photo-buttons.tsx: PhotoButtons) -> Close the picker
# expects: a photo from the library is cropped square, scaled to 1440 pixels, sent as JPEG and shown on Personal & Security and Profile (photo-buttons.tsx: PhotoButtons, user-photo.tsx: UserPhoto, photo.ts: shrink, uploadUserPhoto, backend-client.ts: writeBody) -> Choose a photo
# expects: a failed upload shows The upload failed and keeps the photo there was (photo-buttons.tsx: PhotoButtons) -> Show upload failure
# expects: a failed deletion shows The image could not be deleted and keeps the photo (user-photo.tsx: UserPhoto) -> Show deletion failure
# expects: Delete photo removes the photo, and the initial shows again (user-photo.tsx: UserPhoto, use-user-photo.ts: useUserPhoto) -> Delete the photo
# deadline: 290

user=verify-settings-photo-1-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Photo > /dev/null
photo() { api.sh --as "$user" GET /api/settings/image | jq -r '.original // "none"'; }
pick() {
  maestro.sh flow step <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Choose a photo'
- tapOn:
    text: '^Photo taken on.*'
- tapOn:
    text: 'Crop'
EOF
}
cleanup() { fault.sh stop; photo.sh remove; }

step "Close the picker" "Log in and open Personal & Security; choose a photo, then go back from the picker: the initial stays and no photo is stored."
photo.sh add
app.sh reset
maestro.sh flow close-the-picker <<EOF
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
- inputText: '$user'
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
- tapOn:
    text: 'Personal & Security'
- tapOn:
    text: 'Choose a photo'
- extendedWaitUntil:
    visible:
      text: '^Photo taken on.*'
    timeout: 20000
EOF
adb shell input keyevent BACK
maestro.sh flow close-the-picker-2 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Choose a photo'
    timeout: 20000
EOF
test "$(ui.sh has 'desc=Delete photo' && echo shown || echo absent)" = absent
test "$(photo)" = none

step "Choose a photo" "Pick the library's photo and crop it; the photo shows on both screens, and the stored file is a 1440 by 1440 JPEG."
pick
maestro.sh flow choose-a-photo <<EOF
- extendedWaitUntil:
    visible:
      text: 'Profile Photo'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Delete photo'
    timeout: 20000
- takeScreenshot: photo
EOF
mv "$VERIFY_DIR/photo.png" "$EVIDENCE/photo.png"
first=$(photo)
curl -fsS --max-time 20 -o "$EVIDENCE/stored.jpg" "$first"
test "$(python3 -I "$VERIFY_SKILL/bin/jpeg-size.py" "$EVIDENCE/stored.jpg")" = 'JPEG 1440x1440'
maestro.sh flow choose-a-photo-2 <<EOF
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
      text: 'Verify Photo'
    timeout: 20000
EOF
test "$(ui.sh has 'text=V' && echo initial || echo photo)" = photo
maestro.sh flow choose-a-photo-3 <<EOF
- takeScreenshot: profile
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Personal & Security'
EOF
mv "$VERIFY_DIR/profile.png" "$EVIDENCE/profile.png"

step "Show upload failure" "Pick a photo while the backend refuses the upload; The upload failed shows and the photo stays."
fault.sh start POST /api/media 500
pick
maestro.sh flow show-upload-failure <<EOF
- extendedWaitUntil:
    visible:
      text: 'The upload failed\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Profile Photo'
    timeout: 20000
- takeScreenshot: upload-failed
EOF
mv "$VERIFY_DIR/upload-failed.png" "$EVIDENCE/upload-failed.png"
test "$(photo)" = "$first"

step "Show deletion failure" "Delete the photo while the backend fails; The image could not be deleted shows and the photo stays."
fault.sh start DELETE /api/media/ 500
maestro.sh flow show-deletion-failure <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete photo'
- extendedWaitUntil:
    visible:
      text: 'The image could not be deleted\\. Please try again\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Profile Photo'
    timeout: 20000
EOF
fault.sh stop

step "Delete the photo" "Delete it again; the initial shows, Delete photo is gone and the account has no photo."
maestro.sh flow delete-the-photo <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Delete photo'
- extendedWaitUntil:
    notVisible:
      text: 'Delete photo'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'V'
    timeout: 20000
- takeScreenshot: deleted
EOF
mv "$VERIFY_DIR/deleted.png" "$EVIDENCE/deleted.png"
test "$(photo)" = none
