#!/usr/bin/env bash
# cleanup.sh: remove everything the run created: Metro, the emulator (adb emu kill) and the adb server when the run
# started it, the backend stack (containers, volumes, built images and stack files, after saving the app's log to
# .cache/logs/<run id>/backend-app.log) and the backend worktree, then check none of it remains. Logs and evidence stay
# in .cache/logs/ and .cache/evidence/. With no run recorded it exits 0. Safe to repeat after a failure.
set -uo pipefail
source "$(dirname "$0")/common.sh"
[[ -d $RUN ]] || { echo "cleanup: no run $VERIFY_RUN_ID recorded"; exit 0; }
mkdir -p "$LOGS"
status=0

if alive "$RUN/metro.pid"; then
  read -r pid _ < "$RUN/metro.pid"
  kill -TERM -- "-$pid" 2> /dev/null
  for _ in $(seq 20); do alive "$RUN/metro.pid" || break; sleep 0.5; done
fi
for pid in $(marked_pids); do kill -KILL "$pid" 2> /dev/null; done
for _ in $(seq 20); do [[ -z $(marked_pids) ]] && break; sleep 0.5; done
[[ -z $(marked_pids) ]] || { echo "cleanup: processes of run $VERIFY_RUN_ID remain: $(marked_pids | tr '\n' ' ')" >&2; status=1; }

if alive "$RUN/emulator.pid"; then
  adb logcat -d > "$LOGS/logcat.txt" 2> /dev/null
  timeout 30 adb emu kill > /dev/null 2>&1
  for _ in $(seq 60); do alive "$RUN/emulator.pid" || break; sleep 0.5; done
  if alive "$RUN/emulator.pid"; then
    read -r pid _ < "$RUN/emulator.pid"
    kill -TERM "$pid" 2> /dev/null
    for _ in $(seq 20); do alive "$RUN/emulator.pid" || break; sleep 0.5; done
  fi
  alive "$RUN/emulator.pid" && { echo "cleanup: the emulator of run $VERIFY_RUN_ID is still running" >&2; status=1; }
fi
[[ -f $RUN/adb-server ]] && adb kill-server > /dev/null 2>&1

worktree=$(recorded backend-dir)
project=$(recorded backend-project)
if [[ -n $worktree && -x $worktree/local-stack/stack ]]; then
  stack=$worktree/local-stack/stack
  if [[ -n $project ]]; then
    app=$(docker ps -aq --filter "label=com.docker.compose.project=$project" --filter "label=com.docker.compose.service=app" | head -n 1)
    [[ -z $app ]] || docker logs "$app" > "$LOGS/backend-app.log" 2>&1
  fi
  timeout -k 30 300 "$stack" compose --name "$VERIFY_RUN_ID" -- down -t 1 >> "$LOGS/stack-destroy.log" 2>&1
  timeout -k 30 900 "$stack" destroy --name "$VERIFY_RUN_ID" >> "$LOGS/stack-destroy.log" 2>&1 ||
    { echo "cleanup: local-stack/stack destroy --name $VERIFY_RUN_ID failed; see $LOGS/stack-destroy.log" >&2; status=1; }
fi
if [[ -n $project && -n $(project_resources "$project") ]]; then
  echo "cleanup: Docker resources of $project remain" >&2
  status=1
fi

clone=$(recorded backend-clone)
if ((status == 0)) && [[ -n $worktree && -d $worktree ]]; then
  if [[ -n $clone ]]; then
    git -C "$clone" worktree remove --force "$worktree" >> "$LOGS/stack-destroy.log" 2>&1
    git -C "$clone" worktree prune
  fi
  [[ ! -d $worktree ]] || { echo "cleanup: backend worktree $worktree remains" >&2; status=1; }
fi

if ((status)); then
  echo "cleanup: incomplete; the run's record stays in $RUN for a retry" >&2
  exit 1
fi
rm -rf "${RUN:?}" "${VERIFY_SKILL:?}/.cache/auth/${VERIFY_RUN_ID:?}"
echo "cleanup: run $VERIFY_RUN_ID removed; logs in $LOGS"
