#!/usr/bin/env bash
# card.sh <number>: fill the Braintree Drop-in's card form on the payment screen (cardholder Ann Lee, expiry 12/30, CVV 123) in
#   one Maestro flow, one key at a time because the Drop-in's fields reformat while typing. 4111111111111111 is authorized;
#   4000111111111115 is declined (the Braintree stub turns it into its declined nonce). The form sits in a WebView that the
#   keyboard shrinks, and a field below its edge reports bounds of no height, so a tap misses it (the CVV field also sits under the
#   Pay now bar, and a tap there lands in the expiry field). The flow therefore hides a keyboard left open by the previous fill
#   before it waits for the card number, which that keyboard pushes below the edge after a refused payment, and before each
#   field waits for the form to stop moving and swipes it up.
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
      id: 'cardholder-name'
    timeout: 30000
- runFlow:
    when:
      visible:
        id: '.*keyboard_holder'
    commands:
      - hideKeyboard
- extendedWaitUntil:
    visible:
      id: 'credit-card-number'
    timeout: 30000
- waitForAnimationToEnd
- tapOn:
    id: 'cardholder-name'
- inputText: 'Ann Lee'
- waitForAnimationToEnd
- swipe:
    start: '50%,40%'
    end: '50%,28%'
    duration: 300
- waitForAnimationToEnd
- tapOn:
    id: 'credit-card-number'
$(keys "$number")
- waitForAnimationToEnd
- swipe:
    start: '50%,40%'
    end: '50%,28%'
    duration: 300
- waitForAnimationToEnd
- tapOn:
    id: 'expiration'
$(keys 1230)
- waitForAnimationToEnd
- swipe:
    start: '50%,40%'
    end: '50%,28%'
    duration: 300
- waitForAnimationToEnd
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
