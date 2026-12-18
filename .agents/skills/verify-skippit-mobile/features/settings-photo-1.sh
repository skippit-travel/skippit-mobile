# Set your profile photo from the photo library, replace it and delete it.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/settings/user-photo.tsx src/components/general/photo-buttons.tsx src/hooks/use-user-photo.ts src/utils/photo.ts src/actions/backend-client.ts
# covers: /settings/personal, /profile
# expects: closing the photo picker changes nothing (photo-buttons.tsx: PhotoButtons) -> Close the picker
# expects: a photo from the library is cropped square, scaled to 1440 pixels, sent as JPEG and shown on Personal & Security and Profile (photo-buttons.tsx: PhotoButtons, user-photo.tsx: UserPhoto, photo.ts: shrink, uploadUserPhoto, backend-client.ts: writeBody) -> Choose a photo
# expects: a failed upload shows The upload failed and keeps the photo there was (photo-buttons.tsx: PhotoButtons) -> Show upload failure
# expects: a failed deletion shows The image could not be deleted and keeps the photo (user-photo.tsx: UserPhoto) -> Show deletion failure
# expects: Delete photo removes the photo, and the initial shows again (user-photo.tsx: UserPhoto, use-user-photo.ts: useUserPhoto) -> Delete the photo
# deadline: 240

user=verify-settings-photo-1-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Photo > /dev/null
photo() { api.sh --as "$user" GET /api/settings/image | jq -r '.original // "none"'; }
pick() {
  ui.sh tap 'desc=Choose a photo'
  ui.sh tap 'desc~=^Photo taken on'
  ui.sh tap 'desc=Crop'
}
cleanup() { fault.sh stop; photo.sh remove; }

step "Close the picker" "Log in and open Personal & Security; choose a photo, then go back from the picker: the initial stays and no photo is stored."
photo.sh add
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Personal & Security'
ui.sh tap 'desc=Choose a photo'
ui.sh wait 'desc~=^Photo taken on' > /dev/null
adb shell input keyevent BACK
ui.sh wait 'desc=Choose a photo' > /dev/null
test "$(ui.sh has 'desc=Delete photo' && echo shown || echo absent)" = absent
test "$(photo)" = none

step "Choose a photo" "Pick the library's photo and crop it; the photo shows on both screens, and the stored file is a 1440 by 1440 JPEG."
pick
ui.sh wait 'desc=Profile Photo' 'desc=Delete photo' > /dev/null
ui.sh shot "$EVIDENCE/photo.png"
first=$(photo)
curl -fsS --max-time 20 -o "$EVIDENCE/stored.jpg" "$first"
test "$(identify -format '%m %wx%h' "$EVIDENCE/stored.jpg")" = 'JPEG 1440x1440'
ui.sh tap 'desc=Navigate up'
ui.sh wait 'text=Verify Photo' > /dev/null
test "$(ui.sh has 'text=V' && echo initial || echo photo)" = photo
ui.sh shot "$EVIDENCE/profile.png"
ui.sh tap 'desc=Personal & Security'

step "Show upload failure" "Pick a photo while the backend refuses the upload; The upload failed shows and the photo stays."
fault.sh start POST /api/media 500
pick
ui.sh wait 'text=The upload failed. Please try again.' 'desc=Profile Photo' > /dev/null
ui.sh shot "$EVIDENCE/upload-failed.png"
test "$(photo)" = "$first"

step "Show deletion failure" "Delete the photo while the backend fails; The image could not be deleted shows and the photo stays."
fault.sh start DELETE /api/media/ 500
ui.sh tap 'desc=Delete photo'
ui.sh wait 'text=The image could not be deleted. Please try again.' 'desc=Profile Photo' > /dev/null
fault.sh stop

step "Delete the photo" "Delete it again; the initial shows, Delete photo is gone and the account has no photo."
ui.sh tap 'desc=Delete photo'
ui.sh gone 'desc=Delete photo' > /dev/null
ui.sh wait 'text=V' > /dev/null
ui.sh shot "$EVIDENCE/deleted.png"
test "$(photo)" = none
