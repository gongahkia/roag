# Generated-world population benchmark · 23 November 2026

This extends the [small-world performance investigation](BROWSER_PERFORMANCE.md)
with actual resident populations of 50, 150, 300 and 600, plus a 1,000-resident
growth stress case. It tests the existing optimised release; no further gameplay
or rendering changes were made for this benchmark.

Later measured optimisation and the fully arrived 1,000-resident follow-up are in
[LARGE_WORLD_PERFORMANCE.md](LARGE_WORLD_PERFORMANCE.md). The original measurements
below remain historical evidence for the pre-optimisation bundle.

## Scope and controls

These are procedurally generated Plains worlds with authored settlements, not
randomised building layouts. All use seed 202, Creative mode, clear Summer weather,
a single founded regional town, zero local villages, four purchased adjoining
parcels, and a 72 × 62 map. East/east/south/south expansion uses the real parcel
generator. A connected lattice contains 1,762 road cells. Water and rock remain;
permitted vegetation is cleared through ordinary construction. Every resident has
a real cottage. Farms, workshops, parks and markets provide one service building
per five residents: 10, 30, 60, 120 and 200 respectively. Construction uses normal
session strokes, then reconciles actual resident objects. Special events and
visitors are disabled for repeatability. No Sudo commands, private saves, mock
resident counters or simulation shortcuts are used.

The first four fixtures are saved at simulation clock 200, in daylight. All their
residents have arrived. Respectively 11, 31, 60 and 120 residents have performed
work. The 1,000-resident fixture grows the verified 600-resident save with 400
additional cottages and 80 service buildings at the same clock. Its roster has
1,000 residents, with 600 arrived and 400 in the arrival queue. It is explicitly a
growth scenario, not evidence for a mature town with 1,000 arrived residents.
Attempts to prepare a fully matured 1,000-resident fixture were interrupted after
prolonged simulation preparation. Their incomplete outputs are excluded.

Adding residents also changes building density, cleared vegetation, job choices
and actor positions. This measures increasingly large settlements, rather than
isolating population as the only changing variable. All work is on one active
map; background regional towns and discovered village scaling are not exercised.
Survival was covered by the earlier two-mode small-world investigation; this
population sweep only exercises Creative's unrestricted authoring path.

## Runtime and method

The normal release is unchanged, with `main.dart.js` SHA-256
`eda78466d70635a57033b28ed40511b4e0b6709d7e4fe98238a9caeb0595297c`.
The loopback server uses `/roag/settlement/`. Tests use Chromium 155.0.8059.84,
CanvasKit with ANGLE/Vulkan SwiftShader, 1320 × 940, device scale 1 and the existing
4× integer sprite zoom. This is software rendering on the shared Linux host,
not a measurement of the owner's hardware browser. The T3 preview browser could
not automate the pause control (`Preview automation evaluate failed: Error:
Missing Ⅱ`) on repeated attempts; the existing CLI Playwright harness was used.

Each disposable browser context starts from an exact hashed fixture, then records
four seconds paused, nine seconds at requested 1×, and five seconds at requested
4×. The harness captures rAF intervals, long tasks, main-thread task/script time,
DOM layout and heap size. Achieved speed measures simulation clock advancement per
wall-clock second, including speed-control dispatch and pause. These are short
samples; rAF intervals do not independently measure GPU presentation. Normal
release samples contain no diagnostic model counters. Heap values are snapshots,
not retained-memory or leak measurements. Compilation, model tests and owned
browser samples run sequentially.

## Normal-release browser results

Values are run 1 / reverse-order repeat, in milliseconds except speed. These are
repeated measurements of the same release, not a before/after optimisation.
The first sweep runs 50, 150, 300, then 600; the repeat runs 600, 300, 150, then 50.
The fixture SHA-256 matches between both runs for every settled case.

| Arrived residents | 1× mean frame | 1× p95 frame | Achieved speed at requested 1× |
|---|---:|---:|---:|
| 50 | 72.4 / 61.4 | 150.0 / 116.7 | 0.51× / 0.64× |
| 150 | 64.7 / 58.9 | 133.4 / 116.7 | 0.57× / 0.62× |
| 300 | 87.7 / 61.5 | 183.3 / 116.7 | 0.38× / 0.57× |
| 600 | 57.2 / 99.5 | 166.7 / 266.6 | 0.52× / 0.33× |

| Arrived residents | Paused p95 frame | 4× p95 frame | Achieved speed at requested 4× |
|---|---:|---:|---:|
| 50 | 166.7 / 116.6 | 266.6 / 83.3 | 0.90× / 2.60× |
| 150 | 216.6 / 100.0 | 150.0 / 116.7 | 1.86× / 1.98× |
| 300 | 150.0 / 116.6 | 166.6 / 133.3 | 1.33× / 1.51× |
| 600 | 83.4 / 133.4 | 283.4 / 366.6 | 0.95× / 0.64× |

[Inference] The costly paused samples suggest rendering remains material. The
spread between repeats and variable host load limit attribution. These samples do not establish a
reliable resident capacity or a monotonic population/frame-time relationship.
At 600 residents, 1× main-thread task time consumed approximately 8.87 / 8.78
seconds of the approximately nine-second running windows (exact values are in
the evidence). The browser still advances the simulation, but below requested
real-time speed in every settled sample. Allocation/GC traces, route counters and
UI rebuild attribution were not collected in this normal-release sweep; this is
not a new root-cause profile.

### The 1,000-resident growth stress case is incomplete

Its completed paused sample averaged 83.0 ms per frame with 150.0 ms p95. Its
9.52-second 1× sample captured 30 frame intervals, averaging **304.4 ms**, with
**483.4 ms p95** and **2,266.6 ms p99/maximum**. Main-thread task time was 9.65
seconds and the sampled ending JS heap was 93.9 MB. CDP collection spans slightly
different boundaries from the page timer, so task time can exceed that timer.

The subsequent pause click exceeded its 20-second locator timeout at the
scroll-into-view step. The renderer remained CPU-busy; failure capture did not
complete, and the owned browser was terminated after roughly 90 seconds total.
No completed summary, achieved-speed value, final arrival count or 4× result is
available. I cannot verify manual pause behaviour or the stall's root cause from
this run. Treat it as a reproducible growth fixture with a failed automation run,
not as a completed mature 1,000-resident benchmark or a proven population ceiling.

## Save and deterministic continuation checks

The auxiliary Flutter test uses the real fixed-step model and actual save codec.
At each checkpoint, it compares saved/restored continuation byte for byte. The
settled cases compare 100 further 50 ms ticks; the growth case compares five,
because long maturation was not completed. All five checks passed. Exact paused
encode/decode round trips also passed during fixture creation. The 1,000-resident
checkpoint retains all 600 parent resident IDs and adds 400 new ones.

| Roster / arrived | Debug tick mean / p95, ms | Codec encode / decode, ms | Paused input, KiB |
|---|---:|---:|---:|
| 50 / 50 | 2.11 / 7.26 | 40.9 / 97.0 | 297.6 |
| 150 / 150 | 4.55 / 14.16 | 23.5 / 60.9 | 411.9 |
| 300 / 300 | 8.00 / 16.55 | 35.2 / 108.7 | 593.8 |
| 600 / 600 | 23.18 / 65.39 | 96.4 / 176.0 | 933.5 |
| 1000 / 600 | 66.69 / 197.25 | 65.8 / 179.2 | 1159.3 |

Codec timings follow the timed tick window (clock 210 for settled cases and
200.25 for growth); input size refers to the paused clock-200 fixture.

These are debug/JIT Flutter-test timings, not release-browser model timings.
The 1,000-resident row has only five tick samples and is especially sensitive to
first-tick planning. The other rows have 200 samples. Save encoding and decoding
are one observation per checkpoint, with no browser storage or file I/O included
in the codec stopwatch. These auxiliary results must not be used as browser
throughput or as an independently controlled population scaling curve.

## Reproduction and evidence

Use the pinned local Flutter SDK recorded in the handoff. From `apps/settlement`:

```sh
export GENERATED_BENCH_OUT=/var/tmp/roag-generated-population-benchmark
flutter test --no-pub --concurrency=1 --reporter expanded \
  tool/generated_world_benchmark.dart
```

The tool resumes complete cached cases. Use a new output directory to regenerate
from scratch. It writes synthetic public-safe fixture saves and browser-compatible
`cases.json`. Use that output directory as `SETTLEMENT_FIXTURE_DIR`. Serve the
packaged normal release with the repository's loopback `tool/serve.py`.
Then, with the existing local Playwright installation:

```sh
export SETTLEMENT_URL=http://127.0.0.1:37612/roag/settlement/
export SETTLEMENT_FIXTURE_DIR=$GENERATED_BENCH_OUT
export SETTLEMENT_PERF_OUT=/path/to/results
export SETTLEMENT_PROBE=1
node tool/small_world_browser.cjs \
  generated-50 generated-150 generated-300 generated-600
```

Run `generated-1000` separately with an external wall-clock timeout: its pause
interaction failed during this investigation. Its partial JSON files remain
useful even when no completed `summary.json` is written. Avoid concurrent model
preparation or browser test processes during timings.

Machine-readable measurements, hashes and limitations are in
[evidence/generated-world-benchmark.json](evidence/generated-world-benchmark.json).
Raw fixture saves, individual phase JSON, successful summaries, generation logs
and the failed 1,000-resident run are archived locally at
`/home/gongahkia/.codex/visualizations/2026/11/23/01a20645-3887-7703-9c47-4c0b31e61f46/roag-generated-benchmark`.

Verification completed: two fixture tests, all five continuation comparisons,
byte-identical regeneration of the growth checkpoint, `flutter analyze --no-pub`,
Dart formatting, Node syntax, matched release hashes across completed browser
runs, and the six preserved README hashes. The reverse sweep completed all four
cases with no browser errors asserted by the harness. The 1,000-resident browser
run failed as documented above. The earlier 388-test application suite was not
rerun for this benchmark-only follow-up. Everything remains local and uncommitted;
no private saves were used and no hosting decision changed.
