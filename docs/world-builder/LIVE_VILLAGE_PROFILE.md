# Live village profiling — 29 November 2026

The resident-simulation hypothesis is not supported by this live test. The
normal release sustained approximately 60 fps at 4× with eight local villages
and 56 residents. Intermittent stalls were reproduced, but preview visibility
and substantial whole-host memory pressure materially affected the results.
No gameplay optimization or simulation approximation was applied.

## Scope and controls

Used T3's internal browser on this 16 GB Linux laptop, with the normal release
bootstrap and no forced CPU renderer. The game binary remained
`ff466fc5f2fcc9d805249a3dff465a35c8b143aeb8d12d1b58c6f84ce0ab45d7`.
Enabled existing counters using `?profile=1` and installed
`apps/settlement/tool/live_profile.js` through `preview_evaluate`.

The played Survival save contained **five populated local villages**, only one
of whose frontier markers had been visited/claimed, on a 72×78 map with 38
residents. There was **one founded regional town**, so background-town work
was zero. Unlocking adjoining land creates villagers immediately; visiting
an already populated village marker is a different operation.

Paused the original, copied its checkpoint privately into an incognito profile,
and purchased three Woodlands parcels through the real UI. The map grew through
88×78/44 residents and 104×78/48 residents to 120×78/53 residents. Subsequent
autonomous growth reached 56. No cheats, save-field edits or raw-save files were
used. The original save was compared exactly against the paused checkpoint
after testing; it was unchanged by the copied world's progression.

Foreground comparisons used a 1058×950 viewport, DPR 1, the home camera at zoom
4, and paused/1×/4× controls. Wide views used the supported minimum zoom 2.
Most samples lasted 12 seconds. Initial exploratory samples lasted 20 seconds.
The original hidden-preview diagnostics are retained but excluded from the
foreground comparison. T3 visibility was checked at sample endpoints; the
logger also counted in-page focus/visibility transitions and clock advancement.

## Measurements

All rows below had confirmed T3 visibility at both endpoints, no in-page focus
loss, and the expected paused/running clock behavior. Times are milliseconds.
These are sequential scaling runs, not matched before/after optimization tests.

| Local villages / residents | Scenario | Frame p95 | Worst frame | Mean model update |
| --- | --- | ---: | ---: | ---: |
| 5 / 38 | Home, 4× | 16.8 | 33.4 | 0.70 |
| 6 / 44 | Home, 4× | 16.8 | 50.0 | 0.55 |
| 7 / 48 | Home, 4×; season boundary crossed | 16.8 | 266.7 | 0.70 |
| 8 / 53 | Home, 4×; intermittent stall | 16.8 | 766.6 | 0.98 |
| 8 / 56 | Later home repeat, 4× | 16.8 | 50.1 | 0.59 |
| 8 / 56 | Later wide repeat, 4× | 16.8 | 50.0 | 0.52 |

The same paused world at clock 2081.90 produced wide-view frame p95 values of
50.0, then 33.4, then 16.7 ms on successive repeats, with no authoritative
simulation advancement. A final home repeat also returned to 16.8 ms p95.
This variation cannot be explained by increasing resident population.
Twenty-four real keyboard pan presses on the paused eight-village world
produced 16.8 ms p95, no frame over 33.4 ms and eight terrain-view cache builds.
Held-pointer panning was not measured in this pass.

Unlocking villages seven and eight produced worst frames of 166.7 and 383.3 ms.
The latter window overlapped severe host pressure: one-second `vmstat` samples
peaked at **367.8 MiB/s swap-in and 159.4 MiB/s swap-out**. These are whole-host
rates, not allocations attributable to ROAG. The first since-boot average row
was excluded. We cannot verify which process caused this pressure.

Observed JavaScript heap samples peaked around 272 MB in the later wide run;
this excludes Wasm, native, GPU and other process memory. Heap decreases are
not proof of garbage-collection events. Normalized growth did not consistently
increase model time. Navigation backlogs drained during running samples;
the initial paused backlogs naturally remained pending.

The browser save bridge generally cost roughly 4–11 ms, with larger values
under pressure (maximum 32 ms across the recorded runs). This includes JSON
dictionary packing and localStorage but **excludes Dart serialization**.
Source inspection confirms each autosave currently encodes the full region
twice: `snapshot()` encodes it and `persist()` re-encodes it for its consistency
check. Some later long tasks recurred approximately three seconds apart, the
autosave cadence; attribution remains an inference. A later save-event probe
under better conditions recorded four saves and no task exceeding 50 ms.

## Recommendation and limits

Prioritize profiling and reducing **frame-blocking snapshot/serialization and
scene rebuild work**, while retaining the consistency check's purpose and all
save guarantees. Add exclusive timings for the entire save path, Flutter
build/layout/paint and scene baking before choosing the implementation.
Do not begin approximate resident LOD or worker migration on this evidence.

The existing model/presentation counters, browser long-task/long-animation-frame
observers and bridge wrappers establish that measured resident work does not
account for most observed stall time. They do not provide an exclusive CPU
flame graph, GPU timing, allocation profile or verified GC attribution. Flutter
UI rebuilds are not measured by semantics mutation counts. The animation-frame
probe attributed slow frames to `main.dart.js` frame callbacks, without resolving
their internal functions. Whole-host pressure and preview visibility remain
confounders; lower-RAM behavior and long-session leakage are unverified.

Creative and multiple separately founded regional towns were not tested in this
played-world diagnostic. No Dart/game code changed, so the earlier release's
replay/test evidence is unchanged; no new deterministic replay claim is made.
Verification: `node --check apps/settlement/tool/live_profile.js`, live logger
execution, exact original-checkpoint comparison, JSON evidence validation and
`git diff --check`. Full Flutter tests/build were not rerun for this tool/docs-only
change. README files and private saves were excluded from the commits.

Full sanitized readings, excluded controls and limitations:
[evidence/live-village-profile.json](evidence/live-village-profile.json).
Comparison chart: [evidence/live-village-profile.html](evidence/live-village-profile.html).

To repeat: keep the T3 preview visible, use a disposable paused save copy with
`?profile=1`, evaluate the helper file, then evaluate
`roagLiveProfile.sample('label', 12000)`. For samples longer than T3's 15-second
evaluation limit, start the promise without awaiting it, retain its result in
page memory and retrieve it after completion. Pair with bounded
`vmstat -w -t 1 14` logging; never export the private save with timing evidence.
