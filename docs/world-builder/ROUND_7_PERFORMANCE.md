# Round 7 performance evidence

## Focused change

Water support scanned nearby beds and shared wash lines at each productive farm
call. Derived geometry now caches per landscape/closure identity, with an empty-bed
fast path. Stock, staffing, condition and maintenance remain live. Cached source
links use physical access rather than current condition, so repairing a previously
unusable source does not leave an empty cached connection. Five waterworks tests
cover invalidation, repair, staffing, accounting and deterministic reloads.

A Flutter VM microbenchmark repeats 100,000 actual support decisions per sample,
with one warmup and five retained samples. Median time changes 160,858→133,420 µs
with a bed present (17.1% lower), and 43,867→1,962 µs with the bed removed (95.5%
lower). These measure the decision path, not whole-game FPS or population capacity.
The bed-present fixture can have an idle source; it does not establish a sustained
fully supplied production rate. All twelve complete final checkpoint files are
byte-identical before/after. Raw timings and checkpoints are in
`/var/tmp/roag-round7-implementation/geometry-{before,after}`.

## Tranche checkpoints

Chromium 158, SwiftShader Vulkan, 1320×940, same fixture hashes and UI actions.
Local cases contain two discovered villages and two explored finds on one expanded
map. Regional cases contain separately founded towns. Samples include pause, 1×
simulation, navigation, pan/zoom, construction, rooms, running rooms, save/reload and
switching. The raw harness records frame intervals, long tasks, CDP script/layout
and heap samples. No private save or normal browser profile is used.

These initial samples have materially different host load: before [2.45,1.38,.99],
waterworks [5.9,3.95,2.49], rooms [9.94,10.65,6.58]. Unrelated CPU-heavy jobs were
observed. They remain as progress records, not evidence attributing frame changes
to a tranche. Final alternating release pairs and diagnostics remain pending.

| Stage | Case | Startup ms | Map p95 ms | Room p95 ms | Running room p95 ms |
|---|---|---:|---:|---:|---:|
| before | local-Creative | 5772 | 33.3 | 33.4 | 33.4 |
| before | regional-Creative | 5372 | 16.8 | 33.4 | 33.4 |
| water | local-Creative | 7966 | 49.9 | 66.6 | 66.7 |
| water | regional-Creative | 8342 | 50.0 | 83.3 | 83.4 |
| rooms | local-Creative | 6750 | 33.4 | 50.0 | 33.4 |
| rooms | regional-Creative | 6549 | 33.4 | 33.4 | 66.6 |
