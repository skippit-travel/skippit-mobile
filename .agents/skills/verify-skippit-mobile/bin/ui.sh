#!/usr/bin/env bash
# ui.sh <command> ...: drive the app's screen on the run's emulator (adb and uiautomator). Commands and selectors: bin/ui.py.
# Examples: ui.sh tap 'desc=Log in'; ui.sh type 'desc=Email' verify-x-1@example.com; ui.sh wait 'text=Welcome back'
set -euo pipefail
source "$(dirname "$0")/env.sh"
exec python3 -I "$(dirname "$0")/ui.py" "$@"
