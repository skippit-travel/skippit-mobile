#!/usr/bin/env bash
# card.sh <number>: fill the Braintree Drop-in's card form on the payment screen (cardholder Ann Lee, expiry 12/30, CVV 123),
#   one key at a time: the Drop-in's fields reformat while typing. 4111111111111111 is authorized; 4000111111111115 is
#   declined (the Braintree stub turns it into its declined nonce).
# Example: card.sh 4111111111111111
set -euo pipefail
number=${1:?usage: card.sh <number>}
bin=$(dirname "$0")
"$bin/ui.sh" wait 'id=credit-card-number' 30 > /dev/null
"$bin/ui.sh" keys 'id=cardholder-name' 'Ann Lee'
"$bin/ui.sh" keys 'id=credit-card-number' "$number"
"$bin/ui.sh" keys 'id=expiration' 1230
"$bin/ui.sh" keys 'id=cvv' 123
"$bin/ui.sh" hide-keyboard
