# Land unlock and browser memory follow-up

This compares the three-terrain release with an optimized build of the same
game. The previous standing-slot release is also included in the heap
investigation. All browser inputs are disposable synthetic worlds.

## Changes

- Active and automatic saves encode the current region once before submitting it
  to their existing storage paths. Both operations already run the capture and
  submission in one synchronous Dart call. The stale-snapshot API still checks
  the full state for callers that supply an earlier snapshot. Explicit saves
  still commit synchronously. Autosaves retain the worker and write ordering.
- A purchase copies each existing and added row as a contiguous range. Each
  distinct history map expands once even when adjacent edits reference it
  twice. The live map has its own mutable connectivity caches. Both Undo and
  Redo retain the purchased land and their original transactions.
- Each prepared tile packs four terrain choices and shared grass and seam flags
  into two bytes. Terrain preparation samples the noise grid once and reuses
  the corners for interpolation. Future parcels still use the same seeded
  choices. The cache remains derived state outside the save.
- The reveal processes the visible part of the parcel, reuses the camera
  rectangle and returns to ordinary terrain rendering after the last tile has
  completed its rise. Its uncached tile path draws at most a one-tile halo.

## Profiling method

Chrome separates OS-level memory from the live V8 heap. The new retained-memory
mode records JavaScript, embedder and backing-store bytes after forced
collection outside each timed window. It also samples per-process proportional
set size, anonymous pages, and swap. The allocation and GC trace still shows
work performed during the window. [Chrome memory guide](https://developer.chrome.com/docs/devtools/memory-problems), [DevTools Protocol heap fields](https://chromedevtools.github.io/devtools-protocol/tot/Runtime/#method-getHeapUsage), [Linux process memory](https://docs.kernel.org/filesystems/proc.html).

The browser probes report CPU, memory and I/O pressure for each window. The
land-unlock probe records the two animation callbacks after the button input
and hashes the resulting complete save. Animation callbacks bound scheduling
delay and the long-animation-frame observer records blocking and rendering
time. These are local diagnostic measures. [Long Animation Frames API](https://developer.chrome.com/docs/web-platform/long-animation-frames), [Linux pressure stall accounting](https://docs.kernel.org/next/accounting/psi.html).

The implementation reduces work inside the interaction and retains the
synchronous durability boundary for explicit saves. The native chunk renderer
continues to apply Flutter's guidance to bound raster storage and costly
layers. Flutter's multi-threaded Wasm rendering requires a separate build and
cross-origin isolation. These comparisons use the same JavaScript and
CanvasKit configuration. [Optimizing long tasks](https://web.dev/articles/optimize-long-tasks), [Flutter rendering performance](https://docs.flutter.dev/perf/ui-performance), [Flutter web release options](https://docs.flutter.dev/deployment/web).

## Measurements

| Native probe | Terrain release | Optimized |
| --- | ---: | ---: |
| Prepared fields for a complete region | 2,745,600 bytes | 1,372,800 bytes |
| Preparation, median of three seeds | 261.1 ms | 182.1 ms |
| Final unlock with 60 Undo and 20 Redo entries, median of five | 95.3 ms | 43.6 ms |
| Final unlock with empty construction history, median of five | 21.0 ms | 68.2 ms |
| Warm maximum-map save with identical JSON, median of five | 90.5 ms for snapshot and validation | 52.7 ms for one current encode |

The native preparation and purchase comparisons ran in separate processes
under varying host load. Preparation timings were essentially tied on seed
202 and lower on the other two seeds. The native history-free purchase has
a regression signal. The single-encode comparison alternates order within one
process with the same loaded region and a stub for the storage operation.

### Final land unlock

All ten real purchases reached 120×110 and produced the same complete save.
Animation rows use a click marker. Reduced-motion rows use the pointer-up
marker retained in the suite. Markers report time to the next animation
callback. Each row compares the same input and motion setting.

| Pair | Frame p95 ms | Input to callback ms | Scene bake ms | Synchronous save ms | Full-memory stalls % |
| --- | ---: | ---: | ---: | ---: | ---: |
| Animated 1 | 283.4 → 100.1 | 1120.4 → 603.1 | 247.5 → 160.5 | 81.7 → 70.5 | 1.8 → 2.3 |
| Animated 2, reverse order | 216.6 → 133.4 | 593.4 → 753.4 | 211.8 → 119.0 | 50.3 → 129.3 | 5.2 → 0.6 |
| Animated 3 | 133.3 → 100.0 | 433.0 → 419.9 | 110.9 → 112.2 | 63.6 → 41.6 | 0.1 → 0.4 |
| Reduced motion 1 | 66.7 → 100.0 | 504.8 → 685.9 | 115.4 → 149.7 | 55.5 → 68.1 | 2.6 → 1.5 |
| Reduced motion 2, reverse order | 66.7 → 66.6 | 523.4 → 498.1 | 142.9 → 95.6 | 41.8 → 32.6 | 0.2 → 0.2 |

The animation window had lower frame p95 in each pair. Input latency and
synchronous save results were mixed. Scene baking remains the largest median
timed component of the animated unlock in the optimized build. The app
also records land purchase, renderer reconciliation and reveal drawing work.
The scene-bake timer can overlap reveal drawing. The next candidate is to
spread first-view chunk creation across the reveal, measuring CanvasKit work
and checking that each result still belongs to the displayed landscape.
Flutter distinguishes the cost of creating the image handle from the cost of
rasterizing it. [Flutter picture rasterization](https://api.flutter.dev/flutter/dart-ui/Picture/toImageSync.html).

### Browser memory with 628 residents

The older standing-slot and terrain releases both retained about 40 MiB of
JavaScript heap after collection. Their browser process memory varied strongly
with host pressure and model advancement. The previous 18–25 MiB PSS gap was
measured while allocation profiling was active. A terrain-specific difference
in retained heap remains unverified.

The optimized timing pairs below use the same frozen input and alternate
build order. Each timed window is ten seconds. The retained readings
are taken after pausing, ending the trace and collecting the page's heap.

| Diagnostic | First pair | Reverse pair |
| --- | ---: | ---: |
| Simulation advanced, seconds | 29.35 → 37.35 | 30.90 → 38.25 |
| Frame p95, ms | 116.8 → 66.6 | 116.7 → 49.9 |
| Mean autosave submit, ms | 43.8 → 15.5 | 30.7 → 15.6 |
| Sampled allocation per simulated second, MiB | 45.2 → 39.8 | 43.5 → 40.4 |
| Main-thread GC, ms | 107.2 → 107.7 | 98.0 → 100.9 |
| Browser PSS before collection, MiB | 819.8 → 814.2 | 821.1 → 830.3 |
| Browser PSS after collection, MiB | 704.64 → 704.03 | 704.44 → 706.84 |
| Live JS heap after collection, MiB | 39.64 → 39.76 | 39.59 → 39.94 |
| V8 backing storage after collection, MiB | 21.18 → 20.06 | 21.24 → 20.08 |

The difference after collection was at most 2.4 MiB in these runs. Browser PSS
includes the renderer, GPU process and utility processes.

### Steady play

The steady release probes use the same maps and 4× controls in fresh contexts.
They run without heap allocation tracing. The Chromium backend is
158.0.8127.88 with ANGLE Vulkan and SwiftShader. Time advanced distinguishes
samples that carry different amounts of simulation work. Host pressure varies
across the pairs.

| Fixture | Frame p95 ms | Simulated seconds | Full-memory stalls % |
| --- | ---: | ---: | ---: |
| Four local villages | 50.1 → 149.9 | 38.50 → 26.15 | 3.38 → 2.62 |
| Four local villages, reverse | 316.7 → 183.3 | 14.05 → 22.90 | 1.23 → 1.62 |
| Separately founded towns | 100.0 → 83.4 | 33.35 → 35.15 | 2.55 → 2.70 |
| Generated 120×110 | 66.7 → 116.6 | 36.75 → 31.70 | 0.83 → 5.78 |
| Generated 120×110, reverse | 366.7 → 416.6 | 14.35 → 14.65 | 1.20 → 4.30 |
| 628 residents | 50.0 → 116.7 | 38.65 → 30.90 | 0.51 → 1.01 |
| 628 residents, reverse | 233.2 → 216.6 | 17.10 → 17.90 | 0.36 → 0.11 |
| Chalk Hollows 120×110 | 50.1 → 66.7 | 38.75 → 37.55 | 0.20 → 0.43 |
| Braided River 120×110 | 50.0 → 100.0 | 38.95 → 33.10 | 0.36 → 19.25 |
| Heather Moor 120×110 | 66.7 → 133.4 | 35.70 → 28.85 | 9.44 → 3.18 |

The four-village and dense slowdowns changed direction in reverse order.
The generated maximum map was slower in both orders and had greater
full-memory pressure in both optimized windows. Host CPU stall time rose
from 10.34% to 41.51% in the first four-village pair and from 13.45% to
28.54% in the Heather Moor pair. CPU stall time exceeded 48% during both
reverse generated runs. Whole-game frame-rate parity remains unresolved.

### T3 browser

The optimized release loaded in T3 and the new Survival world displayed the
land requirements and disabled purchase. Isolated 4× T3 diagnostics on the
same four-village fixture measured 50.0 → 33.4 ms frame p95 with 23.50 → 23.60
simulated seconds advanced. The dense fixture measured 133.3 → 166.7 ms with
18.65 → 14.45 simulated seconds advanced. T3 reported no visible client in
all timed windows, and the dense control required a locator retry. These
diagnostics have no foreground performance qualification.

## Verification

All **604 Flutter tests**, analysis, formatting, asset manifest validation,
nine codec checks and ten worker checks pass. Twenty-seven authoritative
replay checkpoints and 51 prepared terrain and regional outputs match the
frozen references exactly. All six fresh-world browser flows preserve
construction and exact save/reload across the new terrains in Survival and
Creative. Four paused before/after viewports match pixel for pixel.

The browser's paid Survival flow charges 90 coins once and preserves 14
resident identities. Its complete save matches between releases and across a
reload. The native construction-history probe traverses all 80 Undo/Redo
entries after the final unlock and checks the original treasury and land.

The first retained-memory run used a mismatched pause locator and was rerun.
An initial preview-server launch exited before serving the candidate, so the
timed land probes started again after an HTTP check. The first attempt to run
the new-landscape browser flows reused an earlier result directory. All six
were executed against the optimized release with fresh output after that was
corrected. The formatter caught one line wrap in the snapshot probe, which
passes after formatting.

The optimized Sudo-disabled build is served at
http://127.0.0.1:41377/roag/settlement/ from `build/parcel-performance`.
The usual local port 37612 continues to serve the previously verified release.
The prior three-terrain build serves as the control on 42835. The evidence
retains 38 timed Chromium samples, T3 diagnostics, build and input hashes,
exact replay digests and validation results.
[Sanitized profile evidence](evidence/parcel-performance.json).

## Reproduction

Run from `apps/settlement` with the pinned Flutter SDK, local release servers,
and Playwright on `NODE_PATH`. The existing expanded fixture tool provides
`dense-parcel-5.json` and `stages.json`. The browser fixture matrix supplies
`growth.json`, `towns.json`, `generated.json` and `max.json`.

```sh
PARCEL_PROFILE_INPUT="$expanded/dense-parcel-5.json" PARCEL_PROFILE_OUT="$out/history" \
  flutter test tool/parcel_history_profile.dart
EXPANDED_PROFILE_OUT="$expanded" SNAPSHOT_PROFILE_OUT="$out/snapshots.json" \
  flutter test tool/snapshot_profile.dart
TERRAIN_PREPARE=1 TERRAIN_PROBE_OUT="$out/preparation" \
  flutter test tool/terrain_preparation_probe.dart
MAX_MAP_PORTS="$control_port,$candidate_port" MAX_MAP_ACTION=expand \
  MAX_MAP_MOTION=normal node tool/max_map_browser.cjs "$expanded" "$out/parcel"
OPENING_CONTROL_URL="$control_url" SETTLEMENT_URL="$candidate_url" \
  OPENING_GROWTH_BEFORE="$fixtures" OPENING_GROWTH_AFTER="$fixtures" \
  OPENING_CASES=max OPENING_SPEEDS=4 OPENING_BUILD_ORDER=control,candidate,candidate,control \
  OPENING_PAUSED_START=1 OPENING_RETAINED_MEMORY=1 OPENING_INCLUDE_COLLECTED=1 \
  OPENING_FRESH_BROWSER=1 OPENING_DIAGNOSTICS=1 \
  node tool/opening_profile_browser.cjs "$out/retained"
```
