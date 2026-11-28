# Round 5 release performance

The measured tranche packs existing static art into one native atlas and skips
outdoor painting while an opaque interior covers the world canvas. Every town's
engine update, simulation, presentation update, navigation and save cadence remain
active. No population, tick, income or background-town fidelity was reduced.

The frozen pre-optimisation release is `3307ee09818d26ae43d332d0e96d05fb182288fc640d08b558685ee01543b44d`;
the first optimised release is `d82fcd286575ebd9f801bc992cf36c88dc9ffb7021543199082893e7e8fcd4eb`.
Six authored fixtures cover both modes: two discovered villages on one expanded
72×30 map (14 residents); two separately founded regional towns (4+4 residents,
actual freight); and supplied specialist services (6 residents). Inputs are frozen
in `apps/settlement/test/fixtures/round5-performance.json.gz`; four historical
fixture hashes match the original small-world benchmark. Private saves are excluded.

Normal Chromium uses a 1320×940 viewport and SwiftShader Vulkan. The complete
before/after matrices use identical fixture hashes and actions. Trace runs are
separate: tracing noticeably increases frame cost. Shared-host load varies.

| Case | Startup ms before / after | Map p95 ms before / after | Paused room p95 ms before / after |
|---|---:|---:|---:|
| Local villages, Survival | 7610 / 6084 | 50 / 16.8 | 66.7 / 33.4 |
| Local villages, Creative | 9060 / 6617 | 50 / 33.4 | 66.6 / 150 |
| Regional towns, Survival | 8587 / 5479 | 50 / 16.8 | 66.7 / 33.4 |
| Regional towns, Creative | 8608 / 5787 | 33.4 / 33.5 | 50.1 / 33.4 |
| Services, Survival | 6677 / 5719 | 33.4 / 33.4 | 66.6 / 50 |
| Services, Creative | 7701 / 6296 | 50 / 49.9 | 116.7 / 49.9 |

Median startup improves 8.14→5.94 seconds (27%); startup image requests fall
238→3. Outdoor gains vary and one paused-room sample regresses. Achieved simulation
speed ranges 0.93–0.96× before and 0.87–0.97× after; this matrix does not establish
an overall simulation-throughput improvement. Heap samples also show no consistent
reduction. Remaining startup includes the intentionally frontloaded regional terrain
preparation. These small-world results do not establish a new large-population limit.

Two extra local-Creative pairs retain the same fixtures, first before→after and
then after→before. They confirm variable performance rather than a uniform frame
gain:

| Pair | Startup ms before / after | Map p95 ms before / after | Paused room p95 ms before / after | Simulation speed before / after |
|---|---:|---:|---:|---:|
| Before then after | 8216 / 7781 | 33.3 / 50 | 33.4 / 66.7 | 0.967 / 0.834 |
| After then before | 9463 / 5959 | 33.4 / 33.4 | 33.4 / 50 | 0.940 / 0.957 |

Running-room p95 is 33.4→33.4 ms in the first pair and 33.4→66.6 ms in the reverse
pair. All three Creative paused-room after samples are slower. The cause of that
frame-time regression is not established; reduced outdoor draw calls and CPU
samples do not prove a better displayed frame rate. Host load averages during
these extra pairs are 9–16 versus 4–7 in the original matrices, but that alone does
not identify the cause. The demonstrated gains are fewer image requests, faster
startup and less hidden outdoor rendering. Frame-rate, allocation and sustained
playability work remains.

In the nine-second pre-change regional diagnostic, active model work uses 101 ms,
background work 66 ms, trade 19 ms and scheduling 3 ms. Model-update p95 is 2.1 ms;
GC uses 69 ms; DOM layout/style use about 34 ms. Navigation builds two fields with
98 expansions and eight cache hits. These costs do not explain 50–100 ms room
frames. Source inspection confirms outdoor rendering beneath fully opaque rooms.
Actual Flutter widget-build time and Dart save encoding are not separately timed
in this pass; CPU traces and storage-bridge timings retain their broader context.
A local attribution-parser run briefly overlapped the service diagnostic's paused
phase; normal matrices were measured without owned builds/tests or parser work.

The final regional diagnostic records **zero outdoor paints** during both room
phases (78 paused/143 running covered render calls). Both town clocks continue;
the running room advances 3.85 simulated seconds in 4.00 wall seconds, including
19.4 ms active-model, 9.0 ms background-model and 2.9 ms trade work. The service
room also records zero outdoor paints, with 81/123 covered calls. Sampled regional
CanvasKit CPU time falls 232→107 ms in the 2.2-second paused room and 490→308 ms
in the four-second running room. These are inclusive CPU samples, not GPU timings
or independent frame-rate guarantees.

Regional running-phase GC is 68.8→53.6 ms; service GC is 43.7→34.7 ms. Sampled
allocations across all traced phases are 1.31→1.51 GB regional and 0.96→0.97 GB
service, so this pass does not establish reduced allocation pressure. Trace phase
durations differ and heap sampling is statistical. Storage-bridge calls range
2.0–9.7→1.4–8.6 ms regional and 1.7–8.6→1.3–4.5 ms service; the bridge includes
packing and browser storage, excluding prior Dart encoding. No save-path change
is included in this tranche.

The atlas contains 420 native crops, with disjoint one-pixel padding. All original
individual PNGs and frame records remain available. Every packed rectangle is
byte-equal to its retained PNG. Native raster tests compare terrain, roads, food,
outpost and icon drawing at integer zoom and fractional camera offsets. Resident
atlas pixels and identities remain unchanged. The pinned Flame Sprite API supports
source rectangles; see [Flame image and sprite documentation](https://docs.flame-engine.org/latest/flame/rendering/images.html).

Reproduction: expand inputs with `python3 -B tool/round5_benchmark_fixtures.py OUT`;
serve a normal release at the deployment prefix; run `tool/small_world_browser.cjs`
with `SETTLEMENT_FIXTURE_DIR`, `SETTLEMENT_PERF_OUT`, `SETTLEMENT_URL`,
`SETTLEMENT_ASSET_TIMINGS=1` and `SETTLEMENT_ROOM_RUNNING=1`. Set
`SETTLEMENT_DIAGNOSTICS=trace SETTLEMENT_ALLOCATIONS=1` for separate profiling.
The owned-server wrapper and complete logs are retained in `/var/tmp/roag-round5`.
Interrupted runs ended with exit 143; the final run uses an owned detached process.

Final verification: all **482 Flutter tests**, clean `flutter analyze`, repository
Dart formatting (155 files unchanged), deterministic `assets.py --check`, all-420
atlas pixel/padding checks and nine storage-codec checks pass. Six final-release
content E2Es pass: food, specialists and outposts, each in Survival and Creative.
Native room/outdoor screenshots were visually inspected. The specialist rerun
passes after one Chromium `Target crashed` failure; no core or confirmed OOM cause
was available. The cause remains unverified, and the failure log is retained.

All **16 complete authoritative states** are byte-identical across the rendering
change: two original 1,200-tick modes, two expanded maps with existing villages
and discoveries, and twelve supplied food/specialist/frontier checkpoints at
400/1,200 ticks in both modes. Resumed continuation, road cuts, inventory
reservations, income, serving benefits, identities and history remain covered by
model/browser checks. README hashes, previous selection bytes, old frame records
and the complete actor atlas are retained. Public hosting remains disabled.

Hardware-accelerated browsers, Firefox/Safari, touch, the private player save and
human balance/playability are unverified. The final paired reruns and machine-
readable timing/state evidence are recorded in `evidence/round-05-performance.json`.
