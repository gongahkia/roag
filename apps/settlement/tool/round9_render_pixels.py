"""Compare full paused release screenshots; requires Pillow."""
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops

out = Path(sys.argv[1])
results = []
for view in range(3):
    with Image.open(out / f'render-scalar-{view}.png') as scalar, Image.open(
        out / f'render-batched-{view}.png'
    ) as cached:
        assert scalar.size == cached.size
        diff = ImageChops.difference(scalar.convert('RGB'), cached.convert('RGB'))
        bounds = diff.getbbox()
        results.append({'view': view, 'identical': bounds is None, 'changedBounds': bounds})
        if bounds:
            diff.save(out / f'render-diff-{view}.png')
(out / 'render-pixels.json').write_text(json.dumps(results, indent=2) + '\n')
assert all(r['identical'] for r in results), results
print('PASS all three complete viewport images are pixel-identical')
