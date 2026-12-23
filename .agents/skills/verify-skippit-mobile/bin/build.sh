#!/usr/bin/env bash
# build.sh: print the path of the debug development build (dev client APK) for the current native inputs, building it
# first when .cache/apk has none for them. The native inputs are package.json, pnpm-lock.yaml, app.config.ts,
# plugins/ and assets/; JavaScript is not in the APK: Metro serves it, so a JavaScript change never rebuilds. The build runs
# `expo prebuild --platform android --clean` (android/ is generated and git-ignored) and Gradle's assembleDebug for
# x86_64 only, with a 2 GB Gradle heap, in-process Kotlin compilation, no Gradle daemon left behind, and at most 6 CPUs,
# because the native (CMake) steps start one compiler per CPU and the world's memory limit kills a wider build. Environments
# that start at once wait for one build.
set -euo pipefail
source "$(dirname "$0")/common.sh"
apks=$VERIFY_SKILL/.cache/apk
mkdir -p "$apks" "$LOGS"
cd "$ROOT"
export ANDROID_HOME=${ANDROID_HOME:-$(dirname "$(dirname "$(command -v emulator)")")}
if [[ ! -d node_modules/expo ]]; then
  pnpm install --frozen-lockfile >> "$LOGS/pnpm-install.log" 2>&1 || { tail -n 20 "$LOGS/pnpm-install.log" >&2; exit 1; }
fi
fingerprint=$({
  git ls-files -co --exclude-standard -- package.json pnpm-lock.yaml app.config.ts plugins assets "$VERIFY_SKILL/google-services.stub.json" |
    sort | xargs sha256sum
  [[ -z ${GOOGLE_MAPS_ANDROID_API_KEY:-} ]] || printf 'maps %s\n' "$GOOGLE_MAPS_ANDROID_API_KEY" | sha256sum
} | sha256sum | cut -c 1-16)
apk=$apks/app-$fingerprint.apk
exec 9> "$apks/build.lock"
flock 9
if [[ -f $apk ]]; then
  echo "$apk"
  exit 0
fi
pnpm install --frozen-lockfile >> "$LOGS/pnpm-install.log" 2>&1 || { tail -n 20 "$LOGS/pnpm-install.log" >&2; exit 1; }
began=$SECONDS
cpus=$(nproc)
((cpus > 6)) && cpus=6
echo "build: no APK for native fingerprint $fingerprint; prebuild and assembleDebug (log: $LOGS/build.log)" >&2
CI=1 SKIPPIT_ENV=local GOOGLE_SERVICES_JSON="$VERIFY_SKILL/google-services.stub.json" pnpm exec expo prebuild --platform android --clean --no-install >> "$LOGS/build.log" 2>&1 ||
  { tail -n 30 "$LOGS/build.log" >&2; exit 1; }
(
  cd android
  timeout -k 30 2400 taskset -c "0-$((cpus - 1))" ./gradlew --no-daemon --max-workers=3 \
    -Dorg.gradle.jvmargs="-Xmx2g -XX:MaxMetaspaceSize=512m" -Pkotlin.compiler.execution.strategy=in-process \
    -PreactNativeArchitectures=x86_64 assembleDebug # slow: a cold build downloads the SDK platform, build tools and NDK
) >> "$LOGS/build.log" 2>&1 || { tail -n 30 "$LOGS/build.log" >&2; exit 1; }
cp android/app/build/outputs/apk/debug/app-debug.apk "$apk.partial"
mv "$apk.partial" "$apk"
find "$apks" -name 'app-*.apk' ! -name "app-$fingerprint.apk" -delete
echo "build: $apk in $((SECONDS - began)) s" >&2
echo "$apk"
