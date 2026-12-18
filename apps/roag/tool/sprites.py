#!/usr/bin/env python3
"""Pack the tiles named in tool/sprites.json into assets/sprites/atlas.{png,json}.

Tiles listed under "masks" are also written to atlas.json as 1-bit masks.

Source pixels are copied unchanged; RGB <= 8 on every channel becomes transparent.
`--check` fails if the committed atlas differs from a fresh build.
"""
import hashlib
import json
from pathlib import Path
import sys

APP = Path(__file__).resolve().parents[1]
ROOT = APP.parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from asset_catalog import Png, encode_rgba_png  # noqa: E402

TILE, PITCH, COLUMNS = 12, 14, 32  # 1px transparent border around each tile
OUT = APP / 'assets/sprites'


def build():
    spec = json.loads((APP / 'tool/sprites.json').read_text())
    source = ROOT / spec['source']
    sheet = Png(source)
    names = sorted(spec['tiles'])
    rows = (len(names) + COLUMNS - 1) // COLUMNS
    width, height = COLUMNS * PITCH, rows * PITCH
    rgba = bytearray(width * height * 4)
    frames = {}
    for i, name in enumerate(names):
        row, col = spec['tiles'][name]
        sx, sy = 1 + col * 13, 1 + row * 13  # 1px margin, 1px spacing
        ox, oy = (i % COLUMNS) * PITCH + 1, (i // COLUMNS) * PITCH + 1
        empty = True
        for y in range(TILE):
            for x in range(TILE):
                s = ((sy + y) * sheet.width + sx + x) * 4
                r, g, b, a = sheet.rgba[s:s + 4]
                if a == 0 or (r <= 8 and g <= 8 and b <= 8):
                    continue
                empty = False
                d = ((oy + y) * width + ox + x) * 4
                rgba[d:d + 4] = bytes((r, g, b, a))
        if empty:
            raise SystemExit(f'{name}: tile r{row} c{col} is empty')
        frames[name] = [ox, oy]
    # 1-bit masks of ground textures, for the terrain painter (row strings).
    masks = {}
    for name in spec.get('masks', []):
        ox, oy = frames[name]
        masks[name] = [''.join('1' if rgba[((oy + y) * width + ox + x) * 4 + 3] else '0'
                               for x in range(TILE)) for y in range(TILE)]
    png = encode_rgba_png(width, height, bytes(rgba))
    meta = {
        'source': spec['source'],
        'source_sha256': hashlib.sha256(source.read_bytes()).hexdigest(),
        'tile': TILE,
        'frames': frames,
        'masks': masks,
    }
    return png, (json.dumps(meta, indent=1, sort_keys=True) + '\n').encode()


def main():
    png, meta = build()
    targets = {OUT / 'atlas.png': png, OUT / 'atlas.json': meta}
    if '--check' in sys.argv:
        stale = [p.name for p, data in targets.items()
                 if not p.exists() or p.read_bytes() != data]
        if stale:
            raise SystemExit(f'Stale sprites: {", ".join(stale)}. Run tool/sprites.py')
        print(f'Sprites match ({len(json.loads(meta)["frames"])} tiles).')
        return
    OUT.mkdir(parents=True, exist_ok=True)
    for path, data in targets.items():
        path.write_bytes(data)
    print(f'Wrote {len(json.loads(meta)["frames"])} tiles to {OUT}')


if __name__ == '__main__':
    main()
