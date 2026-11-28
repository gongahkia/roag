# Small-world browser performance · 23 November 2026

The first optimisation tranche retains the construction catalogue between UI
updates, caches expansion-label text, and excludes offscreen expansion areas from
painting. The normal-release comparison reduced 1× p95 frame time across all six
authored small-world cases. The two-village case changed from 133.3 to 100.0 ms in
Survival and from 116.6 to 66.7 ms in Creative. These software-rendered measurements
still show substantial frame cost.

## Reproduction and measurement

The original player report has no supplied profile or copied player save. All
inputs here are disposable authored fixtures. The village fixture uses ordinary
construction and real connected village residents. Its starting treasury is
explicitly funded for fixture authoring. The regional fixture contains an authored
timber stand, actual production, and a shipment already in transit.

| Case | Founded towns | Local villages | Purchased parcels | World sizes | Residents |
|---|---:|---:|---:|---|---:|
| Starter | 1 | 0 | 0 | 40 × 30 | 4 |
| Local villages | 1 | 2, both explored | 2 | 72 × 30 | 14 |
| Regional | 2, capital plus one founded town | 0 | 0 | two 40 × 30 maps | 4 + 4 |

Both modes use seed 202, clear summer weather, normal release builds with Sudo
disabled, a 1320 × 940 viewport, device scale 1, and the default 4× integer sprite
zoom. The local-village view also exercises 2× integer zoom. Creative's additional
known expedition sites are recorded in the fixture metadata. Pending mandatory
discoveries are selected deterministically during fixture preparation so the
baseline starts with the game canvas available.

The host is Linux on an Intel Core i7-1355U with 12 logical CPUs. Chromium is
155.0.8059.84. CanvasKit uses ANGLE/Vulkan SwiftShader. Shared-host load varied
substantially during the run, including observed one-minute load averages around
4–19. Builds, model tests and owned browser runs execute sequentially. The repeated
probes record their own host load.

The host restarted during later acceptance verification. The normal matrices and
alternating timing probes were completed before that restart. Final acceptance
and regression checks were rerun after it.

Each fresh browser context starts from the same hashed save. The normal matrix
measures four seconds paused, nine seconds at 1×, the local village view, a fixed
pan/zoom gesture sequence, a real three-cell path drag, a cottage interior,
regional switching where applicable, and exact paused reload. It records rAF
frame distributions, long tasks, main-thread task/script duration, DOM layout,
heap size, startup, reload, storage and a screenshot-confirmed construction
feedback upper bound. The gesture sequence is allowed to finish before its sample
ends, so its elapsed duration measures how long the same input sequence takes.

The feedback upper bound includes Playwright dispatch, a complete 16-step stroke,
two animation frames and screenshot readback. I cannot verify physical
input-to-display latency with this headless setup. rAF timing also does not
independently measure GPU presentation. Trace and allocation profiles run
separately from the normal acceptance matrix because instrumentation adds cost.

## Diagnosis and change

In the initial traced local-village sample, the model averaged 1.19 ms per update
and presentation averaged 0.34 ms. Navigation built one field during nine seconds.
The paused case also had high frame cost while model ticks, route fields and
background work were idle. The running trace spent about 6.25 seconds in animation
frame callbacks during nine seconds of observation. The sampled CPU stacks placed
about two seconds under Flutter child reconciliation/layout and about one second
under game drawing. These are sampled inclusive stack costs and contain nested
work, so they must not be added as independent totals.

The HUD rebuilt the complete construction catalogue on its quarter-second refresh
and on pointer-driven updates. That recreated the tool widgets, text, thumbnails,
styles and callbacks while the selected tool, costs and available discoveries
were unchanged. The map also created and laid out four expansion-label
TextPainters on every render and submitted expansion areas outside the viewport.

The catalogue now retains one widget subtree and rebuilds when the selected tool,
free-building flag, loaded-art count or available discovery tools change. This
keeps its existing controls, order, prices and selection logic. Expansion labels
are cached by direction and width, with replaced painters disposed. The layer
disposes all four entries when removed. Expansion-area painting uses the existing
viewport bounds.

The application-code diff touches construction controls in `main.dart` and
expansion painting in `settlement_game.dart`. Replay and browser checks below
compare identities, accounting, fixed ticks, transport, history, saved outcomes
and native sprite scale.

## Matched normal-release results

Times are milliseconds. Each row uses matching fixture hashes, browser settings
and input sequences. Host variability limits attribution from a single row.

| Case | Running mean before → after | Running p95 before → after | Paused p95 before → after | Pan sequence before → after |
|---|---:|---:|---:|---:|
| Survival starter | 49.3 → 37.4 | 100.1 → 50.1 | 100.1 → 50.1 | 10,949 → 5,508 |
| Survival local villages | 56.9 → 51.0 | 133.3 → 100.0 | 133.3 → 66.6 | 11,229 → 7,173 |
| Survival regional towns | 45.4 → 41.0 | 100.1 → 66.8 | 133.3 → 66.6 | 9,446 → 5,655 |
| Creative starter | 43.3 → 42.7 | 100.0 → 66.7 | 116.6 → 50.1 | 10,819 → 5,995 |
| Creative local villages | 46.1 → 38.8 | 116.6 → 66.7 | 133.3 → 66.6 | 11,766 → 6,444 |
| Creative regional towns | 46.4 → 44.0 | 116.6 → 66.7 | 116.7 → 50.1 | 10,400 → 6,446 |

The full evidence includes p50/p99, long tasks, achieved simulation speed,
construction, interiors, switching, memory, saves and startup. The local Survival
sample advanced at approximately 0.66× before and 0.75× after, including normal
pause-button input overhead. The existing elapsed-time clamp means slow frames
reduce achieved simulation speed. This tranche retains that tick behaviour.

A second normal-release sequence ran after → before → after on the identical
local Survival fixture. Its running mean/p95 values were 53.2/116.6,
60.6/150.0 and 39.9/66.7 ms. Recorded one-minute host loads were 18.29, 15.95 and
15.24 respectively. Both after samples had lower p95 than the intervening before
sample. Achieved 1× rates were 0.70×, 0.59× and 0.86×. The subsequent requested
4× runs achieved 3.01×, 2.74× and 2.51×. Those short accelerated samples do not
establish a consistent 4× improvement.

## Simulation, storage and diagnostic overhead

The separate regional diagnostic baseline spent 89.7 ms in the active town,
57.0 ms in the background town, 9.1 ms in trade and 4.3 ms in regional scheduling
over nine wall seconds. Navigation made ten active-town queries and built two
fields. Every town's clock remains coherent on reload and in the authoritative
replays. Background-town simulation consumed about 0.6% of wall time in this case.

The initial local diagnostic measured JS dictionary packing plus the atomic
localStorage write at 5.4–29.8 ms per save, for about 141,000 exported characters.
That bridge timing excludes Dart snapshot construction and encoding. CPU stacks
also contain regional/colony encoding and its existing intermediate JSON
round-trips. They contribute periodic work while the paused run already reproduces
high frame cost. The first tranche targets the recurrent UI and paint allocations.

The initial running trace recorded seven minor collections totalling 94.1 ms
and one major collection of 35.8 ms. Sampled allocation probes later estimated
874 MB before and 423 MB after in the local case, and 906 MB before and 479 MB
after in the regional case, across the complete paused/1×/4× probe windows.
These are sampling estimates including short-lived objects. The runs execute
different frame counts, include diagnostic flushing, and experience different
contention, so the totals are not a controlled per-frame allocation reduction.
JS heap measurements exclude complete Wasm/native/GPU memory accounting.

Instrumentation changes the workload materially. The initial trace-only local
run averaged 75.1 ms at 1×, compared with 56.9 ms in the normal baseline. Later
simultaneous CPU/trace/allocation probes measured 49.0 → 73.5 ms for local running
frames and 52.0 → 84.6 ms for regional running frames. Their after measurements
are worse even though normal-release p95 improved. Shared-host variability and
profiling overhead limit those comparisons. Their raw results are retained.
One local before CPU recording has incomplete sampling-time coverage and is
excluded from CPU-stack comparisons. The earlier complete before CPU recording,
browser trace events, frame observations and allocation recordings are available.

## Reproduction commands

Use a new scratch directory for each comparison. These commands assume the SDK
and Playwright locations verified on this host. Set `TMPDIR` to a writable path.

```sh
export TMPDIR=/var/tmp/roag-round2-tools-tmp
settlement_sdk=/var/tmp/roag-goal09-tools/sdk/flutter/bin
export SETTLEMENT_FIXTURE_DIR=/absolute/path/to/performance-run
export LOCAL_VILLAGE_OUT="$SETTLEMENT_FIXTURE_DIR/villages"
export FERRY_OUT="$SETTLEMENT_FIXTURE_DIR/ferries"
export SETTLEMENT_REPLAY_OUT="$SETTLEMENT_FIXTURE_DIR/replay-before"
cd apps/settlement
"$settlement_sdk/flutter" pub get --enforce-lockfile
"$settlement_sdk/flutter" test --no-pub --concurrency=1 tool/local_village_fixture.dart tool/round2_ferries_fixture.dart tool/small_world_replay.dart
"$settlement_sdk/flutter" build web --release --base-href /roag/settlement/ --dart-define=SETTLEMENT_SUDO=false --no-web-resources-cdn --output "$SETTLEMENT_FIXTURE_DIR/before"
python3 -B tool/serve.py --port 37805 --base-path /roag/settlement/ --build-dir "$SETTLEMENT_FIXTURE_DIR/before"
```

Run the browser command from another shell with the same fixture-directory value.
Keep the pre-change build and checkpoints when editing the source.

```sh
export NODE_PATH=/var/tmp/roag-goal09-tools/node_modules
export SETTLEMENT_URL=http://127.0.0.1:37805/roag/settlement/
export SETTLEMENT_PERF_OUT="$SETTLEMENT_FIXTURE_DIR/browser-before"
SETTLEMENT_FIXTURE_DIR="$SETTLEMENT_FIXTURE_DIR/replay-before" node tool/small_world_browser.cjs \
  local-Survival regional-Survival starter-Survival \
  local-Creative regional-Creative starter-Creative
```

For diagnostic probes, add `SETTLEMENT_PROBE=1 SETTLEMENT_DIAGNOSTICS=trace
SETTLEMENT_ALLOCATIONS=1` and select `local-Survival regional-Survival`. The probe
measures paused, 1× and then 4×. For the additional same-page mode, paid/free
construction, narrow layout and capability-import checks, add
`SETTLEMENT_ACCEPTANCE=1` to a full `starter-Survival` run. Repeat the replay into
`replay-after`, build into `after`, and compare all checkpoint bytes and matching
normal browser cases. `SETTLEMENT_ACCEPTANCE_ONLY=1` runs the additional
interaction checks directly.

## Verification and retained evidence

The run directory is `/var/tmp/roag-settlement-perf.4EovdYYK`. It contains the
unchanged pre-change executable, source snapshots, both normal matrices, traces,
sampled allocation profiles, replay files, hashes and browser screenshots.
Copies of the two builds, measurements, authored checkpoints and screenshots are
also retained under
`/home/gongahkia/.codex/visualizations/2026/11/23/01a20645-3887-7703-9c47-4c0b31e61f46/roag-performance`.
[Machine-readable results and hashes](evidence/browser-performance.json).

The first clean release has SHA-256
`93dac2966a15fc714d2be02dba60eb156e354de1bf47662272d3cf06cb8fd134` for
`main.dart.js`, matching the existing packaged release at the start of this task.
The 18 continued checkpoints across nine scenarios match byte for byte, as do the
nine initial inputs and case metadata. They exercise fixed ticks, actual work,
money, live Undo/Redo, regional travel, in-flight ferries, save continuation and
legacy migration. Analysis and 41 focused checks passed before the updated build.

Final verification passed with the tested release bundle
`eda78466d70635a57033b28ed40511b4e0b6709d7e4fe98238a9caeb0595297c`.
The normal packaged build contains the same bytes.

| Verification | Outcome |
|---|---|
| `flutter analyze` | No issues |
| Focused tests including `tool/small_world_replay.dart` | 41 passed |
| `flutter test --no-pub --concurrency=2 --reporter expanded` | 388 passed |
| `dart format --output=none --set-exit-if-changed lib test tool` | 120 files, zero changes required |
| `node tool/storage_codec_test.cjs` | Nine checks passed, including quota failure and exact backup preservation |
| `python3 -B tool/assets.py --check` | 208 source crops, 29 actor bodies × four palettes, manifest and font verified |
| `python3 -B tool/audit_unused_sprites.py` | 227 bound crops, 6,850 unbound catalogue entries |
| Normal browser matrix | Six before and six after cases passed, including exact reload and settlement switching |
| Additional browser acceptance | Same-page Survival/Creative changes, paid/free cottages, tool selection, narrow views and capability import passed |
| `node tool/round2_ferries_browser.cjs Survival Creative` | Both modes passed construction/history, real manifests, decks, return, remote work and in-flight reload |
| `node tool/goal12_release_gate.cjs` | Fresh production context passed, with Sudo menu and API absent |
| Preservation | Six README hashes and both accepted sprite-selection hashes match the initial state |

The historical Lua/classic catalogue suites were not rerun for this Flutter UI
change. Their previously documented catalogue ownership assertion remains outside
this verification scope.

The harness bring-up exposed test assumptions that were corrected before
acceptance. Construction Undo is session-local across a reload, a regional fixture
could start inside a mandatory discovery, and a Playwright response body must be
read before navigating away. A menu assertion also needed to wait for its
asynchronous popup and accept the tooltip-expanded accessible name. Import
expectations now include the existing navigation-revision rebase. A supplemental
immediate resize/reload encountered Chromium `ERR_ABORTED`. The final mode-switch
check waits for resize frames and verifies the saved state. Exact reload is
covered by the six main cases and the two-mode ferry checks. The successful
comparison uses the corrected harness and explicitly records the discovery
choices.

The software-rendered game still averages roughly 37–51 ms per frame in the
normal 1× matrix. CanvasKit raster/composition, construction raster invalidation,
and synchronous save work remain measurable follow-up areas. Hardware-accelerated
rendering, Safari, Firefox, touch, physical display latency and the owner's exact
player save remain unverified.
