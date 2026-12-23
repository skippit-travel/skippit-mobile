#!/usr/bin/env bash
# launch.sh: start or reuse one environment of the run (VERIFY_RUN_ID), in this order (memory: the build runs before the emulator starts):
# 1. bin/build.sh: the dev client APK for the current native inputs (built once, then reused).
# 2. A detached git worktree of the skippit-backend clone at origin/main (origin/$VERIFY_BACKEND_REF when set) in .cache/backend/<run> (never the clone's
#    own checkout), which every environment of the run shares, and the backend's local stack from it: `local-stack/stack up --app --stubs --name <run id>`
#    (Spring, PostgreSQL, MinIO, Mailpit and the fakes of every outside API). A second up runs `stack up` again, which
#    keeps what did not change.
# 3. The run's own ADB server (adb -P <spare port> server nodaemon, marked, port in $RUN/adb-port; never the default server, which would
#    also take a phone someone connects) and an Android emulator of the run's own AVD, started with the android-emulator skill's flags plus this environment's port and 4 cores
#    and 4 GB (the AVD's 2 cores and 2 GB starve the app); autofill off.
# 4. Metro (`expo start`, 4 workers: one per CPU exceeds the memory limit) on a spare port, with SKIPPIT_ENV=local, SKIPPIT_API_URL set to the stack's API
#    (the app's dev command with VERIFY_APP=dev; with VERIFY_APP=build it serves the production bundle, `--no-dev --minify`, as a release does).
#    A second up stops Metro and starts it again, because it serves app.config.ts's output (read once at its start), unless VERIFY_KEEP_APP=1:
#    every file changed since the last up is then one Metro reloads by itself (the skill's reloads file). The backend stack, the emulator, the APK
#    and the fault proxy are kept: `stack up` recreates only what changed, and the APK is named by the hash of the files the native build reads.
#    and SKIPPIT_STUB_PUSH_TOKEN set to env.sh's PUSH_TOKEN, so the app registers that token for push without Firebase, and
#    SKIPPIT_STUB_SOCIAL_PATH set to the fault proxy's stand-in for the Google, Facebook and Apple SDKs (bin/social.sh).
# 5. The fault proxy (bin/fault-proxy.py) in front of the backend; adbd as root (recipes set the device clock), then
#    adb reverse of the API port to the proxy and of the Metro, media storage and Braintree stub client API ports, so the
#    app reaches them at the same localhost addresses inside the emulator; the WebView flags that point the Braintree
#    Drop-in at the stub; the APK installed.
# 6. bin/seed.sh: the reference data search and bookings need (the fixture admin, the Nausys link, high season).
# 7. The app opened on Metro until its tab bar shows (bin/app.sh launch).
set -euo pipefail
source "$(dirname "$0")/common.sh"
mkdir -p "$RUN" "$LOGS"
cd "$ROOT"

apk=$("$VERIFY_SKILL/bin/build.sh")

worktree=$BACKEND_WORKTREE
mkdir -p "$VERIFY_SKILL/.cache"
exec 8> "$VERIFY_SKILL/.cache/backend.lock"
flock 8
if [[ ! -d $worktree ]]; then
  backend=$(backend_clone)
  ref=${VERIFY_BACKEND_REF:-main}
  echo "launch: backend worktree of $backend at origin/$ref"
  git -C "$backend" fetch -q origin "$ref"
  mkdir -p "$(dirname "$worktree")"
  git -C "$backend" worktree add -q --detach "$worktree" "origin/$ref"
fi
flock -u 8
stack=$worktree/local-stack/stack
# read again while the run lasts: the backend hides the dated availability of the fake Nausys after 2 h 5 min unread
export SKIPPIT_NAUSYS_RESERVATIONS_ENABLED=true SKIPPIT_NAUSYS_RESERVATIONS_INTERVAL=PT1M
export SKIPPIT_NAUSYS_BOOKINGS_ENABLED=true # off in production: here the yachts are booked at the backend's fake Nausys
echo "launch: local-stack/stack up --app --stubs --name $VERIFY_RUN_ID (backend $(git -C "$worktree" rev-parse --short HEAD))"
timeout -k 30 1800 "$stack" up --app --stubs --name "$VERIFY_RUN_ID" >> "$LOGS/stack-up.log" 2>&1 || # slow: a first start builds the backend image
  { tail -n 30 "$LOGS/stack-up.log" >&2; exit 1; }
"$stack" env --name "$VERIFY_RUN_ID" | grep -E '^[A-Z_][A-Z0-9_]*=' |
  while IFS= read -r line; do printf '%s=%q\n' "${line%%=*}" "${line#*=}"; done > "$RUN/stack.env.partial"
mv "$RUN/stack.env.partial" "$RUN/stack.env"
source "$RUN/stack.env"
[[ -n ${LOCAL_STACK_PROJECT:-} ]] || { echo "launch: stack env names no LOCAL_STACK_PROJECT" >&2; exit 1; }
echo "$LOCAL_STACK_PROJECT" > "$RUN/backend-project"

if ! alive "$RUN/adb.pid"; then
  adb_port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
  echo "launch: starting the run's ADB server on port $adb_port"
  (exec env "$MARKER=$VERIFY_RUN_ID" setsid "$VERIFY_SKILL/bin/detach" adb -P "$adb_port" server nodaemon > "$LOGS/adb.log" 2>&1 < /dev/null &
    echo "$! $(proc_start $!)" > "$RUN/adb.pid")
  echo "$adb_port" > "$RUN/adb-port"
fi
export ANDROID_ADB_SERVER_PORT=$(cat "$RUN/adb-port")
until=$((SECONDS + 30))
until (exec 3<> "/dev/tcp/127.0.0.1/$ANDROID_ADB_SERVER_PORT") 2> /dev/null; do
  ((SECONDS < until)) || { echo "launch: ADB did not listen on port $ANDROID_ADB_SERVER_PORT within 30 s" >&2; exit 1; }
  alive "$RUN/adb.pid" || { echo "launch: the run's ADB server exited:" >&2; cat "$LOGS/adb.log" >&2; exit 1; }
  sleep 0.5
done
if ! alive "$RUN/emulator.pid"; then
  create_avd
  exec 7> "${XDG_RUNTIME_DIR:-/tmp}/verify-emulator-port.lock"
  flock -w 180 7 || { echo "launch: another emulator start held the port lock for 180 s" >&2; exit 1; } # slow: another environment's emulator is starting
  DEVICE_PORT=$(free_emulator_port)
  DEVICE=emulator-$DEVICE_PORT
  export ANDROID_SERIAL=$DEVICE
  echo "$DEVICE_PORT" > "$RUN/device-port"
  echo "launch: starting the emulator on port $DEVICE_PORT"
  setsid -f "$VERIFY_SKILL/bin/detach" emulator -avd "$AVD" -read-only -no-window -no-audio -no-boot-anim -gpu swangle -feature -Vulkan \
    -port "$DEVICE_PORT" -cores 4 -memory 4096 > "$LOGS/emulator.log" 2>&1 < /dev/null 7>&-
  for _ in {1..30}; do
    pid=$(emulator_pid || true)
    [[ -z $pid ]] || break
    sleep 1
  done
  [[ -n $pid ]] || { echo "launch: the emulator started but no process of it was found" >&2; exit 1; }
  echo "$pid $(proc_start "$pid")" > "$RUN/emulator.pid"
  timeout 120 adb wait-for-device || { echo "launch: the emulator did not reach ADB within 120 s" >&2; exit 1; } # slow: a cold emulator boot
  flock -u 7
  timeout 300 sh -c 'until [ "$(adb shell getprop sys.boot_completed | tr -d "\r")" = 1 ]; do sleep 1; done' || { echo "launch: Android did not finish booting within 300 s" >&2; exit 1; } # slow: a cold boot beside two others
  adb shell settings put secure autofill_service null
fi

app_mode=${VERIFY_APP:-dev}
if alive "$RUN/metro.pid" && [[ ${VERIFY_KEEP_APP:-} != 1 || $(recorded app-mode) != "$app_mode" ]]; then
  echo "launch: stopping Metro to start it again"
  read -r pid _ < "$RUN/metro.pid"
  kill -TERM -- "-$pid" 2> /dev/null || true
  for _ in $(seq 20); do alive "$RUN/metro.pid" || break; sleep 0.5; done
  alive "$RUN/metro.pid" && { echo "launch: Metro of run $VERIFY_RUN_ID did not stop" >&2; exit 1; }
fi
if ! alive "$RUN/metro.pid"; then
  port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
  echo "$port" > "$RUN/metro-port"
  echo "$app_mode" > "$RUN/app-mode"
  metro_flags=()
  [[ $app_mode == build ]] && metro_flags=(--no-dev --minify)
  echo "launch: starting Metro on port $port ($app_mode)"
  export "$MARKER=$VERIFY_RUN_ID"
  push_token=$(source "$VERIFY_SKILL/bin/env.sh" && echo "$PUSH_TOKEN")
  (exec setsid env SKIPPIT_ENV=local SKIPPIT_API_URL="$SKIPPIT_API_URL" SKIPPIT_STUB_PUSH_TOKEN="$push_token" SKIPPIT_STUB_SOCIAL_PATH=/__proxy/social EXPO_NO_TELEMETRY=1 BROWSER=none \
    "$VERIFY_SKILL/bin/detach" node node_modules/expo/bin/cli start --port "$port" --localhost --max-workers 4 "${metro_flags[@]}") >> "$LOGS/metro.log" 2>&1 < /dev/null &
  echo "$! $(proc_start $!)" > "$RUN/metro.pid"
fi
port=$(cat "$RUN/metro-port")
until=$((SECONDS + 300)) # slow: Metro starts while other environments boot
until out=$(curl -sS --max-time 5 "http://localhost:$port/status" 2>&1) && [[ $out == *running* ]]; do
  ((SECONDS < until)) || { echo "launch: Metro did not answer on port $port within 300 s: $out" >&2; tail -n 20 "$LOGS/metro.log" >&2; exit 1; }
  alive "$RUN/metro.pid" || { echo "launch: Metro exited:" >&2; tail -n 20 "$LOGS/metro.log" >&2; exit 1; }
  sleep 1
done

if ! alive "$RUN/fault-proxy.pid"; then
  proxy_port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
  echo "$proxy_port" > "$RUN/fault-proxy-port"
  : > "$RUN/fault-rules"
  (exec env "$MARKER=$VERIFY_RUN_ID" setsid "$VERIFY_SKILL/bin/detach" python3 "$VERIFY_SKILL/bin/fault-proxy.py" "$proxy_port" "$API_PORT" \
    "$RUN/fault-rules" "$RUN/fault-proxy.log" > "$LOGS/fault-proxy.out" 2>&1 < /dev/null &
    echo "$! $(proc_start $!)" > "$RUN/fault-proxy.pid")
fi
proxy_port=$(cat "$RUN/fault-proxy-port")
until=$((SECONDS + 20))
until curl -s -o /dev/null --max-time 5 "http://127.0.0.1:$proxy_port/"; do
  ((SECONDS < until)) || { echo "launch: the fault proxy did not answer on port $proxy_port:" >&2; cat "$LOGS/fault-proxy.out" >&2; exit 1; }
  sleep 0.5
done

adb root > /dev/null # restarting adbd as root drops every adb reverse, so it comes first
timeout 30 adb wait-for-device || { echo "launch: the emulator did not reconnect within 30 s after adb root" >&2; exit 1; }
adb reverse "tcp:$API_PORT" "tcp:$proxy_port" > /dev/null
adb reverse "tcp:$port" "tcp:$port" > /dev/null
adb reverse "tcp:$STORAGE_PORT" "tcp:$STORAGE_PORT" > /dev/null
if [[ -n ${BRAINTREE_STUB_CLIENT_API_PORT:-} ]]; then
  adb reverse "tcp:$BRAINTREE_STUB_CLIENT_API_PORT" "tcp:$BRAINTREE_STUB_CLIENT_API_PORT" > /dev/null
fi
adb shell "echo '$WEBVIEW_FLAGS' > /data/local/tmp/webview-command-line"
if [[ $(recorded installed) != "$apk" ]] || ! adb shell pm path "$PACKAGE" > /dev/null 2>&1; then
  echo "launch: installing $(basename "$apk")"
  adb install -r "$apk" > "$LOGS/install.log" 2>&1 || { cat "$LOGS/install.log" >&2; exit 1; }
  echo "$apk" > "$RUN/installed"
fi

until=$((SECONDS + 120))
until out=$(curl -sS --max-time 10 "$SKIPPIT_API_URL/api/commons/languages" 2>&1) && [[ $out == *'"code"'* ]]; do # slow: Spring starts
  ((SECONDS < until)) || { echo "launch: the backend's /api/commons/languages did not answer within 120 s: ${out:0:500}" >&2; exit 1; }
  sleep 1
done
"$VERIFY_SKILL/bin/seed.sh"
"$VERIFY_SKILL/bin/app.sh" launch > /dev/null
echo "launch: run $VERIFY_RUN_ID ready: backend $SKIPPIT_API_URL, Mailpit $SKIPPIT_MAIL_UI_URL, Metro http://localhost:$port, app on $DEVICE"
