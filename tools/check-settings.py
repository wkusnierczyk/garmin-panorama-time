#!/usr/bin/env python3
"""Check that the settings agree wherever they are written down.

source/utils/Options.mc is the list: the settings in order, their names, their values' labels and
their defaults. Held to it:

  - design/DESIGN.md section 14.1's table: the same settings, in the same order, with the same
    names, values and defaults;
  - Premium's properties: each declared with its type and its default;
  - Premium's phone screen: the same settings in the same order, with the same names and values;
  - Lite: none of the properties, and no phone screen;
  - the strings: each name and label there.

That the face draws by those defaults in Lite is OptionsTest's to check. Pure Python, no SDK.
"""
import glob
import re
import sys

fail = []


def ok(cond, msg):
    print(f"  {'OK  ' if cond else 'FAIL'}  {msg}")
    if not cond:
        fail.append(msg)


def read(path):
    with open(path, encoding='utf-8') as f:
        return re.sub(r'<!--.*?-->', '', f.read(), flags=re.S)


options = read('source/utils/Options.mc')


def body(name):
    return re.search(rf'function {name}\(.*?\n    }}\n', options, re.S).group(0)


ids = dict(re.findall(r'const (\w+) = "(\w+)";', options))
keys = [ids[k] for k in re.findall(r'\w+', re.search(r'const KEYS = \[(.*?)\]', options, re.S).group(1))]
switches = [ids[k] for k in re.findall(r'equals\((\w+)\)', body('isSwitch'))]


def lists(text):
    return [re.findall(r'Rez\.Strings\.(\w+)', x) for x in re.findall(r'return \[(.*?)\]', text, re.S)]


cases = {ids[k]: re.findall(r'Rez\.Strings\.(\w+)', v) for k, v in re.findall(r'case (\w+): return \[(.*?)\]', body('labels'))}
switch_labels, last = lists(body('labels'))[0], lists(body('labels'))[-1]
labels = {k: switch_labels if k in switches else cases.get(k, last) for k in keys}
names = {ids[k]: v for k, v in re.findall(r'case (\w+): return Rez\.Strings\.(\w+);', body('name'))}
names.setdefault(keys[-1], re.search(r'return Rez\.Strings\.(\w+);\s*}\s*$', body('name')).group(1))
defaults = {ids[k]: int(v) for k, v in re.findall(r'case (\w+): return (\d+);', body('fallback'))}

print("\nSETTINGS")
strings = dict(re.findall(r'<string id="(\w+)">([^<]*)</string>', read('resources/strings/strings.xml')))
rows = re.findall(r'^\| `(\w+)` \| ([^|]+) \| ([^|]+) \| ([^|]+) \|$', read('design/DESIGN.md').split('### 14.1 Settings')[1].split('\n## ')[0], re.M)
said = [(k, strings.get(names[k]), ', '.join(strings.get(label, '') for label in labels[k]),
         strings.get(labels[k][defaults.get(k, 0)])) for k in keys]
ok(rows == said, "the design's table must have the menu's settings: order, names, values and defaults"
   + ('' if rows == said else f" (differ: {sorted(set(rows) ^ set(said))})"))
for const, key in (('VIEWS', 'view'), ('HAZES', 'haze')):
    values = re.search(rf'const {const} = \[(.*?)\]', options).group(1).split(', ')
    shown = [re.sub(r'\D', '', strings.get(label, '')) for label in labels[key]]
    ok(values == shown, f"each of {const} must have a label that says it" + ('' if values == shown else f" ({values} against {shown})"))

text = read('premium/resources-base/properties/properties.xml')
properties = {i: (t, v) for i, t, v in re.findall(r'<property id="(\w+)" type="(\w+)">(\w+)</property>', text)}
ok(text.count('<property ') == len(properties) == len(keys), f"Premium must declare {len(keys)} properties, each in the form this reads")
want = {k: ('boolean', 'true' if defaults.get(k, 0) else 'false') if k in switches else ('number', str(defaults.get(k, 0))) for k in keys}
ok(properties == want, "Premium's properties must be Options' settings, with their defaults"
   + ('' if properties == want else f" (differ: {sorted(set(properties.items()) ^ set(want.items()))})"))

screen = []
for key, title, config in re.findall(r'<setting propertyKey="@Properties\.(\w+)" title="@Strings\.(\w+)">(.*?)</setting>',
                                     read('premium/resources-base/settings/settings.xml'), re.S):
    entries = re.findall(r'<listEntry value="(\d+)">@Strings\.(\w+)</listEntry>', config)
    values = [label for _, label in entries] if entries else switch_labels if 'type="boolean"' in config else None
    ok([int(v) for v, _ in entries] == list(range(len(entries))), f"the phone's values of {key} must count from 0")
    screen.append((key, title, values))
ok(read('premium/resources-base/settings/settings.xml').count('<setting ') == len(screen), "every setting of the phone's screen must be in the form this reads")
want = [(k, names.get(k), labels[k]) for k in keys]
ok(screen == want, "the phone's screen must have the menu's settings, in its order, with its names and values"
   + ('' if screen == want else f" (differ: {[a for a, b in zip(screen, want) if a != b][:2]})"))

lite = read('resources/properties/properties.xml')
ok(not [k for k in keys if f'"{k}"' in lite], "Lite must declare none of them")
ok(not glob.glob('resources/**/settings.xml', recursive=True), "Lite must have no phone settings screen")
used = set(names.values()) | {label for group in labels.values() for label in group}
ok(used <= set(strings), "every name and label must be in resources/strings" + ('' if used <= set(strings) else f" (missing {used - set(strings)})"))

print(f"\n{'ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'}\n")
sys.exit(1 if fail else 0)
