#!/usr/bin/env python3
"""Expand the frozen, authored Round 5 benchmark inputs into an owned run directory."""
import argparse
import gzip
import json
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('output', type=Path)
args = parser.parse_args()
source = Path(__file__).resolve().parents[1] / 'test/fixtures/round5-performance.json.gz'
with gzip.open(source, 'rt') as stream:
    fixtures = json.load(stream)
assert fixtures['version'] == 1 and fixtures['cases'].keys() == fixtures['saves'].keys()
args.output.mkdir(parents=True, exist_ok=True)
outputs = {f'{name}-initial.json': save for name, save in fixtures['saves'].items()}
outputs['cases.json'] = json.dumps(fixtures['cases'], indent=2) + '\n'
for name, text in outputs.items():
    target = args.output / name
    if target.exists() and target.read_text() != text:
        raise SystemExit(f'Refusing to replace a different fixture: {target}')
for name, text in outputs.items():
    (args.output / name).write_text(text)
print(f'Expanded {len(fixtures["saves"])} authored fixtures to {args.output}')
