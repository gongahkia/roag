# Landscape communities

Painted Badlands, Granite Fjord and Honeywood Glades are seeded starts in
Survival and Creative. Each has eight starter road tiles, buildable housing
lots and the ordinary adjoining-land rules. Generation version 8 identifies
these starts. The concrete lots remain authoritative in saved worlds.

| Landscape | Routes | Local people | Work and leisure preferences |
| --- | --- | --- | --- |
| Painted Badlands | A short marked pass through the terraces leads to the spring. A longer route runs around the south of the bluff. | Ochrefolk | Workshop and Well Court |
| Granite Fjord | Build around the head of the inlet or pair two Ferry Landings on opposing shores. The original mouth remains coastal during northward parcel expansion. | Havenfolk | Ferry Landing and Inn |
| Honeywood Glades | Natural gaps connect the glades. Clearing trees can make a shorter route across both belts. | Honeykin | Apiary and Meadow |

In these starts, ordinary new homes welcome the local community. Regional
discoveries can still bring their own arrivals. Residents use the usual jobs,
routes and venues, and the guided Survival construction catalogue still
unlocks tools through discoveries. Granite Fjord uses the existing dockkeeper
and passenger rules.

Round 11 binds the 15 approved Urizen crops at native 12×12 scale. Painted
Badlands uses five rock textures, four dry wash and spring-side textures, and
three pass markings. Each community adds one body with the existing
four palettes and mirrored atlas frames. The previous actor slots retain
their original coordinates and pixels.

## Verification commands

Use the Settlement Flutter SDK from `apps/settlement`. The focused suite
sweeps 32 seeds of each start, verifies source bindings, builds and staffs
workplaces, delivers real ferry passengers, clears a glade shortcut, expands
north and compares complete saves across reload.

```sh
flutter analyze --no-pub
flutter test --no-pub
python3 -B tool/assets.py --check
EXPANDED_PROFILE_OUT=/tmp/settlement-surfaces flutter test --no-pub tool/surface_profile_fixtures.dart
```

The release browser flows created all six landscape and mode combinations,
built a cottage, checked its actual price, and reloaded the exact browser
save. Three further Creative flows built the Badlands pass road, paired the
Fjord landings, and cleared the Honeywood shortcut. Each completed an
adjoining parcel purchase and reloaded it. The native tests also delivered
ferry passengers in both modes and compared simulation after reloading.

The broader Flutter run passed 613 tests. One Market produce test lost its
runner before loading and passed on the isolated retry, for 614 tests total.
The 27 legacy replay checkpoints matched byte for byte. The asset check
compared 1,271 existing asset files, 811 old prop-atlas crops and 920 old
actor-atlas slots. Their previous pixels matched exactly.

## Rendering measurements

The renderer now reuses one ordered list of visible objects for the current
camera and scene. It also derives the list of candidate animal sites from
visible buildings. Camera movement, construction and expansion refresh the
lists. Animal positions, activities, depth order and visibility still use
the live scene.

The frozen controls are `build/parcel-performance` before this tranche and
`build/landscape-communities` before the viewport change. The final bundle is
`build/landscape-communities-optimized`. All three use the local JavaScript
release build with CanvasKit. Tests use disposable synthetic saves. The
standard probes are `tool/opening_profile_browser.cjs`,
`tool/max_map_browser.cjs` and `tool/live_profile.js`. The latter reports
`objectViewportBuilds`, `objectVisibleCells` and `animalSiteCandidates`.

The Honeywood fixture grew to 120×110 through ten ordinary parcel purchases,
with 48 residents and ten local villages. In the optimized stationary-camera
windows, 337 and 348 world draws reused the existing viewport list for all
frames. The prior path performed two grid queries and sorts per world draw.
The new animal pass receives 3 possible sites from 284 visible objects. The
wide paused view matched exactly with reduced motion. The traced Honeywood
pair had 16.8 ms p95 on both builds. Mean time in the game painter was
3.72 ms before and 3.12 ms after in that pair.

The stock headless suite captured fresh starts, local village growth,
separately founded towns and 120×110 maps. One maximum-map renderer stopped
under heavy host pressure. Reverse-order and memory runs completed. Forced
collection left the 628-resident JavaScript heap at 39.7–40.0 MiB across the
pre-tranche and content builds. Process memory, allocation sampling and
frame latency varied more widely. Four final-parcel runs across those builds
produced the same complete save hash.

The quiet dense memory run compared the pre-tranche release and the final
build in both orders, using fresh browser processes and collection outside
the timing windows. Final-build retained Chromium PSS was 0.6–3.3 MiB
higher across the pairs. Retained JavaScript heap was within 0.9 MiB of its
paired control.

On the physical Intel GPU with an unobscured Chromium window, the quiet
628-resident maximum-map benchmark matched at 16.8 ms frame p95 in both run
orders. The two baseline calibration windows measured 16.8 and 16.7 ms.
The 48-resident Honeywood pairs measured 16.8 to 33.3 ms and 16.8 to 16.8 ms.
The Honeywood trace matched at 16.8 ms in a second measured pair. These
measurements apply to the synthetic maps, speed and camera tested.

T3 opened the release, but both snapshot attempts reported that the browser
was not producing screenshot frames. The browser flows ran in isolated
Playwright Chromium. The foreground profiles checked that the dedicated
Chromium window was visible on its workspace and recorded CPU, memory and I/O
pressure during each window.

All four paused legacy views match between the content build and the
optimized build. Against the pre-tranche release, both wide views match
exactly. Each close view has 84 differing pixels at the edge of one resident.
The difference appears with the content build and the viewport cache leaves
it unchanged. The source actor crops and existing atlas slots remain exact.
The timings and verification outcomes are in
`evidence/landscape-communities.json`.
