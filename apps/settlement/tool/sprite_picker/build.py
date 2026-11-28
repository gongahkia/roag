import argparse
import shutil
import gzip
import hashlib
import json
import sys
import subprocess
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
HERE = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description='Build a temporary current-usage sprite picker.')
parser.add_argument('--round', type=int, default=2)
parser.add_argument('--recommendations', type=Path)
parser.add_argument('--out', type=Path, default=Path('/tmp/roag-sprite-picker-round-02'))
options = parser.parse_args()
DIST = options.out / 'dist'
(DIST / 'atlases').mkdir(parents=True, exist_ok=True)
for name in ['index.html', 'picker.js', 'styles.css']:
    shutil.copyfile(HERE / name, DIST / name)
shutil.copyfile(ROOT / 'apps/settlement/assets/BigBlue_TerminalPlus.ttf', DIST / 'BigBlue.ttf')
shutil.copyfile(ROOT / 'apps/settlement/assets/LICENSE-BigBlue-Terminal.txt', DIST / 'FONT-LICENSE.txt')
shutil.copyfile(ROOT / 'assets/CREDITS.txt', DIST / 'ART-CREDITS.txt')
sys.path.insert(0, str(ROOT / 'apps/settlement/tool'))
from audit_unused_sprites import audit
from assets import Png, encode_rgba_png


def open_json(relative):
    with gzip.open(ROOT / relative, 'rt', encoding='utf-8') as stream:
        return json.load(stream)


def section(record, source_status):
    if source_status != 'unbound':
        return 'Variants of used art'
    kind, category, name = record['asset']['type'], record.get('category') or '', record['name'].lower()
    subjects = {entry['term'] for entry in record['asset']['subjects']}
    if kind == 'actor':
        return 'Animals & pets' if 'animal' in subjects or 'small creature' in category else 'People & visitors'
    if kind == 'input_prompt' or kind in ('ui_icon', 'glyph', 'symbol'):
        return 'Interface & lettering'
    if kind == 'vehicle' or name.startswith(('ship ', 'shipwheel', 'mast')) or 'ocean' in name:
        return 'Boats & shore' if name.startswith(('ship', 'mast')) or 'ocean' in name else 'Other vehicles'
    if kind == 'vegetation':
        return 'Growing & habitats'
    if kind == 'terrain':
        return 'Terrain & routes'
    if kind == 'structure':
        return 'Buildings & landmarks'
    if kind in ('item', 'prop'):
        if name.startswith(('dining', 'musical', 'furniture / table', 'fountain', 'well', 'furniture / hearth', 'furniture / stool', 'furniture / bookcase')):
            return 'Gathering & leisure'
        if name.startswith(('tool', 'anvil', 'furniture / loom', 'farm', 'furniture / boiler')):
            return 'Work & production'
        return 'Other props & items'
    return 'Effects & components'


coverage = audit(True)
index = {r['id']: r['status'] for r in coverage['inventory']}
if options.round < 2:
    parser.error('A new round must follow the original shortlist.')
previous = []
for number in range(1, options.round):
    selected = json.loads((ROOT / f'docs/world-builder/sprite-selections/round-{number:02d}.json').read_text())
    assert len(selected) == len(set(selected))
    assert all(index[sprite_id] == 'bound_source' for sprite_id in selected)
    previous.extend(selected)
assert len(previous) == len(set(previous))
(DIST / 'audit.json').write_text(json.dumps({k: v for k, v in coverage.items() if k != 'inventory'}, indent=2) + '\n')
catalogue = open_json('assets/catalog.json.gz')['sprites']
raw = [r for r in catalogue if r['id'] in index and index[r['id']] != 'bound_source']
ids = {r['id'] for r in raw}
picks, current_group = {}, None
current_selection = ROOT / f'docs/world-builder/sprite-selections/round-{options.round:02d}.json'
accepted = set(json.loads(current_selection.read_text())) if current_selection.exists() else set()
default_recommendations = HERE / ('recommendations.txt' if options.round == 2 else f'recommendations-round-{options.round:02d}.txt')
recommendations = options.recommendations or (default_recommendations if default_recommendations.exists() else None)
for line in recommendations.read_text().splitlines() if recommendations else []:
    if '|' not in line:
        current_group = line
        continue
    suffix, label, idea = line.split('|')
    sprite_id = f'urizen-onebit-{suffix}'
    if sprite_id in ids and index[sprite_id] == 'unbound':
        assert sprite_id not in picks
        picks[sprite_id] = (current_group, label, idea, len(picks) + 1)
    else:
        if options.round > 2 and not (sprite_id in accepted and index.get(sprite_id) == 'bound_source'):
            raise ValueError(f'Recommended sprite is not available: {sprite_id}')
        print('Excluded unavailable pick:', sprite_id)

if options.round == 2:
    assert len(picks) >= 50
assert not set(previous).intersection(picks)
overrides_path = HERE / 'identity-overrides.json'
overrides = json.loads(overrides_path.read_text()) if overrides_path.exists() else {}
rows = []
for r in raw:
    identity = r.get('identity') or {}
    status = index[r['id']]
    family, label, idea, rank = picks.get(r['id'], (section(r, status), r['asset']['name'], '', 0))
    override = overrides.get(r['id'], {})
    label = override.get('name', label)
    rows.append({
        'id': r['id'], 'name': label, 'original': r['name'], 'idea': idea, 'rank': rank,
        'source': 'assets/' + r['source'], 'rect': r['rect'], 'hash': r['rgba_sha256'],
        'group': family, 'pack': r['pack'], 'status': status,
        'confidence': override.get('confidence', identity.get('confidence', 'unverified')),
        'type': r['asset']['type'],
    })

for r in open_json('docs/world-builder/inventory.json.gz')['frames']:
    if r['catalogue_id'] is not None or r.get('foreground_pixels', 0) <= 0:
        continue
    sheet = 'Kenney RPG' if '/roguelike-rpg-' in r['source'] else 'Kenney Tiny Dungeon'
    rows.append({
        'id': r['audit_id'], 'name': r['name'].split(';')[0], 'original': r['name'],
        'idea': '', 'rank': 0, 'source': r['source'], 'rect': r['rect'],
        'hash': r['rgba_sha256'], 'group': 'Extra review sheets', 'pack': sheet,
        'status': 'review_only', 'confidence': 'unverified', 'type': 'unresolved',
    })

priority = list(dict.fromkeys(pick[0] for pick in picks.values()))
def sort_key(r):
    return (0, r['rank']) if r['rank'] else (1, r['id'])
rows.sort(key=sort_key)
assert len({r['id'] for r in rows}) == len(rows)
assert len({r['hash'] for r in rows if r['rank']}) == len(picks)

# Each atlas tile holds a preview scaled to a comparable, crisp thumbnail.
size, columns, capacity = 24, 16, 256
images = {}
for start in range(0, len(rows), capacity):
    block = rows[start:start+capacity]
    width = columns * size
    height = ((len(block) + columns - 1) // columns) * size
    sheet = bytearray(width * height * 4)
    for i, r in enumerate(block):
        source = r['source']
        if source not in images:
            try:
                images[source] = Png(ROOT / source)
            except ValueError:
                path = ROOT / source
                source_width, source_height = map(int, subprocess.check_output(
                    ['magick', 'identify', '-format', '%w %h', str(path)]
                ).split())
                rgba = subprocess.check_output(['magick', str(path), '-depth', '8', 'rgba:-'])
                images[source] = Png(encode_rgba_png(source_width, source_height, rgba))
        pixels = images[source].crop(r['rect'])
        assert hashlib.sha256(pixels).hexdigest() == r['hash'], r['id']
        _, _, sw, sh = r['rect']
        scale = min(1, (size - 4) / max(sw, sh))
        tw, th = max(1, int(sw * scale)), max(1, int(sh * scale))
        grid_x, grid_y = (i % columns) * size, (i // columns) * size
        for y in range(th):
            for x in range(tw):
                at = ((y * sh // th) * sw + x * sw // tw) * 4
                if r['pack'] == 'urizen' and max(pixels[at:at+3]) <= 8:
                    continue
                dst = ((grid_y + (size-th)//2 + y) * width + grid_x + (size-tw)//2 + x) * 4
                sheet[dst:dst+4] = pixels[at:at+4]
        r['thumb'] = [start // capacity, grid_x, grid_y, width, height]
    (DIST / 'atlases' / f'{start // capacity}.png').write_bytes(encode_rgba_png(width,height,sheet))

(DIST / 'summary.json').write_text(json.dumps({
    'round': options.round, 'initialView': 'recommended' if picks else 'inventory',
    'previousCount': len(previous), 'integratedCount': len(previous),
    'unusedCanonical': coverage['occupied_by_status']['unbound'],
    'recommended': len(picks), 'browseCount': len(rows),
    'variants': sum(r['status'] in ('exact_pixels_already_bound', 'silhouette_matches_bound') for r in rows),
    'extraReview': sum(r['status'] == 'review_only' for r in rows),
    'groups': priority if picks else [],
}, indent=2) + '\n')
(DIST / 'sprites.json').write_text(json.dumps(rows, separators=(',',':')))
print(f'Recommended {len(picks)} of {len(rows)}. Verified all source crops.')
print(dict(Counter(r['status'] for r in rows)))
