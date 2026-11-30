# Round 9 — regional inhabitants, camps and landmarks

All 72 crops recommended in ROUND_9_SPRITE_AUDIT.md were approved in chat and
integrated. The historical proposal remains unchanged; the accepted IDs are in
sprite-selections/round-09.json and every crop's runtime role is mapped in
sprite-selections/round-09-plan.json. Unselected catalogue entries are still not
an implementation backlog.

## What players get

- Fifteen regional resident bodies, with individual identities, palettes, jobs,
  needs and existing work poses. New player-created regions enable journey
  content. Existing worlds explicitly choose **Welcome regional communities**
  in the landscape menu; this adds one history entry without changing current
  residents or regenerating terrain. In Survival, a community's homeland or
  Common Stewardship plus its connected venue makes it eligible for subsequent
  arrivals. Creative welcomes all fifteen. These are authored cultures, not
  publisher-confirmed species or implied movement/immunity rules.
- Six vine fragments form native two-by-three screens near connected groves,
  reed gardens and wetland sanctuaries. Three pale winged visitors use the
  existing connected habitat, fair-season, observation and conservation rules.
  They are habitat fauna, not three new independently ticking populations.
- Eight canvas fragments form a three-by-three **open camp enclosure**, not a
  roof or a new shelter bonus. Camps and signs decorate suitable clear space
  near Inns and discovered caches. Eleven dining objects, two signs and three
  fixtures also become commissionable furnishings and appear in camp surveys.
- Fifteen column/tower fragments form five complete three-cell-high assemblies;
  nine masonry fragments form weathered ruin patterns. They appear beside
  existing ruins when the complete footprint is clear. Existing restoration,
  conservation, once-only rewards and history remain authoritative.
- Twenty-six new furnishing designs use 54 prop crops: enclosure, vine screen,
  five towers/columns, three masonry bands and sixteen individual objects. They
  use existing room ownership, supplies, actual productive work, placement,
  Undo/Redo and history. Carpenter makes the displays; Tailor makes the canvas
  enclosure. The existing cost is one Material, one Ware and twelve productive
  seconds per commission. No new main construction tool rows were added.
- **Survey landscape** on discoveries displays native assembled art and explains
  the existing interactions. Opening a survey does not change model or save data.

The fifteen home settings and venues are recorded per crop in the plan. This
tranche reuses Wetlands, Highlands, Deep forest, Sunlands, Tidal isles, Salt coast,
Emberlands, Caverns and Tundra. It adds no new terrain preset. Bodies do not force
jobs. Complete prop footprints avoid roads, buildings, scenery, unbuildable land,
map edges and other assemblies, including the empty canvas centre. Dressing is
nonblocking presentation and disappears when construction conflicts with it.
Procedural placement uses seed/identity hashes without consuming simulation RNG.

## Preservation and rendering

The 57 new props retain their native 12×12 source dimensions. Existing room/survey
pixel enlargement does not change field sprite scale. Fifteen resident families
append to the actor atlas, leaving all old indices and the complete old pixel
prefix intact. All 1,094 old crop manifest records compare unchanged. The actor
atlas grows from 416×5,252 to 416×6,032: 1,297,920 additional RGBA pixel bytes
(about 1.24 MiB), not a measurement of process or GPU memory.

The optional save field journeyVersion accepts integer 1 only; absence preserves
old behavior. Old enum members remain in their original order. Existing saves
are not silently opted in. The newly available room commissions remain optional.

World dressing is spatially indexed once per immutable landscape. A single
cached Picture retains its visible sprite drawing commands until the landscape
or camera bounds change. Old Pictures are disposed on replacement, content disablement or
component removal. No whole-map raster is introduced. Stationary views do not
repeat prop-grid queries or allocate sprite positions each frame. Profiling
reports lifeLayoutBuilds, lifeViewportBuilds, lifeQueryChecks and lifeVisibleProps.
An attempted drawAtlas variant differed at eight enclosure edge pixels in one
view; it was rejected. Cached drawing commands preserve all three complete
reference screenshots pixel-for-pixel at native 4×, zoomed-out 2× and panned 2×.

## Verification

The retained raw evidence is under /var/tmp/roag-round9; the durable summary is
in evidence/round-09-content.json. Scripts use disposable authored worlds and
isolated browser contexts, never a private saved game.

- Full app suite: 590 tests pass, including strict version decoding, deterministic
  arrival eligibility, old identities, habitat gating, pure/collision-safe world
  assembly, and real furnishing work/accounting/continuation in both modes.
  Relevant legacy atlas count assertions were extended for the appended bodies;
  no mechanic expectations were weakened. An initial stale atlas count failed
  before correction. Analysis and scoped formatting pass. Repository-wide
  formatting still flags the previously documented unrelated
  test/overhead_cache_test.dart indentation, which remains untouched.
- All 27 complete legacy maximum-map replay checkpoints are byte-identical to
  the frozen baseline. Both-mode new-content continuation also encodes exactly
  after reload and matched fixed-step updates. Nine storage codec checks pass.
- Release browser flows cover Survival and Creative: all fifteen bodies in an
  authored visual lineup, three pure surveys, real completion of four pending
  commissions, placement of four native assemblies, room Undo/Redo, exact reload
  and no page errors. The work probe starts from work progress zero and
  completes all four through normal simulation. The browser resumes a saved
  near-completion state after three have finished; it does not prove a fresh
  human opening route. The visual lineup explicitly assigns bodies for coverage
  and is not evidence of natural arrival frequency.
- An old-world browser check explicitly opts in, preserves all 24 identity
  tuples, retains a stable layout cache and reloads exactly. The render probe
  compares paused identical inputs and verifies stationary viewport cache reuse.
  All three survey dialogs also pass at 800×640 and 390×844, with visible actions,
  unchanged saves and no page errors; screenshots were visually inspected.

T3 could not produce the requested game-readiness/screenshot frames during this
pass ("Round 9 game readiness timed out" and "browser is not producing screenshot
frames"); the test tab subsequently disappeared. Isolated local Chromium is the
fallback. There is no new visible-T3, physical-laptop or low-memory acceptance
claim. Temporary QA bootstrap, owner-house targeting and dropdown selector
failures were corrected in the harness; their failed logs are retained.

## Reproduction

Use the SDK and TMPDIR in LOCAL_CODEX_HANDOFF.md. From apps/settlement:

```sh
flutter test --no-pub --concurrency=2 --reporter expanded
flutter analyze
ROUND9_OUT=/var/tmp/roag-round9 flutter test --no-pub tool/round9_fixtures.dart
ROUND9_OUT=/var/tmp/roag-round9 flutter test --no-pub tool/round9_work_probe.dart
```

Serve frozen and candidate release directories on separate loopback ports with
existing tool/serve.py. The browser harness needs disposable qa/{mode}-ready.html
bootstraps (generated by tool/round9_prepare_browser.py), which load
save_codec.js then platform.js, import the work probe's
{mode}-ready.json through settlementPlatform.save and redirect to
/roag/settlement/?profile=1. These QA pages must be excluded from the normal build.
Prepare QA with an explicit disposable build and fixture directory; --legacy
accepts an optional authored old-world snapshot for the opt-in check. From the
repository root, with the existing Playwright NODE_PATH:

```sh
python3 -B apps/settlement/tool/round9_prepare_browser.py --build apps/settlement/build/round9-cached --fixtures /var/tmp/roag-round9 --legacy apps/settlement/build/round9-content/qa/legacy.json
SETTLEMENT_URL=http://127.0.0.1:37644/roag/settlement/ node apps/settlement/tool/round9_browser.cjs
SETTLEMENT_URL=http://127.0.0.1:37644/roag/settlement/ node apps/settlement/tool/round9_legacy_browser.cjs
SETTLEMENT_URL='http://127.0.0.1:37644/roag/settlement/?profile=1' node apps/settlement/tool/round9_render_probe.cjs
python3 -B apps/settlement/tool/round9_render_pixels.py /var/tmp/roag-round9
```

The render probe defaults its scalar reference to port 37642; override
ROUND9_SCALAR_URL when necessary. opening_profile_browser.cjs supports explicit
input directories, build order, speeds, zoom and camera pan so both builds receive
matched inputs. Its result records startup readiness, cache counters, rAF frame
delivery, model/presentation/component timings, saves, DOM mutations, long tasks,
CDP durations and JS heap. Heap decreases are not GC attribution. Shared-host
headless/software-rendered measurements cannot establish physical GPU smoothness,
whole-process/GPU/worker memory or battery cost.

## Matched browser measurements

All twelve valid samples, including slow runs, are retained in the evidence JSON.
Each pair used the same saved input, viewport and 4× speed; reverse order is a
separate run, not an average. Frame values below are rAF interval p95 in ms.

| Comparison | Forward control → candidate | Reverse control → candidate |
| --- | --- | --- |
| Legacy maximum town, pre-R9 → unbatched R9 | 200.0 → 66.7 | 50.0 → 66.7 |
| Same R9 build, new presentation disabled → enabled | 33.3 → 83.3 | 50.0 → 33.4 |
| New presentation, scalar draws → cached Picture | 33.3 → 33.3 | 33.3 → 33.3 |

The legacy input is one 120×110 town with 628 residents and six discovered local
villages, not six separately founded towns. Its journey flag is absent, making
it a legacy compatibility guard. The new-content input is one expanded 56×30 town
with 54 residents and one discovered local village; toggle tests retain identical
resident kinds/identities. The final rendering pair shows fifteen visible new
props at 2× zoom with ten right-pan steps. It is not an organic growth benchmark.

In the final forward run, examined prop-grid entries increased by 8,310 during
the scalar sample and by zero during the cached sample; reverse values are
recorded in the evidence. Cached viewport recordings stayed at thirteen (startup
plus camera moves), with one layout build, throughout each ten-second sample.
Game paint means were 1.499 → 1.506 ms forward and 1.505 → 1.520 ms reverse;
Flutter raster means were 13.022 → 13.303 and 13.440 → 13.714 ms. These results
verify removed repeated Dart setup work and pixel preservation; they **do not
establish a frame-rate or total rendering-time improvement**. Cold readiness,
simulation, saves, navigation, UI mutations, JS heap and CDP totals are included
without treating startup or heap changes as isolated causal evidence. No new
background-town workload was added by this content tranche.

The fresh audit reports 856 bound source crops, eight exact matches, 59 silhouette
matches and 6,192 unbound canonical records. Accepted selections across Rounds
1–9 total 790, all bound. Source crop counts are not counts of independently
simulated entities, buildings or mechanics.
