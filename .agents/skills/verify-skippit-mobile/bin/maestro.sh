#!/usr/bin/env bash
# maestro.sh flow [name] | test <file> | hierarchy: Maestro on the run's Android emulator.
# `maestro.sh flow [name] <<'EOF'` runs the flow commands on stdin against $MAESTRO_APP_ID, so a recipe step keeps its
# flow inline. A flow reads an exported variable named MAESTRO_<NAME> as ${MAESTRO_<NAME>}, which is how a password
# gets in. `test` runs a flow file. Each `takeScreenshot: <name>` lands in $VERIFY_DIR/<name>.png. `hierarchy` prints the
# screen's elements as JSON.
# The first call starts Maestro on $ANDROID_SERIAL (emulator-<port>, on the ADB server $ANDROID_ADB_SERVER_PORT), and it
# stays running, so every later call costs only its own commands. See bin/maestro-server.
# The first call also downloads the version in ../maestro-version under .cache/ and checks its checksum.
# Needs Java 17+, python3, socat and unprivileged user namespaces.
# Shipped by create-project-verification-skill; never edit it in the project.
set -euo pipefail
export VERIFY_SKILL VERIFY_DIR
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
cache=$VERIFY_SKILL/.cache
: "${VERIFY_SESSION:=manual}"
: "${VERIFY_DIR:=$cache/manual/$VERIFY_SESSION}"
: "${ANDROID_ADB_SERVER_PORT:?maestro.sh: env.sh must export the run ADB server port}"
: "${ANDROID_SERIAL:?maestro.sh: env.sh must export the run emulator serial, emulator-<port>}"
mkdir -p "$VERIFY_DIR"
version=$(cat "$VERIFY_SKILL/maestro-version")
install=$cache/maestro-$version
if [[ ! -x $install/maestro/bin/maestro ]]; then
  (
    flock 8
    [[ -x $install/maestro/bin/maestro ]] && exit 0
    download=$(mktemp -d "$cache/maestro-download.XXXXXX")
    trap 'rm -rf "$download"' EXIT
    url=https://github.com/mobile-dev-inc/maestro/releases/download/cli-$version
    curl -fsSL --max-time 300 -o "$download/maestro.zip" "$url/maestro.zip"
    curl -fsSL --max-time 60 -o "$download/checksums_sha256.txt" "$url/checksums_sha256.txt"
    (cd "$download" && grep ' maestro.zip$' checksums_sha256.txt | sha256sum -c --quiet -)
    unzip -q "$download/maestro.zip" -d "$download/unpacked"
    mv "$download/unpacked" "$install"
  ) 8> "$cache/maestro-install.lock"
fi

case ${1:-} in
  flow)
    : "${MAESTRO_APP_ID:?maestro.sh: env.sh must export the app id}"
    flow=$(mktemp "$VERIFY_DIR/flow-${2:-step}.XXXXXX.yaml")
    { printf 'appId: %s\n---\n' "$MAESTRO_APP_ID"; cat; } > "$flow"
    set -- test "$flow" ;;
  test) : "${2:?maestro.sh: test needs a flow file}" ;;
  hierarchy) ;;
  *) echo "usage: maestro.sh flow [name] | test <file> | hierarchy" >&2; exit 2 ;;
esac
exec "$VERIFY_SKILL/bin/maestro-server" "$install/maestro/bin/maestro" "$@"
