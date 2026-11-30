# Maximum-map optimization — 30 November 2026

Three changes address the measured navigation, complete-save and terrain-bake
costs on expanded maps. The comparison uses the previously generated procedural
fixtures, including **120×110 cells, ten parcels and 628 residents in one local
town**. Discovered local villages are not separately founded regional towns.

## Changes and invariants

Navigation reverse fields now store distances and successors for road nodes,
rather than every terrain cell. A shared full-map Int32 index maps coordinates
to compact nodes. Closed and incomplete roads remain indexed, so the original
closure, weather and ferry invalidation rules continue to work. Neighbour order,
heap ordering, weights and route ties are unchanged. The field-array budget
remains **16 MiB**; the maximum fixture's shared index adds 52,800 bytes plus its
node list. This increases useful capacity without increasing that field budget.

Each colony caches only its current immutable terrain's encoded lot array.
Region encoding composes validated JSON fragments instead of decoding and
re-encoding each complete colony. Small terrain headers and all changing colony
state remain freshly encoded. Public `toJson()` returns independently mutable
data. The snapshot consistency check still compares the complete state; schema,
ordering, escaping and stored bytes are unchanged. The cache sits outside
landscape history, so Undo entries do not each retain encoded terrain strings.

Base terrain uses native-resolution **16×16-tile opaque patches**. Exact
dependency comparisons include a one-tile halo, biome, ocean classification,
road validity/connectivity, masks and building access. Season/seed/background
changes invalidate the cache. Edits and expansion reuse unaffected patches;
the existing whole-scene image, viewport cache and parcel reveal still consume
the same composed terrain. Old patches are disposed. Over-budget maps fall back
to the original drawing path.

The patch pixel budget is **16 MiB**, additional to existing scene/view rasters.
At the supported maximum it retains **7,603,200 bytes (7.25 MiB)**, excluding
allocator/GPU overhead. It retains one current map, not scene history. First-use
patch creation adds work: this is a memory/startup tradeoff for cheaper later
rebuilds, not a claim of faster loading.

## Measured results

Native model comparisons advance exactly 400 fixed ticks per cold/warm window
(20 simulated seconds), three repeats each. Field counts repeat identically.
The final verification run repeated the same scenarios after implementation.

| Dense maximum, warm window | Before | After |
| --- | ---: | ---: |
| New fields | 6,624 | 62 |
| Evictions | 6,624 | 0 |
| Retained fields | 105 | 637 |
| Logical field-array allocation | 1,000.64 MiB | 1.32 MiB |
| Median mean-tick time, initial comparison | 14.10 ms | 0.58 ms |
| Mean-tick median, final after verification | — | 0.80 ms |

Allocation is calculated from actual new-field counts and typed-array lengths;
it is cumulative logical allocation, **not peak RAM, measured GC, or all search
allocations**. The initial after report still used the old full-map allocation
formula. Evidence labels that obsolete estimate separately and uses the corrected
road-node formula from the final run.

Smaller cases are less consistent. The dense 72×62 cold median was 1.302 ms before,
1.313 ms initially after and 2.466 ms in final verification; its warm median was
1.041→0.693→0.900 ms. Sparse maximum warm timings were 0.090→0.064→0.123 ms.
Do not infer universal model speedups. Complete native snapshot/validation/write-
stub medians for the dense maximum were 67.78→29.55 ms initially and 52.10 ms in
the final after run. All repetitions remain in the evidence.

Matched headless Chromium release comparisons alternate build order across
three repetitions. The paused final-parcel scenario performs the real purchase
and reaches identical complete saved state on both versions:

| Browser work | Before median | After median |
| --- | ---: | ---: |
| Final parcel terrain bake | 510.0 ms | 168.5 ms |
| Complete save work during paused purchase | 114.7 ms | 39.25 ms |
| Snapshot encoding during paused purchase | 53.85 ms | 17.95 ms |

All three bake pairs improve: 351.5→156.5, 680.9→271.5 and 510.0→168.5 ms.
Each expansion builds 16 affected/new patches and reuses 40. Running maximum-map
samples also show lower save cost, but advance different simulated durations;
use the native equal-time windows for authoritative model comparisons. Component
timers overlap and must not be summed indiscriminately.

Cold bakes are variable. The first maximum-map pair regressed from **427.1 to
639.2 ms**. Other repetitions were affected by changing host load; all cold
measurements are retained. Host sampling showed active swapping and substantial
concurrent CPU use. No faster-startup or live laptop FPS claim is made.

## Verification and limits

- All **570 application tests** pass, including Survival/Creative deterministic
  continuation and existing economy, history, save and regional coverage.
- Exact original-versus-compact routes/distances pass on mixed weighted roads,
  marsh, weather, directed ferries, closures and tied routes. The frozen original
  navigation implementation remains a test reference.
- **27 complete authoritative checkpoints** match the pre-change baseline byte
  for byte across sparse maximum, dense initial and dense maximum worlds, through
  800 ticks each. Complete save/resume continuation also matches.
- Each of **20 procedural expansion checkpoints** produces the original bytes
  through snapshot, complete-state consistency validation and write stub, with
  five measurements per checkpoint per run.
- All **16 release-browser scenarios** pass without page errors: three running
  and three final-unlock cases per build, plus paused Survival/Creative views.
  All three final-purchase complete saves match byte for byte.
- Four screenshot pairs at 1280×800 match exact RGBA bytes: Survival and Creative,
  close and minimum zoom. Native atlas-pixel tests additionally cover negative
  coordinates, partial patches, boundary edits, disconnection, Undo, all seasons
  and a remote sea-channel cut changing coastal water into inland water. The
  over-budget fallback and disposed-cache byte count are tested.
- Final analysis reports no issues; affected Dart files pass formatting checks;
  normal Sudo-disabled release build passes. No assets or README files changed.

T3 preview was attempted first. It reported `visible:false`, while the page
reported visibility and focus but delivered zero animation callbacks in four
seconds. That preview could not provide valid foreground frame measurements.
The fallback uses isolated headless Chromium with normal bootstrap in a software
graphics environment. The default player browser profile was not used; benchmark
contexts received only synthetic inputs. No
separate maximum-size multi-founded-town stress test, GC attribution, or physical
GPU/lower-memory laptop verification was completed in this tranche.

## Artifacts and reproduction

Sanitized measurements, every repetition, control hashes and replay digests:
[evidence/max-map-optimization.json](evidence/max-map-optimization.json).
Baseline source: `619fbcb8`; implementation commits: `b4668f30`, `6bf21393`,
`ec7a9a1d`. The frozen control remains in `build/component-profile`, bundle
`21e9d202c1107afd86f0252f1f067dc30aa360c734780ddded24c1c66af2eb88`.

The normal Sudo-disabled optimized bundle is
`47f98a7fc362b912bfc61e186800a0f4af187196ad345db648f3ae068f963e24`, in
`build/max-map-optimized` and `build/site/settlement`. Its HTTP-served hash on
loopback port 37612 matches. Frozen prior builds remain intact. No push or
deployment occurred.

Use the pinned Flutter 3.50.0 SDK from `apps/settlement`:

```sh
export EXPANDED_PROFILE_OUT=/var/tmp/roag-expanded-profile
flutter test tool/expanded_model_profile.dart
flutter test tool/snapshot_profile.dart
MAX_REPLAY_OUT=/var/tmp/roag-max-fix-final \
MAX_REPLAY_REFERENCE=/var/tmp/roag-max-fix-before \
flutter test tool/max_map_replay.dart
flutter test test/terrain_chunks_test.dart
```

The fixture builder and dense input are documented in
EXPANDED_COMPONENT_PROFILE.md. Freeze replay reference files before changing the
control source. Serve the two frozen release directories on ports 37614/37615,
then run `tool/max_map_browser.cjs <fixtures> <output>` with the existing
Playwright `NODE_PATH=/var/tmp/roag-goal09-tools/node_modules`. Override
`MAX_MAP_PORTS` or `MAX_MAP_REPEATS` when needed. Synthetic inputs and raw browser
screenshots/saves stay under `/var/tmp/roag-max-*`; none are private player saves.
