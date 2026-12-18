# env.sh: one environment's values for recipes and helpers, read from .cache/runs/<VERIFY_RUN_ID>/, which launch.sh writes:
# API (the backend on the host, and through adb reverse and the fault proxy the same address inside the emulator),
# MAIL (Mailpit's UI and API), MEDIA (uploaded media), METRO (the bundler), PASSWORD (every account the helpers create),
# PUSH_TOKEN (the Expo-style token the app registers in place of asking Expo, through SKIPPIT_STUB_PUSH_TOKEN).
# ANDROID_ADB_SERVER_PORT (the run's own ADB server, which adb and maestro.sh use), ANDROID_SERIAL (its emulator) and
# MAESTRO_APP_ID (the app maestro.sh drives).
# Sourced by bin/verify before each recipe and by every helper.
: "${VERIFY_SKILL:=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
: "${VERIFY_RUN_ID:=$(cat "$VERIFY_SKILL/.cache/run-id" 2> /dev/null || echo none)}"
VERIFY_RUN_DIR=$VERIFY_SKILL/.cache/runs/$VERIFY_RUN_ID
if [[ -f $VERIFY_RUN_DIR/stack.env ]]; then
  source "$VERIFY_RUN_DIR/stack.env"
  API=$SKIPPIT_API_URL
  MAIL=$SKIPPIT_MAIL_UI_URL
  MEDIA=$SKIPPIT_MEDIA_URL
  METRO=http://localhost:$(cat "$VERIFY_RUN_DIR/metro-port" 2> /dev/null)
fi
PASSWORD=Verify-Pass-1234
PUSH_TOKEN='ExponentPushToken[verify-stub-device]'
lane=0
[[ $VERIFY_RUN_ID =~ -l([0-9]+)$ ]] && lane=${BASH_REMATCH[1]}
export ANDROID_SERIAL=emulator-$((5554 + 2 * lane))
ANDROID_ADB_SERVER_PORT=$(cat "$VERIFY_RUN_DIR/adb-port" 2> /dev/null || true)
MAESTRO_APP_ID=gr.skippit.app
export ANDROID_ADB_SERVER_PORT MAESTRO_APP_ID VERIFY_SKILL VERIFY_RUN_ID VERIFY_RUN_DIR PASSWORD PUSH_TOKEN API MAIL MEDIA METRO
