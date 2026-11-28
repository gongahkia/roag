#!/usr/bin/env python3
"""Compare the occupied canonical catalogue against Settlement's source crops."""

import argparse
from collections import Counter, defaultdict
import gzip
import hashlib
import json

from assets import APP, ROOT, Png


def read_gzip(path):
    with gzip.open(path, 'rt', encoding='utf-8') as stream:
        return json.load(stream)


def source_key(source, rect):
    return (source.removeprefix('assets/'), tuple(rect))


def audit(include_inventory):
    catalogue = read_gzip(ROOT / 'assets/catalog.json.gz')
    existing_audit = read_gzip(ROOT / 'docs/world-builder/inventory.json.gz')
    manifest = json.loads((APP / 'assets/manifest.json').read_text())
    crops = {}
    sources = {}
    for frame in manifest['frames'].values():
        key = source_key(frame['source'], frame['rect'])
        if key not in crops:
            source, rect = key
            if source not in sources:
                sources[source] = Png(ROOT / 'assets' / source)
            crops[key] = hashlib.sha256(sources[source].crop(rect)).hexdigest()

    native = {
        frame['catalogue_id']: frame
        for frame in existing_audit['frames']
        if frame['catalogue_id'] is not None
    }
    sprites = [record for record in catalogue['sprites'] if record['kind'] == 'sprite']
    bound = []
    for record in sprites:
        key = source_key(record['source'], record['rect'])
        if key in crops:
            if crops[key] != record['rgba_sha256']:
                raise ValueError(f"Catalogue crop differs from source: {record['id']}")
            bound.append(record)
    accounted_for = {source_key(r['source'], r['rect']) for r in bound}
    if missing := crops.keys() - accounted_for:
        raise ValueError(f'Unindexed Settlement source crops: {sorted(missing)}')

    exact_hashes = set(crops.values())
    bound_masks = {
        native[r['id']]['foreground_mask_sha256'] for r in bound
    } - {None}
    by_pack = defaultdict(Counter)
    totals = Counter()
    inventory = []
    for record in sprites:
        source = source_key(record['source'], record['rect'])
        frame = native[record['id']]
        if frame['rgba_sha256'] != record['rgba_sha256']:
            raise ValueError(f"Catalogue and world-builder inventory disagree: {record['id']}")
        if source in crops:
            status = 'bound_source'
        elif record['rgba_sha256'] in exact_hashes:
            status = 'exact_pixels_already_bound'
        elif frame['foreground_mask_sha256'] in bound_masks:
            status = 'silhouette_matches_bound'
        else:
            status = 'unbound'
        totals[status] += 1
        by_pack[record['pack']][status] += 1
        if include_inventory:
            inventory.append({
                'id': record['id'],
                'source': source[0],
                'rect': record['rect'],
                'name': record['name'],
                'status': status,
                'publisher_identity_confidence': record.get('identity', {}).get('confidence'),
                'suggested_type': record['asset']['type'],
            })

    result = {
        'catalogue_schema': catalogue['schema_version'],
        'catalogue_records': len(catalogue['sprites']),
        'excluded_blank_guide_annotation': len(catalogue['sprites']) - len(sprites),
        'occupied_records': len(sprites),
        'settlement_source_crops': len(crops),
        'occupied_by_status': totals,
        'occupied_by_pack': by_pack,
    }
    if include_inventory:
        result['inventory'] = inventory
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--inventory', action='store_true', help='include every occupied record')
    options = parser.parse_args()
    print(json.dumps(audit(options.inventory), indent=2, sort_keys=True))
