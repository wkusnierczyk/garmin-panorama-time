#!/usr/bin/env python3
"""Write resources/jsonData/licence.json from the typefaces' licence, or check it (--check).

The Ubuntu Font Licence asks that each copy of the font carry its copyright notice and the
licence, so the build carries the whole text, which the About page opens. This rejoins the
file's hard line breaks and marks its headings: [1, text] for a heading, [0, text] for a
paragraph, in the file's order, every word kept but the rules of dashes. The file has no
copyright line of its own: the typefaces do, in their name tables, and the About page's copyright
and trademark are held to those. Pure Python, no SDK.
"""
import glob
import html
import json
import re
import struct
import sys

SOURCE = 'resources/fonts/UFL-Ubuntu.txt'
OUT = 'resources/jsonData/licence.json'
STRINGS = 'resources/strings/strings.xml'


def names(path):
    """A TrueType file's Windows names, by id: 0 the copyright, 7 the trademark."""
    data = open(path, 'rb').read()
    if data[:7] == b'version':
        sys.exit(f"{path} is a Git LFS pointer: install Git LFS and run git lfs pull.")
    tables = {data[o:o + 4]: struct.unpack('>I', data[o + 8:o + 12])[0] for o in range(12, 12 + 16 * struct.unpack('>H', data[4:6])[0], 16)}
    at = tables[b'name']
    count, strings = struct.unpack('>HH', data[at + 2:at + 6])
    found = {}
    for i in range(count):
        platform, _, _, name, length, offset = struct.unpack('>6H', data[at + 6 + 12 * i:at + 18 + 12 * i])
        if platform == 3:
            start = at + strings + offset
            found.setdefault(name, data[start:start + length].decode('utf-16-be'))
    return found


text = open(SOURCE, encoding='utf-8').read()
blocks = []
for paragraph in re.split(r'\n\s*\n|\n?-{5,}\n?', text):
    lines = [line.strip() for line in paragraph.strip().splitlines()]
    if not lines:
        continue
    # A paragraph's all-capital first line, or the licence's own title, is a heading.
    if lines[0].startswith('UBUNTU FONT LICENCE') or (len(lines) > 1 and re.fullmatch(r'[A-Z &]+', lines[0])):
        blocks.append([1, lines.pop(0)])
    if lines:
        blocks.append([0, ' '.join(lines)])

want = json.dumps(blocks, ensure_ascii=False, indent=1) + '\n'
if sys.argv[1:] != ['--check']:
    open(OUT, 'w', encoding='utf-8').write(want)
    print(f"Wrote {OUT}: {len(blocks)} blocks.")
problems = []
if open(OUT, encoding='utf-8').read() != want:
    problems.append(f"{OUT} is not {SOURCE}'s text: run make licence.")
if ' '.join(t for _, t in blocks).split() != re.sub(r'-{5,}', ' ', text).split():
    problems.append(f"{OUT} would lose words of {SOURCE}.")
strings = {k: html.unescape(v) for k, v in re.findall(r'<string id="(\w+)">([^<]*)</string>', open(STRINGS, encoding='utf-8').read())}
for path in sorted(glob.glob('resources/fonts/*.ttf')):
    for name, string in ((0, 'AboutFontCopyright'), (7, 'AboutFontTrademark')):
        if names(path).get(name) != strings.get(string):
            problems.append(f"{STRINGS}: {string} must be {path}'s, {names(path).get(name)!r}.")
if problems:
    sys.exit('\n'.join(problems))
print("The licence, the copyright and the trademark in the build are the typefaces', word for word.")
