# Round 10 — timber districts, webbed ruins and waterside workshops

The owner approved all sixty recommended crops after the selection pass. Their
native source bindings are recorded in round-10.json; the per-crop runtime casting
is in sprite-selections/round-10-plan.json. The earlier proposal is design history.
Unselected catalogue entries remain outside the approved scope.

## Content and preservation

Nine small facade glyphs become regional overview markers for founded Wetland
and Highland towns and appear in raised district surveys. They are not enlarged
into full-size field houses. Eleven doorway, panel and board tiles support
procedural native frontages near discovered local villages and commissioned
room finishes. Each frontage tries at most four nearby positions, placing one
only if its complete footprint is clear. It does not create a household, service,
roof, land entitlement or shelter bonus.

Ten skeletal fragments, five web pieces, three hatches and two ground studies
support existing ruin exploration and room restoration themes. Web screens dress
Cavern ruins. Bone/hatch displays appear near existing ruins when space permits.
Closed hatches are non-traversable artwork, not new travel entrances. Bone species,
spider populations and hazards are not inferred from the pictures. Existing ruin
restoration, conservation, history and once-only rewards remain authoritative.

Eight chain/rope pieces, six vessel/fitting shapes, four benches/worktops and two
round vessels support waterside workshop courtyards. Connected ferry landings and
cargo wharves get bounded native chain/worktop displays where their complete
footprints are clear. Chains do not create bridges or increase freight.

There are 43 new furnishing designs using 51 new crops: doorway/wall/floor
finishes, bone studies, closed hatches, a joined three-by-three web screen,
three-cell horizontal/vertical linked spans and workshop displays. Carpenter work
uses existing ownership, one Material, one Ware, twelve productive seconds,
placement, Undo/Redo, accounting and histories. Existing catalogue progression is
unchanged; the main construction sidebar gains no new tool rows. Survey working
district on discoveries shows the new details and explains their use.

All source crops stay 12×12. Regional markers use the existing overview/UI pixel
scale; field fragments retain native world scale. All 1,211 previous manifest
source records and actor atlas bytes remain unchanged. There are no new resident
bodies, save schema fields, independent ticking populations or terrain presets.
Existing journeyVersion 1 worlds receive the presentation on refresh; older
worlds can use the existing Welcome regional communities action. Current resident
identities and concrete terrain are not rerolled.

District placement hashes existing identities, consumes no simulation RNG, avoids
roads/buildings/scenery/unbuildable land/map edges, and reserves whole assembled
footprints. Construction can occupy decorative land normally; conflicting
assemblies disappear. The existing per-world spatial index and visible Picture
cache carry the new props. There is no new per-frame district scan or whole-map
raster. Profile counters include lifeDistrictVisibleProps to distinguish actual
new content from legacy scenes.

## Verification and performance evidence

All 595 app tests pass with runner exit 0 on the final source, with clean
analysis, scoped formatting, deterministic assets and nine storage codec checks.
Twenty-seven complete legacy maximum-map replay checkpoints match the frozen
pre-content control byte-for-byte. All eighteen non-timing native model/navigation
records match; three complete legacy viewport images are pixel-identical at both
zooms and after panning. The initial unmasked comparison differed in wall-time
speech bubbles; both final reference views suppress them through the same menu.

Survival and Creative release E2Es complete four actual supplied Carpenter
commissions, place native assemblies, select and request a new finish through
the catalogue, exercise Undo/Redo and reload exact saves. The bench pixels change
on Undo and match exactly on Redo in both modes. Separate release checks cover
native Wetlands/Highlands regional markers and all three surveys at 800×640 and
390×844. Authored fixtures establish coverage and determinism, not organic growth
or human pacing. No private player browser storage is used.

The final Sudo-disabled compiled bundle is
`4f7a70117bd6a12eb5a8e602665e6031b2434dde4474b548eb9ebcc2ec5dcbeb`, frozen
in `build/round10-release` and byte-identical to `build/round10-optimized`. It is
9,354 JS bytes larger than the pre-content control. The prop atlas grows from
512×306 to 512×334: 1,887 additional compressed file bytes and 57,344 RGBA pixel
bytes (56 KiB). These are asset payload sizes, not process/GPU RAM. The actor
atlas and all 1,211 prior manifest frame records remain byte-exact.

## Measured optimization decision

material_ui's closed DropdownButton used an IndexedStack containing every
furnishing label. The final selector reuses immutable menu items and mounts only
the selected label when closed, with bounded width and ellipsis. All choices
remain available; a widget test opens, scrolls, selects and commissions a new
finish. This bounds hidden-label layout work. Its direct A/B trial did not
establish a general steady FPS improvement.

A separate experiment wrapped static room art and the editor grid in repaint
boundaries with complexity hints. Editor raster time was essentially unchanged
in the isolated trial (21.46→21.59 ms); room means were slower in both baseline
run orders. That experiment was removed. The final release retains the smaller
closed-selector fix and the existing world Picture/spatial caches. No manually
retained room image or extra simulation clock was introduced. Rejected trial
bundle `8a56ae44…`, reverse-order runs and rollback comparisons remain in the
[retained evidence](evidence/round-10-content.json).

## Final matched browser samples

The frozen control is `f5ba4fd5…`. Samples use isolated Chromium/SwiftShader,
1280×800, DPR 1, two seconds of presentation warm-up and ten timed seconds. Both
models start from the same paused snapshot and enable speed at the sample
boundary, so simulation/navigation caches start cold. Earlier running warm-cache
samples are distinct and retained. Lower frame p95 is better; mean FPS comes
from rAF intervals, not guaranteed physical display presentation. Viewports match
within each pair; camera zoom/focus differs between scenarios.

| Scenario | Before p95 ms | Final p95 ms | Before mean FPS | Final mean FPS |
| --- | ---: | ---: | ---: | ---: |
| Four local villages, paused | 16.8 | 33.4 | 58.2 | 51.8 |
| Four local villages, 4× | 16.8 | 16.8 | 56.5 | 58.5 |
| Second founded town, 4× | 16.8 | 16.8 | 58.1 | 58.9 |
| Generated 120×110, 4× | 16.8 | 16.8 | 58.8 | 55.8 |
| 628 residents / 120×110, 1× | 16.8 | 33.3 | 56.2 | 54.2 |
| 628 residents / 120×110, 4× | 33.4 | 33.4 | 48.4 | 45.4 |
| Visible new districts, 4× | 16.8 | 16.8 | 59.1 | 58.7 |

The legacy maximum inputs preserve their old journey opt-in state. Separate
maximum inputs enable districts without clearing terrain or changing population:
50 new pieces across the generated map and 30 across the dense map. The camera
focuses through an existing discovery button at native zoom 2. Candidate samples
assert that new pieces are visible, and stationary samples add no layout builds,
viewport recordings or prop-grid queries during the timed window.

| Scenario | Before p95 ms | Final p95 ms | Before mean FPS | Final mean FPS |
| --- | ---: | ---: | ---: | ---: |
| Enabled districts, generated max, 4× | 33.4 | 33.3 | 53.0 | 52.6 |
| Enabled districts, 628 residents, paused | 50.1 | 33.3 | 27.3 | 53.6 |
| Enabled districts, 628 residents, 4× | 183.4 | 100.0 | 11.4 | 15.1 |

Final UI comparisons are retained separately:

| Scenario | Before p95 ms | Final p95 ms | Before mean FPS | Final mean FPS |
| --- | ---: | ---: | ---: | ---: |
| Landscape menu | 33.3 | 16.8 | 55.3 | 57.2 |
| Native room | 33.4 | 33.4 | 48.4 | 49.4 |
| Furnishing editor | 33.4 | 33.4 | 39.6 | 39.3 |
| Open catalogue | 49.9 | 50.0 | 30.3 | 28.6 |

These figures do not establish universally equal or faster rendering. Before
removing the room layer experiment, its reverse-order measurements also retained
slower room/editor means. Earlier final-binary runs include regressions: the
maximum-map 1× pair had mean FPS 42.5→34.1, while the 4× pair was 26.6→26.5.
A/A runs of the exact baseline binary gave p95 33.4, 33.4, 49.9 and 33.4 ms.
Host variance is substantial; no runs are discarded merely because they are slow.

Six qualified visible-T3 content-only samples compare four local villages, a
second separately founded town with background workers and generated maximum
land at 4×: frame p95 16.7→16.8, 16.7→16.8 and 16.7→16.7 ms. T3 reports visible
before/after, with no focus/hidden events, at 713×674. The later dense test lost
visibility and is excluded. The final selector release is checked in isolated
Chromium, not a new qualified final-UI foreground or physical-GPU sample.

## Allocation, saves and simulation

Fresh-browser CDP allocation samples include objects collected by GC; older
surviving-object-only diagnostics are explicitly marked. Sampling interval is
32 KiB, so totals are weighted estimates. Trace root GC is clipped to the sample
window and main renderer GC is distinguished from other threads. Linux process
PSS includes active profiling instrumentation and is separate from JS heap, asset
pixel payload and GPU/worker memory. Final-binary allocation pairs are:

| 4× scenario | Sampled MiB / 10 s, before→final | Main GC ms, before→final | Browser PSS MiB, before→final |
| --- | ---: | ---: | ---: |
| Two founded towns | 312.4→340.5 | 27.40→24.30 | 731.2→733.3 |
| 628 residents / maximum map | 1561.9→1551.5 | 106.98→105.52 | 801.8→804.7 |

The two-town runs advance 38.65→39.65 simulated seconds and the dense runs
37.85→36.25 seconds. Allocation, callback counts and advanced model time all need
consideration; no RAM, allocation or GC improvement is claimed. Other retained
stages include larger dense PSS increases. Short PSS windows do not prove the
absence of a leak. GPU and worker memory are not individually attributed.

An actual final parcel purchase reaches 120×110 with 628 residents in both final
binaries. Its frame p95 is 50.0→50.0 ms and explicit save timing 56.2→45.5 ms in
that pair; this is not a general save-speed claim. Model, navigation, HUD rebuild,
render, save, background-town and regional scheduling counters are retained for
every sample. Native model timings include a generated-world regression on the
first run followed by a near-baseline repeat; exact work counts match, without a
causal simulation speedup claim.

## Host contention qualification

**Content functionality is verified; performance equivalence remains unverified.**
Several paired runs regress. The final enabled dense 4× pair reports 183.4→100.0 ms
p95, while the earlier room-layer-trial comparison of the same control/input/view
was 33.4→33.4 ms. The final panning pair later reaches 283.3→316.7 ms. These are
retained, not replaced with the faster measurements.

A subsequent instrumented repeat captures Linux pressure stall information (PSI)
around each timed window. The enabled dense pair is 333.4→150.0 ms p95 while
global full-memory stalls are 2.50%→1.21% of the window and full-I/O stalls
2.02%→0.38%. CPU waiting time also differs. It advances only 14.75→26.05 simulated
seconds rather than the ideal forty, so those runs do not perform equal model
work. The host has roughly 8–9 GiB in swap during the samples. A post-stress
snapshot is separately labelled, rather than being used as evidence of the
preceding exact window.

The instrumented maximum-map 1× repeat is 66.7→50.1 ms p95, and the native room
repeat is 50.0→50.0 ms. PSI is global: it does not identify which application
caused the pressure or prove that all slowdown is external to the game. [Inference]
Host contention contributes to the variability. A reliable worst-case frame-rate
or regression conclusion needs a controlled host window and physical rendering
backend; it is not established by the current shared-host stress measurements.
The final code retains the bounded selector layout improvement and removes the
unhelpful room layer experiment, without changing simulation fidelity or outcomes.

## Reproduction and limits

Use the pinned Flutter 3.50.0 / Dart 3.14.x toolchain. Release flags remain
`--release --base-href /roag/settlement/ --dart-define=SETTLEMENT_SUDO=false
--no-web-resources-cdn`. Freeze the control before generating candidate assets.
From `apps/settlement`:

```sh
flutter test
flutter analyze
python3 -B tool/assets.py --check
node tool/storage_codec_test.cjs
ROUND10_OUT=/var/tmp/roag-round10-verify flutter test tool/round10_fixtures.dart
ROUND10_OUT=/var/tmp/roag-round10-verify flutter test tool/round10_work_probe.dart
ROUND10_OUT=/var/tmp/roag-round10-max EXPANDED_PROFILE_OUT=/var/tmp/roag-expanded-profile flutter test tool/round10_map_fixture.dart
EXPANDED_PROFILE_OUT=/var/tmp/roag-expanded-profile MAX_REPLAY_OUT=/var/tmp/roag-round10-replay MAX_REPLAY_REFERENCE=/var/tmp/roag-round10-content/before flutter test tool/max_map_replay.dart
```

Playwright/Chromium tools use synthetic snapshots in isolated contexts.
`round10_browser.cjs` uses `ROUND10_OUT` and `SETTLEMENT_URL` plus QA bootstraps
that load codec/platform, store the authored snapshot and navigate to the game.
Live-page imports followed by reload can be overwritten by beforeunload saves.
`round10_overview_browser.cjs` checks native maps. `round9_mobile_browser.cjs`
accepts `SURVEY_BUTTON='Survey working district'`.

`round10_profile_matrix.cjs` reuses the existing release profiler. Set
`ROUND10_INPUTS`, `ROUND10_CONTROL_URL`, `ROUND10_CANDIDATE_URL`, `ROUND10_OUT`
and `OPENING_PAUSED_START=1`. Phases include matrix, reverse, pan, UI, allocation,
final and district. The district phase reads the exported native focus metadata
and verifies visible new art. Use a fresh output directory per frozen pair;
completed pairs are retained when resuming. `ROUND10_BUILD_ORDER=candidate,control`
reverses the order. `COMPONENT_CASE=expand` with `component_profile_browser.cjs`
measures the actual last-parcel action.

Raw evidence remains `/var/tmp/roag-round10-content`; durable metrics, hashes,
work/replay/pixel results and stage attribution are in
[evidence/round-10-content.json](evidence/round-10-content.json). Older candidate
label revisions without per-row binary attribution are historical evidence,
not final-binary acceptance. Interrupted, provisional and hidden T3 samples are
retained without being promoted to foreground results.

Harness failures are recorded: wrong Flutter working directories, initial missing
imports and export ordering, interrupted servers, an oversized T3 result, speech
bubble pixel differences and a popup not closed by Escape. The first enabled
maximum harness requested zoom 1, which the game clamps to 2; the visibility
assertion rejected its off-target dense view. Corrected native focus runs pass.
An existing unrelated formatting issue in overhead_cache_test.dart is preserved.

No physical-GPU, low-memory-device, Firefox/Safari, sustained private-save or
human pacing acceptance is claimed. No README, private save, source sprite
original, Sudo behavior or local-only hosting policy is changed. There is no
push or public deployment. The verified local installation is recorded below.


The final build is copied without QA/profile inputs to `build/site/settlement`.
HTTP at http://127.0.0.1:37612/roag/settlement/ serves the exact final bundle hash.
The isolated preview on 37645 uses authored synthetic storage. Older 37624 remains
an unrelated pre-Round-9 build. Private saves are not imported or modified.
Mobile survey coverage does not constitute a full mobile furnishing-editor audit.


The final isolated T3 tab was reopened on 37645, but reports no visible client
and remains at Opening landscape without settlementMetrics after an additional
ten-second readiness wait. This is incomplete T3 startup/foreground verification,
not another passing visual sample; its cause is not established. The exact same
bundle passes the isolated Chromium release flows above. No confirmation request
is repeated. The normal local HTTP build remains verified.
