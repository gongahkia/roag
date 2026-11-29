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
to a tranche. Final CPU-renderer comparisons and diagnostic limits are recorded below.

| Stage | Case | Startup ms | Map p95 ms | Room p95 ms | Running room p95 ms |
|---|---|---:|---:|---:|---:|
| before | local-Creative | 5772 | 33.3 | 33.4 | 33.4 |
| before | regional-Creative | 5372 | 16.8 | 33.4 | 33.4 |
| water | local-Creative | 7966 | 49.9 | 66.6 | 66.7 |
| water | regional-Creative | 8342 | 50.0 | 83.3 | 83.4 |
| rooms | local-Creative | 6750 | 33.4 | 50.0 | 33.4 |
| rooms | regional-Creative | 6549 | 33.4 | 33.4 | 66.6 |

## Controlled CPU renderer diagnostics

Normal software-WebGL runs repeatedly crashed in Chromium, including the frozen
pre-Round-7 control. No matching core or kernel OOM record established a cause.
The shared preview also twice stopped producing frames. These failures remain
recorded; a general browser-performance or stability improvement is unverified.

The diagnostic harness can explicitly force CanvasKit CPU with
`SETTLEMENT_CPU_CANVAS=1`. This intercepts only test bootstrap configuration; the
packaged release retains its normal renderer. Macro comparisons keep the same
1320×940 viewport, fixtures, actions, CPU CanvasKit configuration and compositor.
UI-only retries additionally disable the GPU compositor and are labelled
separately. CPU-mode preparation exceeded the old 20-second readiness bound; it
was raised to 180 seconds without changing timed sampling windows. Unrelated
shared-host CPU jobs remain a confounder. Never compare these CPU results with
normal WebGL results as if only game code changed.

Three completed pairs include both play modes; Creative pairs alternate before/after order. Map p95 improves in the
local case but regresses in the regional case; room results are also mixed. There
is **no established overall FPS, memory or simulation-throughput gain**. The
local case has two discovered villages and two explored finds on one expanded
map; the regional case has two independently founded towns.

| CPU CanvasKit case | Startup ms before → after | Map p95 ms | Paused room p95 ms | Running room p95 ms | Achieved 1× speed |
|---|---:|---:|---:|---:|---:|
| local Survival | 51401 → 51298 | 100.0 → 100.0 | 100.0 → 116.7 | 100.1 → 116.7 | .568 → .588 |
| local Creative | 147384 → 79971 | 283.3 → 150.0 | 83.4 → 100.1 | 100.0 → 100.1 | .228 → .385 |
| regional Creative | 94442 → 81037 | 133.3 → 150.1 | 116.6 → 100.0 | 166.7 → 100.1 | .462 → .400 |

Raw summaries retain fixture/bundle hashes, pause/pan/drag/construction, storage,
asset loads, founded-town switching, map/interior frames and heap samples in
`/var/tmp/roag-round7-implementation/cpu-matched`. These are individual samples,
not repeated confidence intervals. The local Survival pair is in `cpu-retries`.
Regional Survival has only a completed before sample; its after readiness attempt
failed and no fourth matched pair is claimed. Startup includes future-terrain
preparation. Exact Flutter widget-build time and Dart save-encoding attribution
remain unmeasured; DOM/CDP metrics do not substitute for them.

One **after-only** regional Creative trace/profile/allocation capture completed;
the before diagnostic crashed, so matched allocation/GC claims are unavailable.
Across its sampled phases, 82.6% of CPU sample time was attributed to CanvasKit
Wasm, 12.0% to application JS and 5.4% to other/browser frames. [Inference] CPU
raster work dominates this forced-software environment; this does not establish
the bottleneck on the owner's hardware or identify one specific draw call.
In its 9.12-second running window, 119 model calls used 44.8 ms total: active town
25.7 ms, background town 19.1 ms; trade used 6.4 ms and scheduling 0.6 ms. Model
p95 was 1.201 ms and presentation p95 .301 ms. Two navigation fields used 28,800
bytes; six route searches expanded 98 nodes. Script time includes CanvasKit Wasm
and cannot be interpreted as simulation time.

Seventeen pack/write bridge samples had median 2.2 ms and maximum 3.7 ms. The
trace records 40 MinorGC events (260.9 ms) and three MajorGC events (90.9 ms), plus
182 Layout events (76.6 ms), 213 UpdateLayoutTree events (34.8 ms) and 188 Paint
events (21.3 ms) across its phases. Nested GC categories and background events
must not be summed. DOM layout is not a count of Flutter widget rebuilds; Flutter
UI/render work is included in sampled application/CanvasKit work. This capture
quantifies costs but does not prove an allocation, UI-rebuild or GC reduction.
Raw artifacts and the small derived diagnostic summary are retained in
`cpu-diagnostics/after` and `diagnostic-summary.json` under the artifact root.
