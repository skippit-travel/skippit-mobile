#!/usr/bin/env python3
"""Drive the screen of the run's emulator through Maestro. Run it as bin/ui.sh.

A selector names nodes of the screen by one attribute:
  text=<exact text>   text~=<regex>   desc=<exact content-desc>   desc~=<regex>   id=<resource-id>
In a flow Maestro's text selector matches a node's text, hint and content-desc alike, so text= and desc= both find either; the commands that read the screen keep the difference. It matches the
whole value as a regular expression, ignoring case; a ~= regex that is not anchored with ^ or $ is padded with .* as
a search would. React Native puts accessibilityLabel in content-desc: buttons, fields and checkboxes of this app have one.
A selector may end in @<n> to take the n-th match (from 1) in tree order instead of the first.

Each command is one Maestro flow (about 7 s). A recipe step with several taps and checks writes them into one flow instead,
`maestro.sh flow <name> <<EOF` (see PROJECT.md); this helper is for a single command and for reading values.
Commands (timeouts in seconds; a failure names what it waited for):
  wait <selector>... [timeout=20]    wait until every node shows; print their text, content-desc and bounds
  gone <selector> [timeout=20]       wait until no node matches
  has <selector>                     exit 0 when the node shows now, 1 when not
  tap <selector> [timeout=20]        hide the keyboard when it shows, wait for the node and tap it
  type <selector> <text> [timeout]   tap the field, clear it and type the text
  keys <selector> <text> [timeout]   as type, one key at a time, for web fields that reformat while typing (the Drop-in)
  text <selector>                    print the node's text
  checked|selected|enabled <selector>  print true or false: the node's state
  bounds <selector>                  print the node's bounds as x1,y1,x2,y2
  scroll <selector> [up]             scroll until the node shows: toward the end of the list, or its start with up
  swipe <selector> left|right|down   swipe from the node, as a finger moves to the next (left) or previous (right) page,
                                     or pull to refresh (down)
  fling [count=1]                    fling the screen toward the end of the list
  shot <file.png>                    save a screenshot
  dump <file.json>                   save the screen tree (Maestro's hierarchy)
  hide-keyboard                      close the on-screen keyboard when it shows
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

SKILL = os.environ.get('VERIFY_SKILL') or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAESTRO = os.path.join(SKILL, 'bin', 'maestro.sh')


def q(text):
    return "'" + text.replace("'", "''") + "'"


def regex_escape(text):
    return re.sub(r'([\\.\[\](){}*+?^$|])', r'\\\1', text)


def parse(selector):
    index = None
    match = re.fullmatch(r'(.*)@(\d+)', selector, re.S)
    if match:
        selector, index = match.group(1), int(match.group(2)) - 1
    match = re.fullmatch(r'(text|desc|id)(~?=)(.*)', selector, re.S)
    if not match:
        raise SystemExit(f'ui: bad selector {selector!r}; use text=, text~=, desc=, desc~= or id=')
    kind, regex, value = match.groups()
    return kind, regex == '~=', value, index


def pattern(kind, is_regex, value, escape=regex_escape):
    if kind == 'id':
        return value
    if not is_regex:
        return escape(value)
    return ('' if value.startswith('^') else '.*') + value + ('' if value.endswith('$') and not value.endswith('\\$') else '.*')


def selector_lines(selector, indent, extra=(), escape=regex_escape, literal=lambda text: text):
    kind, is_regex, value, index = parse(selector)
    key = 'id' if kind == 'id' else 'text'
    lines = [f'{key}: {q(pattern(kind, is_regex, value, escape))}']
    if index is not None:
        lines.append(f'index: {index}')
    lines += list(extra)
    return [' ' * indent + line for line in lines]


def millis(seconds):
    return int(float(seconds) * 1000)


class Flow:
    """Builds flow commands. keyboard says whether the on-screen keyboard may be showing: Maestro's hideKeyboard presses Back when it is not, so it runs only when the keyboard shows."""

    def __init__(self, keyboard=True, escape=regex_escape, literal=lambda text: text):
        self.lines = []
        self.keyboard = keyboard
        self.escape = escape
        self.literal = literal
        self.shots = []

    def selector(self, selector, indent, extra=()):
        return selector_lines(selector, indent, extra, self.escape)

    def add(self, *lines):
        self.lines += lines

    def wait(self, selector, timeout=20, extra=()):
        self.add('- extendedWaitUntil:', '    visible:', *self.selector(selector, 6, extra), f'    timeout: {millis(timeout)}')

    def gone(self, selector, timeout=20):
        self.add('- extendedWaitUntil:', '    notVisible:', *self.selector(selector, 6), f'    timeout: {millis(timeout)}')

    def hide_keyboard(self):
        if self.keyboard:
            self.add('- runFlow:', '    when:', '      visible:', "        id: '.*keyboard_holder'", '    commands:', '      - hideKeyboard')
            self.keyboard = False

    def tap(self, selector, timeout=20):
        self.hide_keyboard()
        if timeout != 20:
            self.wait(selector, timeout)
        self.add('- tapOn:', *self.selector(selector, 4))

    def type(self, selector, text, timeout=20, one_by_one=False):
        self.tap(selector, timeout)
        self.add('- eraseText: 50')
        for chunk in (list(text) if one_by_one else [text] if text else []):
            self.add(f'- inputText: {q(self.literal(chunk))}')
        self.keyboard = True

    def scroll(self, selector, up=False, timeout=20):
        self.hide_keyboard()
        self.add('- scrollUntilVisible:', '    element:', *self.selector(selector, 6),
                 f'    direction: {"UP" if up else "DOWN"}', f'    timeout: {millis(timeout)}')

    def swipe(self, selector, direction):
        self.hide_keyboard()
        self.wait(selector)
        self.add('- swipe:', '    from:', *self.selector(selector, 6), f'    direction: {direction.upper()}', '    duration: 400')

    def fling(self, count=1):
        for _ in range(count):
            self.add('- swipe:', "    start: '50%,80%'", "    end: '50%,15%'", '    duration: 100')

    def shot(self, name):
        self.add(f'- takeScreenshot: {name}')

    def back(self):
        self.add('- back')
        self.keyboard = False

    def state(self, selector, prop, value, timeout=20):
        if value == 'false' and prop != 'enabled':
            self.wait(selector, timeout)
            self.add('- extendedWaitUntil:', '    notVisible:', *self.selector(selector, 6, (f'{prop}: true',)), f'    timeout: {millis(timeout)}')
        else:
            self.wait(selector, timeout, (f'{prop}: {value}',))


def run_flow(name, flow, check=True):
    text = '\n'.join(flow.lines) + '\n'
    return subprocess.run([MAESTRO, 'flow', name], input=text, text=True, capture_output=True, check=False)


def hierarchy():
    for _ in range(3):
        result = subprocess.run([MAESTRO, 'hierarchy'], capture_output=True, text=True)
        start = result.stdout.find('{')
        if result.returncode == 0 and start >= 0:
            return json.loads(result.stdout[start:])
    raise SystemExit(f'ui: could not read the screen tree: {result.stdout[-300:]}{result.stderr[-300:]}')


def nodes(tree):
    stack = [tree]
    while stack:
        node = stack.pop(0)
        yield node
        stack[0:0] = node.get('children', [])


def find_all(tree, selector):
    kind, is_regex, value, index = parse(selector)
    expression = re.compile(pattern(kind, is_regex, value), re.I | re.S)
    found = []
    for node in nodes(tree):
        attributes = node.get('attributes', {})
        values = [attributes.get({'id': 'resource-id', 'text': 'text', 'desc': 'accessibilityText'}[kind], '')]
        if any(item and expression.fullmatch(item) for item in values):
            found.append(attributes)
    return found if index is None else found[index:index + 1]


def describe(attributes):
    return f"text={attributes.get('text')!r} desc={attributes.get('accessibilityText')!r} bounds={attributes.get('bounds')}"


def keyboard_shown():
    result = subprocess.run(['adb', 'shell', 'dumpsys', 'input_method'], stdout=subprocess.PIPE, check=True, text=True, timeout=30)
    return 'mInputShown=true' in result.stdout


def fail(result, what):
    raise SystemExit(f'ui: {what} failed:\n{result.stdout[-1500:]}{result.stderr[-500:]}')


def one(name, build, what):
    flow = Flow()
    build(flow)
    result = run_flow(name, flow)
    if result.returncode != 0:
        fail(result, what)
    return flow


def read_one(selector):
    found = find_all(hierarchy(), selector)
    if not found:
        raise SystemExit(f'ui: {selector} is not on the screen')
    return found[0]


def main(argv):
    if len(argv) < 2:
        raise SystemExit(__doc__)
    command, args = argv[1], argv[2:]
    if command == 'wait':
        timed = len(args) > 1 and re.fullmatch(r'\d+(\.\d+)?', args[-1])
        selectors = args[:-1] if timed else args
        timeout = float(args[-1]) if timed else 20

        def build(flow):
            for selector in selectors:
                flow.wait(selector, timeout)
        one('wait', build, f'waiting for {", ".join(selectors)}')
        tree = hierarchy()
        for selector in selectors:
            found = find_all(tree, selector)
            if found:
                print(describe(found[0]))
    elif command == 'gone':
        one('gone', lambda flow: flow.gone(args[0], float(args[1]) if len(args) > 1 else 20), f'waiting for {args[0]} to go')
    elif command == 'has':
        return 0 if find_all(hierarchy(), args[0]) else 1
    elif command == 'tap':
        one('tap', lambda flow: flow.tap(args[0], float(args[1]) if len(args) > 1 else 20), f'tapping {args[0]}')
    elif command in ('type', 'keys'):
        one('type', lambda flow: flow.type(args[0], args[1], float(args[2]) if len(args) > 2 else 20, command == 'keys'), f'typing into {args[0]}')
    elif command == 'text':
        print(read_one(args[0]).get('text', ''))
    elif command in ('checked', 'selected', 'enabled'):
        print(read_one(args[0]).get(command, 'false'))
    elif command == 'bounds':
        print(','.join(re.findall(r'\d+', read_one(args[0]).get('bounds'))))
    elif command == 'scroll':
        one('scroll', lambda flow: flow.scroll(args[0], args[1:2] == ['up'] or args[2:3] == ['up']), f'scrolling to {args[0]}')
    elif command == 'swipe':
        one('swipe', lambda flow: flow.swipe(args[0], args[1]), f'swiping {args[0]}')
    elif command == 'fling':
        one('fling', lambda flow: flow.fling(int(args[0]) if args else 1), 'flinging')
    elif command == 'shot':
        name = 'ui-shot-%d' % os.getpid()
        directory = os.environ.get('VERIFY_DIR') or os.path.join(SKILL, '.cache', 'manual', os.environ.get('VERIFY_SESSION', 'manual'))
        one('shot', lambda flow: flow.shot(name), 'taking a screenshot')
        shutil.move(os.path.join(directory, name + '.png'), args[0])
    elif command == 'dump':
        with open(args[0], 'w') as file:
            json.dump(hierarchy(), file)
    elif command == 'hide-keyboard':
        if keyboard_shown():
            subprocess.run(['adb', 'shell', 'input', 'keyevent', 'KEYCODE_BACK'], check=True, stdout=subprocess.DEVNULL, timeout=30)
            until = time.time() + 5
            while keyboard_shown():
                if time.time() >= until:
                    raise SystemExit('ui: keyboard still visible after pressing Back')
                time.sleep(0.2)
    else:
        raise SystemExit(f'ui: unknown command {command}\n{__doc__}')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
