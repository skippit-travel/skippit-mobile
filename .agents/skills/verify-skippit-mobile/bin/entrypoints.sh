#!/usr/bin/env bash
# entrypoints.sh: print every screen route of the app, one per line, as `# covers:` lines name them: the expo-router
# files in src/app without layouts, groups removed and index files as their folder (src/app/(tabs)/trips.tsx -> /trips,
# src/app/auth/verify/[token].tsx -> /auth/verify/[token]).
set -euo pipefail
cd "$(dirname "$0")/../../../.."
find src/app -name '*.tsx' ! -name '_layout.tsx' ! -name '+*' | sed -E -e 's|^src/app||' -e 's|\.tsx$||' -e 's|/\([^)]*\)||g' -e 's|/index$||' -e 's|^$|/|' | sort
