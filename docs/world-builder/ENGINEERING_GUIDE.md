# ROAG Settlement · Engineering and session continuity

Start with [PROJECT_VISION.md](PROJECT_VISION.md), [ROADMAP.md](ROADMAP.md) and the
latest goal report. Inspect `git status --short --branch`, the manifests, Makefile,
relevant scripts and executable configuration before editing. Do not reset unrelated
work. Historical reports describe their own snapshots; verify the current code.

For the current continuation task, read [LOCAL_CODEX_HANDOFF.md](LOCAL_CODEX_HANDOFF.md).
Accepted selections now span eight rounds, including Round 8's 94 unique crops
across six approved feature groups. Read [ROUND_8_CONTENT.md](ROUND_8_CONTENT.md)
and [ROUND_8_PERFORMANCE.md](ROUND_8_PERFORMANCE.md) for current implementation,
release measurements and verification limits. Earlier reports retain their own
historical counts and performance evidence.

## Active application and ownership

`apps/settlement/pubspec.yaml` and its lockfile pin Flutter 3.50.0, Dart 3.14.x,
Flame 1.38.2 and material_ui 1.11.0. `lib/main.dart` starts the Flutter shell and
owns UI, browser persistence, import/replacement, active-region selection and Sudo
lifetime. The original Lua/LÖVE entry points are separate historical game systems.

Paths below are relative to `apps/settlement/`:

| Owner | Responsibility |
|---|---|
| `lib/model.dart` | Concrete lots, building IDs, construction validation, strokes, relocation, charged Undo/Redo and cached physical access |
| `lib/terrain.dart`, `world_generation.dart` | Stable seed semantics, environment data and versioned reproducible terrain |
| `lib/region.dart`, `region_geometry.dart` | Authoritative towns, stable site/link IDs, concrete geography, shared clocks and regional checkpoints |
| `lib/regional_trade.dart` | Stock, buyer escrow, actual local freight visits, regional legs and once-only delivery/payment |
| `lib/land_expansion.dart`, `land_expansion_dialog.dart` | Adjacent parcel generation, eligibility, purchase and preview |
| `lib/regional_progression.dart` | Development, project conditions, costs and permanent recognition |
| `lib/discoveries.dart`, `regional_discoveries.dart` | Data catalogue, dedicated RNG, one persisted pending offer, eligibility and regional transactions |
| `lib/colony.dart`, `residents.dart` | Existing concrete residents, routines, real employment/work accounting, planning and movement |
| `lib/society.dart`, `peoples.dart` | Five-second community concern pass, actual labour totals and stable people preferences/identity |
| `lib/navigation.dart` | Weighted shared reverse fields, bounded LRU caching, planning revisions and physical traversal costs |
| `lib/climate.dart` | Calendar, stateless seeded weather and bounded travel/farm effects |
| `lib/incidents.dart`, `emergence.dart`, `preparedness_codec.dart` | One incident director, real spatial response, damage/recovery, histories/scenarios and strict codecs |
| `lib/visitors.dart`, `special_event.dart`, `dialogue.dart`, `resident_request.dart` | Temporary guests, genuine gatherings/events, contextual dialogue and optional promises |
| `lib/settlement_game.dart`, `build_art.dart`, `resident_presentation.dart` | Flame rendering, input/camera, common sprite compositions and batched actor presentation |
| `lib/interior.dart`, `interior_view.dart`, `vessel_presentation.dart` | Stable house/deck/venue targets, native-cell furnishings and actual venue attendance, shared vessel drawing and hit positions |
| `lib/local_development.dart`, `frontier.dart`, `frontier_dialog.dart` | Connected improvement gates, seeded parcel encounters, once-only rewards and bounded village growth |
| `lib/local_village.dart` | Eight seeded local village footprints, stable house/service placement and strict local metadata |
| `lib/frontier_generation.dart` | Version-six Sunlands, Emberlands and Tidal Isles, viable founding pockets and seeded native communities |
| `lib/boundary_art.dart`, `frontier_gates.dart` | Native boundary construction and persistent gate controls using the existing traversal graph |
| `lib/craft_commissions.dart`, `room_layout.dart`, `room_editor.dart` | Seeded craft proposals, supplied workshop orders and owned native furnishings |
| `lib/ruin_art.dart`, `ruin_conservation.dart`, `ruin_view.dart` | Seeded fragment surveys and accountable Archive conservation |
| `lib/terrain_view_cache.dart` | Bounded derived terrain viewport raster; fixed simulation and native scene remain authoritative |
| `lib/housing_appearance.dart` | Cosmetic house palette derived from stable identity without save or RNG changes |
| `lib/region_map.dart`, `world_creation.dart`, `discovery_dialog.dart` | Existing-style regional, new-world and discovery UI |
| `lib/browser.dart`, `web/platform.js` | Browser bridge, storage packing/backups, file import/export, lifecycle, metrics and local audio |
| `lib/debug_session.dart`, `debug_panel.dart` | Disposable local diagnostics and bounded agent/UI commands |

The region advances every founded Colony on the same 50 ms fixed tick. Background
towns omit rendering, not legitimate work/travel. Aggregate concerns do not replace
resident identity or create representative workers. See [Goal 12](GOAL_12.md) for
formulas, cadences, limits, shaft topology and the current fidelity boundary.

## Commands

From the repository root:

```sh
make settlement-serve                  # Python-only, existing packaged build
make settlement FLUTTER_BIN=/absolute/path/to/flutter/bin/flutter
make settlement-build FLUTTER_BIN=/absolute/path/to/flutter/bin/flutter
make settlement-test FLUTTER_BIN=/absolute/path/to/flutter/bin/flutter
# explicit local-only Sudo variant; this replaces the local packaged build
SETTLEMENT_SUDO=true make settlement FLUTTER_BIN=/absolute/path/to/flutter/bin/flutter
```

`SETTLEMENT_PORT=0` chooses a free localhost port and prints its URL. A working
SDK in this workspace is `/var/tmp/roag-goal09-tools/sdk/flutter/bin/flutter`;
that path is machine-specific, not a portable dependency. Do not change global
PATH or system configuration to make a build work.

From `apps/settlement/`, normal release gates are:

```sh
flutter pub get --enforce-lockfile
python3 -B tool/assets.py --check
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
node tool/storage_codec_test.cjs
bash tool/release.sh /roag/settlement/
```

Use the SDK's absolute executables if absent from PATH; `release.sh` accepts
`FLUTTER_BIN`. Run focused tests first for a concrete change, then required full
gates. Do not weaken assertions. At the root, `make assets-check`, `make
preservation`, and `python3 -B -m unittest discover -s tests/catalog -v` protect
historical material; the catalogue suite has a documented ownership failure.

## Saves, transactions and determinism

Regional schema 7 contains concrete geography, per-town Colony checkpoints, trade
and history. Goal 12 adds version-1 discovery state and optional society/incident
fields rather than regenerating older terrain. Missing discoveries mean legacy
progression, with current core construction retained and no retrospective offers.
Loaded resident identities, names, appearances, traits and histories remain intact.

New World offers Survival and Creative. Both use the existing regional schema.
Survival starts with paid construction, discoveries and ordinary incident rules.
Creative starts with unlimited construction and access to discoverable content,
with non-destructive incidents. Existing saves keep their stored construction,
incident, progression and scenario fields. The displayed label is derived from
the saved unlimited-construction flag. [Gameplay expansion plan](GAMEPLAY_EXPANSION.md).

Browser storage uses `roag.settlement.landscape.v1`; region dictionary packing
retains single-key atomic writes while exports remain ordinary JSON. Preserve exact
pre-migration bytes in existing versioned backup keys, including
`.before-discoveries-v1`. A failed backup pauses autosave. Validate imported state
before the existing replacement confirmation. Never test using a private profile.

Construction Undo/Redo owns authored physical edits and eligible charges. It must
not rewind clocks, earned income, delivered trade, chosen discoveries, founding,
community experiences, visitors or completed incidents. Use real IDs, escrow,
damage/use revisions and once-only regional transactions. Inspection and rendering
must not draw gameplay RNG or mutate authoritative checkpoints.

House and cargo ship interiors are read-only views on the existing home/wharf
identity. `main.dart` owns the transient target and Colony identity, hides town
input while the view is open, and leaves the town camera, tool and clock intact.
Escape, the room, the header marker or Back to town closes it. Source deletion
or Colony replacement invalidates it. Pending discovery presentation waits until
return. No interior state enters the save codec or the construction history.
The interior header can pause/resume the ordinary simulation. All furnishings
and any resident at home occupy separate native 12 × 12 cells at integer zoom;
narrow views scroll. Rendered ship bounds and entry share `vesselPoses` so moving
ships are picked where they are drawn. The first deck belongs to a Cargo Wharf;
independent vessel ownership and editable furnishings are future work.

Round 2 appends `weaver` and `carpenter` to Tool and Place, retaining earlier
enum order and saved names. Both use the existing Colony job and regional Wares
production callback. Their exteriors are single native-cell sprites. `InteriorKind.building`
is transient UI only: live venue attendees must have actually arrived at usable,
connected work/social access and have the corresponding current activity.
Furniture and attendee positions occupy separate native floor cells. Three
home furnishing variants use stable identity/seed hashes, with no room-save
schema or extra residents. Painting, relocation and history retain the existing
transactions; construction never uses interior props as miniature overlays.


Round 2 habitats append five planting tools and two keeper venues to Tool/Place,
plus eight PeopleKind/body IDs; earlier enum/atlas rows and saved identities
retain their order. `habitat_art.dart` picks eleven full native plant forms by
stable plot/seed hash. `habitats.dart` derives neighbourhood ecology from the
immutable world identity, usable connected plantings, weather and actual workers;
its spatial caches are transient. `OutdoorAnimal.pose` shares observation and
render positioning: new land fauna use real path cells, aquatic fauna use
unoccupied water, and no creature is reduced to fit another sprite.

Real work uses the existing production callback with a bounded habitat factor.
Only completed physical nature visits award the optional +4/75-second mood.
Optional version-1 `colony.habitats` and per-resident `natureBenefitUntil` fields
reuse schema 6 / regional schema 7; absent fields preserve old checkpoints.
Decoding validates finite times, known distinct observations, counts, body/people
compatibility and history for any awarded benefit. The existing job, regional,
condition, social, house and history mechanisms remain authoritative. No new
animal population or persistent cosmetic actor state is introduced. Runtime
source bindings and mode checks are recorded in
[the habitat evidence](evidence/round-02-habitats.json).


The civic slice appends two house tokens (5/6), thirteen Tool/Place civic types
and two Discovery charters, preserving earlier saved names and enum ordering.
`civic_life.dart` derives research from existing `BuildingCondition.productive`;
it does not create another research scheduler or inventory. Completed resident
civic visits award bounded 3–6-point/75-second fellowship. Optional `heritage`
records validate timer and strength, and legacy records omit them. Archive and
Palace visitors need actual staff. Support also needs a continuous road route
between nearby sites, including separate village-root components.

New `FrontierFind.ruinTheme` records use optional frontier version 3. Legacy
versions 1/2 and unthemed appearance/rewards remain readable. Exploration keeps
its saved once-only outcome; `restoreRuin` performs ordinary priced/free
construction with clear-cell checks and existing history. Restoration installs a
real civic Place, not a miniature overlay. Undo/Redo and later rebuilding do not
replay exploration rewards. New village generation varies home tokens and civic
services; saved village lots are not regenerated. Ten new civic interiors share
the existing actual-attendance and separate native prop/actor cell rules.
[Scope, prices and evidence](ROUND_2_CONTENT.md#slice-3--civic-life-and-restored-ruins).

The house header also reads the resident's actual activity, work and location
while away; Find resident locates that actor rather than duplicating them in the
room. Mandatory discovery offers block backdrop/Escape dismissal and reopen
after reload. Optional version-2 frontier records include version-1 local village
metadata on regional schema 7; older version-1 regional encounters remain readable.
New parcels contain real village houses, services and local arrival roots on the
expanded Landscape. Roots keep disconnected communities functional; per-resident
routes still require continuous roads for travel. The same Colony simulates all
local residents and jobs. Seeded generation consumes no gameplay RNG. Permanent
village construction merges through player Undo/Redo; ordinary road connections
retain autonomous growth, while building/relocating in its footprint takes over.
Old regional villages remain intact; old unmet markers convert only in an
untouched clearing without overwriting construction or its history.
[Current rules and save boundaries](FRONTIER_LIFE.md).

Adjoining land uses an expansion version-2 record containing original dimensions
and ordered parcel rectangles. Each rectangle adds a full strip along a current
boundary. Decoding checks adjacency, overlap, total dimensions and the bounded
120 × 110 tile footprint. Earlier optional version-1 parcel records remain
readable. New purchases normalize them into the ordered expansion layout.

North and west expansion introduce negative world coordinates. Landscape bounds,
row-major indexing, navigation fields, actor checkpoint validation and canvas
cache offsets use the same origin. The original arrival point stays fixed.
Construction history snapshots grow with the same parcel so Undo/Redo keeps land
purchases forward. Rendering and sleep symbols do not alter simulation state.

Round 8 appends three generation-version-six presets; existing presets keep
version-five generation. Base-map native villages use frontier metadata version
four, retaining prior versions. Optional regional `contentVersion: 1` enables the
new discovery/site pool explicitly; fresh UI worlds opt in, while existing saves
keep their pending choices and pool until opting in. Sites 14–16 are prepared new
environments; site 13 remains reserved for the offshore harbour. Individual bodies
are assigned only at founding/arrival, never from a resident's current job or on
decoding an existing resident. New actor rows append after every legacy work pose.

Gate records and ruin conservation records are optional, validated saved state.
Gate closure checks committed traveller routes and physical access; restoring a
closed gate through construction history leaves it open when a traveller already
needs that route. Ruin exploration, conservation work and construction history
remain separate, so Undo does not repeat exploration or conservation rewards.
Craft orders reserve actual supplies once and advance through existing productive
work callbacks. No additional population or per-sprite simulation engine is added.

TerrainViewCache is derived presentation only: one nearest-neighbour viewport
raster, capped at 32 MiB of retained pixels. Held pointer pans use the original
terrain renderer; pointer release/cancel restores normal caching. Opaque room
entry releases the raster while simulation continues when resumed. Source/origin/
coverage and scale checks select cache reuse or the original path. No cache or
gesture field is checkpointed. The final release verification distinguishes normal
CPU timings, lightweight counters and sampled diagnostics; see ROUND_8_PERFORMANCE.

## Assets and presentation

The original catalogue, audit inventory, source sheets and attribution live under
the repository's `assets/`, `tools/asset_catalog.py` and this directory's
[ASSET_AUDIT.md](ASSET_AUDIT.md). Historical aliases are not proof of species or
animation identity. `tool/assets.py` creates/checks the application's derived
manifest and atlases from verified source rectangles. Record new casting,
rectangles, palette/composition rules and provenance; preserve original sheets,
catalogue records and existing atlas positions. Unused verified art is not waste.

## Sudo, playtesting and performance

Read [SUDO_DEBUG.md](SUDO_DEBUG.md). `SETTLEMENT_SUDO=true` enables an explicit local
build; ordinary production omits the entry and developer API. Sudo deep-copies the
region, freezes the original and suppresses experimental autosave. Exit/reload
returns to normal state. Export an experiment deliberately to retain it.

After UI entry, `window.settlementDebug` provides bounded commands and snapshots.
Use disposable fixture directories and fresh browser contexts. `tool/package.json`
pins Playwright for real pointer/keyboard/file input; native Xvfb/xdotool tests
exercise genuine browser zoom. Browser automation is not human preference testing.

Goal 12's `goal12_fixture.dart`, `goal12_simulation.dart`, `goal12_replay.dart` and
`goal12_*.cjs` cover natural progression, explicit incident fixtures, long runs,
save continuation, scaling and rendering. Distinguish authored/free resource
fixtures from paid natural runs. Measure 4/85/250/500/761 residents, background
towns, caverns, navigation, concern passes, save/load and accelerated years. Run
timing samples without concurrent owned builds/browsers and disclose shared-host
load. Compare full checkpoints when optimising. Neither VM throughput nor a speed
button proves sustained rendered 20×; do not change fidelity to hide a bottleneck.

## Local passenger ferries

The final Round 2 slice appends `ferryLanding` to Tool/Place. A landing costs
12 coins in Survival, builds a local road apron when needed, and uses the ordinary
construction transaction and history. A disconnected apron is not an arrival
root. Pairing two landings adds a transient weighted navigation edge between
their captured road approaches; staging edits preserves this graph. Reachability
means a configured journey, not that the boat, crew or channel is ready.

`ferries.dart` owns actual manifests, boarding, native water-course movement,
empty repositioning, disembarkation and physical return journeys. One real
working dockkeeper at either landing is required for departure. Wind/snow pause
new departures. Actors queue on shore; they cannot walk the graph edge. Aboard
actors retain their identity, are hidden outdoors, skip ordinary travel/work and
appear on separate floor cells in the read-only ferry deck. Decorative fauna and
incident adjacency/flood propagation use physical roads, excluding ferry hops.

Up to eight connections each carry two actors over a bounded 128-step unbridged
water course. Landing, road approach and berth identities are exclusive per
connection. The existing freight/fishing vessels remain separate. A bridge cannot
be constructed or restored by history beneath a ferry. A later obstacle holds
its voyage; missing destination roads hold the passengers aboard. Return reverses
along the travelled course and pauses new departures. It requires an intact
return road to unload and does not award successful delivery. If both approaches
are removed the player must restore access; there is no teleport rescue.

Optional version-1 `colony.ferries` and per-actor `ferryRide` fields preserve
existing schema versions and omit themselves from untouched legacy checkpoints.
Decode validates finite bounded progress, water geometry, captured endpoints,
unique IDs/berths/approaches, capacity and bidirectional manifest ownership.
In-flight actors can retain their captured ferry hop after a landing is removed;
no unrelated invalid path gets that exception. Native 12×12 ferry poses share
rendering, picking and resident-location coordinates. Full-cell shore joins and
wave art use terrain neighbours; props stay in landing/deck interiors.

## Releases and preservation

The public Pages site was removed at the owner's request on 22 November 2026.
Its former URL returns HTTP 404. The combined `settlement.yml` build/deploy
workflow is **disabled manually in GitHub**, so its automatic checks are also
paused. Local commands remain available. Do not re-enable publication or recreate
Pages without a new explicit request; separating validation from publication is
appropriate work for the planned Goal 13 maintenance scope.

For a future authorised release, reuse `.github/workflows/settlement.yml`: pinned checks, self-contained web build,
Pages artifact and Pages deployment. The former public address is
<https://gabrielongzm.com/roag/settlement/>; it is currently unpublished. The workflow accepts `main`, the existing
release branches through `release/settlement-goal-12`, PR validation and manual
dispatch. Publish only when authorised, wait for CI and verify the actual hosted
bundle and browser behaviour. Local success is not publication. Keep Sudo disabled.

Never create, edit, rename, reformat or temporarily modify any README.md. Do not
let scaffolding generate one in this repository. Do not replace AGENTS.md without
explicit authorisation. Record initial/final README hashes. Preserve private saves,
original Lua/storage, source art/catalogue, credits, seeds/generation versions,
durable identities and historical financial/event state. Use non-README documents
for continuity and update them after major approved milestones. Goal 13 requires
a dependency audit and reviewed removal scope; this handoff does not authorise it.
