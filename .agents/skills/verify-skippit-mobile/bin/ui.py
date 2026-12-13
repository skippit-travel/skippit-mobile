#!/usr/bin/env python3
"""Drive the screen of the run's emulator through adb and uiautomator. Run it as bin/ui.sh.

A selector names one node of the uiautomator tree by one attribute:
  text=<exact text>   text~=<regex>   desc=<exact content-desc>   desc~=<regex>   id=<resource-id>
React Native puts accessibilityLabel in content-desc: buttons, fields and checkboxes of this app have one.
A selector may end in @<n> to take the n-th match (from 1) in tree order instead of the first.

Commands (timeouts in seconds; every failure names what it waited for and saves the screen tree to ui-last.xml):
  wait <selector>... [timeout=20]    wait until every node shows on one screen; print their text, content-desc and bounds
  gone <selector> [timeout=20]       wait until no node matches
  has <selector>                     exit 0 when the node shows now, 1 when not
  tap <selector> [timeout=20]        hide the keyboard, wait for the node and tap the middle of its bounds; a node its scroll
                                     view cuts to no height (a web field below the WebView's edge) is scrolled into view first
  type <selector> <text> [timeout]   tap the field, wait for the keyboard, clear it until it is empty and type the text
  keys <selector> <text> [timeout]   as type, one key at a time, for web fields that reformat while typing (the Drop-in)
  text <selector> [timeout=20]       print the node's text
  checked <selector> [timeout=20]    print true or false: the node's checked state
  selected <selector> [timeout=20]   print true or false: the node's selected state (the chosen tab)
  enabled <selector> [timeout=20]    print true or false: whether the node takes taps (a disabled button or day is false)
  scroll <selector> [swipes=8] [up]  swipe until the node shows: toward the end of the list, or its start with up
  swipe <selector> left|right|down   swipe across the node, as a finger moves to the next (left) or previous (right)
                                     page, or pull from the node 800 px down (pull to refresh)
  fling [count=1]                    fling the screen toward the end of the list, without reading the screen tree
  shot <file.png>                    save a screenshot
  dump <file.xml>                    save the screen tree
  hide-keyboard                      close the on-screen keyboard when it shows
"""
import os
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

STATE_DIR = os.environ.get('VERIFY_DIR') or os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), '.cache', 'manual')


def adb(*args, text=True):
    result = subprocess.run(['adb', *args], capture_output=True, text=text, timeout=60)
    if result.returncode != 0:
        raise SystemExit(f'ui: adb {" ".join(args)} failed: {(result.stderr or result.stdout)[-300:]}')
    return result.stdout


def dump():
    output = ''
    for _ in range(6):
        output = subprocess.run(['adb', 'exec-out', 'uiautomator', 'dump', '/dev/tty'], capture_output=True, text=True, timeout=60).stdout
        match = re.search(r'<\?xml.*</hierarchy>', output, re.S)
        if match:
            os.makedirs(STATE_DIR, exist_ok=True)
            with open(os.path.join(STATE_DIR, 'ui-last.xml'), 'w') as file:
                file.write(match.group(0))
            return ET.fromstring(match.group(0))
        # keys sent while the screen re-lays out above the opening keyboard can be dropped
    time.sleep(0.5)
    raise SystemExit(f'ui: uiautomator dump failed: {output[-300:]}')


def parse(selector):
    index = 1
    match = re.fullmatch(r'(.*)@(\d+)', selector)
    if match:
        selector, index = match.group(1), int(match.group(2))
    match = re.fullmatch(r'(text|desc|id)(~?=)(.*)', selector, re.S)
    if not match:
        raise SystemExit(f'ui: bad selector {selector!r}; use text=, text~=, desc=, desc~= or id=')
    attribute = {'text': 'text', 'desc': 'content-desc', 'id': 'resource-id'}[match.group(1)]
    return attribute, match.group(2) == '~=', match.group(3), index


def find(tree, selector):
    attribute, regex, value, index = parse(selector)
    found = [node for node in tree.iter('node') if (re.search(value, node.get(attribute, '')) if regex else node.get(attribute, '') == value)]
    return found[index - 1] if len(found) >= index else None


def center(node):
    x1, y1, x2, y2 = map(int, re.findall(r'\d+', node.get('bounds')))
    return (x1 + x2) // 2, (y1 + y2) // 2


def describe(node):
    return f"text={node.get('text')!r} desc={node.get('content-desc')!r} bounds={node.get('bounds')}"


def wait_all(selectors, timeout=20.0):
    until = time.time() + timeout
    while True:
        tree = dump()
        nodes = [find(tree, selector) for selector in selectors]
        missing = [selector for selector, node in zip(selectors, nodes) if node is None]
        if not missing:
            return nodes
        if time.time() >= until:
            raise SystemExit(f'ui: {", ".join(missing)} did not show within {timeout:g} s (screen tree: {STATE_DIR}/ui-last.xml)')
        time.sleep(0.3)


def wait(selector, timeout=20.0):
    return wait_all([selector], timeout)[0]


def keyboard_shown():
    return 'mInputShown=true' in adb('shell', 'dumpsys', 'input_method')


def hide_keyboard():
    if keyboard_shown():
        adb('shell', 'input', 'keyevent', 'KEYCODE_BACK')
        until = time.time() + 5
        while keyboard_shown() and time.time() < until:
            time.sleep(0.2)


def tap(selector, timeout=20.0):
    hide_keyboard()
    node = wait(selector, timeout)
    for _ in range(4):
        _, y1, _, y2 = map(int, re.findall(r'\d+', node.get('bounds')))
        if y2 > y1:
            break
        start, end = ('1400', '900') if y1 > 960 else ('900', '1400')
        adb('shell', 'input', 'swipe', '540', start, '540', end, '300')
        node = wait(selector, timeout)
    adb('shell', 'input', 'tap', *map(str, center(node)))
    return node


def type_text(selector, text, timeout=20.0, one_by_one=False):
    node = tap(selector, timeout)
    until = time.time() + 3
    while not keyboard_shown() and time.time() < until:
        time.sleep(0.2)
    time.sleep(0.5)
    until = time.time() + 5
    deleted, unchanged = None, 0
    # Android 13 and older report an empty field's placeholder as its text and give no hint attribute,
    # so there text that two delete rounds a second apart leave as it was is taken for the placeholder
    shows_placeholder_as_text = int(adb('shell', 'getprop', 'ro.build.version.sdk').strip()) <= 33
    while True:
        left = node.get('text', '')
        unchanged = unchanged + 1 if left == deleted else 0
        if left in ('', node.get('hint', '')) or (shows_placeholder_as_text and unchanged == 2):
            break
        if time.time() >= until:
            raise SystemExit(f'ui: {selector} still holds {left!r} after clearing it (screen tree: {STATE_DIR}/ui-last.xml)')
        if unchanged:
            time.sleep(1)
        adb('shell', 'input', 'keyevent', 'KEYCODE_MOVE_END', *(['KEYCODE_DEL'] * len(left)))
        deleted = left
        node = wait(selector, timeout)
    for chunk in (list(text) if one_by_one else [text] if text else []):
        quoted = "'" + chunk.replace("'", "'\\''").replace(' ', '%s') + "'"
        adb('shell', 'input', 'text', quoted)


def main(argv):
    if len(argv) < 2:
        raise SystemExit(__doc__)
    command, args = argv[1], argv[2:]
    if command == 'wait':
        timed = len(args) > 1 and re.fullmatch(r'\d+(\.\d+)?', args[-1])
        for node in wait_all(args[:-1] if timed else args, float(args[-1]) if timed else 20):
            print(describe(node))
    elif command == 'gone':
        timeout = float(args[1]) if len(args) > 1 else 20
        until = time.time() + timeout
        while find(dump(), args[0]) is not None:
            if time.time() >= until:
                raise SystemExit(f'ui: {args[0]} still shows after {timeout:g} s (screen tree: {STATE_DIR}/ui-last.xml)')
            time.sleep(0.3)
    elif command == 'has':
        return 0 if find(dump(), args[0]) is not None else 1
    elif command == 'tap':
        tap(args[0], float(args[1]) if len(args) > 1 else 20)
    elif command in ('type', 'keys'):
        type_text(args[0], args[1], float(args[2]) if len(args) > 2 else 20, command == 'keys')
    elif command == 'text':
        print(wait(args[0], float(args[1]) if len(args) > 1 else 20).get('text', ''))
    elif command in ('checked', 'selected', 'enabled'):
        print(wait(args[0], float(args[1]) if len(args) > 1 else 20).get(command, 'false'))
    elif command == 'scroll':
        hide_keyboard()
        previous = None
        for _ in range(int(args[1]) if len(args) > 1 and args[1] else 8):
            node = find(dump(), args[0])
            bounds = node.get('bounds') if node is not None else None
            if bounds is not None and (300 < center(node)[1] < 1700 or bounds == previous):
                print(describe(node))
                return 0
            previous = bounds
            start, end = ('700', '1500') if args[2:3] == ['up'] else ('1500', '700')
            adb('shell', 'input', 'swipe', '540', start, '540', end, '300')
        raise SystemExit(f'ui: {args[0]} did not show after scrolling (screen tree: {STATE_DIR}/ui-last.xml)')
    elif command == 'swipe':
        x1, y1, x2, y2 = map(int, re.findall(r'\d+', wait(args[0]).get('bounds')))
        x, y = (x1 + x2) // 2, (y1 + y2) // 2
        left, right = x2 - (x2 - x1) // 8, x1 + (x2 - x1) // 8
        start, end = {'left': ((left, y), (right, y)), 'right': ((right, y), (left, y)), 'down': ((x, y), (x, y + 800))}[args[1]]
        adb('shell', 'input', 'swipe', *map(str, (*start, *end)), '400')
    elif command == 'fling':
        for _ in range(int(args[0]) if args else 1):
            adb('shell', 'input', 'swipe', '540', '1500', '540', '300', '100')
    elif command == 'shot':
        with open(args[0], 'wb') as file:
            file.write(subprocess.run(['adb', 'exec-out', 'screencap', '-p'], capture_output=True, timeout=60, check=True).stdout)
    elif command == 'dump':
        dump()
        with open(os.path.join(STATE_DIR, 'ui-last.xml')) as source, open(args[0], 'w') as target:
            target.write(source.read())
    elif command == 'hide-keyboard':
        hide_keyboard()
    else:
        raise SystemExit(f'ui: unknown command {command}\n{__doc__}')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
