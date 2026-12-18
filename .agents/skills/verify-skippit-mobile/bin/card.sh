#!/usr/bin/env bash
# card.sh <number>: fill the Braintree Drop-in's card form on the payment screen (cardholder Ann Lee, expiry 12/30, CVV 123) in
#   one Maestro flow, one key at a time because the Drop-in's fields reformat while typing. The CVV field sits under the Pay now
#   bar until the form is swiped up, and a tap there lands in the expiry field, so the flow swipes first. 4111111111111111 is
#   authorized; 4000111111111115 is declined (the Braintree stub turns it into its declined nonce).
# Example: card.sh 4111111111111111
set -euo pipefail
number=${1:?usage: card.sh <number>}
keys() {
  local i
  for ((i = 0; i < ${#1}; i++)); do printf -- "- inputText: '%s'\n" "${1:i:1}"; done
}
"$(dirname "$0")/maestro.sh" flow card > /dev/null <<EOT
- extendedWaitUntil:
    visible:
      id: 'credit-card-number'
    timeout: 30000
- tapOn:
    id: 'cardholder-name'
- inputText: 'Ann Lee'
- tapOn:
    id: 'credit-card-number'
$(keys "$number")
- tapOn:
    id: 'expiration'
$(keys 1230)
- swipe:
    start: '50%,40%'
    end: '50%,20%'
    duration: 300
- tapOn:
    id: 'cvv'
$(keys 123)
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
EOT
