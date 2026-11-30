# Expanded-world component profiling — 30 November 2026

The strongest next target is navigation-cache scaling on expanded, populated
maps. Complete saves and full-scene raster rebuilds also cause long synchronous
work. No optimization or gameplay-rule change was made in this pass; the source
changes add opt-in timing instrumentation.

## Actual expansion coverage

The fixture builder calls the real `unlockParcel` implementation, validates each
result and preserves a checkpoint after every successful unlock. No map padding
or population-counter substitution is used. Creative removes payment eligibility
from the experiment; this does not test Survival expansion pacing.

| Family | Starting map / population | Maximum map / population | New procedural villages |
| --- | --- | --- | ---: |
| Generated seed 202 | 40×30 / 0 | 120×110 / 48 | 10 |
| Dense generated-terrain control | 72×62 / 600 | 120×110 / 628 | 6 |

The dense input already has four authored parcels; both maximum maps have ten
parcels and **13,200 cells**. All 20 stage checkpoints round-trip exactly. Native
assertions verify both dimension limits and reject further east/south expansion.
Each case remains **one expanded local town**, not multiple founded regional
towns. Intermediate terrain types vary through `LandParcel.biomes`. Resident
counts include the people actually created by village generation. The dense
source uses 600 authored residents on generated terrain; expansion adds 28 more.

## Navigation: the main new finding

The equal-time native comparison measures 400 fixed ticks (20 simulation seconds),
then another 400 ticks without clearing caches. Each sequence repeats three
times, followed by exact complete-save resume verification. Warm-window results:

| Dense case | Population | Retained fields | New fields / evictions in 20 s | Logical field-array allocations |
| --- | ---: | ---: | ---: | ---: |
| 72×62 | 600 | 313 | 312 / 312 | 15.9 MiB |
| 120×110 | 628 | 105 | 6,624 / 6,624 | 1,000.6 MiB |

Field and eviction counts repeat identically in all three runs. Native median
model-tick times were 2.17 versus 46.99 ms in those warm windows; timings varied
with host load and are not browser-frame estimates. The sparse maximum map
remained inexpensive: 25 warm-window field builds, no eviction, 0.23 ms median
mean-tick time. This distinguishes large-map stress from population-only stress.

Source inspection explains the capacity loss: `_Field` allocates a Float64
distance array and Int32 successor array for **every terrain cell**. Each field
therefore needs `cells × 12` bytes. A fixed 16 MiB budget holds 313 fields on
4,464 cells but only 105 on 13,200 cells. The dense maximum has only 1,857 path
tiles. `[Inference]` Frequent eviction and rebuilding is a major contributor to
the expanded dense case's CPU/allocation cost; exclusive navigation timing or a
CPU flame graph has not isolated its exact share of model time.

The allocation figure is derived from successful new-field counts and typed
array lengths. It is cumulative logical allocation, **not peak RAM**, measured
GC traffic, or all navigation allocations. Live retained field arrays stay
under 16 MiB; heap/search structures are additional.

**Recommendation:** prototype fields indexed by walkable graph nodes rather than
all terrain cells, preserving route costs, tie behavior, invalidation and the
existing bounded memory budget. Verify complete route/replay equivalence before
shipping. Simply increasing the cache budget would trade CPU churn for memory
and is not the first recommendation for smaller laptops.

## Saves and rendering

Ten successful isolated headless Chromium scenarios cover initial/intermediate/
maximum procedural maps, paused/running states, both zoom limits, and the final
real parcel purchase. Normal bootstrap; no forced CPU override. Twelve-second
samples record component counters, frame phases, navigation, long tasks, JS heap
and CDP task/layout counters. GPU backend is unverified, so these are diagnostic
browser measurements, not expected laptop FPS.

- Sparse maximum (48 residents), running: complete saves averaged **52.35 ms**;
  browser packing/storage accounted for 9.48 ms.
- Dense maximum (628 residents), running close view: complete saves averaged
  **149.77 ms**, including 61.33 ms snapshot encoding and 23.80 ms in the storage
  bridge. Validation/store includes a second full serialization.
- Dense maximum, running wide view: complete saves averaged **207.00 ms** in
  that separate run. These are different progressing scenarios, not a pure
  zoom-only causal comparison.
- A real final southward unlock reached 120×110 and 628 residents. Its full
  terrain bake took **470.60 ms** in the measured window. Startup bake timings
  are retained separately; they include cold renderer work and are not steady
  frame costs.
- HUD widget-construction and metric-reporting costs were much smaller than
  the heavy model/save work. Flutter raster-phase costs were substantial in
  headless runs, but do not isolate GPU execution time.

One hundred native snapshot measurements additionally validate identical bytes
through the complete snapshot/consistency-check/write-stub path over all twenty
map checkpoints. That test excludes actual browser storage and uses a different
runtime; do not compare its absolute times directly with Chromium.

After navigation, target **repeated serialization of unchanged terrain**, while
preserving the current stale-snapshot protection. Then investigate incremental
or chunked terrain baking so adding one parcel does not rebuild every cell.
Neither change is implemented here.

## Verification, limitations and reproduction

All **564 application tests**, clean analysis/formatting, the normal Sudo-disabled
release build, procedural fixture generation, native snapshot tests, cold/warm
model tests and ten successful headless scenarios pass. The initial final-parcel
browser locator failed twice; only that disposable case was retried, and keyboard
direction selection succeeded. Earlier nine successful rows were retained.

T3's live browser was attempted first. Visibility changed and running samples
stopped advancing; those readings are retained and excluded from foreground FPS
comparisons. Host CPU and swap pressure varied during the larger run. Absolute
latencies are diagnostic; deterministic operation counts are stronger evidence.
No GC attribution, renderer-backend guarantee, live FPS improvement, or large
multi-founded-town scaling claim is made. Component timers overlap (for example,
save validation includes the storage bridge); do not sum them indiscriminately.
Counter maxima include startup, while sampled means use counter deltas.

The profiling hooks collect only when `?profile=1`. They record full-save,
snapshot, validation/store, bridge, world paint, scene bake, speech, HUD widget
construction, metric encoding and Flutter build/raster/total phases. They do not
record save contents. Normal-profile private saves, README files, assets, Sudo
separation and local-only hosting remain untouched.

Source instrumentation commit: `3cd3ec52`. The optional profiling release is
`build/component-profile`, SHA-256
`21e9d202c1107afd86f0252f1f067dc30aa360c734780ddded24c1c66af2eb88`, served locally
on port 37614. Port 37612 retains the prior normal game bundle (2642dab8). No push
or deployment occurred.

Reproduce with `tool/expanded_profile_fixtures.dart` (`EXPANDED_PROFILE_OUT`,
`DENSE_PROFILE_INPUT`), then `tool/snapshot_profile.dart` and
`tool/expanded_model_profile.dart` with the same output directory. The dense
input was the existing authored generated-600 fixture from the generated-world
benchmark; regenerate it with `tool/generated_world_benchmark.dart` if needed.
Serve the profiling build at port 37614 and run
`tool/component_profile_browser.cjs <fixture-directory> <result-directory>`.
Set `COMPONENT_CASE=expand` for only the final-parcel scenario. Raw synthetic
fixtures remain under `/var/tmp/roag-expanded-profile`; sanitized measurements,
all earlier controls/failures, and host samples are in
[evidence/expanded-component-profile.json](evidence/expanded-component-profile.json).
