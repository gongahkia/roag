# Three seeded surface landscapes

The New landscape picker offers Chalk Hollows, Braided River and Heather Moor in
Survival and Creative.

- **Chalk Hollows** has three enclosed pools with pale rock on their north and
  east sides. Roads can approach the open banks and wind through the dry gaps.
- **Braided River** splits around a gravel bar and rejoins downstream. The
  starting road leads toward two buildable bridge approaches across the channels.
- **Heather Moor** has a continuous dry ridge, patches of clearable wet ground
  and exposed rock. Paths can cross wet ground under ordinary construction rules.

Each 40×30 start preserves the clear founding terrace and eight connected road
tiles. Seeded shapes and small wooded groves supply variation. The renderer
reuses native 12×12 sprites and its existing terrain chunks. These are starting
landscapes. Players can expand them with the existing adjoining parcel choices.

The presets append three identifiers without renumbering existing entries.
Generation metadata records version 7 for these three layouts. Existing saves
continue to load their concrete terrain rather than regenerate it. Inhabited
frontier rules still apply to Sunlands, Emberlands and Tidal Isles. The Painted
Badlands concept and its proposed crops are still in the Round 11 selection pass.

## Reproduction

Use the pinned Flutter SDK from `apps/settlement`.

```sh
flutter test test/surface_presets_test.dart
EXPANDED_PROFILE_OUT=/var/tmp/roag-surface-presets/inputs flutter test tool/surface_profile_fixtures.dart
```

The seed sweep covers 62 seeds per preset, including negative and text seeds.
It checks terrain topology, usable starter lots, timber groves and exact
generation and save reproduction. The gameplay checks build and settle in
both modes and lay two normal bridges to reach the far bank of Braided River.
The profiling fixtures use ten normal parcel unlocks to reach 120×110,
retaining all founding terrain. The browser measurements use
`round10_profile_matrix.cjs`, `opening_profile_browser.cjs`,
`component_profile_browser.cjs` and a repeat of the parcel action from
`max_map_browser.cjs` with per-sample host pressure.

## Release checks

The full suite passes **604 tests**. Analysis, scoped formatting, the asset
manifest, nine storage codec checks and ten save-worker checks pass. The browser
created and saved each terrain in Survival and Creative, built a paid or free
cottage as appropriate, and reloaded the exact save. Three complete legacy
screenshots at two zoom levels and after a pan matched pixel for pixel. All
27 authoritative checkpoints across the legacy maximum-map replays matched
byte for byte.

The initial browser harness read the wrong field in the serialized lot. A
corrected run passed the first three flows before its overall timeout. The final
run completed the remaining flows in separate disposable contexts. The initial
seed checks also caught a separated river bend and a partially flooded grove.
Both cases were corrected before compiling the profiled release. A style-only
brace correction was then verified by a byte-identical release rebuild.

## Performance comparison

The frozen control bundle is `544ef77cbb48cc0d6155f17f6bd70e8245a6c0b9df881b919bad1178b4477e57`. The release
bundle is `fca757bb87ba32e29b585dd7ef7c8dbeacc2b5127f7e8f8df00a27ba6e58d01e`. Compiled JavaScript grows by 4,507
bytes. The packaged props atlas is byte-identical.

The pass retains 74 timed local Chromium samples, including eight follow-up
last-parcel runs. The steady runs use 1280×800 at DPR 1, two seconds of warm-up
and ten measured seconds. Identical
synthetic inputs and controls are used within each comparison. Fresh-browser
allocation traces, panning, UI and last-parcel measurements have separate
scenarios. The raw samples record HUD, rendering, game-model, navigation,
background-town, save, allocation, GC and host pressure metrics as available.

The same control binary measured 66.7, 50.0, 50.0 and 33.3 ms frame p95 in
the four-run calibration. Forward and reverse order results are both retained.
The dense 4× pairs have lower p95. The first pair advances unequal amounts of
simulation time, and game-wide frame-rate improvement remains unverified.

| Fixture | Control p95 ms | Candidate p95 ms | Simulated seconds, control → candidate |
| --- | ---: | ---: | ---: |
| Fresh start · 1× | 16.8 | 16.8 | 9.75 → 9.80 |
| Four local villages · 4× | 33.4 | 33.4 | 38.70 → 39.30 |
| Separately founded towns · 4× | 66.7 | 83.3 | 36.10 → 34.50 |
| Separately founded towns · reversed | 16.8 | 16.8 | 39.50 → 39.30 |
| Generated 120×110 · 4× | 33.4 | 50.0 | 39.65 → 37.30 |
| Generated 120×110 · reversed | 16.8 | 16.8 | 39.35 → 39.35 |
| 628 residents · 4× | 100.1 | 83.3 | 29.75 → 34.15 |
| 628 residents · reversed | 49.9 | 33.4 | 38.95 → 38.25 |
| 628 residents · pan | 50.0 | 66.8 | 38.05 → 34.25 |
| 628 residents · pan reversed | 633.3 | 483.4 | 6.40 → 8.00 |
| Journey content · pan | 16.8 | 33.4 | 39.70 → 39.15 |
| Journey content · pan reversed | 100.0 | 116.7 | 33.10 → 28.55 |

The native room, furnishing editor and open catalogue measured 33.4, 33.4
and 50.0 ms p95 respectively in both builds. The memory rows below use sampled
JS allocation including garbage-collected objects. PSS is proportional set size
summed over the measured browser processes at the end of each diagnostic.

| 4× diagnostic | Sampled MiB per simulated second | Main-thread GC ms | Browser PSS MiB |
| --- | ---: | ---: | ---: |
| Founded towns | 9.46 → 8.83 | 24.24 → 25.16 | 671.33 → 671.79 |
| 628 residents | 41.84 → 43.05 | 104.46 → 103.15 | 745.32 → 762.91 |
| 628 residents · reversed | 50.30 → 42.67 | 145.25 → 98.83 | 786.81 → 811.65 |

The actual last-parcel action reached 120×110 in both releases. Frame p95
was 50.0 → 116.7 ms in the initial order and 50.1 → 83.4 ms in
reverse order. Save time was 64.9 → 109.3 ms and
50.2 → 55.2 ms. Scene bake measured
149.3 → 218.5 ms and 130.2 → 222.1 ms.
These first four expansion samples were collected in separate browser processes
without per-sample host pressure data.

A follow-up measured five-second windows in one Chromium process with a fresh
context for every unlock. All eight post-unlock saves have the same SHA-256.
The last two pairs repeat the same bundle to quantify run-to-run variation.

| Run order | Frame p95 ms | Longest frame ms | Scene bake ms | Save ms | CPU waiting % | Full-memory stalls % |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Control → candidate | 50.0 → 166.6 | 383.2 → 549.9 | 96.9 → 140.9 | 60.4 → 43.6 | 5.4 → 8.9 | 0.8 → 14.6 |
| Candidate → control | 49.9 → 50.1 | 333.4 → 416.6 | 101.8 → 118.6 | 43.4 → 38.0 | 3.5 → 5.9 | 0.5 → 0.0 |
| Control twice | 166.7 → 333.3 | 650.0 → 800.0 | 156.8 → 213.4 | 81.0 → 85.9 | 8.2 → 10.4 | 0.2 → 5.2 |
| Candidate twice | 516.6 → 150.0 | 1033.3 → 750.0 | 319.1 → 228.0 | 82.6 → 100.3 | 7.8 → 10.5 | 10.6 → 6.6 |

The three new maximum landscapes all contain 48 residents. Candidate-only
measurements use zoom 2 and a pan into their founding terrain. They establish
the cost of the new content without a matched control terrain.

| 120×110 fixture | Paused p95 ms | 4× p95 ms | 4× simulated seconds |
| --- | ---: | ---: | ---: |
| Chalk Hollows | 116.6 | 383.2 | 12.25 |
| Braided River | 116.6 | 66.8 | 36.25 |
| Heather Moor | 66.6 | 266.6 | 17.00 |

The initial new-terrain views recorded zero static scene bakes and terrain-view rebuilds.

| Same-zoom 4× repeat | p95 ms | Simulated seconds | CPU waiting % | Full-memory stalls % |
| --- | ---: | ---: | ---: | ---: |
| Legacy generated reference | 83.3 | 35.70 | 3.74 | 0.15 |
| Heather Moor | 83.4 | 34.65 | 5.27 | 1.30 |
| Braided River | 100.0 | 32.10 | 7.93 | 0.41 |
| Chalk Hollows | 133.3 | 28.25 | 11.16 | 5.89 |

## Assessment

The playable terrain pass is verified. Performance parity is unresolved. The
founding and room tests were close, and the first founded-town and generated-map
slowdowns did not reproduce in reverse order. The dense panning slowdown changed
direction amid severe host stalls. Full-memory stalls coincided with the
largest same-process parcel delays. The reverse pair was near 50 ms in both
builds and both same-bundle pairs varied substantially. The journey-content
pan measured slower at p95 twice, with more memory pressure in both candidate
windows.

The candidate used more browser memory in both dense diagnostic windows by about
18 and 25 MiB. GC and allocation work vary across the pairs and simulation time
also differs in the reverse run. PSS is a short observation of proportional process
memory. Software-rendered Chromium, global host stalls and unequal model
advancement limit conclusions about whole-game FPS and device performance.

The prior build stays on the usual local port 37612. The tested terrain release is
available separately at http://127.0.0.1:42835/roag/settlement/. The benchmark
inputs and visual captures are under /var/tmp/roag-surface-presets. Per-sample
metrics are in [surface-presets.json](evidence/surface-presets.json).
