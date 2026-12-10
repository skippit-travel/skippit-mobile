# Look through a profile's photos: swipe the gallery, open the full-screen viewer, swipe it, Show all, and close it.
# touches: src/components/product/gallery.tsx
# covers: /yachts/[id]
# expects: the gallery swipes photo by photo and counts the one shown (gallery.tsx: Gallery, pageOf) -> Swipe photos
# expects: tapping a photo opens the viewer full screen on that photo, which swipes and counts too (gallery.tsx: PhotoViewer) -> Open viewer
# expects: Close photos closes the viewer (gallery.tsx: PhotoViewer) -> Open viewer
# expects: Show all N photos opens the viewer on the first photo, and the back button closes it (gallery.tsx: Gallery, PhotoViewer) -> Show all
# expects: a single photo shows no counter and no Show all (gallery.tsx: Gallery) -> Single photo

g=verify-profiles-gallery
one=verify-profiles-gallery-one

cleanup() {
  yacht.sh delete "$g" > /dev/null || true
  yacht.sh delete "$one" > /dev/null || true
}

id=$(yacht.sh create "$g" --images 3 | jq -er .yachtId)
id_one=$(yacht.sh create "$one" --images 1 | jq -er .yachtId)

step "Swipe photos" "Open a yacht with three photos and swipe the gallery left; the counter goes from 1 of 3 to 2 of 3."
app.sh reset
app.sh open "yachts/$id"
ui.sh wait "text=$g" 'desc=Open photo 1' 'text=1 of 3' 'desc=Show all 3 photos' > /dev/null
ui.sh shot "$EVIDENCE/gallery-first.png"
ui.sh swipe 'desc=Open photo 1' left
ui.sh wait 'text=2 of 3' 'desc=Open photo 2' > /dev/null
ui.sh shot "$EVIDENCE/gallery-second.png"

step "Open viewer" "Tap the second photo; the viewer opens on Photo 2, swipes to 3 of 3, and Close photos closes it."
ui.sh tap 'desc=Open photo 2'
ui.sh wait 'desc=Photo 2' 'text=2 of 3' 'desc=Close photos' > /dev/null
ui.sh swipe 'desc=Photo 2' left
ui.sh wait 'desc=Photo 3' 'text=3 of 3' > /dev/null
ui.sh shot "$EVIDENCE/viewer.png"
ui.sh tap 'desc=Close photos'
ui.sh gone 'desc=Close photos' > /dev/null
ui.sh wait 'text=2 of 3' > /dev/null

step "Show all" "Tap Show all 3 photos; the viewer opens on 1 of 3, and the back button closes it."
ui.sh tap 'desc=Show all 3 photos'
ui.sh wait 'desc=Photo 1' 'text=1 of 3' 'desc=Close photos' > /dev/null
adb -s emulator-5554 shell input keyevent KEYCODE_BACK
ui.sh gone 'desc=Close photos' > /dev/null
ui.sh wait "text=$g" 'text=2 of 3' > /dev/null

step "Single photo" "Open a yacht with one photo; it shows the photo with no counter and no Show all."
app.sh open "yachts/$id_one"
ui.sh wait "text=$one" 'desc=Open photo 1' > /dev/null
ui.sh gone 'text=1 of 1' > /dev/null
ui.sh gone 'desc=Show all 1 photos' > /dev/null
ui.sh shot "$EVIDENCE/single-photo.png"
