# env.sh: the run's values for recipes and helpers, read from .cache/runs/<run id>/, which launch.sh writes:
# API (the backend on the host, and through adb reverse and the fault proxy the same address inside the emulator),
# MAIL (Mailpit's UI and API), MEDIA (uploaded media), METRO (the bundler), PASSWORD (every account the helpers create).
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
export ANDROID_SERIAL=emulator-5554
export VERIFY_SKILL VERIFY_RUN_ID VERIFY_RUN_DIR PASSWORD API MAIL MEDIA METRO
