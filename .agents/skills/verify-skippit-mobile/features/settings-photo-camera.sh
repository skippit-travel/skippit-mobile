# Take your profile photo with the camera.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/settings/user-photo.tsx src/components/general/photo-buttons.tsx src/utils/photo.ts
# covers: /settings/personal
# expects: without the camera permission the app says the camera is off and offers the phone's settings (photo-buttons.tsx: PhotoButtons) -> Refuse the camera
# expects: Open settings opens the app's page in the phone's settings (photo-buttons.tsx: PhotoButtons) -> Refuse the camera
# expects: with the permission, a photo taken and cropped becomes the profile photo (photo-buttons.tsx: PhotoButtons, photo.ts: uploadUserPhoto) -> Take a photo
# expects: a new photo replaces the one before (photo-buttons.tsx: PhotoButtons) -> Take a photo

user=verify-settings-photo-camera-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Camera > /dev/null
dialog=com.android.permissioncontroller:id
photo() { api.sh --as "$user" GET /api/settings/image | jq -r '.id // "none"'; }
uploaded() { fault.sh log | grep -q 'POST /api/media -> 201'; }

step "Refuse the camera" "Log in and open Personal & Security; choose Take a photo and refuse the permission: the app says the camera is off, and Open settings opens the app's settings page."
app.sh reset
ui.sh tap 'desc=Profile'
ui.sh tap 'desc=Log in'
ui.sh type 'desc=Email' "$user"
ui.sh type 'desc=Password' "$PASSWORD"
ui.sh tap 'desc=Log in'
ui.sh tap 'desc=Personal & Security'
ui.sh tap 'desc=Take a photo'
ui.sh tap "id=$dialog/permission_deny_button"
ui.sh wait 'text=Camera is off' 'text=Allow Skippit to use the camera in your phone’s settings.' 'text=CANCEL' > /dev/null
ui.sh shot "$EVIDENCE/camera-off.png"
ui.sh tap 'text=OPEN SETTINGS'
wait_for 10 sh -c 'adb shell dumpsys activity activities | grep -m1 topResumedActivity | grep -q com.android.settings'
adb shell input keyevent BACK

step "Take a photo" "Allow the camera, take a photo and crop it, twice; the photo shows, and the second replaces the first."
fault.sh start
ui.sh tap 'desc=Take a photo'
ui.sh tap "id=$dialog/permission_allow_foreground_only_button"
ui.sh tap 'desc=Shutter'
ui.sh tap 'desc=Done'
ui.sh tap 'desc=Crop'
ui.sh wait 'desc=Profile Photo' 'desc=Delete photo' > /dev/null
ui.sh shot "$EVIDENCE/photo.png"
first=$(photo)
test "$first" != none
fault.sh start
ui.sh tap 'desc=Take a photo'
ui.sh tap 'desc=Shutter'
ui.sh tap 'desc=Done'
ui.sh tap 'desc=Crop'
wait_for 20 uploaded
ui.sh wait 'desc=Profile Photo' > /dev/null
test "$(photo)" -gt "$first"
