# Take your profile photo with the camera.
# deadline: 240
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/settings/user-photo.tsx src/components/general/photo-buttons.tsx src/utils/photo.ts
# covers: /settings/personal
# expects: without the camera permission the app says the camera is off and offers the phone's settings (photo-buttons.tsx: PhotoButtons, onTake) -> Refuse the camera
# expects: Open settings opens the app's page in the phone's settings (photo-buttons.tsx: PhotoButtons) -> Refuse the camera
# expects: with the permission, a photo taken and cropped becomes the profile photo (photo-buttons.tsx: PhotoButtons, onTake, photo.ts: uploadUserPhoto) -> Take a photo
# expects: a new photo replaces the one before (photo-buttons.tsx: PhotoButtons) -> Take a photo

user=verify-settings-photo-camera-${EPOCHSECONDS: -5}@example.com
account.sh create "$user" user Verify Camera > /dev/null
dialog=com.android.permissioncontroller:id
photo() { api.sh --as "$user" GET /api/settings/image | jq -r '.id // "none"'; }
uploaded() { fault.sh log | grep -q 'POST /api/media -> 201'; }

step "Refuse the camera" "Log in and open Personal & Security; choose Take a photo and refuse the permission: the app says the camera is off, and Open settings opens the app's settings page."
app.sh reset
maestro.sh flow refuse-the-camera <<EOF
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
    text: 'Take a photo'
- tapOn:
    id: '$dialog/permission_deny_button'
- extendedWaitUntil:
    visible:
      text: 'Camera is off'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Allow Skippit to use the camera in your phone’s settings\\.'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'CANCEL'
    timeout: 20000
- takeScreenshot: camera-off
- tapOn:
    text: 'OPEN SETTINGS'
EOF
mv "$VERIFY_DIR/camera-off.png" "$EVIDENCE/camera-off.png"
wait_for 10 sh -c 'adb shell dumpsys activity activities | grep -m1 topResumedActivity | grep -q com.android.settings'
adb shell input keyevent BACK

step "Take a photo" "Allow the camera, take a photo and crop it, twice; the photo shows, and the second replaces the first."
fault.sh start
maestro.sh flow take-a-photo <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Take a photo'
- tapOn:
    id: '$dialog/permission_allow_foreground_only_button'
- tapOn:
    text: 'Shutter'
- tapOn:
    text: 'Done'
- tapOn:
    text: 'Crop'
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
test "$first" != none
fault.sh start
maestro.sh flow take-a-photo-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Take a photo'
- tapOn:
    text: 'Shutter'
- tapOn:
    text: 'Done'
- tapOn:
    text: 'Crop'
EOF
wait_for 20 uploaded
maestro.sh flow take-a-photo-3 <<EOF
- extendedWaitUntil:
    visible:
      text: 'Profile Photo'
    timeout: 20000
EOF
test "$(photo)" -gt "$first"
