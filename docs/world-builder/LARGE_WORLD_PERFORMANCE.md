# Large-world navigation performance · 23 November 2026

This continues the [population benchmark](GENERATED_WORLD_BENCHMARK.md) with
CPU/GC/allocation profiles, exact old/new model replays and matched normal-release
browser measurements. It optimises spatial queries while retaining the routing
algorithm, fixed simulation ticks, arrival choices and planning order.

## Diagnosis

The seed-202 Creative fixtures have 600 arrived residents, or a growth roster of
1,000 with 600 arrived and 400 queued. Both use one 72 × 62 map with four purchased
parcels, 1,762 connected roads, zero discovered local villages and one founded
regional town. They are the exact hashed inputs from the earlier benchmark.

The 600-resident instrumented running window built 211 reverse navigation fields,
expanding 371,782 road cells. The 1,000-resident window built 490 fields, expanded
863,380 cells and achieved only about 38% field-cache hits. The previous 96-field
LRU cannot retain a destination sweep over the larger settlement's workplaces.
A controlled 180-destination probe built 179 fields on its first pass and rebuilt
all 179 on the second; the arrival cell itself needs no field.

Timestamp-aligned CPU samples attribute about 3.43 seconds of the 600-resident
running window to field construction. In the 1,000-resident window, field building
accounted for about 6.04 seconds and arrival-origin selection about 3.69 seconds.
The map's left/top parcel folds cost about 2.43/2.45 seconds inclusively within
these searches. Nested inclusive costs must not be added to the parent costs.
The CPU functions were identified against the exact compiled before bundle:
`S6` is `Navigation._field`, `apN` is `Landscape.arrivalFor`, and `ga1`/`ga4` are
the left/top getters. The profile's running markers align with the CPU sampling
clock; raw profiles and attribution JSON are archived.

Pending residents call `arrivalFor` every tick after their timer expires, even
while their deduplicated planning request is waiting. That repeated a full road
component flood-fill. With no village roots, the function always returns the
main entrance, whether reachable or as its fallback, so that search is redundant.
With multiple roots, the selected entry remains stable until the road/ferry graph
changes.

GC occurred but was secondary in these profiles: the 600/1,000 running windows
contained 30/60 top-level MinorGC/MajorGC events with approximately 145/111 ms of
summed event duration. Nested V8 GC sub-events are excluded. Allocation sampling
and tracing add overhead, so these are diagnostic observations, not normal-release
performance claims. Background-town work was zero in these single-town fixtures.

## Change and tradeoff

- Cache immutable map left/top bounds instead of folding parcels per tile query.
- Use a 16 MiB **retained field-array budget per Navigation instance**, replacing
  the fixed 96 entries. It retains up to 313 fields on this map. LRU ordering,
  distances, next-cell arrays, route tie-breaking and invalidation remain intact.
  A field larger than the budget is computed without retaining it.
- Return the existing main-entrance result directly for single-origin maps.
  On maps with village roots, memoise the selected origin per in-bounds home cell.
  Road closures and ferry-link changes clear that memo alongside the existing
  access cache. The memo does not assume ferry links are bidirectional.
- Expose derived cache payload/entry/eviction counters through the existing
  optional profiling metrics. The browser harness can flush profiles before
  pause, use keyboard pause when requested, and finish an observation-only sample
  without depending on pause responsiveness.

The budget covers typed arrays, not map entries, temporary searches, CanvasKit or
total JS heap. The old 96 entries could retain about 4.90 MiB on this map; the new
maximum is about 15.99 MiB. Multiple regional towns have separate budgets. Origin
memos are bounded by map cell count. No save schema, economic rule, simulation
budget, speed clamp, resident identity, construction history or sprite scale was
changed.

## Matched authoritative replays

Every output matches the original code byte for byte: eight complete large-world
state checkpoints plus two weighted-route result files, and all 28 small replay
JSON files. The latter cover Survival/Creative starters, explored local villages,
separate regional towns and freight, ferries, legacy migration, construction
Undo/Redo, exact reload and 4,000 fixed ticks. No existing regression test was
changed.

The auxiliary model probe uses 200 × 50 ms ticks for 600 residents and 100 ticks
for growth, followed by a 20-tick saved/restored continuation. It records the full
state every 50 ticks. Both the route probe and model run use the same fixtures and
work; route-search counts are unchanged. Timings are debug/JIT Flutter tests,
not release-browser throughput.

| Case | Fixed ticks | Model elapsed before → after | Fields built before → after | Route searches, unchanged |
|---|---:|---:|---:|---:|
| generated-600 | 200 | 3.31 → 1.96 s | 397 → 269 | 22105 |
| generated-1000 | 100 | 162.81 → 2.00 s | 3028 → 549 | 4170 |

The independent 180-destination probe now builds 179 fields on each first pass
and **zero additional fields on the second**, with identical distances and paths.
Its elapsed time changed from 2.14/2.07 seconds to 0.53/0.41 seconds in the
600/growth fixtures. These model observations are single runs on a variable host.

## Matched normal-release browser results

Normal runs use Chromium 155.0.8059.84, CanvasKit ANGLE/Vulkan SwiftShader,
1320 × 940, device scale 1, and unchanged 4× nearest-neighbour sprite zoom. Each
isolated context loads an exact hashed save, samples four seconds paused and
nine seconds at requested 1×, then closes without depending on pause. Timing may
overshoot when the main thread is busy. No compiler, model benchmark or other
owned browser runs concurrently. One-minute host load at run start ranged from
7.09 to 15.82.

The first old run orders 600/growth and the first final run growth/600; the
repeat reverses each order. Values below are run 1 / run 2. They are observations,
not confidence intervals. Bundle hashes, full distributions, long tasks, task/
script time, heap snapshots and startup are in the evidence.

| Case | Mean frame before → after, ms | p95 before → after, ms | Maximum before → after, ms |
|---|---:|---:|---:|
| generated-600 | 66.0 / 98.0 → 80.7 / 65.8 | 199.9 / 266.6 → 150.0 / 116.7 | 466.5 / 533.3 → 316.6 / 283.4 |
| generated-1000 | 292.6 / 301.1 → 105.9 / 84.4 | 1466.7 / 500.0 → 166.7 / 133.4 | 2649.9 / 2016.5 → 450.0 / 416.8 |

The growth-case improvement repeats across both measurements. The 600-resident
mean is noisy: it worsened in the first pair and improved in the second. Its p95
improved in both pairs. Paused rendering remains costly, and the shared-host
software backend limits generalisation. Faster simulation also advances further
within the same wall-clock window, so actor activity is not held constant.
Neither case establishes a practical hardware-browser population ceiling.

A separate instrumented run recorded mean model-update time changing from
34.90 → 13.81 ms for 600 and 212.89 → 32.74 ms for growth. The corresponding
simulation advances were 5.0 → 6.2 and 1.8 → 3.85 seconds. After-run retained field
payloads were 11,892,096 and 16,766,784 bytes; the latter is 313 fields, within the
16 MiB budget. Timestamp-aligned sampled field-building cost changed from
3.43 → 0.93 seconds and 6.04 → 2.25 seconds respectively. These diagnostic runs
include tracing/allocation overhead and are excluded from the normal table.

The after profiles recorded 22/27 top-level GC events totalling about 158/291 ms.
Their simulation progress and allocations differ from the old windows, so they
do not demonstrate a GC improvement or retained-memory stability. Observed save
packing/storage-bridge calls in the old/new running windows took 17–25/26–34 ms
for 600 and 20/46–47 ms for growth. Dart encoding is outside that bridge interval.
The codec was left unchanged; these short observations do not show a save-speed
improvement.

Normal full probes subsequently completed real pointer pause and 4× for both
fixtures, with no page/resource errors. Before optimisation, growth's diagnostic
pause exceeded its 20-second timeout even with keyboard input. Completing the
new probes does not establish physical input-to-display latency.

| Case | Achieved 1× / 4× in final full probe | Ending arrived / roster |
|---|---:|---:|
| generated-1000 | 0.37× / 0.70× | 752 / 1000 |
| generated-600 | 0.47× / 0.86× | 600 / 600 |

Achieved speeds include control dispatch/pause and preserve the existing delta
clamp. These software-rendered probes still fall below requested real-time speed.

## Fully arrived 1,000-resident after-only check

The original growth checkpoint was advanced through 3,000 real fixed ticks to
clock 350, the next matching daylight phase. All 1,000 original identities remain,
all residents have arrived, and 200 have performed work. Exact paused round-trip
and a further 100-tick restored continuation pass. This is an actual mature
roster, distinct from the earlier 600-arrived/400-queued input.

The final release completed a 30-second 1× sample plus pause/4× checks with all
1,000 still arrived at the end. Mean frame time was 111.9 ms, p95
250.0 ms and maximum 750.0 ms. Achieved speed was 0.39× at requested 1×
and 0.97× at requested 4×. This is **after-only**: no completed mature
before timing exists. It is not evidence of a mature 1,000-resident before/after
speedup or smooth performance. Heap snapshots over this short sample do not prove
absence of a leak.

## Reproduction and evidence

The pinned Flutter 3.50.0 / Dart 3.14.x SDK and local Playwright installation are
recorded in the handoff. From `apps/settlement`, fixed-tick checks use the public
synthetic fixtures produced by `tool/generated_world_benchmark.dart`:

```sh
export SETTLEMENT_FIXTURE_DIR=/path/to/generated-fixtures
export SETTLEMENT_REPLAY_OUT=/path/to/replay-output
flutter test --no-pub --concurrency=1 --reporter expanded \
  tool/large_world_replay.dart
```

Keep before/after output directories separate and compare every route/full-state
JSON byte for byte; the `*-measurements.json` files intentionally contain timing
and cache counters. The optional maturation run uses the original growth save:

```sh
SETTLEMENT_MATURE=1 flutter test --no-pub --concurrency=1 \
  --plain-name 'mature the existing' tool/large_world_replay.dart
```

For browser comparison, build separate Sudo-disabled local releases and serve each
with `tool/serve.py --base-path /roag/settlement/ --build-dir ...`. Use the same
fixture directory, browser settings and harness for both bundles:

```sh
export SETTLEMENT_URL=http://127.0.0.1:PORT/roag/settlement/
export SETTLEMENT_PERF_OUT=/path/to/browser-output
SETTLEMENT_SAMPLE_ONLY=1 node tool/small_world_browser.cjs \
  generated-600 generated-1000
```

Observation-only samples include paused and 1× rendering and then close their
isolated context. They do not claim pause, 4× speed, final population or exact
input latency. Normal full probes use `SETTLEMENT_PROBE=1` instead. Diagnostic
runs additionally use `SETTLEMENT_DIAGNOSTICS=trace`, `SETTLEMENT_ALLOCATIONS=1`
and `SETTLEMENT_PROFILE_RUNNING_ONLY=1`; they are separate from normal timings.
An external wall-clock timeout bounds failure handling. Do not run compiler,
model benchmark or another owned browser during timing measurements.

[evidence/large-world-performance.json](evidence/large-world-performance.json)
contains the results, hashes, verification scope and limitations. Raw evidence is
archived locally at the path recorded there. No private saves were used; no
README was edited; no commit, deployment or public hosting change was made.

## Verification and preserved scope

- `flutter test --no-pub`: **391 passed**, including three new regressions for
  destination reuse, retained-payload eviction/invalidation, and directed ferry/
  road-closure arrival-origin changes.
- `flutter analyze --no-pub`: no issues; Dart formatting: 98 files unchanged;
  Node harness syntax passed.
- Large fixed-tick replay: 10 files byte-identical to old code; small replay:
  28 files byte-identical. Mature roster and 100-tick codec continuation passed.
- Deterministic art/font check passed: 208 crops and 29 actor bodies × four
  palettes. All three selected-sprite hashes and six README hashes are unchanged.
- Storage codec: nine checks passed, including failed-quota/backup preservation.
- Sudo-disabled release build passed. Both Survival and Creative passed real
  browser construction, mode selection and paused reload at 1320×940, plus
  layout/saved-state preservation at 800×640. Import/rebasing also passed. The
  packaged loopback build was copied from the verified output, compared byte for
  byte and passed the same two-mode browser acceptance.

Population performance timings only exercise Creative and one active town.
Large-population Survival incidents, multiple large background towns, other
seeds/biomes, hardware acceleration, Safari/Firefox and touch remain unmeasured.
The original private player save remains unavailable and untouched. All edits,
builds and serving remain local and uncommitted.

