# Look through a profile's photos: swipe the gallery, open the full-screen viewer, swipe it, Show all, and close it.
# alone: the emulator's screen and the app's data (one emulator per environment)
# touches: src/components/product/gallery.tsx
# covers: /yachts/[id]
# expects: the gallery swipes photo by photo and counts the one shown (gallery.tsx: Gallery) -> Swipe photos
# expects: dragging partway and back does not load a photo beyond the adjacent one (gallery.tsx: Gallery, PhotoViewer) -> Short drag, Open viewer
# expects: the next photo loads before the swipe on the page and in the viewer (gallery.tsx: Gallery, PhotoViewer) -> Swipe photos, Open viewer
# expects: tapping a photo opens the viewer full screen on that photo, which swipes and counts too (gallery.tsx: PhotoViewer) -> Open viewer
# expects: a square photo in the viewer has a square image view (gallery.tsx: ViewerPhoto) -> Fit photo
# expects: Close photos closes the viewer (gallery.tsx: PhotoViewer) -> Close viewer
# expects: Show all N photos opens the viewer on the first photo, and the back button closes it (gallery.tsx: Gallery, PhotoViewer) -> Show all
# expects: a single photo shows no counter and no Show all (gallery.tsx: Gallery) -> Single photo

g=verify-profiles-gallery
one=verify-profiles-gallery-one
requests=$EVIDENCE/photos.log

photo_path() {
  jq -er --argjson number "$1" '.images[$number - 1].original | sub("^https?://[^/]+"; "")' <<< "$yacht"
}

wait_for_photo() {
  wait_for 10 grep -qF "GET $(photo_path "$1") -> 200" "$requests"
}

short_drag() {
  local bounds x y distance
  bounds=$(ui.sh wait "desc=$1")
  [[ $bounds =~ bounds=\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\] ]]
  x=$(( (BASH_REMATCH[1] + BASH_REMATCH[3]) / 2 ))
  y=$(( (BASH_REMATCH[2] + BASH_REMATCH[4]) / 2 ))
  distance=$(( (BASH_REMATCH[3] - BASH_REMATCH[1]) / 7 ))
  adb shell input swipe "$x" "$y" "$((x - distance))" "$y" 900
  maestro.sh flow step <<EOF
- extendedWaitUntil:
    visible:
      text: '$2 of 4'
    timeout: 20000
EOF
  if grep -F "GET $(photo_path "$(($2 + 2))") " "$requests"; then
    echo "Short drag loaded a photo beyond the next one"
    return 1
  fi
}

cleanup() {
  if [[ -n ${proxy:-} ]]; then
    adb reverse "tcp:$STORAGE_PORT" "tcp:$STORAGE_PORT" > /dev/null
    kill "$proxy"
  fi
  yacht.sh delete "$g" > /dev/null || true
  yacht.sh delete "$one" > /dev/null || true
}

id=$(yacht.sh create "$g" --images 4 | jq -er .yachtId)
id_one=$(yacht.sh create "$one" --images 1 | jq -er .yachtId)

yacht=$(api.sh GET "/api/product/yachts/$id")
port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
python3 "$VERIFY_SKILL/bin/fault-proxy.py" "$port" "$STORAGE_PORT" /dev/null "$requests" &
proxy=$!
adb reverse "tcp:$STORAGE_PORT" "tcp:$port" > /dev/null

step "Short drag" "Drag partway toward photo 2 and release on photo 1 without loading photo 3."
app.sh reset
app.sh open "yachts/$id"
maestro.sh flow short-drag <<EOF
- extendedWaitUntil:
    visible:
      text: '$g'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Open photo 1'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '1 of 4'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Show all 4 photos'
    timeout: 20000
- takeScreenshot: gallery-first
EOF
mv "$VERIFY_DIR/gallery-first.png" "$EVIDENCE/gallery-first.png"
wait_for_photo 2
short_drag 'Open photo 1' 1

step "Swipe photos" "Swipe left to photo 2 and wait for photo 3 to load."
maestro.sh flow swipe-photos <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'Open photo 1'
    timeout: 20000
- swipe:
    from:
      text: 'Open photo 1'
    direction: LEFT
    duration: 400
- extendedWaitUntil:
    visible:
      text: '2 of 4'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Open photo 2'
    timeout: 20000
EOF
wait_for_photo 3
maestro.sh flow swipe-photos-2 <<EOF
- takeScreenshot: gallery-second
EOF
mv "$VERIFY_DIR/gallery-second.png" "$EVIDENCE/gallery-second.png"

step "Open viewer" "Tap the second photo; the viewer opens on Photo 2 and swipes to 3 of 4."
maestro.sh flow open-viewer <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Open photo 2'
- extendedWaitUntil:
    visible:
      text: 'Photo 2'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '2 of 4'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Close photos'
    timeout: 20000
EOF
short_drag 'Photo 2' 2
maestro.sh flow open-viewer-2 <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      text: 'Photo 2'
    timeout: 20000
- swipe:
    from:
      text: 'Photo 2'
    direction: LEFT
    duration: 400
- extendedWaitUntil:
    visible:
      text: 'Photo 3'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '3 of 4'
    timeout: 20000
EOF
wait_for_photo 4

step "Fit photo" "The square photo fills the screen width without counting the empty space above and below it."
maestro.sh flow fit-photo <<EOF
- takeScreenshot: viewer
EOF
mv "$VERIFY_DIR/viewer.png" "$EVIDENCE/viewer.png"
bounds=$(ui.sh wait 'desc=Photo 3')
echo "$bounds"
[[ $bounds =~ bounds=\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\] ]]
(( BASH_REMATCH[3] - BASH_REMATCH[1] == BASH_REMATCH[4] - BASH_REMATCH[2] ))

step "Close viewer" "Close photos returns to the second photo on the yacht page."
maestro.sh flow close-viewer <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Close photos'
- extendedWaitUntil:
    notVisible:
      text: 'Close photos'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '2 of 4'
    timeout: 20000
EOF

step "Show all" "Tap Show all 4 photos; the viewer opens on 1 of 4, and the back button closes it."
maestro.sh flow show-all <<EOF
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- tapOn:
    text: 'Show all 4 photos'
- extendedWaitUntil:
    visible:
      text: 'Photo 1'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '1 of 4'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Close photos'
    timeout: 20000
- back
- extendedWaitUntil:
    notVisible:
      text: 'Close photos'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '$g'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: '2 of 4'
    timeout: 20000
EOF

step "Single photo" "Open a yacht with one photo; it shows the photo with no counter and no Show all."
app.sh open "yachts/$id_one"
maestro.sh flow single-photo <<EOF
- extendedWaitUntil:
    visible:
      text: '$one'
    timeout: 20000
- extendedWaitUntil:
    visible:
      text: 'Open photo 1'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: '1 of 1'
    timeout: 20000
- extendedWaitUntil:
    notVisible:
      text: 'Show all 1 photos'
    timeout: 20000
- takeScreenshot: single-photo
EOF
mv "$VERIFY_DIR/single-photo.png" "$EVIDENCE/single-photo.png"
