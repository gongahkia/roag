# Round 8 performance investigation and verification

The content tranche contains 94 unique approved source crops across six feature
groups. Rendering optimisation follows measured release behaviour; all simulation
uses the existing fixed ticks, residents, accounting, navigation and background
work. The player's private save has not been profiled. These are authored local
fixtures, not a claim about all hardware or every player world.

## Final outcome · frozen source 53836065

All 94 approved unique crops and six feature groups are implemented. The final
normal Sudo-disabled release is **ff466fc5** (`build/round8-complete`). All 553
Settlement tests, 64 byte-identical complete replays and 14 final-binary browser
flows pass. Final preservation includes 986 unchanged prior individual PNGs,
982 unchanged source-frame records and every prior actor-atlas pixel row.
[Durable evidence, hashes and complete selected measurements](evidence/round-08-complete.json).

The final matched samples use **30 running seconds**, four paused seconds and
CPU affinity **0–3**, with before/after order counterbalanced across cases. Both
legacy full flows use lightweight counters; the stress pair uses no diagnostics.
No CPU/heap sampling runs during these timings. Inputs, browser/backend, viewport
and fixture hashes match. Do not compare absolute costs between different worlds
or instrumentation protocols.

| Final case | Paused mean before → after ms | Running before mean / p95 ms | Running after mean / p95 ms | Mean change |
|---|---:|---:|---:|---:|
| Two local villages · Survival | 66.11 → 47.42 | 65.82 / 83.3 | 60.92 / 83.4 | -7.5% |
| Two founded towns · Creative | 65.55 → 58.45 | 72.72 / 83.4 | 59.19 / 66.7 | -18.6% |
| Sunlands · 96 residents · Creative | 118.62 → 79.41 | 116.02 / 183.3 | 81.43 / 100.1 | -29.8% |

These final means improve **7.5%, 18.6% and 29.8%**. They are measured CPU-renderer
results on this host, not a hardware-GPU or general FPS guarantee. The 96-resident
world keeps every actual individual; no population cap, cohort substitution,
resolution reduction, stopped town or skipped tick is used.

A diagnostic gesture repeat found **13 viewport raster builds during one held
pan** in the earlier candidate. The final implementation uses the original
terrain renderer throughout a held pointer pan. Both final macro flows verify
**zero held-pan raster builds and zero cache hits**, then verify pointer state
returns to normal. Room entry releases the derived raster: **zero retained
terrain-cache pixels and zero world renders** are recorded inside the opaque room,
while the explicit Resume action still advances both town clocks.

Other final phases remain mixed:

| Final case | Pan mean / p95 before → after ms | Construction mean / p95 before → after ms | Paused room mean / p95 before → after ms |
|---|---|---|---|
| Two local villages · Survival | 59.1/66.8 → 56.2/66.7 | 69.7/116.6 → 71.1/116.6 | 88.0/100.0 → 117.6/166.7 |
| Two founded towns · Creative | 58.5/66.8 → 58.4/83.2 | 70.3/100.0 → 71.8/99.9 | 97.9/116.7 → 90.4/100.1 |

In particular, local Survival paused-room mean regresses **87.96→117.64 ms** and
regional pan p95 regresses **66.8→83.2 ms**. No general pan, construction or room
gain is claimed. The pan phase includes discrete zooms after pointer release;
the cache may prepare a settled zoom raster then. Full flows also advance
different simulation amounts before opening the room, so their room phases are
not equal-state rendering comparisons.

A separate 30-second room-only probe on the preceding f35b859d build opens the
**same paused checkpoint without first running simulation**. Its full persisted
input stays identical, clock delta is zero, and world renders are zero. It measures
109.09→99.77 ms mean / 166.6→133.3 ms p95 (9ae→f35); it does not reproduce the
whole-flow regression in that one controlled checkpoint. The cause of the mixed
room timings remains unverified. Software rendering is still expensive and human
Survival pacing/balance remains future work.

The earlier 6fb/f35 progress measurements below retain their actual bundle hashes;
they are not relabelled as final-build results.

## Reproduction and diagnosis

Normal Flutter 3.50.0 / Dart 3.14 release, Sudo false, Chromium 158.0.8127.88,
1320×940 at device scale one, local assets/hosting. CPU CanvasKit is explicitly
forced, with the GPU compositor disabled, to obtain a reproducible backend on this
shared Linux host (Omarchy/Arch, i7-1355U, 12 logical CPUs, 15 GiB reported RAM).
Other host processes remain active; each record retains load
averages. Owned builds/tests/browsers are stopped during performance samples.

The normal matrix distinguishes **one 72×30 map, two discovered local villages,
two adjoining parcels and two explored finds (14 residents)** from **two separately
founded 40×30 towns (four residents each), with background simulation and freight**.
Both Survival and Creative use matched frozen input files. Baseline c0d0136b and
pre-optimisation content 9ae728ca binaries/results are retained under
`/var/tmp/roag-round8`, never overwritten by a subsequent release.

A small-world CPU/heap/GC trace of the gate-stage release identifies rendering as
the main cost on this backend. 12.598 of 14.691 sampled seconds (~86%) are in
CanvasKit WASM; symbolication using the packaged canvaskit.js.symbols attributes
11.861 inclusive seconds to SkRasterPipelineBlitter::blitRect, through bitmap
rectangle sampling, including gather_8888. This is not evidence of simulation
being the bottleneck. During the nine-second 1× sample, active model work was
42.005 ms, trade 1.899 ms and scheduling 0.300 ms; six navigation fields, 25 searches
and 762 expansions were recorded. This local case has zero background towns.
Browser layout and style were 11.6/4.2 ms. Ten top-level GC events totalled
22.4 ms. V8's sampled allocation estimator was ~286 MB over the diagnostic span;
this is not live heap size or whole-process memory. Six storage-bridge writes took
0.9–5.8 ms each; that bridge excludes Dart snapshot/encoding time. Paused rendering
was similarly slow. Raw diagnostics: `profile-gates-local`.

## Rejected experiment

A bounded per-sprite tint raster cache preserved pixels in native tests, but the
matched normal pilot ran 74.18→81.66 ms mean, and the reverse order ran
86.37→124.42 ms mean. Both directions gave no support for retaining it. Its source,
pixel tests and patch are archived in `/var/tmp/roag-round8/rejected-tint*`; **it is
absent from production source**. No performance gain is claimed from passing its
tests. Shared-host variation remains a confounder, not a reason to ship a slower
candidate.

## Retained optimisation: viewport terrain raster

The authoritative native terrain image remains unchanged. After two quiet frames,
one nearest-neighbour viewport raster may be prepared at integer physical screen
scale, covering the visible area plus a small margin. Held pointer camera gestures use the original renderer. Valid cached areas
can be reused outside those gestures, including unchanged construction previews; a new raster waits for a
stable view without a construction stroke. Unsupported physical scales, uncovered
areas and requests beyond the allocation budget use the original path when no
valid cached area is available. Residents, buildings, fauna, vessels, incidents
and feedback retain their existing drawing/order. Source, origin and coverage are
checked before cache reuse. No simulation RNG, tick, population, native sprite
size, accounting, saved state or background work changes.

One retained image is capped at **32 MiB of pixels**, with an 8192-pixel edge
limit, and released with the renderer. Source, backend and transient allocations
are additional; this is not a process-memory cap. Native pixel tests cover alpha
borders, source replacement, negative origins, fractional camera positions,
integer scales 2/3/4/5/6/8/12, cached zoom transitions, construction previews,
moving views and the budget. Earlier pilots improved mean frame time 6.7% and
27.0%; the final results below take precedence over those pilots.

## Earlier viewport candidate measurements · 6fbcc949

This progress matrix compares the same-content **9ae728ca** control with the
intermediate **6fbcc949** viewport candidate, both Sudo false. It is retained as
benchmark progress, including regressions; the final ff466fc5 results are above. Primary samples use four paused seconds and nine
running seconds, with alternating before/after order across cases. Inputs,
viewport, browser/backend and fixture hashes match. All eight full normal macro
runs pass construction, camera, interior, reload, regional switching where
applicable and ordinary new-world checks. The four environmental pairs measure
Creative only; functional UI/model acceptance covers both modes.

| Case | Before mean / p95 ms | After mean / p95 ms | Mean change |
|---|---:|---:|---:|
| Two local villages · Creative | 124.65 / 166.7 | 107.83 / 150.0 | -13.5% |
| Two local villages · Survival | 96.95 / 150.0 | 102.24 / 133.4 | +5.5% |
| Two founded towns · Creative | 101.12 / 149.9 | 117.96 / 133.4 | +16.7% |
| Two founded towns · Survival | 146.23 / 183.3 | 91.58 / 150.0 | -37.4% |
| Emberlands · Creative | 69.61 / 83.5 | 59.49 / 83.4 | -14.5% |
| Sunlands · 96 residents · Creative | 77.01 / 100.0 | 64.28 / 83.3 | -16.5% |
| Sunlands · Creative | 89.11 / 133.4 | 57.85 / 66.8 | -35.1% |
| Tidal Isles · Creative | 68.43 / 83.4 | 54.44 / 66.7 | -20.4% |

Six of eight means improve, while local Survival and regional Creative regress.
All running p95 values fall or remain effectively level. These are individual
shared-host samples, not statistical confidence intervals. The 96-resident case
contains 96 actual arrived individuals and 80 additional workplaces, built through
normal construction with actual work and exact reload checks. Different map/view
contents make its absolute cost unsuitable for comparison with the 14-resident map.

The primary interaction results are also mixed and are retained explicitly:

| Case | Pan mean / p95 before → after ms | Construction mean / p95 before → after ms | Paused interior mean / p95 before → after ms |
|---|---|---|---|
| Two local villages · Creative | 92.8/133.4 → 90.1/183.3 | 134.4/233.3 → 106.7/166.6 | 115.8/133.4 → 138.5/166.8 |
| Two local villages · Survival | 100.5/133.4 → 119.5/216.6 | 177.2/316.6 → 124.1/183.3 | 131.4/150.0 → 187.5/233.3 |
| Two founded towns · Creative | 80.5/133.3 → 81.3/150.0 | 92.9/133.4 → 107.7/166.6 | 108.7/116.7 → 158.3/183.3 |
| Two founded towns · Survival | 104.6/150.0 → 108.8/183.3 | 104.7/150.0 → 139.0/200.0 | 186.1/216.7 → 127.4/183.3 |

These short interior samples are only 2.2 seconds; construction durations include
real input dispatch. No general improvement is established for pan, rooms,
startup, reload, total memory or achieved simulation speed. Primary 1× achieved
speed ranges 0.29–0.44 before and 0.38–0.47 after; this CPU renderer remains below
real-time simulation in these full flows. Complete phase/startup/storage records
are retained, including regressions.

### Longer repeats and original pre-content control

The two primary running-mean regressions were repeated with **30 running seconds**,
four paused seconds and **the same logical CPUs 0–3** via taskset for each build.
Order is after/before for local Survival and before/after for regional Creative.
The original pre-content c0d0136b build was then sampled with the same setup and
identical fixtures; it does not understand new environment saves, so only the
legacy cases are compared. These repeats do not replace the primary samples.

| Case | Original pre-content mean / p95 ms | Same-content control mean / p95 ms | Optimised mean / p95 ms | Optimised vs same-content mean |
|---|---:|---:|---:|---:|
| Two local villages · Survival | 67.68 / 83.3 | 68.72 / 83.4 | 58.23 / 66.7 | -15.3% |
| Two founded towns · Creative | 68.41 / 83.3 | 71.64 / 83.4 | 57.61 / 66.7 | -19.6% |

Both longer repeats support retaining the viewport cache. The final build also
has lower mean cost than the original pre-content control in these two repeats
(14.0% and 15.8%). They do not establish a universal content-overhead or FPS result.
CPU migration, competing applications and memory pressure are not isolated by the
primary runs; the affinity repeat controls permitted CPU placement only. Original
control order is last, and no thermal/power isolation or statistical significance
claim is made.

The focused candidate interaction repeat records 13 viewport builds during a
held pan, while world rendering is zero inside rooms. That finding led first to
build suppression/room release in f35b859d, then to the final original-renderer
gesture fallback. Both intermediate datasets and their mixed timings remain in
the evidence file. No earlier candidate metric is attributed to ff466fc5.

## Component profiles · intermediate 6fbcc949

Separate local/regional Creative before/after CPU, allocation and GC captures
compare 9ae728ca and the intermediate 6fbcc949 with the same fixtures. These are
not a fresh final-build heap/allocation measurement. Profiling is enabled only for diagnosis; the primary eight-world candidate matrix has no diagnostic overhead, while the
final interaction probes enable counters only. Absolute timings across these
protocols are not interchangeable. The diagnostic local running
mean improves 75.07→61.22 ms, whereas regional mean regresses 73.17→75.91 ms and
p95 83.4→116.7 ms. This counterexample remains recorded. The traces span paused
and running phases; model/layout totals below are the nine-second running sample.

| Running cost | Local before → after | Regional before → after |
|---|---:|---:|
| Simulated seconds advanced | 5.90 → 7.40 | 6.15 → 5.90 |
| Active model ms | 42.80 → 50.70 | 25.21 → 29.80 |
| Background model ms | 0 → 0 | 11.30 → 18.10 |
| Trade ms | 1.40 → 2.10 | 3.50 → 3.10 |
| Scheduling ms | 0.20 → 0 | 0.90 → 0.50 |
| Navigation fields / expansions | 6/762 → 6/762 | 2/98 → 2/98 |
| Browser layout ms | 12.54 → 12.49 | 12.03 → 14.13 |
| Browser style ms | 4.15 → 4.40 | 4.26 → 5.00 |

Both towns continue on the regional clock. These totals are not an equal-tick
model-speed comparison: faster/slower rendering changes the ticks achieved per
wall-clock window. The model remains a small part of the measured frame cost.
Exact equal-tick outcomes are checked separately with complete replays.

Local top-level GC is 8/19.73 ms before and 9/21.10 ms after; regional is
9/22.74 ms before and 8/31.42 ms after. Sampled allocation estimates are
266.4→286.7 MB local and 268.7→265.7 MB regional; they are allocation estimators,
not live/process memory. End-running JS heaps are 74.1→80.9 MB and 57.1→64.4 MB.
No overall memory or allocation gain is established. Each after trace confirms
**one viewport build, 4,762,112 retained pixel bytes**, and 261 local / 219 regional
cache hits. Existing navigation retains 155,520 / 28,800 field bytes respectively.

Each profile captures six storage-bridge writes: local before 1.2–2.2 ms and after
1.2–2.3 ms; regional before 1.0–2.8 ms and after 1.5–2.5 ms. These exclude Dart
snapshot/JSON encoding. Browser layout/style is measured, but individual Flutter
widget-build and checkpoint-encoding costs are not isolated in this tranche.
The initial symbolicated rendering profile, low aggregate model/layout/GC costs
and controlled viewport results support rendering as the selected bottleneck.

## Verification and reproduction

Full **553-test suite**, clean app analysis/formatting, deterministic assets,
**694 native atlas crops**, **nine storage checks**, **36 old plus 28 new full
byte-identical replay checkpoints**, preservation checks and normal Sudo-disabled
packaging pass on the final ff466fc5 source. All **14 final-release content
browser flows** pass in Survival and Creative; final screenshots are reviewed.
Strengthened cached zoom-transition pixel checks are included in the final suite. See [ROUND_8_CONTENT.md](ROUND_8_CONTENT.md)
for scope, commands, history protection and honest corrected first-attempt failures.

Use the pinned SDK, Chromium and local Playwright described in the handoff. Serve
one frozen build at a time with tool/serve.py and the /roag/settlement/ base path.
The committed small_world_browser.cjs takes SETTLEMENT_URL, SETTLEMENT_FIXTURE_DIR,
SETTLEMENT_PERF_OUT and NODE_PATH. Set SETTLEMENT_CPU_CANVAS=1 and
SETTLEMENT_CPU_NO_GPU=1 for this backend; SETTLEMENT_SAMPLE_ONLY=1 and
SETTLEMENT_IDLE_MS=30000 reproduce the long running sample. Prefix the Node command
with `taskset -c 0-3` for the controlled repeats. SETTLEMENT_DIAGNOSTICS=trace,
SETTLEMENT_ALLOCATIONS=1 and SETTLEMENT_PROFILE_RUNNING_ONLY=1 produce the separate
CPU/GC/allocation captures. Final full macro comparisons use SETTLEMENT_DIAGNOSTICS=counters,
SETTLEMENT_IDLE_MS=30000 and SETTLEMENT_INTERIOR_MS=30000. The isolated paused-room
probe additionally sets SETTLEMENT_INTERIOR_ONLY=1 and includes a one-second
asset warm-up; its complete authoritative input must remain unchanged.
The native visual harness can use ROUND8_VISUAL_ONLY=1; it waits for portrait
responses/render frames and rejects console exceptions as well as page/asset errors.

Normal matched inputs remain in /var/tmp/roag-round5/perf-inputs; new environmental
and generated stress inputs are in /var/tmp/roag-round8/content-perf-inputs. The
round8 fixture/replay/performance Dart tools regenerate authored worlds. Canonical
input hashes, bundle hashes, run order, host load, phase metrics, profiles, sampled
heaps, complete replays and screenshots are retained under **/var/tmp/roag-round8**.
All 22 selected matched records, including negative results and both final and
intermediate bundle hashes, accompany the final evidence record. All owned
verification browsers and coordinators have stopped.

**Remaining limits:** hardware GPU, Safari/Firefox, touch, private player saves,
sustained human Survival pacing and general whole-game FPS/memory gains remain
unverified. Rendering is still expensive on this software backend; native pixel
scale, individual simulation and background work were preserved rather than
reduced to hit a frame target. No README edits, private-save writes, remote
publication, deployment or Sudo changes were made.
