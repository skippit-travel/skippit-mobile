#!/usr/bin/env bash
# doctor.sh: read-only check that one environment (VERIFY_RUN_ID) is this run's and healthy: its record, its ADB server, what
# Maestro needs (Java, socat, user namespaces), the emulator it
# started (booted, the app installed, both ports reversed), the fault proxy and Metro of this run answering, the backend
# stack's services running, the backend API and Mailpit answering. Never adopts anything.
set -uo pipefail
source "$(dirname "$0")/common.sh"
source "$VERIFY_SKILL/bin/env.sh"
[[ -f $RUN/stack.env ]] || { echo "doctor: FAIL: no run $VERIFY_RUN_ID recorded; run bin/verify up" >&2; exit 1; }
project=$(recorded backend-project)
port=$(recorded metro-port)
proxy_port=$(recorded fault-proxy-port)
failed=0
alive "$RUN/adb.pid" && echo "doctor: ok: ADB server of run $VERIFY_RUN_ID" || { echo "doctor: FAIL: the ADB server this run started is gone" >&2; failed=1; }
probe "Maestro's needs: Java 17 or newer, socat, unprivileged user namespaces" bash -c 'java -version 2>&1 | grep -qE "version \"(1[7-9]|[2-9][0-9])" && command -v socat && unshare --user --map-root-user --net true' || failed=1
alive "$RUN/emulator.pid" && echo "doctor: ok: emulator of run $VERIFY_RUN_ID" || { echo "doctor: FAIL: the emulator this run started is gone" >&2; failed=1; }
probe "emulator booted" device_ready || failed=1
probe "app $PACKAGE installed" adb shell pm path "$PACKAGE" || failed=1
probe "API port (through the fault proxy), Metro and media storage ports reversed into the emulator" bash -c "out=\$(adb reverse --list); grep -q 'tcp:$API_PORT tcp:$proxy_port' <<< \"\$out\" && grep -q 'tcp:$port tcp:$port' <<< \"\$out\" && grep -q 'tcp:$STORAGE_PORT tcp:$STORAGE_PORT' <<< \"\$out\"" || failed=1
alive "$RUN/fault-proxy.pid" && echo "doctor: ok: fault proxy of run $VERIFY_RUN_ID" || { echo "doctor: FAIL: the fault proxy of this run is gone" >&2; failed=1; }
probe "fault proxy at port $proxy_port" curl -s -o /dev/null --max-time 5 "http://127.0.0.1:$proxy_port/" || failed=1
alive "$RUN/metro.pid" && echo "doctor: ok: Metro of run $VERIFY_RUN_ID" || { echo "doctor: FAIL: Metro of this run is gone" >&2; failed=1; }
probe "Metro at $METRO" bash -c "curl -fsS --max-time 5 '$METRO/status' | grep -q running" || failed=1
for service in app postgres minio mailpit; do
  [[ -n $(running "$project" "$service") ]] || { echo "doctor: FAIL: $service of $project is not running" >&2; failed=1; }
done
probe "backend API at $API" bash -c "out=\$(curl -fsS --max-time 10 '$API/api/commons/languages'); grep -q '\"code\"' <<< \"\$out\"" || failed=1
probe "Mailpit API at $MAIL" curl -fsS --max-time 5 "$MAIL/api/v1/messages?limit=1" || failed=1
exit $failed
