#!/usr/bin/env bash
# yacht.sh create <prefix> [--from YYYY-MM-DD --to YYYY-MM-DD] [--images N] [--departure <marina>] [--bare]: give the run its own bookable
#   yacht named <prefix>, a copy of the Nausys stub's yacht (imported on demand through the admin connection import) with its equipment and
#   a price window of 200 EUR a day, from 2027-06-05 to 2027-06-25 like the stub's unless --from and --to say otherwise
#   (a day before check-out is bookable). --images N sets N gallery photos, each a square of
#   its own color (uploaded to the media store as the user photo of <prefix>-owner@example.com for the first, <prefix>-owner-N@example.com
#   for photo N: a new user photo deletes the account's previous one), --departure sets its departure point by English name
#   (default: the seeded Olympic Marina under Attica > Lavrio; the backend hides a yacht without an open departure point), --bare leaves out its
#   equipment, capacity, check-in and check-out times and days, and its tank, engine and draught figures (it keeps its model and sail type: the API fails without a model). A yacht that exists is
#   kept. Prints one JSON line. The rows go in by SQL: a boat (`skp_vessel`) with the stub boat's specification, and a
#   local listing of it (no provider connection, so no sync touches it and booking it calls no provider) with one
#   round-trip schedule from the departure point, an availability with the stub yacht's rules, and the dates above.
# yacht.sh delete <prefix>: remove that yacht's rows (listing, schedule, quotes, availability and its dates, boat).
# yacht.sh id <name>: print the current listing of the boat with that name, such as Stub Breeze.
# yacht.sh quote <account email> <yacht id> <from> <to> <guests>: print the id of the quote that account's booking overview gives,
#   which a yacht booking must send.
# Example: yacht.sh create verify-profiles-yacht-page --images 5
#   {"yachtId":12,"name":"verify-profiles-yacht-page","from":"2027-06-05","to":"2027-06-25","images":5,"ownerEmail":"verify-profiles-yacht-page-owner@example.com"}
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
bin=$VERIFY_SKILL/bin
usage='usage: yacht.sh create <prefix> [--from YYYY-MM-DD --to YYYY-MM-DD] [--images N] [--departure <marina>] [--bare] | yacht.sh delete <prefix> | yacht.sh id <name> | yacht.sh quote <account> <yacht id> <from> <to> <guests>'
command=${1:?$usage} prefix=${2:?$usage}
shift 2
admin=verify-fixture-admin@example.com
owner=$prefix-owner@example.com
fixtures=$VERIFY_SKILL/.cache/fixtures
mkdir -p "$fixtures"
sql() { "$bin/db.sh" "$1"; }
listing() { sql "select y.id from skp_yacht y join skp_vessel v on v.id = y.vessel_fk where v.name = '${1//\'/\'\'}' and y.is_current order by y.id limit 1"; }
[[ $command == id ]] && { listing "$prefix"; exit 0; }
[[ $command == quote ]] && { "$bin/api.sh" --as "$prefix" GET "/api/bookings/overview?product=${1:?yacht id}&from=${2:?from}&to=${3:?to}&guests=${4:?guests}" | jq -er .quote.id; exit 0; }
[[ $prefix =~ ^[a-z0-9-]+$ ]] || { echo "yacht.sh: prefix must be lowercase letters, digits and dashes" >&2; exit 2; }

case $command in
  delete)
    id=$(listing "$prefix")
    [[ -n $id ]] || exit 0
    sql "delete from skp_availability_date where availability_fk in (select id from skp_availability where product_fk = $id);
      delete from skp_availability where product_fk = $id;
      delete from skp_review where booking_fk in (select id from skp_booking where product_fk = $id);
      delete from skp_supplier_operation where booking_fk in (select id from skp_booking where product_fk = $id);
      delete from skp_booking where product_fk = $id;
      delete from skp_quote where product_fk = $id;
      delete from skp_yacht_schedule where yacht_fk = $id;
      create temp table boat as select vessel_fk from skp_yacht where id = $id;
      delete from skp_yacht where id = $id;
      delete from skp_product where id = $id;
      delete from skp_vessel where id in (select vessel_fk from boat) and not exists (select 1 from skp_yacht y where y.vessel_fk = skp_vessel.id)" > /dev/null
    ;;
  create)
    images=0 departure='Olympic Marina' bare= from=2027-06-05 to=2027-06-25
    while (($#)); do
      case $1 in
        --from) from=${2:?--from needs a date}; shift 2 ;;
        --to) to=${2:?--to needs a date}; shift 2 ;;
        --images) images=${2:?--images needs a number}; shift 2 ;;
        --departure) departure=${2:?--departure needs a marina name}; shift 2 ;;
        --bare) bare=1; shift ;;
        *) echo "yacht.sh: unknown option $1; $usage" >&2; exit 2 ;;
      esac
    done
    json=$(jq -nc --arg p "$prefix" --argjson n "$images" --arg f "$from" --arg t "$to" '{yachtId: null, name: $p, from: $f, to: $t, images: $n, ownerEmail: ($p + "-owner@example.com")}')
    existing=$(listing "$prefix")
    if [[ -n $existing ]]; then jq -c --argjson id "$existing" '.yachtId = $id' <<< "$json"; exit 0; fi
    (
      flock 9
      [[ -n $(listing 'Stub Breeze') ]] || {
        "$bin/account.sh" create "$admin" admin > /dev/null
        nausys=$("$bin/api.sh" --as "$admin" GET /api/admin/yacht-connections | jq -er 'first(.[] | select(.provider == "NAUSYS")) | .id')
        "$bin/api.sh" --as "$admin" POST "/api/admin/yacht-connections/$nausys/imports" '{"mode":"SYNC","manager":"SKIPPIT"}' > /dev/null
      }
    ) 9> "$fixtures/yacht.lock"
    source_id=$(listing 'Stub Breeze')
    [[ -n $source_id ]] || { echo "yacht.sh: the Nausys stub's yacht is missing after the sync" >&2; exit 1; }
    sources='[]'
    if ((images > 0)); then
      colors=(2a6f97 c98a2e 3a9d8c b4123c 6b4fa0 5f6b7a)
      for ((n = 0; n < images; n++)); do
        uploader=$owner
        ((n == 0)) || uploader=$prefix-owner-$((n + 1))@example.com
        "$bin/account.sh" create "$uploader" business Yacht Owner > /dev/null
        token=$("$bin/account.sh" token "$uploader")
        color=${colors[n % ${#colors[@]}]}
        file=$fixtures/yacht-$color.png
        [[ -s $file ]] || {
          temporary=$(mktemp "$fixtures/.png.XXXXXX")
          python3 -I - "$temporary" "$color" << 'PYTHON'
import struct, sys, zlib
path, rgb, size = sys.argv[1], bytes.fromhex(sys.argv[2]), 64
def chunk(kind, data):
    return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)
rows = b''.join(b'\x00' + rgb * size for _ in range(size))
with open(path, 'wb') as out:
    out.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', size, size, 8, 2, 0, 0, 0))
              + chunk(b'IDAT', zlib.compress(rows)) + chunk(b'IEND', b''))
PYTHON
          mv "$temporary" "$file"
        }
        original=$(curl -fsS --max-time 30 -H "Authorization: Bearer $token" -H 'Accept: application/json' \
          -F uploadType=USER -F "file=@$file;type=image/png" --form-string 'meta={}' "$API/api/media" | jq -er '.original')
        sources=$(jq -c --arg u "$original" '. + [{src: $u}]' <<< "$sources")
      done
    fi
    point=$(sql "select id from skp_place where kind = 'DEPARTURE_POINT' and name->>'textEN' = '${departure//\'/\'\'}'")
    [[ -n $point ]] || { echo "yacht.sh: no departure point named $departure" >&2; exit 1; }
    new=$(sql "select nextval('skp_product_seq')")
    vessel=$(sql "select nextval('skp_vessel_seq')")
    schedule=$(sql "select nextval('skp_yacht_schedule_seq')")
    strip= persons=max_persons times='s.check_in_time, s.check_out_time' days=true
    [[ -z $bare ]] || { strip=", cabins = null, berths = null, wc = null, draught = null, engine_power = null, fuel_tank = null, water_tank = null"; persons=null; times='null, null'; days=false; }
    equipment="select $vessel, equipment_fk, quantity from skp_vessel_equipment where vessel_fk = (select vessel_fk from skp_yacht where id = $source_id) and $days"
    availability=$(sql "select nextval('skp_availability_seq')")
    sql "create temp table copy_vessel as select * from skp_vessel where id = (select vessel_fk from skp_yacht where id = $source_id);
      update copy_vessel set id = $vessel, name = '$prefix'$strip;
      insert into skp_vessel select * from copy_vessel;
      insert into skp_vessel_equipment (vessel_fk, equipment_fk, quantity) $equipment;
      insert into skp_product (id, inserted_at, updated_at, user_fk, discriminator, status) values ($new, now(), now(), null, 'YACHT', 'ACTIVE');
      insert into skp_yacht (id, vessel_fk, manager, max_persons, images, main_image)
        select $new, $vessel, 'SKIPPIT', $persons, '$sources'::jsonb, '$sources'::jsonb->0->>'src' from skp_yacht where id = $source_id;
      insert into skp_yacht_schedule (id, inserted_at, updated_at, status, yacht_fk, departure_fk, return_fk, check_in_time, check_out_time, time_zone)
        select $schedule, now(), now(), 'ACTIVE', $new, $point, $point, $times, s.time_zone from skp_yacht_schedule s where s.yacht_fk = $source_id order by s.id limit 1;
      insert into skp_yacht_schedule_check_in_day (schedule_fk, day)
        select $schedule, d.day from skp_yacht_schedule_check_in_day d join skp_yacht_schedule s on s.id = d.schedule_fk where s.yacht_fk = $source_id and $days;
      insert into skp_yacht_schedule_check_out_day (schedule_fk, day)
        select $schedule, d.day from skp_yacht_schedule_check_out_day d join skp_yacht_schedule s on s.id = d.schedule_fk where s.yacht_fk = $source_id and $days;
      insert into skp_availability (id, inserted_at, updated_at, product_fk, status, max_days, min_days, require_approval)
        select $availability, now(), now(), $new, status, max_days, min_days, require_approval from skp_availability where product_fk = $source_id;
      insert into skp_availability_date (id, availability_fk, date, amount, discount)
        select nextval('skp_availability_date_seq'), $availability, day::date, 20000, 0 from generate_series('$from'::date, '$to'::date, interval '1 day') day" > /dev/null
    jq -c --argjson id "$new" '.yachtId = $id' <<< "$json"
    ;;
  *) echo "yacht.sh: unknown command $command; $usage" >&2; exit 2 ;;
esac
