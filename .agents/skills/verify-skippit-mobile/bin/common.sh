# common.sh: shared values and functions of launch.sh, cleanup.sh, doctor.sh and the helpers. Sourced; never creates resources.
# A run has one environment or more. VERIFY_RUN_ID names one of them: "<run>" is the main copy and "<run>-l<number>" is lane
# <number>. Each has an emulator of its own on the port launch.sh picked and recorded.
: "${VERIFY_SKILL:=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
: "${VERIFY_RUN_ID:=$(cat "$VERIFY_SKILL/.cache/run-id" 2> /dev/null || echo none)}"
ROOT=$(cd "$VERIFY_SKILL/../../.." && pwd)
RUN=$VERIFY_SKILL/.cache/runs/$VERIFY_RUN_ID
LOGS=$VERIFY_SKILL/.cache/logs/$VERIFY_RUN_ID
MARKER=VERIFY_SKIPPIT_MOBILE_RUN
PACKAGE=gr.skippit.app
AVD=verify-skippit-mobile
SYSTEM_IMAGE='system-images;android-33;google_apis;x86_64'
export ANDROID_AVD_HOME=$VERIFY_SKILL/.cache/avd
LANE=0
[[ $VERIFY_RUN_ID =~ -l([0-9]+)$ ]] && LANE=${BASH_REMATCH[1]}
DEVICE_PORT=$(cat "$RUN/device-port" 2> /dev/null || true)
DEVICE=emulator-${DEVICE_PORT:-none}
BACKEND_WORKTREE=$VERIFY_SKILL/.cache/backend/${VERIFY_RUN_ID%-l[0-9]*}
export ANDROID_SERIAL=$DEVICE
[[ -f $RUN/adb-port ]] && export ANDROID_ADB_SERVER_PORT=$(cat "$RUN/adb-port")
# The Drop-in accepts only Braintree's domains, so the WebView sends stub.braintreegateway.com to the stub (its port
# reaches it through adb reverse) and accepts its self-signed certificate; PayPal's analytics stay unreached.
WEBVIEW_FLAGS='_ --host-resolver-rules="MAP stub.braintreegateway.com 127.0.0.1, MAP www.paypal.com ~NOTFOUND" --ignore-certificate-errors'

recorded() { cat "$RUN/$1" 2> /dev/null || true; }
proc_start() { awk '{ print $22 }' "/proc/$1/stat" 2> /dev/null; }
# alive <file>: true while the process recorded in the file ("<pid> <start time>") runs and was started when recorded.
alive() {
  local pid start
  read -r pid start 2> /dev/null < "$1" || return 1
  [[ -n $pid && "$(proc_start "$pid")" == "$start" ]]
}
marked_pids() {
  local proc
  for proc in /proc/[0-9]*; do
    [[ -O $proc ]] && tr '\0' '\n' 2> /dev/null < "$proc/environ" | grep -qx "$MARKER=$VERIFY_RUN_ID" && echo "${proc#/proc/}"
  done
  return 0
}
running() { docker ps -q --filter "label=com.docker.compose.project=$1" --filter "label=com.docker.compose.service=$2" --filter status=running; }
project_resources() {
  local kind
  for kind in container volume network; do
    docker "$kind" ls -q $([[ $kind == container ]] && echo -a) --filter "label=com.docker.compose.project=$1"
  done
}
# Only this world's processes: other sessions' worlds run their own, each in its own network namespace.
world_pgrep() { pgrep -u "$(id -u)" --ns $$ --nslist net "$@"; }
emulator_pid() { world_pgrep -f -- "qemu-system.* -avd $AVD .*-port $DEVICE_PORT( |\$)" | head -n 1; }
free_emulator_port() {
  local port listening
  listening=$(ss -Hltn | awk '{ sub(/.*:/, "", $4); print $4 }')
  for ((port = 5554; port <= 5682; port += 2)); do
    grep -qxE "$port|$((port + 1))" <<< "$listening" || { echo "$port"; return; }
  done
  echo "verify: no free emulator port from 5554 to 5682" >&2
  return 1
}
# The keyboard is off so the on-screen one shows, as on a phone.
create_avd() {
  local avdmanager
  mkdir -p "$ANDROID_AVD_HOME"
  (
    flock 6
    [[ -f $ANDROID_AVD_HOME/$AVD.avd/.ready ]] && exit 0
    avdmanager=${ANDROID_HOME:-$(dirname "$(dirname "$(command -v emulator)")")}/cmdline-tools/latest/bin/avdmanager
    echo no | "$avdmanager" create avd --force -n "$AVD" -k "$SYSTEM_IMAGE" -d medium_phone > /dev/null
    printf '%s\n' hw.keyboard=no hw.mainKeys=no hw.camera.back=emulated hw.camera.front=emulated >> "$ANDROID_AVD_HOME/$AVD.avd/config.ini"
    touch "$ANDROID_AVD_HOME/$AVD.avd/.ready"
  ) 6> "$ANDROID_AVD_HOME/create.lock"
}
device_ready() { [[ "$(timeout 10 adb shell getprop sys.boot_completed 2> /dev/null | tr -d '\r')" == 1 ]]; }
# The skippit-backend clone next to this repo's main clone (SKIPPIT_BACKEND overrides it). Only its git refs and worktree
# list are touched: the run's stack runs in a worktree of its own under .cache/backend/.
backend_clone() {
  local main folder url clone=
  if [[ -n ${SKIPPIT_BACKEND:-} ]]; then echo "$SKIPPIT_BACKEND"; return; fi
  main=$(dirname "$(git -C "$ROOT" rev-parse --path-format=absolute --git-common-dir)")
  for folder in "$(dirname "$main")"/*/; do
    folder=${folder%/}
    [[ -d $folder/.git ]] || continue
    url=$(git -C "$folder" remote get-url origin 2> /dev/null) || continue
    url=${url,,} url=${url%.git}
    [[ $url == *[/:]skippit-travel/skippit-backend ]] || continue
    [[ -z $clone ]] || { echo "verify: multiple clones of skippit-travel/skippit-backend next to $main; set SKIPPIT_BACKEND" >&2; return 1; }
    clone=$folder
  done
  if [[ -n $clone ]]; then echo "$clone"; return; fi
  echo "verify: no clone of skippit-travel/skippit-backend next to $main; clone it there or set SKIPPIT_BACKEND" >&2
  return 1
}
# probe <label> <command...>: retry a read-only check for up to 30 s, so a loaded machine never fails a drive.
probe() {
  local label=$1 until=$((SECONDS + 30)) out
  shift
  until out=$("$@" 2>&1); do
    ((SECONDS < until)) || { printf 'doctor: FAIL: %s\n%s\n' "$label" "$(tail -n 5 <<< "$out")" >&2; return 1; }
    sleep 1
  done
  echo "doctor: ok: $label"
}
