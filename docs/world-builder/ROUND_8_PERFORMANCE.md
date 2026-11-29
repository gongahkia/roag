# Round 8 performance investigation and verification

The content tranche contains 94 unique approved source crops across six feature
groups. Rendering optimisation follows measured release behaviour; all simulation
uses the existing fixed ticks, residents, accounting, navigation and background
work. The player's private save has not been profiled. These are authored local
fixtures, not a claim about all hardware or every player world.

## Reproduction and diagnosis

Normal Flutter 3.50.0 / Dart 3.14 release, Sudo false, Chromium 158.0.8127.88,
1320×940 at device scale one, local assets/hosting. CPU CanvasKit is explicitly
forced, with the GPU compositor disabled, to obtain a reproducible backend on this
shared Linux host. Other host processes remain active; each record retains load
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
Flutter/browser layout and style were 11.6/4.2 ms. Ten top-level GC events totalled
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

## Retained candidate: viewport terrain raster

The existing native terrain image is retained. After two stable render frames,
one nearest-neighbour viewport image is prepared at integer physical screen scale.
It covers the visible area plus a small margin and avoids repeatedly enlarging the
large terrain bitmap. Dynamic residents, buildings, fauna, vessels, incidents and
feedback retain their original rendering/order. Moving cameras and construction
use the original path until the view is stable; source/season/origin/zoom changes
cannot show a stale terrain image. Fractional physical scales and over-budget
requests fall back to the original renderer. One retained image is capped at
32 MiB of pixels (backend/source/transient allocations are additional), with an
8192-pixel edge limit, and released with the renderer. No population cap, fidelity
reduction, tick skipping, stopped town, or sprite-size change is introduced.

Two initial matched pilots support this direction:

| Pilot | Before mean / p95 | After mean / p95 | Mean change |
|---|---|---|---|
| Normal local Creative | 92.95 / 150.1 ms | 86.70 / 133.3 ms | −6.7% |
| Instrumented reverse order | 101.68 / 150.0 ms | 74.18 / 100.0 ms | −27.0% |

The instrumented after run confirms one build, 232 reused draws and 4,762,112
retained pixel bytes. These are CPU-renderer pilots on a shared host; final matrix
results and broader throughput/memory conclusions remain pending. The final code
also tracks source origin and bounds raster dimensions. Pixel tests pass for
source replacement, origins, transparent borders, fractional camera positions,
integer effective scales 2/3/4/5/6/8/12, moving views, previews and the memory limit.

## Required final acceptance

The final full suite, all 36 old and 28 new complete replay comparisons, native
atlas/storage/preservation checks, normal release package, both-mode craft/ruin/
gate/environment/ferry UI flows, visual review and matched final browser samples
remain required. A generated Sunlands stress fixture uses **96 actual individual
residents**, normal construction and 80 additional workplaces; actual arrivals,
work and canonical reload pass. It is an authored benchmark, not a balanced starter
world. Seven environmental measurement inputs (three presets in both modes plus
this stress case) are available; the final measured subset must be stated.

Raw artifacts and process/checkpoint logs: `/var/tmp/roag-round8`. Hardware GPU,
Safari/Firefox, touch, private player saves and human pacing/balance are unverified.
No README edits, private-save writes, remote publication or deployment are part
of this work.
