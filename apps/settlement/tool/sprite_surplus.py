#!/usr/bin/env python3
"""Build an offline browser for spare art on Settlement's current source sheet."""

import argparse
import base64
import json
from pathlib import Path
import re
import struct

from audit_unused_sprites import APP, ROOT, audit, read_gzip


SHEET = 'urizen/urizen_onebit_tileset__v2d0.png'

FORM = (
    ('People', 'bodies, clothing and held-prop variants'),
    ('Creatures', 'wildlife, livestock and fantastic creatures'),
    ('Plants and crops', 'wild growth, crops, flowers and fungi'),
    ('Terrain', 'ground, rock, shore and water tiles'),
    ('Buildings and fittings', 'facades, roofs, walls, doors and windows'),
    ('Transport', 'roads, bridges, vehicles and signs'),
    ('Household props', 'furniture, fixtures and decorative objects'),
    ('Goods and equipment', 'food, materials, tools and small items'),
    ('Symbols and effects', 'emblems, glyphs, particles and effects'),
    ('Modular parts', 'fragments, corners and multi-tile art'),
    ('Unresolved', 'abstract tiles with inconclusive visual evidence'),
)

USE = (
    ('Travel and wayfinding', 'crossings, expeditions, routes and signs'),
    ('Food and growing', 'cultivation, husbandry, provisions and kitchens'),
    ('Habitats and wildlife', 'conservation, wild growth and encounters'),
    ('Workshops and worksites', 'trades, tools, repair and improvements'),
    ('Homes and hospitality', 'interiors, inns, visitors and household needs'),
    ('Trade and storage', 'stocks, cargo, couriers and commissions'),
    ('Civic life and identity', 'offices, ranks, notices and heraldry'),
    ('Lore and ritual', 'scholarship, beliefs, celebrations and relics'),
    ('Health and preparedness', 'care, watch, rescue and incident response'),
    ('Visual states and feedback', 'interface marks, variant states and effects'),
    ('Outside the setting', 'recognizably modern or science-fiction art'),
)

IDEAS = {
    'r04-c076': ('Ridge waypost', 'Mark surveyed climbs, safe approaches to a pass or mine access points.', (0, 3, 8)),
    'r06-c166': ('Earthworks hand', 'Give drainage crews and mountain survey teams their own work silhouette.', (0, 1, 3)),
    'r09-c071': ('Lidded cask', 'Use the same sprite for pickling, inn supplies or freight loaded at a wharf.', (1, 4, 5)),
    'r14-c036': ('Open ledger', 'Use for commissions, a school lesson or the clerk recording a charter.', (5, 6, 7)),
    'r14-c188': ('Marsh watcher', 'A candidate for a shy wetland creature reported by boat crews.', (0, 2)),
    'r18-c069': ('Stemmed glass', 'Use as inn tableware, feast cargo or a brewed cordial.', (1, 4, 5, 7)),
    'r24-c002': ('Tall gold grain', 'Show a late harvest stage, a distinct crop or an exceptional yield.', (1, 2, 9)),
    'r25-c029': ('Workbench fitting', 'Mark a repair station, forge fitting or a crafts commission.', (3, 5)),
    'r36-c081': ('Rounded cross', 'Mark a healer’s sign, a sanctuary or a status effect.', (6, 7, 8, 9)),
    'r45-c029': ('Green banner trim', 'Pair this fragment with compatible lower pieces for guild or district banners.', (5, 6, 7)),
}

KEYWORDS = {
    0: 'road rail railway bridge footbridge ladder stairs ship boat mast compass cart wagon gate route sign',
    1: 'crop farm flora grain food consumable dining plate glass goblet stove orchard animal nest water bowl spade',
    2: 'flora plant flower fungus mushroom animal creature forest cave nest web wildlife',
    3: 'worker spade hammer anvil tool barrel bucket forge support wire conduit chain rope lever factory mine',
    4: 'humanoid player clothes apparel tent furniture chair bed table lamp curtain hearth pot glass door wall window floor awning',
    5: 'barrel chest crate bag archive banknote money coin market transport cargo key ledger ship glass pot',
    6: 'npc palace banner emblem heraldry book sign flag gravestone bell award wall tower official',
    7: 'book shield scroll magic charm ring necklace shrine chapel holy gravestone potion banner emblem',
    8: 'firstaid medical syringe pill watch helmet shield weapon trap flare gate ladder cross',
    9: 'mark effect glyph frame interface symbol light open closed broken',
    10: 'modern spacecraft computer electronics car airplane radio',
}
WORD = re.compile(r'[a-z0-9]+')
TERMS = {key: set(WORD.findall(value)) for key, value in KEYWORDS.items()}


def groups(record):
    asset = record['asset']
    kind = asset['type']
    category = record['category']
    named = set(WORD.findall(asset['name'].lower()))
    tags = named | set(WORD.findall(' '.join(asset['tags']).lower()))
    # technical atlas section headings are a fallback, since they can span unlike sprites
    if kind == 'actor':
        form = 1 if 'humanoid' not in tags and {'animal', 'creature'} & tags else 0
    elif kind == 'structure' and {'rail', 'railway', 'road', 'bridge', 'footbridge'} & named:
        form = 5
    else:
        form = {
            'vegetation': 2, 'terrain': 3, 'structure': 4, 'vehicle': 5, 'prop': 6,
            'item': 7, 'symbol': 8, 'glyph': 8, 'effect': 8, 'fragment': 9,
        }.get(kind, 10)

    use = {key for key, terms in TERMS.items() if terms & tags}
    if form == 0:
        use.add(4)
        if 'held_tool' in asset['tags']:
            use.add(3)
    if form == 1:
        use.add(2)
    if form == 5:
        use.add(0)
    if form == 8 or form == 9 and 'interface' in tags:
        use.add(9)
    if any(word in (record.get('atlas_region') or '') for word in ('sci-fi', 'electronic', 'spacecraft')):
        use.add(10)
    if category in ('road', 'roadsign', 'street', 'footbridge', 'bridge'):
        use.add(0)
    return form, use


def build(output):
    indexed = audit(True)
    current = {
        row['id']: row['status']
        for row in indexed['inventory']
        if row['source'] == SHEET and row['status'] != 'bound_source'
    }
    catalogue = read_gzip(ROOT / 'assets/catalog.json.gz')['sprites']
    rows = []
    for record in catalogue:
        status = current.get(record['id'])
        if status is None:
            continue
        form, use = groups(record)
        asset = record['asset']
        short = record['id'].removeprefix('urizen-onebit-')
        idea = IDEAS.get(short)
        if idea and status == 'unbound':
            title, proposal, extra = idea
            use.update(extra)
        else:
            title = proposal = None
        rows.append({
            'id': short,
            'name': asset['name'],
            'form': form,
            'uses': sorted(use),
            'status': status,
            'where': record.get('atlas_region'),
            'confidence': asset['classification_confidence'],
            'tags': asset['tags'],
            'xy': record['rect'][:2],
            'title': title,
            'proposal': proposal,
        })
    assert len(rows) == len(current) and all(
        row['xy'][0] >= 0 and row['xy'][1] >= 0 for row in rows
    )

    atlas = (ROOT / 'assets' / SHEET).read_bytes()
    width, height = struct.unpack('>II', atlas[16:24])
    for row in rows:
        x, y = row['xy']
        assert x + 12 <= width and y + 12 <= height, row['id']
    payload = {
        'rows': rows,
        'forms': FORM,
        'uses': USE,
        'width': width,
        'height': height,
        'used': indexed['settlement_source_crops'],
    }
    template = Path(__file__).with_name('sprite_surplus.html').read_text()
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(
        template.replace('/* CATALOG_DATA */', json.dumps(payload, separators=(',', ':')).replace('<', r'\u003c'))
        .replace('ATLAS_BASE64', base64.b64encode(atlas).decode()),
        encoding='utf-8',
    )
    print(f'{len(rows)} spare source crops, {sum(row["title"] is not None for row in rows)} curated ideas')
    return output


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    print(build(parser.parse_args().output))
