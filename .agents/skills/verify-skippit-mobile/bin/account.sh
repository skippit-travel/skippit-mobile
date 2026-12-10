#!/usr/bin/env bash
# account.sh create <email> [user|business|admin] [first name] [last name]: register the account through the backend's
#   /authentication/register in native mode (role.user, or role.user and role.business; admin is a user that also gets
#   role.admin in the database), confirm it with the token from its confirmation email in Mailpit, and print its user id. The password is $PASSWORD. An account that already exists
#   is kept as it is (exit 0), so a recipe can run again in the same run.
# account.sh register <email> [user|business] [first name] [last name]: the same without the confirmation; fails when the
#   account exists.
# account.sh token <email>: print a bearer token for the account, cached per run until a minute before it expires.
# account.sh id <email>: print the account's user id.
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
bin=$VERIFY_SKILL/bin
usage='usage: account.sh create|register|token|id <email> ...'
command=${1:?$usage} email=${2:?$usage}
cache=$VERIFY_SKILL/.cache/auth/$VERIFY_RUN_ID
mkdir -p "$cache"
id_of() { "$bin/db.sh" "select id from skp_user where lower(email) = lower('$email')"; }

register() {
  local role=${1:-user} first=${2:-Verify} last=${3:-Tester} roles body
  case $role in
    user | admin) roles='["role.user"]' ;;
    business) roles='["role.user","role.business"]' ;;
    *) echo "account.sh: role must be user, business or admin" >&2; exit 2 ;;
  esac
  body=$(jq -nc --arg e "$email" --arg f "$first" --arg l "$last" --arg p "$PASSWORD" --argjson r "$roles" \
    '{email: $e, firstName: $f, lastName: $l, password: $p, passwordRepeat: $p, acceptTerms: true, roles: $r}')
  # one registration at a time: two that overlap swap the new accounts' user and details ids (a backend defect)
  flock "$cache/.register.lock" "$bin/api.sh" POST /authentication/register "$body" > /dev/null
}

case $command in
  id) id=$(id_of); [[ -n $id ]] || { echo "account.sh: no account $email" >&2; exit 1; }; echo "$id" ;;
  token)
    file=$cache/$email.token
    if [[ -s $file ]] && (($(cut -d' ' -f1 "$file") > EPOCHSECONDS + 60)); then cut -d' ' -f2 "$file"; exit 0; fi
    body=$(jq -nc --arg u "$email" --arg p "$PASSWORD" '{grant_type: "password", username: $u, password: $p, scope: "token idtoken"}')
    token=$("$bin/api.sh" POST /authentication/token "$body" | jq -er '.access_token')
    payload=$(cut -d. -f2 <<< "$token" | tr '_-' '/+')
    while ((${#payload} % 4)); do payload+='='; done
    expires=$(base64 -d <<< "$payload" | jq -r '.exp')
    temporary=$(mktemp "$cache/.token.XXXXXX")
    echo "$expires $token" > "$temporary"
    mv "$temporary" "$file"
    echo "$token"
    ;;
  register)
    [[ -z $(id_of) ]] || { echo "account.sh: $email exists" >&2; exit 1; }
    register "${@:3}"
    id_of
    ;;
  create)
    existing=$(id_of)
    if [[ -n $existing ]]; then echo "$existing"; exit 0; fi
    register "${@:3}"
    token=$("$bin/mail.sh" token "$email" /auth/verify/)
    "$bin/api.sh" PUT "/authentication/confirm?token=$token" > /dev/null
    id=$(id_of)
    [[ ${3:-} != admin ]] || "$bin/db.sh" "insert into skp_user_role_assoc (role_fk, user_fk) values (1, $id) on conflict do nothing" > /dev/null
    echo "$id"
    ;;
  *) echo "account.sh: unknown command $command" >&2; exit 2 ;;
esac
