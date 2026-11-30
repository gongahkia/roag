# Viewport, save-worker and founded-town optimization — 30 November 2026

All four authorized areas are implemented. Direct terrain drawing, shared spatial
queries, worker autosave packing and reusable building queries preserve the
verified authoritative outcomes. Overall multi-town simulation CPU improvement
is **not established** by these measurements; query cost is lower, but complete
model timings vary and include regressions.

## Implementation

- **Terrain:** remove the permanent whole-map raster. Native patches are created
  only for requested view areas and feed the existing bounded screen-resolution
  cache directly. Parcel reveals sample patch tiles and prepare a one-tile margin
  above the view so rising tiles have native source pixels. Patch validation stamps
  include the current world epoch and connectivity revision; stamps retain no
  previous landscape objects. Visible dependency comparisons still account for
  remote connectivity/ocean changes. This uses visible-only validation, not an
  edit-propagated dirty graph. The 16 MiB patch and 32 MiB viewport pixel budgets
  remain. An over-budget map still uses the original cell drawing fallback.
- **Visibility:** one lazy actor grid per update supplies presentation, speech
  and rendering. An immutable object grid supplies visible buildings and animal
  habitats. Queries preserve original insertion order before depth sorting,
  including coincident actors, departures and negative coordinates. Indexing
  actors still requires one full pass; repeated consumer scans are reduced.
- **Saves:** automatic checkpoints retain complete snapshot validation, then send
  immutable text to a packing worker. One active job and one latest pending job
  bound the queue. A newer synchronous save or Sudo entry invalidates older jobs;
  only the current generation may commit. Writes remain atomic single-key
  localStorage operations. Explicit/migration/blur saves stay synchronous. Worker
  denial, network/runtime/message errors or a ten-second timeout use the original
  packing path. Quota failure retains the previous stored save. The codec is
  shared by worker and synchronous code and retains the existing format.
- **Founded towns:** cache immutable lists of workplaces, venues and buildings by
  kind, and combine two per-tick resident-state scans into one. All towns retain
  the original fixed tick, ordering, movement, hazards, earnings and trade rules.
  No approximation, skipped background ticks or parallel simulation is added.

## Measurements

Control source is `8fd4e519`, normal release `47f98a7f…`; measured candidate is
`a05f385d…`. Both use Flutter 3.50.0, Sudo disabled, local assets and normal browser
bootstrap. Headless Chromium provides diagnostic timings, not laptop FPS.

The same maximum-map 628-person input was tested in Survival and Creative, paused
at both zoom limits, running at 4×, and through a real final parcel purchase.
Fourteen additional camera positions pan across expanded terrain and back.

| Rendering work | Control | Optimized |
| --- | ---: | ---: |
| Settled close-view native patches | 56 | 6 |
| Retained patch pixel storage in that close view | 7,603,200 bytes | 884,736 bytes |
| Permanent whole-map pixel storage | 7,736,256 bytes | 0 |
| Cumulative terrain bake on the 14-view route | 579.0 ms | 366.4 / 625.8 ms |
| Final-purchase terrain bake, sampled total | 353.6 ms | 78.9 / 182.6 ms |

The two after values are the initial candidate and final reveal-guard release,
respectively. The final camera-route time regresses, so no consistent panning CPU
gain is established. The optimized reduced-motion purchase window has two partial builds; the control has one whole
composition. These totals describe that route, not a guaranteed cost for every
parcel. Hidden patch work is deferred until viewed. After the camera route,
patch pixels were 7,603,200 versus 5,465,088 bytes; both viewport caches retained
2,462,720 bytes. Native pixel figures exclude GPU/allocator overhead and do not
measure total process RAM. Individual cold timings and all component counters
are retained in the evidence; render timings have one control and two after runs per scenario. Normal-motion
expansion also passes on the final release with an identical complete purchase save.

Real-worker measurements use the shipped storage scripts with prepared complete
JSON input, five repetitions each. They exclude Dart snapshot/validation work:

| Storage case | Synchronous main task | Worker submission | Later main commit | Worker completion latency |
| --- | ---: | ---: | ---: | ---: |
| Dense maximum, 628 residents | 9.9 ms | 0.5 ms | 2.6 ms | 11.9 ms |
| Six maximum towns, 896 residents | 37.2 ms | 1.5 ms | 12.8 ms | 49.5 ms |

Values are medians. Moving packing reduces blocking in the submission task, but
storage still blocks the main thread and total completion latency increases.
The persistent worker adds its own heap; no total-RAM or GC improvement is
claimed. Actual running-game samples confirm four worker submissions and four
successful commits with no fallback. Synchronous explicit-save costs remain.

The founded-town fixture uses real founding and parcel-unlock operations:
three or six distinct towns, **each 120×110**, with the dense capital in the
background. Cases contain 738/896 resident records, 682/840 in background towns,
including ordinary pending arrivals. Population counters are not substituted.
The capital starts from the existing authored 600-resident generated-terrain
fixture; subsequent villages and four cottages per new town create the others.

A paired query microbenchmark over six towns, 100 passes across all building
kinds, preserves the same checksum. Median batch cost falls **57.23→1.37 ms**
across five alternating repetitions. This is a building-query benchmark, not
the cost of a simulation tick.

Complete-model verification repeats are less consistent:

| Case | Control repeat, mean tick | Optimized repeat, mean tick |
| --- | ---: | ---: |
| Three towns, Survival | 2.21 ms | 3.25 ms |
| Three towns, Creative | 2.47 ms | 2.91 ms |
| Six towns, Survival | 2.70 ms | 2.49 ms |
| Six towns, Creative | 2.20 ms | 2.51 ms |

Earlier control/optimized runs ranged roughly 4–8 ms, with concurrent host load
and swapping. All completed runs, including neutral/regressing results, are
retained. No consistent whole-model CPU improvement is demonstrated. Heavy
multi-town freight and fully populated towns at every regional site were not
benchmarked; existing freight/accounting regressions still pass.

## Verification and limitations

- **573 application tests** pass; final analysis and formatting checks are clean.
- **47 complete authoritative checkpoints** match byte for byte: 20 across
  three/six-town Survival/Creative cases and 27 previous sparse/dense single-town
  controls. The multi-town comparison was repeated; save/resume also matches.
- **18 exact RGBA screenshot pairs** match: four Survival/Creative zoom views and
  fourteen camera-route views. The complete final-purchase save is byte-identical.
- Native atlas tests cover lazy off-screen edits, revisit/Undo, negative partial
  patches, seasons, closures and remote sea-channel changes. Spatial tests cover
  exact query boundaries/order; building-index tests cover types, immutability,
  edits/Undo and unchanged save bytes.
- **Nine codec checks and ten worker unit checks** pass. Twenty real-browser
  packing measurements also verify newer explicit saves supersede older worker
  results and a blocked worker script falls back successfully, for both inputs.
- Normal Sudo-disabled release build passes; shipped storage scripts match the
  sources. No README files, sprites, gameplay rules or private saves changed.

T3 preview was attempted before headless sampling. It repeatedly reported no
visible client and delivered zero animation callbacks despite document focus.
An initial fixture reload was superseded by the disposable game's save-on-exit;
subsequent fixture installation used an inert document. That preview did not
finish loading the maximum fixture, so no live T3 timing or maximum-fixture
visual-verification claim is made. Its inspection tab was closed. All reported
browser comparisons use isolated headless contexts with authored inputs.

Early checks caught an untyped nested `List.unmodifiable` conversion. A typed
constructor and complete rebuild corrected it; a stale pre-fix release had timed
out after 120 seconds. The final browser checks pass. A worker probe initially
assumed Dart JSON numeric spelling survived JavaScript normalization; the
complete-state comparator was corrected, while exact packed-byte regression
checks remain. An interrupted benchmark repetition was rerun to completion.

## Artifacts and reproduction

Sanitized measurements and checkpoint/pixel digests:
[evidence/viewport-worker-towns.json](evidence/viewport-worker-towns.json).
Implementation commits: `40d4dab4`, `e6d73e84`, `fbc5a0fd`; camera verification:
`1e94c44b`; reveal-edge follow-up: `434183b0`. Measured candidate SHA-256:
`a05f385db844b95cf05c734e9ed4dbc76cc6fe37d49dcb276cb37a7e4964b77e`.
Final release after the reveal-edge guard:
`7706404ace95afed2374a0e22bdeb654f9d81631034b4ca136628c0486150e9a`.
Frozen directories are `build/overhead-next-control`, `build/overhead-next` and
`build/overhead-next-final`; the normal local copy is `build/site/settlement`.
Earlier builds remain intact. No push or deployment occurred.

From `apps/settlement`, with the pinned SDK and
`TMPDIR=/var/tmp/roag-round2-tools-tmp`:

```sh
REGIONAL_PROBE_OUT=/var/tmp/roag-overhead-next REGIONAL_PROBE_PHASE=before \
flutter test tool/regional_overhead_probe.dart
REGIONAL_PROBE_OUT=/var/tmp/roag-overhead-next REGIONAL_PROBE_PHASE=after \
flutter test tool/regional_overhead_probe.dart
REGIONAL_PROBE_OUT=/var/tmp/roag-overhead-next flutter test tool/town_query_probe.dart
node tool/storage_codec_test.cjs
node tool/async_save_test.cjs
```

Freeze the `before` checkpoints on control source before changing code; the
builder requires the existing `/var/tmp/roag-expanded-profile/dense-max.json`.
The `after` phase compares every complete checkpoint to those originals. Use
`tool/max_map_replay.dart` with its existing reference/output variables for the
27 previous controls. Serve frozen control/candidate/final releases at
37616/37617/37618, then run
`tool/max_map_browser.cjs`, `tool/chunk_pan_browser.cjs` and
`tool/save_worker_browser.cjs` with their fixture/output arguments and existing
`NODE_PATH=/var/tmp/roag-goal09-tools/node_modules`. Override
`MAX_MAP_PORTS`/`PAN_PORTS`; use `MAX_MAP_ACTION=expand` and
`MAX_MAP_MOTION=normal` for the animated purchase. Raw synthetic inputs and
screenshots remain under `/var/tmp/roag-overhead-next*`, outside Git.
