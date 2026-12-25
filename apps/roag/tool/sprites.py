#!/usr/bin/env python3
"""Pack the tiles named in tool/sprites.json into assets/sprites/atlas.{png,json}.

Tiles listed under "masks" are also written to atlas.json as 1-bit masks.

Source pixels are copied unchanged; RGB <= 8 on every channel becomes transparent.
`--check` fails if the committed atlas differs from a fresh build.
"""
import hashlib
import json
from pathlib import Path
import struct
import sys
import zlib

APP = Path(__file__).resolve().parents[1]
ROOT = APP.parents[1]

TILE, PITCH, COLUMNS = 12, 14, 32  # 1px transparent border around each tile
OUT = APP / 'assets/sprites'


class Png:
    def __init__(self, path):
        data = path if isinstance(path, bytes) else Path(path).read_bytes()
        path = '<PNG bytes>' if isinstance(path, bytes) else path
        if data[:8] != b'\x89PNG\r\n\x1a\n':
            raise ValueError(f'Not a PNG: {path}')
        offset, compressed, header = 8, [], None
        while offset < len(data):
            length = struct.unpack_from('>I', data, offset)[0]
            kind = data[offset + 4:offset + 8]
            payload = data[offset + 8:offset + 8 + length]
            expected_crc = struct.unpack_from('>I', data, offset + 8 + length)[0]
            if zlib.crc32(kind + payload) != expected_crc:
                raise ValueError(f'PNG chunk checksum mismatch: {path}')
            if kind == b'IHDR':
                header = struct.unpack('>IIBBBBB', payload)
            elif kind == b'IDAT':
                compressed.append(payload)
            offset += length + 12
            if kind == b'IEND':
                break
        if header is None or header[2:] != (8, 6, 0, 0, 0):
            raise ValueError(f'Expected non-interlaced 8-bit RGBA PNG: {path}')
        self.width, self.height = header[:2]
        stride = self.width * 4
        raw = zlib.decompress(b''.join(compressed))
        if len(raw) != (stride + 1) * self.height:
            raise ValueError(f'PNG decoded size mismatch: {path}')
        self.rgba = bytearray(stride * self.height)
        previous = bytearray(stride)
        for y in range(self.height):
            position = y * (stride + 1)
            filter_type = raw[position]
            row = bytearray(raw[position + 1:position + 1 + stride])
            if filter_type not in range(5):
                raise ValueError(f'Unknown PNG row filter: {path}')
            if filter_type:
                for i, value in enumerate(row):
                    left = row[i - 4] if i >= 4 else 0
                    above = previous[i]
                    diagonal = previous[i - 4] if i >= 4 else 0
                    if filter_type == 1:
                        prediction = left
                    elif filter_type == 2:
                        prediction = above
                    elif filter_type == 3:
                        prediction = (left + above) // 2
                    else:
                        p = left + above - diagonal
                        pa, pb, pc = abs(p - left), abs(p - above), abs(p - diagonal)
                        prediction = left if pa <= pb and pa <= pc else above if pb <= pc else diagonal
                    row[i] = (value + prediction) & 255
            self.rgba[y * stride:(y + 1) * stride] = row
            previous = row


def encode_rgba_png(width, height, rgba):
    if width <= 0 or height <= 0 or len(rgba) != width * height * 4:
        raise ValueError('RGBA dimensions and byte length differ')

    def chunk(kind, payload):
        return struct.pack('>I', len(payload)) + kind + payload + struct.pack('>I', zlib.crc32(kind + payload))

    stride = width * 4
    scanlines = b''.join(b'\x00' + rgba[y * stride:(y + 1) * stride] for y in range(height))
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(scanlines, 9)) + chunk(b'IEND', b''))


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
