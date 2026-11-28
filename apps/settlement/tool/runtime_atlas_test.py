#!/usr/bin/env python3
"""Verify every packed runtime sprite against its retained individual PNG."""
import hashlib
import json

from assets import APP, FRAMES, ICONS, Png

manifest = json.loads((APP / 'assets/manifest.json').read_text())
definition = manifest['runtime_atlas']
path = APP / 'assets' / definition['file']
assert hashlib.sha256(path.read_bytes()).hexdigest() == definition['sha256']
atlas = Png(path)
assert (atlas.width, atlas.height) == (definition['width'], definition['height'])
expected = set(FRAMES) | set(ICONS) | {f'road{i}' for i in range(13)}
assert set(definition['frames']) == expected
occupied = set()
for name, rect in definition['frames'].items():
    x, y, w, h = rect
    image = Png(APP / f'assets/images/{name}.png')
    assert [w, h] == [image.width, image.height], name
    assert atlas.crop(rect) == image.crop([0, 0, w, h]), name
    assert x >= 1 and y >= 1 and x + w < atlas.width and y + h < atlas.height
    cells = {(xx, yy) for yy in range(y - 1, y + h + 1) for xx in range(x - 1, x + w + 1)}
    assert not cells & occupied, name
    occupied.update(cells)
print(f'All {len(expected)} native crops match their atlas rectangles, with disjoint padding and retained dimensions.')
