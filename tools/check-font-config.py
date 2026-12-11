#!/usr/bin/env python3
"""Check that the bitmap fonts agree with their configuration, the design and docs/fonts.md.

    python3 tools/check-font-config.py                  (make check-fonts)
    python3 tools/check-font-config.py --write          (make fonts: record the hashes, copy the table)

The sources of truth are resources/fonts/resolutions.json (the reference resolution and the
targets), resources/fonts/fonts.xml (the size at the reference, in the .fnt filename) and
resources/fonts/charsets.json (the glyphs). garmin-font-scaler derives everything else. This
script derives what that must be and checks it, never the reverse. It also holds:

  - every size to the design's share of the screen, SHARES, within a pixel (design/DESIGN.md);
  - the glyphs to what the face draws: every summit's name, weekday, month and compass point;
  - the digits of every font to one advance, so that no digit jitters;
  - the bitmaps' names to "derivative", which the typeface's licence asks of a modified version;
  - the typefaces and every bitmap to the SHA-256 hashes make fonts records in fonts.sha256;
  - every product in manifest.xml to a family with fonts, where the SDK's device definitions are
    present: a product without one compiles with the reference's bitmaps, and nothing else says so.

Adapted from Zipper Time's. Pure Python, no SDK, no font tools.
"""
import hashlib
import json
import os
import re
import sys

FONT_RE = re.compile(r'<font\s+id="(\w+)"\s+filename="([^"]+)"')
# The design's sizes, as shares of the screen's diameter. Small draws both the date (0.04) and
# the compass letters (0.042), which are the same whole number of pixels at the reference.
SHARES = {'Hours': 0.175, 'Minutes': 0.175, 'Name': 0.062, 'Small': 0.041, 'Heading': 0.046, 'Data': 0.041}
MARK = 'DerivativePanorama'
CIQ_SHAPES = {'round', 'semiround', 'rectangle', 'semioctagon'}
LICENCE = 'resources/fonts/UFL-Ubuntu.txt'
SIMULATOR = 'design/demo/panorama.html'
# Where the SDK manager keeps the device definitions: macOS, then Linux (CI's container).
DEVICE_DIRS = ['~/Library/Application Support/Garmin/ConnectIQ/Devices', '~/.Garmin/ConnectIQ/Devices']
HASHES = 'fonts.sha256'
PAGE = 'docs/fonts.md'
START, END = '<!-- fonts.md: start -->', '<!-- fonts.md: end -->'
WRITE = '--write' in sys.argv[1:]

fail = []


def ok(cond, msg):
    print(f"  {'OK  ' if cond else 'FAIL'}  {msg}")
    if not cond:
        fail.append(msg)


def read(path):
    with open(path, encoding='utf-8') as f:
        return f.read()


def sha(path):
    with open(path, 'rb') as f:
        return hashlib.sha256(f.read()).hexdigest()


res = json.loads(read('resources/fonts/resolutions.json'))
ref_shape, (ref_w, ref_h) = res['reference']['shape'], res['reference']['resolution']
targets = [(t['resolution'][0], t['resolution'][1], t['shape']) for t in res['targets']]
refsize = {}
for fid, fn in FONT_RE.findall(read('resources/fonts/fonts.xml')):
    m = re.match(r'(.+)-(\d+)\.fnt$', fn)
    if not m:
        sys.exit(f"resources/fonts/fonts.xml {fid}: filename {fn!r} is not <name>-<size>.fnt")
    refsize[fid] = (m.group(1), int(m.group(2)))
stems = sorted({stem for stem, _ in refsize.values()})


def size_at(fid, w, h):
    return round(refsize[fid][1] * min(w / ref_w, h / ref_h))


def typeface(stem):
    return f"resources/fonts/{stem.replace(MARK, '')}.ttf"


print("\nCONFIGURATION")
ok(set(refsize) == set(SHARES), f"fonts.xml must declare exactly {sorted(SHARES)} (found {sorted(refsize)})")
ok((ref_w, ref_h, ref_shape) in targets, f"the reference {ref_w}x{ref_h} {ref_shape} must be one of the targets")
ok({s for _, _, s in targets} <= CIQ_SHAPES, "every shape must be one of Connect IQ's")
charsets = {c['fontId']: c['fontCharset'] for c in json.loads(read('resources/fonts/charsets.json'))}
ok(set(charsets) == set(refsize), "charsets.json must cover exactly the fonts of fonts.xml")
for stem in stems:
    ok(MARK in stem, f"{stem} must be named {MARK}: the licence's name for a modified version")
    ok(os.path.exists(typeface(stem)), f"{typeface(stem)} must be there")
ok(os.path.exists(LICENCE) and 'UBUNTU FONT LICENCE Version 1.0' in read(LICENCE), f"the typefaces' licence must be beside them, {LICENCE}")

print("\nGLYPHS")
names = re.findall(r"\['([^']+)',\d+\.\d+,\d+\.\d+,\d+,[123]\]", read(SIMULATOR))
words = re.search(r"const DAYS = \[([^\]]*)\];\s*const MONS = \[([^\]]*)\]", read(SIMULATOR))
said = dict(re.findall(r'<string id="(\w+)">([^<]*)</string>', read('resources/strings/strings.xml')))
needs = {
    'Hours': '0123456789',
    'Minutes': '0123456789:',
    'Name': ''.join(names) + said['NoPlace'] + said['NoSummits'],
    'Small': ''.join(re.findall(r"'([A-Z]+)'", words.group(0))) + '0123456789NESW',
    'Heading': '0123456789NESW °',
    'Data': '0123456789.· mk' + ''.join(re.findall(r'"([^"]*)"', read('source/utils/Place.mc'))) + said['NoPlaceHint'] + said['NoSummitsHint'],
}
ok(len(names) > 50, f"the simulator's peak list must be readable ({len(names)} summits)")
for fid, need in needs.items():
    missing = sorted(set(need) - set(charsets.get(fid, '')))
    ok(not missing, f"{fid} must have every glyph the face draws with it" + (f" (missing {missing})" if missing else ''))

print("\nBITMAPS")
dirs = sorted(d for d in os.listdir('.') if re.match(r'resources-(round|semiround|rectangle|semioctagon)-\d+x\d+$', d))
want = sorted(f"resources-{s}-{w}x{h}" for w, h, s in targets)
ok(dirs == want, f"the resources-<family> directories must be exactly the {len(want)} targets" + ('' if dirs == want else f": found {dirs}"))
orphans, bitmaps = [], []
for w, h, shape in targets:
    d = f"resources-{shape}-{w}x{h}/fonts"
    declared = dict(FONT_RE.findall(read(f'{d}/fonts.xml'))) if os.path.exists(f'{d}/fonts.xml') else {}
    expected = {fid: f"{stem}-{size_at(fid, w, h)}.fnt" for fid, (stem, _) in refsize.items()}
    ok(declared == expected, f"{d}/fonts.xml must declare the six fonts at their sizes" + ('' if declared == expected else f": {expected}, not {declared}"))
    ok(len(set(expected.values())) == len(expected), f"{w}x{h}: no two fonts may share a typeface and a size, whose bitmaps would overwrite each other")
    for fid, name in expected.items():
        size, share = size_at(fid, w, h), SHARES.get(fid, 0) * min(w, h)
        if abs(size - share) > 1:
            ok(False, f"{w}x{h}: {fid} must be within a pixel of the design's {share:.1f} (is {size})")
        if not all(os.path.exists(f'{d}/{name[:-4]}.{e}') for e in ('fnt', 'png')):
            ok(False, f"{d}/{name} and its .png must be there")
            continue
        text = read(f'{d}/{name}')
        adv = {chr(int(i)): int(a) for i, a in re.findall(r'^char id=(\d+)\s.*?xadvance=(-?\d+)', text, re.M)}
        if sorted(adv) != sorted(charsets[fid]):
            ok(False, f"{d}/{name} must hold exactly its charset")
        digits = {adv[c] for c in '0123456789' if c in adv}
        if len(digits) > 1:
            ok(False, f"{d}/{name} must give every digit one advance ({sorted(digits)})")
for d in ['resources/fonts'] + [f'{x}/fonts' for x in dirs]:
    keep = {n for n in dict(FONT_RE.findall(read(f'{d}/fonts.xml'))).values()}
    keep |= {n[:-4] + '.png' for n in keep}
    here = [f for f in os.listdir(d) if f.endswith(('.fnt', '.png'))]
    orphans += [f'{d}/{f}' for f in here if f not in keep]
    bitmaps += [f'{d}/{f}' for f in here]
ok(not orphans, "there must be no bitmap that no fonts.xml declares" + (f" (delete {orphans})" if orphans else ''))
ref_dir = f"resources-{ref_shape}-{ref_w}x{ref_h}/fonts"
same = all(sha(f'resources/fonts/{stem}-{size}.{ext}') == sha(f'{ref_dir}/{stem}-{size}.{ext}')
           for stem, size in refsize.values() for ext in ('fnt', 'png'))
ok(same, f"resources/fonts/'s bitmaps must be {ref_dir}'s, byte for byte")

print("\nPRODUCTS")
dev_dir = os.environ.get('CIQ_DEVICES') or next((p for p in map(os.path.expanduser, DEVICE_DIRS) if os.path.isdir(p)), None)
if dev_dir is None:
    print("  SKIP  every product must have a font family: no device definitions here")
else:
    families = {}
    for p in re.findall(r'<iq:product id="([^"]+)"', read('manifest.xml')):
        f = os.path.join(dev_dir, p, 'compiler.json')
        if not os.path.exists(f):
            ok(False, f"{p} must have a device definition in {dev_dir}")
            continue
        families.setdefault(json.loads(read(f))['deviceFamily'], []).append(p)
    want = {f"{s}-{w}x{h}" for w, h, s in targets}
    ok(set(families) == want, "the products' families must be exactly the targets"
       + ('' if set(families) == want else f" (differ: {sorted(set(families) ^ want)})"))

print("\nHASHES")
now = {p: sha(p) for p in sorted(bitmaps + [typeface(s) for s in stems if os.path.exists(typeface(s))])}
if WRITE:
    with open(HASHES, 'w', encoding='utf-8') as f:
        f.writelines(f"{h}  {p}\n" for p, h in now.items())
recorded = dict(reversed(line.split('  ', 1)) for line in read(HASHES).splitlines()) if os.path.exists(HASHES) else {}
changed = sorted(p for p in set(now) | set(recorded) if now.get(p) != recorded.get(p))
ok(not changed, f"the typefaces and the {len(bitmaps)} bitmap files must match {HASHES}" + (f" (differ: {changed[:4]})" if changed else ''))

print("\nTABLE")
table = [line for line in read('fonts.md').split('# Font sizes by resolution', 1)[0].splitlines() if line.startswith('|')]
page = read(PAGE)
if WRITE and START in page and END in page:
    page = page.split(START, 1)[0] + START + '\n' + '\n'.join(table) + '\n' + END + page.split(END, 1)[1]
    with open(PAGE, 'w', encoding='utf-8') as f:
        f.write(page)
cells = [[c.strip() for c in line.strip('|').split('|')] for line in table]
columns = [tuple(map(int, re.search(r'(\d+)x(\d+)', c).groups())) for c in cells[0][2:]] if cells else []
rows = {r[0]: [int(c) for c in r[2:]] for r in cells[2:]}
ok(rows == {fid: [size_at(fid, w, h) for w, h in columns] for fid in refsize} and sorted(columns) == sorted((w, h) for w, h, _ in targets),
   "fonts.md must have every font's size at every target")
block = page.split(START, 1)[1].split(END, 1)[0].strip().splitlines() if START in page and END in page else []
ok(block == table, f"{PAGE}'s size table must be fonts.md's (make fonts copies it)")

print(f"\n{'ALL CONSISTENT' if not fail else f'{len(fail)} PROBLEM(S)'}\n")
sys.exit(1 if fail else 0)
