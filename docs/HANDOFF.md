# ROAG handoff (updated 20 December 2026)

This is the briefing for a Claude Code session that is seeing ROAG for the
first time. It covers milestones 0–12d. `docs/DESIGN.md` is the source of
truth for rules and art; this file explains how to work and what comes next.

## What ROAG is

ROAG is a calm, goal-free town builder in the genre of Townscaper. It runs in
the browser, is built with Flutter 3.50.0, Dart 3.14 and Flame 1.38, and
is live at https://gabrielongzm.com/roag/ (GitHub Pages, path `/roag/`;
`gongahkia.github.io/roag/` redirects there). It must stay original: never copy
Townscaper's look, names or content.

- **The only actions** are adding a block (left click or tap) and removing one
  (right click, or the touch Remove switch). Click-and-hold paints or erases.
  Clicking a building adds a storey, up to eight. Ctrl/Cmd+Z and
  Ctrl/Cmd+Shift+Z (or Ctrl+Y) undo and redo whole strokes; touch has Undo
  and Redo buttons.
- **Everything else emerges** from where blocks sit, how tall they are and what
  surrounds them:
  - house shapes, terraces, multi-row wings and castles
  - more than 40 landmarks, each recognised from a row of storey heights
    (for example 1–3–1 makes a blacksmith)
  - neighbourhood character
  - paths, squares, parks, promenades, docks, boats, crops, residents,
    wildlife and occasional moments
  - small neighbourhood activities and a celebration each season

  None of these has a control, unlock, placement preview or in-game guide.
  Players discover them by experimenting.
- **Towns are named.** The name hashes to a seed, and the seed picks one of
  five landscapes: temperate, tundra, desert, mushroom forest or crystal
  highlands. Each landscape has its own terrain, plants, materials, weather,
  architecture, paving and night light.
- **Time is visual only.** Day and night, five-day seasons and half-day
  weather change how things look and nothing else. A day lasts 2.5 minutes at
  ×1, and time can be paused or set to ×½, ×1, ×2 or ×4.
- **Residents** wander without schedules, needs or money, and cannot be
  inspected. Occupations are visual only.
- **Audio** uses Web Audio:
  - ambient loops mixed from what is in view
  - sound effects
  - generated lo-fi music, which the owner approved
- **Saves** go to browser local storage: one record per seed, plus the eight
  most recent towns.

**History.** On 18 December 2026 ROAG replaced an older colony sim called
"Settlement", which survives only in git history. Never bring back sim
systems: no needs, jobs, inventories, money or goals.

## Working rules agreed with the owner

1. **Discuss before each milestone.** Present the design with your
   recommendations and the open questions, and wait for the owner's answers.
   Then build one layer at a time (for example 12c, then 12d). Small fixes
   don't need a discussion.
2. **Commit each agreed layer after the gate passes.** Use the message style
   `12b: <what changed, in plain words>`. Push only when the owner asks.
3. **The gate:**
   - `make test` (sprite check, `dart format` check, `flutter analyze`, all
     tests)
   - `cd apps/roag && tool/release.sh /roag/`
   - when something is visible, a headless screenshot check
4. **Art rule.** Use Urizen sprites wherever they work. The pack is CC0; the
   atlas is listed in `apps/roag/tool/sprites.json` and repacked with
   `make sprites`. Use code-drawn art only where sprites don't fit: water,
   coasts, light, weather, roofs and trim. Always tell the owner which visible
   parts are code-drawn. For milestone 12 the owner said to use only Urizen
   and ROAG's existing procedural techniques.
5. **Docs.** Add a section for each milestone to `docs/DESIGN.md` and update
   its milestones table. Write in plain, short sentences, as the existing
   sections do.
6. **Compatibility.** Everything is derived from saved blocks, build dates,
   paths, day, speed and landscape. New features should add no save fields
   unless that is unavoidable. Old towns must still load and look the same
   underneath.
7. **Style.** Keep diffs small and don't refactor outside the task. Comments
   are inline, short and lowercase. Keep the code dense.
8. **Honesty.** Label anything unchecked as [Unverified]. You can't hear audio
   or judge motion and feel, so ask the owner to playtest.

## Environment

- **Flutter.** `tool/release.sh` requires Flutter exactly 3.50.0 with Dart
  3.14.x. On Linux the SDK has been at `~/.local/bin/flutter`. Run
  `make play FLUTTER_BIN=...` to point at another SDK.
- **Make targets** (run from the repo root):
  - `make test`: the gate checks.
  - `make build`: the release build into `apps/roag/build/site`.
  - `make serve`: serves the build at its real `/roag/` prefix.
  - `make play`: build, then serve.
  - `make sprites`: repacks the atlas.
- **Headless screenshots.** From `apps/roag`, run
  `node tool/screenshot.mjs URL OUT.png WAITMS [W] [H] [JS]`.
  - Set `CHROMIUM` to the Chrome binary. On a Mac that is
    `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome`.
  - `MOUSE='[["down",x,y,"left"],["up",x,y,"left"],["move",x,y],...]'` replays
    input.
  - `WHEEL=dy` zooms.
  - The JS argument runs before the mouse events; use it for instrumentation.
  - Serve a copy of `build/site` under a `roag/` folder.
  - To shoot a saved town: write a `WorldSave` JSON from a throwaway test,
    load the page once with `?time=` (an unsaved preview, so nothing is
    written on leaving), set `localStorage['roag.v1.world.SEED']` from the
    page, then load `?seed=SEED`. The camera starts at the screen-size
    point, so pan with held WASD key events (CDP `Input.dispatchKeyEvent`)
    to bring the town into view. Touch mode needs CDP touch events with
    touch emulation on. The 12c and 12d checks used a scratch copy of
    `tool/screenshot.mjs` with these three additions; it was not committed.
- **Dev URL params** (parsed in `lib/browser.dart`):
  - `?seed=N`
  - `?time=DAY`: an unsaved, empty preview. The fraction is the time of day
    (0 dawn, .375 noon, .7 dusk, .86 night). Days 0–5 are spring, 5–10 summer,
    10–15 autumn and 15–20 winter.
  - `?weather=clear|cloudy|rain|snow|fog|dust|spores|glints`
  - `?daylen=SECONDS`
  - `?audio=ambient|music|off`
- **Preview seeds:**

  | Seed | Town |
  |---|---|
  | 36 | Temperate and inland (the test town) |
  | 1 | Temperate, with coast |
  | 3793781010 | Frostfall (tundra) |
  | 3307111766 | Amber Dunes (desert) |
  | 2547446903 | Toadstool (mushroom forest) |
  | 3929933799 | Quartz Peak (crystal highlands) |

- **Keys:**
  - WASD or the arrows pan; so do middle-drag, Space-drag, two fingers and the
    trackpad.
  - The wheel or a pinch zooms.
  - Space pauses (a tap without a drag); `-` and `+` change the speed.
  - M mutes, P saves a 2× PNG, Escape closes the menu.
- **CI and deploys.** Pushing to `main` runs `.github/workflows/game.yml`.
  `pages.yml` publishes only when run by hand
  (`gh workflow run pages.yml --ref main`), and only after `game.yml` has
  passed for that commit. Push and deploy only with the owner's go-ahead.
- **State on 20 December 2026.** Milestones 0–12d are done. `main` and
  `origin/main` are at `787ca65d` (12d), and all 140 tests pass. That commit
  is deployed: ROAG's first deploy since the pivot, via `game.yml` run
  50562159816 and `pages.yml` run 50562380806. The live `main.dart.js` was
  checked to contain the 12d help text.

## Code map (`apps/roag/lib`, about 12,700 lines)

**World and edits**

| File | What it holds |
|---|---|
| `rng.dart`, `noise.dart` | Deterministic 32-bit hashing (the same on the VM and the web) and value noise |
| `terrain.dart`, `terrain_image.dart` | Landscape generation per landscape type, and the ground painted once |
| `town_name.dart`, `new_town.dart` | Hashing a name to a seed, and the new-town screen |
| `town.dart` | The player's edits: storeys per cell and build dates |

**Emergent layout** (all pure, all rebuilt after edits)

| File | What it holds |
|---|---|
| `details.dart` | Paths (incremental Dijkstra), gardens, lamps, jetties and so on |
| `architecture.dart`, `complexes.dart` | House tiles, shared roofs, and multi-row wings (12a) |
| `landmarks.dart` | Row patterns to landmarks, and aqueducts |
| `districts.dart` | Neighbourhoods (12b) |
| `public_spaces.dart` | Squares, parks, promenades and fields |
| `harbour.dart` | Boat routes and trips |
| `growth.dart` | Growth as a function of the day |

**Drawing**

| File | What it holds |
|---|---|
| `scene.dart` | Rows recorded into pictures: buildings, shadows, lights |
| `house_art.dart`, `landmark_art.dart`, `harbour_art.dart`, `detail_art.dart` | Code-drawn art on top of the sprites |
| `daylight.dart`, `seasons.dart`, `snow.dart`, `weather.dart`, `atmosphere.dart`, `moments.dart` | Light, season, snow, sky and occasional moments, each driven by the day |

**Life**

| File | What it holds |
|---|---|
| `residents.dart` | People, pets, ducks and yard animals |
| `street_life.dart` | Visits, visual occupations, neighbourhood outings (12c.1), places at a celebration (12c.2) and wildlife |
| `celebrations.dart` | The season's celebration: its evening, venue and kind (12c.2) |

**Audio**

| File | What it holds |
|---|---|
| `sound.dart`, `sound_web.dart`, `sound_stub.dart` | Web Audio behind a conditional import; the stub is silent for VM tests |
| `ambience.dart` | The ambient mix |
| `music.dart` | Seeded composer and scheduler |

**Shell and saves**

| File | What it holds |
|---|---|
| `game.dart` | `RoagGame`: camera, strokes, undo and redo (12d), clock, refresh, render |
| `main.dart`, `browser.dart`, `controls.dart`, `menu.dart` | Input, URL params, touch and mouse, and the corner menu |
| `save.dart` | Local-storage saves |

Tests are in `apps/roag/test`, mostly one file per module. The web assets are
`web/audio/` (CC0, with `CREDITS.txt`) and the Pixeloid Sans font (SIL OFL,
licence included).

## Next work

Milestone 12 is finished and deployed. The owner accepted the recommended
designs for 12c and 12d on 20 December 2026 (see `docs/DESIGN.md`) but has
not playtested them yet.

- **Ask the owner what to do next.** No milestone 13 is planned. Offer a
  playtest pass first, then follow their direction, discussing any new
  milestone before building it.
- **Choices made without an owner recommendation** (any can be revisited):
  12c adds no new audio, celebrations are evening only, pets don't join,
  and residential musicians play on ordinary doorsteps. 12d's touch
  buttons are text labels, not drawn arrows.
- A note recorded after milestone 9 about named towns and terrain
  exploration is covered by milestone 10.

**Unverified so far:**

- Frame rate on low-end devices and on phones
- Touch on real devices
- Safari's Ogg decoding
- Whether the buzz the owner heard in the audio is fully gone (7c)
- How 12c's dancing, anvil sparks, bunting and fires look in motion
- Frame rate with a full celebration (16 guests) on a large town
- 12c's mushroom-cap gatherings in a real town (only a unit test covers
  crystals and tundra fires)
- 12d's Undo and Redo buttons on real touch devices

The 7c profile on an Apple M3 measured 59 fps with 1,509 blocks and 200
residents.
