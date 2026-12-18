#!/usr/bin/env bash
# actions.sh: print every user action of the app, one per line, as `<name><TAB><file>`: a function a screen or component
# passes to a handler prop (onPress={onSubmit}, onRefresh={reload}) and defines itself, and, for an inline handler
# (onPress={() => ...}), the named component around it.
set -euo pipefail
cd "$(dirname "$0")/../../../.."
find src/app src/components -name '*.tsx' ! -name '_layout.tsx' | sort | xargs python3 -I -c '
import re, sys
passed = re.compile(r"\bon[A-Z]\w*=\{([a-z]\w*)\}")
inline = re.compile(r"\bon[A-Z]\w*=\{(?:async )?\(")
component = re.compile(r"^(?:export (?:default )?)?(?:function|const) ([A-Z]\w*)")
for path in sys.argv[1:]:
    source = open(path).read()
    found = set()
    current = None
    for line in source.splitlines():
        match = component.match(line)
        if match:
            current = match.group(1)
        if inline.search(line) and current:
            found.add(current)
    for name in set(passed.findall(source)):
        if re.search(r"\b(?:const|function|async function) " + name + r"\b", source):
            found.add(name)
    for name in sorted(found):
        print(f"{name}\t{path}")
' | sort -u
