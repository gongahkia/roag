"""Stage authored QA snapshots in a disposable release; never the normal site."""
import argparse
import json
import shutil
from pathlib import Path

p = argparse.ArgumentParser()
p.add_argument('--build', required=True, type=Path)
p.add_argument('--fixtures', required=True, type=Path)
p.add_argument('--legacy', type=Path, help='optional authored pre-journey snapshot')
a = p.parse_args()
assert (a.build / 'main.dart.js').is_file(), 'build a disposable release first'
assert 'site' not in a.build.resolve().parts, 'QA belongs outside the normal site'
qa = a.build / 'qa'
qa.mkdir(exist_ok=True)
for name in ['survival', 'creative', 'survival-ready', 'creative-ready', 'legacy']:
    src = a.legacy if name == 'legacy' else a.fixtures / f'{name}.json'
    if src is None:
        continue
    value = json.loads(src.read_text())
    assert ('journeyVersion' not in value) if name == 'legacy' else value['journeyVersion'] == 1
    shutil.copyfile(src, qa / f'{name}.json')
    (qa / f'{name}.html').write_text(
        '<!doctype html><body><script src="../save_codec.js"></script>'
        '<script src="../platform.js"></script><script>'
        f"fetch('{name}.json').then(r=>r.text()).then(t=>{{"
        "settlementPlatform.save(t);location.replace('/roag/settlement/?profile=1')"
        '}).catch(e=>document.body.textContent=String(e))</script>'
    )
value = json.loads((a.fixtures / 'survival-ready.json').read_text())
for name, enabled in [('props-on', True), ('props-off', False)]:
    if not enabled:
        value.pop('journeyVersion')
    target = a.fixtures / name
    target.mkdir(exist_ok=True)
    (target / 'props.json').write_text(json.dumps(value, separators=(',', ':')))
print('Staged disposable QA pages and matched prop inputs')
