# ROAG Settlement · Engineering and session continuity

Start with [PROJECT_VISION.md](PROJECT_VISION.md), [ROADMAP.md](ROADMAP.md) and the
latest goal report. Inspect `git status --short --branch`, the manifests, Makefile,
relevant scripts and executable configuration before editing. Do not reset unrelated
work. Historical reports describe their own snapshots; verify the current code.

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
| `lib/regional_progression.dart` | Development, project conditions, costs and permanent recognition |
| `lib/discoveries.dart`, `regional_discoveries.dart` | Data catalogue, dedicated RNG, one persisted pending offer, eligibility and regional transactions |
| `lib/colony.dart`, `residents.dart` | Existing concrete residents, routines, real employment/work accounting, planning and movement |
| `lib/society.dart`, `peoples.dart` | Five-second community concern pass, actual labour totals and stable people preferences/identity |
| `lib/navigation.dart` | Weighted shared reverse fields, bounded LRU caching, planning revisions and physical traversal costs |
| `lib/climate.dart` | Calendar, stateless seeded weather and bounded travel/farm effects |
| `lib/incidents.dart`, `emergence.dart`, `preparedness_codec.dart` | One incident director, real spatial response, damage/recovery, histories/scenarios and strict codecs |
| `lib/visitors.dart`, `special_event.dart`, `dialogue.dart`, `resident_request.dart` | Temporary guests, genuine gatherings/events, contextual dialogue and optional promises |
| `lib/settlement_game.dart`, `build_art.dart`, `resident_presentation.dart` | Flame rendering, input/camera, common sprite compositions and batched actor presentation |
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

## Releases and preservation

Reuse `.github/workflows/settlement.yml`: pinned checks, self-contained web build,
Pages artifact and existing Pages deployment. The canonical public game is
<https://gabrielongzm.com/roag/settlement/>. The workflow accepts `main`, the existing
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
