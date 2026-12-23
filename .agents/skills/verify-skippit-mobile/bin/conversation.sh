#!/usr/bin/env bash
# conversation.sh create <email> <email> [--age MINUTES]: insert a conversation between two accounts (account.sh create), updated
#   MINUTES ago (default 0), with no booking, and print its id. A real conversation only comes with a booking (booking.sh).
# conversation.sh messages <id> <sender email> <count> <text>: insert <count> messages from that participant, "<text> 1" (oldest)
#   to "<text> <count>" (newest), one minute apart up to a minute ago, status SENT, and make the newest the conversation's last
#   message. Prints nothing.
# conversation.sh delete <id>: delete the conversation and its messages.
set -euo pipefail
: "${VERIFY_SKILL:=$(cd "$(dirname "$0")/.." && pwd)}"
source "$VERIFY_SKILL/bin/env.sh"
db=$VERIFY_SKILL/bin/db.sh
usage='usage: conversation.sh create <email> <email> [--age MINUTES] | messages <id> <sender email> <count> <text> | delete <id>'
user_id() { "$db" "select id from skp_user where email = '$1'"; }
number() { [[ $1 =~ ^[0-9]+$ ]] || { echo "conversation.sh: not a number: $1" >&2; exit 2; }; }

case ${1:?$usage} in
  create)
    a=$(user_id "${2:?$usage}") b=$(user_id "${3:?$usage}") age=0
    [[ ${4:-} == --age ]] && age=${5:?--age needs minutes}
    number "$age"
    "$db" "insert into msg_conversation (id, inserted_at, updated_at, participant1_fk, participant2_fk)
      values (nextval('msg_conversation_seq'), now() - interval '$age minutes', now() - interval '$age minutes', $a, $b) returning id" | sed -n 1p
    ;;
  messages)
    id=${2:?$usage} sender=$(user_id "${3:?$usage}") count=${4:?$usage} text=${5:?$usage}
    number "$id"
    number "$count"
    "$db" "insert into msg_message (id, conversation_fk, sender_fk, content, status, inserted_at)
      select nextval('msg_message_seq'), $id, $sender, '${text//\'/\'\'} ' || n, 'SENT', now() - make_interval(mins => $count + 1 - n)
      from generate_series(1, $count) n;
      update msg_conversation set last_message_fk = (select id from msg_message where conversation_fk = $id order by inserted_at desc limit 1),
      updated_at = now() where id = $id" > /dev/null
    ;;
  delete)
    id=${2:?$usage}
    number "$id"
    "$db" "update msg_conversation set last_message_fk = null where id = $id; delete from msg_message where conversation_fk = $id;
      delete from msg_conversation where id = $id" > /dev/null
    ;;
  *) echo "conversation.sh: unknown command $1; $usage" >&2; exit 2 ;;
esac
