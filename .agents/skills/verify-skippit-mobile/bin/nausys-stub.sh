#!/usr/bin/env bash
# nausys-stub.sh post <control path> | get <path> | port: call the run's Nausys stub (the backend's fake of the Agency API) and print its answer.
#   post reset | price/1500 | price/ | discount/10 | fail/catalogue/v6/yachts/1001 | pass/catalogue/v6/yachts/1001 | approve/<reference> ...
#   get stub/calls prints how many calls each Nausys path got; get stub/reservations lists the stub's reservations.
#   nausys-stub.sh port prints the stub's port.
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
usage='usage: nausys-stub.sh post <control path> | get <path> | port'
command=${1:?$usage}
port=${NAUSYS_STUB_PORT:?nausys-stub.sh: the run has no Nausys stub port}
case $command in
  port) echo "$port" ;;
  post) curl -fsS --max-time 20 -X POST "http://127.0.0.1:$port/stub/${2:?$usage}" --data "${3:-}" ;;
  get) curl -fsS --max-time 20 "http://127.0.0.1:$port/${2:?$usage}" ;;
  *) echo "$usage" >&2; exit 2 ;;
esac
