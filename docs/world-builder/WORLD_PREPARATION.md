# World preparation · 23 November 2026

New-world creation now prepares future terrain before publishing the new region.
A blocking “Preparing world” dialog reports progress while yielding between small
chunks. The current simulation is suspended during preparation. Failure offers a
return to the existing settlement without replacing it.

For the standard region, preparation creates all 13 regional founding landscapes
and packed base terrain for every supported adjoining coordinate and all four
current parcel biome choices. Future sites stay outside `towns` and `discovered`:
there are no extra residents, economies, background ticks or exploration rewards.
Founding a town copies its prepared landscape with fresh mutable graph caches.

Adjoining land still depends on later choices. The purchase chooses the biome and
shape, joins the terrain to the **current** edge, clears its approach, places the
village with current building identities, charges the price and updates history.
These operations remain at purchase time; this is not a claim of zero-cost unlocks.
Changing an edge before purchasing does not freeze an obsolete join into the plan.

The packed terrain arrays cover x = −120…119 and y = −110…109. Each byte stores
terrain, grass and the join variation for one biome. Thirteen unique seed tables
use 2,745,600 bytes (about 2.62 MiB), plus the founding landscapes and object/map
overhead. The cache belongs to the region, rather than accumulating globally.
Unexpected legacy coordinates/seeds and missing prepared sites use the original
on-demand generation path.

The cache is derived and **not saved**. This avoids enlarging autosaves, changing
schema 7 or consuming additional browser save quota. Opening the app rebuilds it
behind the same progress dialog, so the preparation wait also occurs on reload.
Imported regions retain the existing on-demand fallback in that session; a later
app reload prepares them. Saving concrete purchased terrain and construction
history remains unchanged.

## Verification

- 396 Flutter tests pass, including five new tests for yielding, no revelation or
  simulation/save mutation, all prepared regional maps, independent graph caches,
  matching parcel/village outcomes, dialog completion and failure recovery.
- 51 before/after terrain, stamped-village and complete-region files match byte
  for byte across three seeds, all four directions and all four parcel biomes.
- All 28 prior small-world replay JSON files still match, including both modes,
  local villages, separate regional towns, freight, ferries and legacy saves.
- Analysis, formatting, deterministic asset/font verification and nine storage
  codec checks pass. The release keeps Sudo disabled.
- Shared-preview browser checks created Survival and Creative worlds, observed
  progress, checked undisclosed sites remain undisclosed, and purchased Creative
  land westward at negative coordinates with unchanged clock and money. The
  Creative preparation observation reported all percentages 0–100, 302 animation
  frames and approximately 5.23 seconds while the progress UI was visible. This
  is one browser observation, not a benchmark distribution or hardware guarantee.

The native debug/JIT probe measures the terrain, village planning and whole-unlock
stages separately. Terrain assembly averaged roughly 0.77 ms before and 0.29 ms
using prepared terrain. A whole-unlock improvement was **not established**: its
single-run means were about 10.27 ms before and 15.11 ms afterward. Village work,
construction-history merging, cold runtime effects and host variability remain.
These are auxiliary native measurements, not release-browser frame timings or a
claim that pre-generation improves resident simulation/rendering performance.

## Expansion save-order correction

Browser verification exposed an existing ordering issue: the expansion UI saved
before `game.reconcile()`. A second reconciliation shortens newly arrived home
residents' timers to 0.25 seconds, so the saved checkpoint could differ from the
live paused world. A later unload save then changed those timers. The captured
second-expansion comparison isolated two values, 0.36 and 0.54, becoming 0.25.
The UI now reconciles before saving. This preserves the existing live behaviour
and writes that actual state; it does not change generation or simulation rules.

The final browser check added another parcel after that correction, then
reloaded and rebuilt the preparation cache. Its complete 170,359-character
expanded save matched byte for byte, including all resident timers.

## Reproduction

Use the pinned Flutter 3.50.0 / Dart 3.14.x SDK. From `apps/settlement`:

```sh
flutter test --no-pub test/terrain_preparation_test.dart
TERRAIN_PROBE_OUT=/path/to/unprepared flutter test --no-pub \
  tool/terrain_preparation_probe.dart
TERRAIN_PREPARE=1 TERRAIN_PROBE_OUT=/path/to/prepared flutter test --no-pub \
  tool/terrain_preparation_probe.dart
```

Compare all probe JSON files except `measurements.json` byte for byte. The latter
contains timings and cache bytes and should differ. Use isolated browser storage
for new-world/expansion/reload checks; never replace private player saves.

Machine-readable scope, hashes and raw artifact paths are recorded in
[evidence/world-preparation.json](evidence/world-preparation.json). README files,
selected sprites, private saves and the local-only hosting decision are preserved.
No commit or deployment was made.
