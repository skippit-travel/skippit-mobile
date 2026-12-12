#!/usr/bin/env bash
# skipper.sh create <prefix> [--from YYYY-MM-DD --to YYYY-MM-DD --amount EUR --area <place>]: give the business account
#   <prefix>-owner@example.com a published (ACTIVE) skipper listing through the backend's REST API: every wizard field,
#   photos, a qualification, identity card, admin approval, and bookable dates (default: 60 days from 30 days ahead,
#   150 EUR a day). It departs from --area, a place's English name (default: the seeded Olympic Marina, its only departure
#   point), and cruises around the Cyclades. An owner that already has an ACTIVE listing keeps it; only its dates are set
#   again. Prints one JSON line.
# skipper.sh draft <prefix>: give that account a DRAFT listing with every setup field filled, ready to submit, in place of
#   the listing it has. Prints one JSON line.
# skipper.sh delete <prefix>: mark that owner's listings DELETED through the admin status endpoint.
# Example: skipper.sh create verify-search-skipper-results
#   {"skipperId":5,"ownerEmail":"verify-search-skipper-results-owner@example.com","ownerId":7,"firstName":"verify-search-skipper-results","lastName":"verify-search-skipper-results-Skipper","from":"2027-01-08","to":"2027-03-08"}
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
bin=$VERIFY_SKILL/bin
usage='usage: skipper.sh create <prefix> [--from YYYY-MM-DD --to YYYY-MM-DD --amount EUR --area <place>] | skipper.sh draft|delete <prefix>'
command=${1:?$usage} prefix=${2:?$usage}
shift 2
owner=$prefix-owner@example.com admin=verify-fixture-admin@example.com
first=$prefix last=$prefix-Skipper
listings=/api/business/listings/skippers
fixtures=$VERIFY_SKILL/.cache/fixtures
mkdir -p "$fixtures"

owned_listings() { "$bin/api.sh" --as "$owner" GET "$listings?size=100"; }

ensure_admin() { flock "$fixtures/admin.lock" "$bin/account.sh" create "$admin" admin > /dev/null; }

delete_listings() {
  local page id
  page=$(owned_listings)
  for id in $(jq -r '.content[].id' <<< "$page"); do
    "$bin/api.sh" --as "$admin" PUT "/api/admin/listings/skippers/$id/status?status=DELETED" > /dev/null
  done
}

image() {
  local file=$fixtures/$1.png temporary
  [[ -s $file ]] || {
    temporary=$(mktemp "$fixtures/.png.XXXXXX")
    python3 -I - "$temporary" "$2" << 'PYTHON'
import struct, sys, zlib
path, rgb = sys.argv[1], bytes.fromhex(sys.argv[2])
size = 64
def chunk(kind, data):
    return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)
rows = b''.join(b'\x00' + rgb * size for _ in range(size))
with open(path, 'wb') as out:
    out.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', size, size, 8, 2, 0, 0, 0))
              + chunk(b'IDAT', zlib.compress(rows)) + chunk(b'IEND', b''))
PYTHON
    mv "$temporary" "$file"
  }
  echo "$file"
}

multipart() {
  local path=$1 token out status response
  shift
  token=$("$bin/account.sh" token "$owner")
  out=$(curl -sS --max-time 30 -H "Authorization: Bearer $token" -H 'Accept: application/json' "$@" -w '\n%{http_code}' "$API$path")
  status=${out##*$'\n'} response=${out%$'\n'*}
  if ((status >= 400)); then
    echo "skipper.sh: POST $path -> HTTP $status: $response (multipart $*)" >&2
    exit 1
  fi
  printf '%s\n' "$response"
}

place_ref() { "$bin/api.sh" GET "/api/places?q=$(jq -rn --arg q "$1" '$q | @uri')&setup=true" | jq -er --arg n "$1" 'map(select(.name == $n))[0].ref'; }

fill_listing() {
  local skipper_id=$1 area_ref cruising_ref phone listing
  area_ref=$(place_ref "$area") cruising_ref=$(place_ref Cyclades)
  multipart /api/media -F uploadType=USER -F "file=@$(image user 2f6f9f);type=image/png" --form-string 'meta={}' > /dev/null
  multipart /api/media -F uploadType=GALLERY -F "owner=$skipper_id" -F "file=@$(image gallery 3a9d8c);type=image/png" --form-string 'meta={}' > /dev/null
  phone='{"dialCode": "+30", "rawValue": "6912345678", "value": "306912345678"}'
  listing=$(jq -nc --arg f "$first" --arg l "$last" --arg p "$prefix" --argjson phone "$phone" --arg area "$area_ref" --arg cruising "$cruising_ref" '{
    step: "STEP_4", types: ["SKIPPER"], firstName: $f, lastName: $l, birthday: "1985-05-20", phone: $phone,
    languages: [{id: 1}, {id: 2}], bio: ($p + " skipper bio: ten years sailing the Cyclades."), departureAreas: [$area], cruisingAreas: [$cruising],
    licenceTypes: ["SAILBOAT", "POWERBOAT"],
    company: {registeredName: ($p + " Sailing Ltd"), brandName: ($p + " Sailing"), country: {id: 1}, city: "Athens",
      zip: "10431", address: "1 Harbour Street", phone: $phone, email: ($p + "-company@example.com"), vatCode: "EL",
      vatNumber: "123456789", directorName: ($f + " " + $l)}}')
  "$bin/api.sh" --as "$owner" PUT "$listings/$skipper_id" "$listing" > /dev/null
  multipart "$listings/$skipper_id/qualifications" -F qualification=1 -F "file=@$(image qualification c98a2e);type=image/png" --form-string 'meta={}' > /dev/null
}

case $command in
  delete)
    [[ -n $("$bin/db.sh" "select id from skp_user where lower(email) = lower('$owner')") ]] || exit 0
    ensure_admin
    delete_listings
    ;;
  draft)
    area='Olympic Marina'
    "$bin/account.sh" create "$owner" business "$first" "$last" > /dev/null
    ensure_admin
    delete_listings
    skipper_id=$("$bin/api.sh" --as "$owner" POST "$listings" | jq -er '.id')
    fill_listing "$skipper_id"
    jq -nc --argjson id "$skipper_id" --arg e "$owner" '{skipperId: $id, ownerEmail: $e}'
    ;;
  create)
    from=$(date -d '+30 days' +%F) to=$(date -d '+89 days' +%F) amount=150 area='Olympic Marina'
    while (($#)); do
      case $1 in
        --from) from=${2:?--from needs a date} ;;
        --to) to=${2:?--to needs a date} ;;
        --amount) amount=${2:?--amount needs euros} ;;
        --area) area=${2:?--area needs a place name} ;;
        *) echo "skipper.sh: unknown option $1; $usage" >&2; exit 2 ;;
      esac
      shift 2
    done
    owner_id=$("$bin/account.sh" create "$owner" business "$first" "$last")
    skipper_id=$(owned_listings | jq -r '[.content[] | select(.status == "ACTIVE") | .id][0] // empty')
    if [[ -z $skipper_id ]]; then
      ensure_admin
      delete_listings
      skipper_id=$("$bin/api.sh" --as "$owner" POST "$listings" | jq -er '.id')
      fill_listing "$skipper_id"
      multipart "$listings/$skipper_id" -F "frontFile=@$(image id-front d9d9d9);type=image/png" --form-string 'frontMeta={}' \
        -F "backFile=@$(image id-back a0a0a0);type=image/png" --form-string 'backMeta={}' > /dev/null
      "$bin/api.sh" --as "$admin" PUT "/api/admin/listings/skippers/$skipper_id/status?status=ACTIVE" > /dev/null
    fi
    "$bin/api.sh" --as "$owner" POST "$listings/$skipper_id/availability/dates?startDate=$from&endDate=$to&amount=$((amount * 100))" > /dev/null
    status=$("$bin/api.sh" --as "$owner" GET "$listings/$skipper_id/status")
    [[ $status == '"ACTIVE"' ]] || { echo "skipper.sh: listing $skipper_id of $owner is $status after approval, not ACTIVE" >&2; exit 1; }
    jq -nc --argjson id "$skipper_id" --arg e "$owner" --argjson o "$owner_id" --arg f "$first" --arg l "$last" --arg from "$from" --arg to "$to" \
      '{skipperId: $id, ownerEmail: $e, ownerId: $o, firstName: $f, lastName: $l, from: $from, to: $to}'
    ;;
  *) echo "skipper.sh: unknown command $command; $usage" >&2; exit 2 ;;
esac
