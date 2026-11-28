# Round 6 · release measurements and verification

All **93 approved crops** are integrated. Functional verification passes, while a
**regional Creative room performance regression remains unresolved**. The four-case
primary matrix has similar map p95 before/after; the reverse-order regional repeat
also records a slower after map. These results do not establish a general FPS,
throughput, allocation or memory improvement.

## Matched normal releases

Before: `d82fcd286575ebd9f801bc992cf36c88dc9ffb7021543199082893e7e8fcd4eb` (completed Round 5).
After: `5a1fbad5dd226e133cb9ed42fb0e552a807374209f91ed7bc7b2e78fd287e5fb` (all Round 6, Sudo disabled).

Four authored fixtures use identical save hashes and actions at 1320×940 in
Chromium 158 / SwiftShader Vulkan. Local villages means two discovered villages
and two explored parcels on one 72×30 map, with fourteen residents. Regional towns
means two separately founded towns, four residents each, with actual freight.
These are separate workloads. No private player save was read. Before/after order
alternates across cases; builds/tests/shared preview were stopped during sampling.
The machine is shared, so unrelated host load remains a confounder.

| Case | Startup ms before / after | Map p95 ms before / after | Paused room p95 ms before / after | Simulation speed before / after |
|---|---:|---:|---:|---:|
| Local villages, Survival | 6905 / 6379 | 50.1 / 49.9 | 50.0 / 50.1 | 0.911 / 0.933 |
| Local villages, Creative | 7436 / 6984 | 50.0 / 50.0 | 50.0 / 50.0 | 0.916 / 0.923 |
| Regional towns, Survival | 6977 / 6870 | 33.4 / 33.4 | 50.1 / 50.0 | 0.914 / 0.929 |
| Regional towns, Creative | 9588 / 8151 | 66.7 / 66.6 | 66.6 / 116.7 | 0.813 / 0.867 |

Startup image requests remain **3→3**, with **513** native static crops in the
shared atlas. All original individual PNGs remain. After heap samples are higher
in all four primary pairs, by 0.2–32.6 MB. These are point-in-time JavaScript heap
samples affected by collection timing; the cause is unverified and no memory
reduction is established.

## Regional Creative repeat

The primary pair ran after→before. A further pair ran before→after:

| Metric | Before | After |
|---|---:|---:|
| Map p95 ms | 50.0 | 116.7 |
| Paused room p95 ms | 66.7 | 116.7 |
| Running room p95 ms | 66.7 | 200.1 |

The primary paused room uses 0.596→0.580 seconds of main-thread script time over
2.2 seconds despite fewer after frames (46→28). Its running room uses
1.338→1.346 script seconds over four seconds, with p95 50.1→149.9 ms. Similar
script totals do not identify the cause of the displayed-frame slowdown. GPU/raster
and scheduling attribution was not resolved in this pass. Preserve the failing
samples when continuing performance work; do not report this as uniformly faster.

## Progress measurements

The first baseline and each content tranche also ran local/regional Creative
fixtures. Clean local map p95 values were 66.8 ms initially, 50 ms after biome art,
16.8 ms after mining, and 50 ms in the final primary pair. Regional values were
83.4, 33.4, 16.8 and 66.6 ms. These changing host conditions do not establish a
content-size scaling curve. One initial local biome sample overlapped shared
preview navigation; it is excluded in favor of the clean repeat. All raw stage
summaries are retained in `evidence/round-06-complete.json`.

## Actual new-feature workloads

These are after-only nine-second live samples in authored eight-person towns,
following real mining delivery or a completed wardrobe fitting. They are not
comparisons against an older release that cannot load the new content.

| Workload | Frame p95 ms | Achieved simulation speed |
|---|---:|---:|
| Survival mine | 50.0 | 0.973× |
| Survival textile | 116.6 | 0.763× |
| Creative mine | 66.7 | 0.956× |
| Creative textile | 50.0 | 0.979× |

The slow Survival textile sample is retained. [Inference] Frames exceeding the
existing 0.05-second update clamp contribute to lost wall-clock simulation pace.
Its cause is unverified; these samples establish no new population capacity.

## Verification and preservation

- All **498 Flutter tests** pass, including active/background mine equivalence,
  closure-cache invalidation, both-mode delivery/fitting accounting, Undo/Redo,
  interrupted routes, strict new checkpoints and exact resumed continuation.
- Sixteen complete old authoritative checkpoints are byte-identical after Round 6.
- Analysis is clean; formatting reports 162 files unchanged; all 513 packed crops
  match retained PNG pixels/dimensions/padding; native raster and nine storage
  codec checks pass. Actor atlas, prior source records, accepted selection bytes
  and README hashes remain unchanged.
- Four new release-browser scenarios pass in Survival and Creative, covering real
  production/attendance, reload and disconnection. Native rooms, tracks, depot,
  garment displays and an authored all-known thirteen-environment map were inspected.
- Shared preview twice failed to produce screenshot frames. Isolated Chromium
  screenshots were used. Map title/seed locator timeouts were corrected using the
  rendered dialog/site semantics; the title and seed are visible in screenshots.
- A verification wrapper ended with signal 143 after the complete test suite
  passed. Its missing analysis/packaging steps were resumed and passed; the
  packaged release hash equals the browser-tested isolated build.

Hardware rendering, Firefox/Safari, touch, actual Flutter widget-build time, Dart
save-encoding attribution, private saves and human balance/playability remain
unverified. Mine carts use fixed recorded routes; a broken connection waits for
the original source, depot and track route to be restored.

## Reproduction

From `apps/settlement`, use the pinned Flutter 3.50.0 / Dart 3.14.x SDK:

```sh
flutter test --no-pub --concurrency=1 --reporter expanded
flutter analyze
dart format --output=none --set-exit-if-changed lib test tool
python3 -B tool/assets.py --check
python3 -B tool/runtime_atlas_test.py
node tool/storage_codec_test.cjs
flutter test --no-pub tool/round6_fixtures.dart
```

Serve a normal Sudo-disabled release at `/roag/settlement/`. Set `SETTLEMENT_URL`,
`SETTLEMENT_BUILD_DIR`, `ROUND6_OUT` and the existing Playwright `NODE_PATH`, then
run `node tool/round6_browser.cjs Survival Creative` and
`node tool/round6_map_browser.cjs`. The latter uses an explicitly authored all-known
geography copy and does not test natural discovery progression.

Expand the checked-in frozen inputs with `tool/round5_benchmark_fixtures.py`; run
`tool/small_world_browser.cjs` with `SETTLEMENT_FIXTURE_DIR`, `SETTLEMENT_PERF_OUT`,
`SETTLEMENT_URL`, `SETTLEMENT_ASSET_TIMINGS=1`, `SETTLEMENT_ROOM_RUNNING=1` and
each case name. Keep unrelated owned test/build/browser work stopped during samples.
Complete local wrappers, logs, screenshots and frozen releases are retained in
`/var/tmp/roag-round6`. No push, deployment, README edit or private-save access occurred.
