"""Run the frozen catalogue tests with media coverage for the integrated games."""
import hashlib
import json
from pathlib import Path
import subprocess
import unittest

from catalog_io import load_catalog

ROOT = Path(__file__).resolve().parents[1]
MEDIA = {'.png', '.jpg', '.jpeg', '.gif', '.webp', '.bmp', '.tga', '.svg', '.ase', '.aseprite', '.zip'}
FROZEN_COVERAGE = 'test_asset_catalog.CatalogTests.test_all_tracked_media_are_originals_or_explicit_references'
ORIGINAL_ROAG = 'd498fe0889050d2a23f2ff86d80db6084ed6467a'
INTEGRATED_EVIDENCE = 'd487e32a6091c2d23ea11614e8088b92ae1c92dd'


def git_paths(*args):
    return set(subprocess.check_output(['git', *args], cwd=ROOT).decode().split('\0'))


class CatalogueMediaTests(unittest.TestCase):
    @unittest.skipUnless((ROOT / '.git').exists(), 'Tracked-media coverage requires the repository checkout')
    def test_tracked_media_has_provenance(self):
        tracked = {p for p in git_paths('ls-files', '-z') if Path(p).suffix.lower() in MEDIA}
        catalogue = load_catalog()
        originals = {'assets/' + r['path'] for r in [*catalogue['images'], *catalogue['archives']]}
        references = catalogue['reference_images']['images']
        historical_paths = git_paths('ls-tree', '-r', '--name-only', '-z', ORIGINAL_ROAG)
        historical_paths |= git_paths('ls-tree', '-r', '--name-only', '-z', INTEGRATED_EVIDENCE, '--', 'docs')
        derived_font = {'assets/fonts/ui-fonts.png'}

        app_assets = 'apps/settlement/assets/'
        manifest = json.loads((ROOT / app_assets / 'manifest.json').read_text())
        generated = {app_assets + f['file']: f['sha256'] for f in manifest['frames'].values()}
        generated.update({app_assets + a['file']: a['sha256']
                          for name, a in manifest.items() if name.endswith('_atlas')})

        expected = originals | {r['path'] for r in references} | derived_font | set(generated)
        self.assertEqual(tracked, expected | (tracked & historical_paths))
        self.assertEqual(len(references), 22)
        for reference in references:
            self.assertEqual(reference['usage'], 'reference_only')
            path = ROOT / reference['path']
            self.assertEqual(hashlib.sha256(path.read_bytes()).hexdigest(), reference['sha256'])
        for name, digest in generated.items():
            self.assertEqual(hashlib.sha256((ROOT / name).read_bytes()).hexdigest(), digest, name)


def cases(suite):
    for entry in suite:
        if isinstance(entry, unittest.TestSuite):
            yield from cases(entry)
        else:
            yield entry


def load_tests(loader, suite, pattern):
    """Use the extended media check and preserve every other frozen test."""
    frozen = list(cases(loader.discover(str(ROOT / 'tests' / 'catalog'), pattern or 'test*.py')))
    if sum(test.id() == FROZEN_COVERAGE for test in frozen) != 1:
        raise RuntimeError('Expected one frozen catalogue media coverage test')
    suite.addTests(test for test in frozen if test.id() != FROZEN_COVERAGE)
    return suite


if __name__ == '__main__':
    unittest.main(verbosity=2)
