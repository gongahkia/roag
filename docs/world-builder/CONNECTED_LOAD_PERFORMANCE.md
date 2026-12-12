# Connected settlement load test

The stress test uses seed 202 and two saves. Both contain every site in the world. All 16 surface settlements share one local viewport, with the cavern town still on its own map. The fixture lays out touching survey bounds and builds town blocks to make the load repeatable. It resolves pending letters before timing so that a choice dialog does not stop the simulation during a sample.

| Scenario | Surface tiles | Residents in all towns | Added parcels | Enabled or planned trade routes | Shipments at start |
| --- | ---: | ---: | ---: | ---: | ---: |
| Connected | 19,200 | 540 | 0 | 121 | 54 |
| Maximum terrain | 211,200 | 1,333 | 160 | 121 | 54 |

## Changes measured

- A browser checkpoint now stores each town's distinct tile records and an index per tile. Portable exports still write the full tile array. The loader accepts older checkpoints and validates the compact tile dimensions and indices.
- A drag across town boundaries queues one checkpoint after the drag settles. Explicit edits and world saves still use their normal save path.
- Recently viewed neighboring towns can reuse native-resolution terrain chunks. Off-screen chunks are evicted starting with the least recently drawn town once the neighbor cache crosses 16 MiB.
- Resident status checks reuse lookups and skip activity and hazard checks that cannot change the outcome that tick.

## Determinism and storage

The native model advanced both fixtures by 32 simulated seconds. For both fixtures, the portable checkpoints before and after the resident optimizations matched byte for byte. The maximum fixture spent a median of 2.59 seconds simulating and 2.49 seconds decoding its 13.74 MB portable save. On that same workload, the median warmed checkpoint encoding took 366 ms with full terrain and 99 ms with compact terrain. These are Flutter test-process timings.

The release analysis, all 704 Settlement tests, 26 focused checks on the final source, and the JavaScript checkpoint tests passed. The checkpoint tests exercise legacy reads, compact loads, invalid indices, stale worker writes, quota errors, and the synchronous fallback.

## Browser results

On foreground Chromium with Intel Iris Xe graphics, the maximum fixture crossed the town seam, placed a Park, opened and used the main panels, visited the offshore harbour, exported a 14.3 MB portable save, and reloaded all 17 towns directly at the harbour in 3.2 seconds. During the run 37 deliveries completed and 15 other towns earned income from work. The browser checkpoint grew from 1.68 million characters on import to 2.18 million at reload. The previous build attempted 13.13 million characters on import and hit Chromium's storage quota.

| Maximum fixture interaction | Median frame gap | 95th percentile frame gap |
| --- | ---: | ---: |
| Default 2× | 33 ms | 83 ms |
| 4× | 67 ms | 150 ms |
| Pan and zoom | 67 ms | 150 ms |
| Place a Park | 67 ms | 117 ms |
| Townsfolk search and scroll | 50 ms | 100 ms |
| Almanac scroll | 50 ms | 100 ms |
| Tech tree | 33 ms | 283 ms |
| Regional map and travel | 83 ms | 250 ms |

The clock advanced 1.73 and 2.43 game seconds per wall second during the 2× and 4× samples respectively. The maximum fixture still has visible hitches, especially during map panels and at 4×. CPU contention varied between runs, so the previous build's longer frame gaps do not isolate an optimization percentage. In the software-rendered diagnostic, CanvasKit's bitmap transfer dominated the connected fixture's CPU trace. The accelerated trace put more time in resident simulation and collection lookups.

The 540-resident connected fixture passed the same interaction and reload checks. Its 95th-percentile frame gap was 17 ms at both speeds, 33 ms when panning, and 67 ms in the tech tree. Its final browser checkpoint held all 17 towns in 742,000 characters.

A repeat with proposal scenes included on the same Intel GPU recorded 95th-percentile frame gaps of 50 ms at 2×, 67 ms at 4×, and 100 ms while panning the maximum fixture. The 24-second 4× sample advanced 3.73 game seconds per wall second with three gaps over 100 ms across 799 frames. All 17 towns reloaded in 1.9 seconds from a 2.24 million-character checkpoint. Both browser runs exercised the same construction, off-screen work, freight and travel checks.

## Reproduce

From the repository root, with Flutter, Node, Playwright and Chromium available:

```sh
fixture_dir="$(mktemp -d)"
(
  cd apps/settlement
  CONNECTED_LOAD_OUT="$fixture_dir" flutter test --no-pub tool/connected_load_fixtures.dart
  flutter test --no-pub tool/connected_load_queue.dart
  CONNECTED_LOAD_OUT="$fixture_dir" CONNECTED_MODEL_OUT="$fixture_dir/native" \
    flutter test --no-pub tool/connected_load_model.dart
)
SETTLEMENT_FOREGROUND=1 CONNECTED_CPU_PROFILE=1 CONNECTED_REQUIRE_PERSISTENCE=1 \
  xvfb-run -a -s '-screen 0 1440x1000x24' \
  node apps/settlement/tool/connected_load_browser.cjs \
  apps/settlement/build/site/settlement "$fixture_dir" "$fixture_dir/browser"
```

Run the same browser command against the old release directory to compare builds. Omit `CONNECTED_REQUIRE_PERSISTENCE` when measuring a release known to fail the saves. Pass `maximum` as the fourth argument to run only the larger case. Set `CONNECTED_SAMPLE_MS=30000` for a longer period at 4× or `CONNECTED_SAMPLE_2X=1` to measure the default 2× speed as well. On Linux, `CONNECTED_ACCELERATED=1` requests ANGLE Vulkan. Check `machine.json` to confirm which adapter Chromium used before comparing timings.

For a new town and the largest fixture, pass `fresh,maximum` as the fourth argument and set `CONNECTED_SAMPLE_ALL=1`. This samples 4×, 2× and 1× before holding the camera at minimum zoom for six seconds at 4×. The empty town stops there. The separate queue probe times a 237-tile road plan, the preview after reloading and a minute of simulated construction. Discard the first queue sample for warm-up.

The browser script starts its own server and uses an isolated profile. It imports through World files, samples at 4×, right-drags across a town boundary, zooms, builds a Park, scrolls and searches Townsfolk, scrolls the Almanac with undiscovered entries shown, navigates the tech tree, visits a settlement across the regional map, exports, and reloads. Phase JSON includes frame gaps, input delivery and an input-to-two-frame proxy, save timings, JS heap, and Linux host pressure. The input proxy includes two animation-frame callbacks and is distinct from Interaction to Next Paint. The Dart probe times a fixed 32 seconds of simulated time and writes a portable checkpoint for deterministic comparison.
