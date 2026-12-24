# ROAG handoff (updated 24 December 2026)

This is the briefing for a Claude Code session that is seeing ROAG for the
first time. It covers milestones 0–27. `docs/DESIGN.md` is the source of
truth for rules and art; this file explains how to work and what comes next.

## What ROAG is

ROAG is a calm, goal-free town builder in the genre of Townscaper. It runs in
the browser, is built with Flutter 3.50.0, Dart 3.14 and Flame 1.38, and
is live at https://gabrielongzm.com/roag/ (GitHub Pages, path `/roag/`;
`gongahkia.github.io/roag/` redirects there). It must stay original: never copy
Townscaper's look, names or content.

- **The only actions** are adding a block (left click or tap) and removing one
  (right click, Control-click, or the touch Remove switch). Click-and-hold paints or erases.
  Clicking a building adds a storey, up to eight. Ctrl/Cmd+Z and
  Ctrl/Cmd+Shift+Z (or Ctrl+Y) undo and redo whole strokes; touch has Undo
  and Redo buttons.
- **Everything else emerges** from where blocks sit, how tall they are and what
  surrounds them:
  - house shapes, terraces, multi-row wings and castles
  - more than 60 landmarks, each recognised from a row of storey heights
    (for example 1–3–1 makes a blacksmith)
  - neighbourhood character
  - paths, squares, parks, promenades, docks, boats, crops, residents,
    wildlife and occasional moments
  - small neighbourhood activities, two festivals a season and market mornings

  None of these has a control, unlock, placement preview or in-game guide.
  Players discover them by experimenting.
- **Water** can be built on: stilts in the shallows, stone foundations in
  deep sea and lakes, boardwalks within 8 cells of land, islands beyond
  (14a). Rivers and rock stay clear. The water has life and weather of its
  own: leaping fish, island rowboats, fishing from boardwalks, ducks,
  daytime reflections, sun glitter, ice collars, wet boardwalks, mist and
  shore fireflies (15a, 15b).
- **Towns are named.** The name hashes to a seed, and the seed picks one of
  ten landscapes: temperate, tundra, desert, mushroom forest, crystal
  highlands, autumn woodland, tropical coast, misty marsh, terraced hills or
  volcanic island. Each landscape has its own terrain, plants, materials, weather,
  architecture, paving and night light.
- **Time is visual only.** Day and night, five-day seasons and half-day
  weather change how things look and nothing else. A day lasts 2.5 minutes at
  ×1, and time can be paused or set to ×½, ×1, ×2 or ×4.
- **Residents** wander without schedules, needs or money, and cannot be
  inspected. Occupations are visual only.
- **Audio** uses Web Audio:
  - ambient loops mixed from what is in view
  - sound effects
  - a street musician's lute or harp, only between pieces (24a)
  - generated lo-fi music, which the owner approved, varying in mode,
    band, groove, form and landscape flavour (13a, 13b)
- **Saves** go to browser local storage: one record per seed, plus the eight
  most recent towns.

**History.** On 18 December 2026 ROAG replaced an older colony sim called
"Settlement", which survives only in git history. Never bring back sim
systems: no needs, jobs, inventories, money or goals.

## Working rules agreed with the owner

1. **Discuss before each milestone.** Present the design with your
   recommendations and the open questions, and wait for the owner's answers.
   Then build one layer at a time (for example 12c, then 12d). Small fixes
   don't need a discussion. The owner wants no in-game guides, discovery
   lists, name pop-ups or hints of any kind: the game must stay calm.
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
9. **Music changes need the owner's ears.** Serve the build (`make serve`),
   give seeds that show each change, and commit only after the owner
   approves. 13a and 13b were approved this way.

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
  - **Headless Chromium plays audio through the owner's speakers.** Add
    `--mute-audio` to its flags for any audio check (Web Audio analysis
    still works muted), and never run more than one page with sound at a
    time. The owner found five at once jarring.
  - For audio levels, inject a script before load (CDP
    `Page.addScriptToEvaluateOnNewDocument`) that wraps `AudioContext` and
    taps an `AnalyserNode` on the destination, then read its peak after
    ~95 s. Approved music peaks were about 0.29–0.44.
- **Dev URL params** (parsed in `lib/browser.dart`):
  - `?seed=N`
  - `?time=DAY`: an unsaved, empty preview. The fraction is the time of day
    (0 dawn, .375 noon, .7 dusk, .86 night). Days 0–5 are spring, 5–10 summer,
    10–15 autumn and 15–20 winter.
  - `?weather=clear|cloudy|rain|snow|fog|dust|spores|glints|storm|windy|rainbow`
  - `?daylen=SECONDS`
  - `?audio=ambient|music|off`
- **Preview seeds:**

  | Seed | Town |
  |---|---|
  | 36 | Temperate and inland (the test town) |
  | 1 | Temperate, with coast |
  | 3 | Temperate, with a lake shore near the map's centre (the 14a and 15 screenshots) |
  | 2 | Temperate, with deep sea off the east coast around cell (91, 62) (the 15b winter screenshot) |
  | 3793781010 | Frostfall (tundra) |
  | 3307111766 | Amber Dunes (desert) |
  | 2547446903 | Toadstool (mushroom forest) |
  | 3929933799 | Quartz Peak (crystal highlands) |
  | 3007690079 | Maplewood (autumn woodland) |
  | 2532348604 | Coral Cove (tropical coast) |

- **Keys:**
  - WASD or the arrows pan; so do middle-drag, Space-drag, two fingers and the
    trackpad.
  - The wheel or a pinch zooms. In browsers a trackpad arrives as wheel events
    (`TownControls.signal`). Firefox can't tell the two apart, so there two
    fingers still zoom.
  - Space pauses (a tap without a drag); `-` and `+` change the speed.
  - M mutes, P saves a 2× PNG, Escape closes the menu.
- **CI and deploys.** Pushing to `main` runs `.github/workflows/game.yml`.
  `pages.yml` publishes only when run by hand
  (`gh workflow run pages.yml --ref main`), and only after `game.yml` has
  passed for that commit. Push and deploy only with the owner's go-ahead.
- **State at the end of 20 December 2026.** Milestones 0–19d, 16b, 20a–c
  and 21a–e are done and pushed to `origin/main`; all 175 tests passed at
  21e (`8ab269e1`). On 22 December 2026 the owner had 20, 21,
  20d and then 22 deployed: **the live site is `8462f163`** (22, plus all of 23 to 27, the speed pass, wild places, life up high, getting about, the rare sights, local pastimes and their sounds, smoother big towns, the trackpad fix,
  night boats on small lakes and opening before the whole map is painted, plus
  Undo and Redo kept clear of Menu on phones, plus early downloads in
  `web/index.html`, plus recorded sounds in Safari and narrow
  worn lanes). Safari can't decode Ogg
  Vorbis, so it loads the `.m4a` copies, and any new clip needs both files
  (`CREDITS.txt` says how to make them). Controls, menu and layout were
  checked in the iPhone Simulator; nobody has heard the sound on a real
  iPhone. The town opens once
  the rows of ground in view are painted; the rest follow a few milliseconds
  a frame (`_finishGround` in `game.dart`). After a Flutter
  upgrade, check that the engine choice in `index.html` still matches
  `flutter_bootstrap.js`, or first visits download the engine twice. Deploy only when the owner asks (`game.yml` must pass, then run `pages.yml`).
  The owner confirmed Space + drag panning works.
- **20d (a gentler first minute) is on `main`**, approved by the owner on
  22 December 2026 and deployed the same day. Ambience fades in over 10 s on every
  load; an empty town starts with a breeze and birdsong for a minute, waits
  45 s for its first tune, and its first six blocks settle over 0.5 s.
  An earlier full `flutter test` run on the old Linux machine hung with it.
  That was not reproduced: the suite (176 tests) passed repeatedly on the
  owner's Mac and once on Linux CI, and the cause is unknown. If it comes
  back, start from the last test named in the output.
- **Test order:** two tests in `controls_test.dart` fail under
  `--test-randomize-ordering-seed=1`, because the file's tests share one
  game. The normal order is fine.
- **Milestone 20** (owner's go-ahead): 20a speed buttons are pictures (and
  pause always shows bars); 20b hamlets get a lantern by their first door
  and fishing hamlets an evening mist on their water (trade now decided in
  `Details.trades`, `Details.fishingWater`); 20c trails worn deep beside a
  road become lanes, saved in a new optional `lanes` list (the first new
  save field since 10b; old saves load with none).
- **Milestone 23** (more variety, DESIGN.md §23, six layers with the
  owner's go-ahead): 23a ageing in every landscape is deployed; so are 23b,
  seasonal life on land, 23c, more people, and 23d, things people do
  together, and 23e, weather. 23f, new landscapes, is half built: the autumn
  woodland is deployed (23 December 2026), and so
  is the tropical coast. That completes milestone 23.
- **Smoothness, 23 December 2026** (headless Chrome on the owner's busy Mac,
  1500×1000, median frame): the same 92-home temperate town took 17 ms on
  milestone 22 and on 23, so 23 did not slow it. Bigger or newer towns do
  drop: 33 ms for a 101-home coast and a 149-home woodland, 50 ms for a
  154-home coast. Since fixed, see the next point.
- **Big towns** (deployed 23 December 2026). Zoomed in, every
  wall, window and shutter in view was replayed each frame, and every person
  took five draws. Now buildings come from tiles baked at 3x
  (`SceneCache.drawRow`, at most 16 new ones a frame, about 96 MB kept) and
  outlines from one sheet (`SpriteAtlas.outline`). Build + raster, median ms
  per frame, 1500×1000, headless Chrome on the owner's Mac when quiet:

  | Town | Before | After |
  |---|---|---|
  | 154-home coast | 15.5 | 6.3 |
  | 149-home woodland | 11.0 | 6.0 |
  | 92-home temperate | 7.6 | 4.9 |
  | 154-home coast, CPU slowed 4x | 66 | 25 |
  | 154-home coast, panning | 12.8 | 5.4 |

  Buildings match the old drawing except for a few rounding pixels in
  sprites drawn at odd sizes; tests in `scene_cache_test.dart` hold this.
- **Milestone 21** (owner's go-ahead, five layers): 21a old roofs gather
  moss (temperate and mushroom towns) and ivy climbs to the second floor;
  21b spring ducklings, summer dragonflies and winter skaters on frozen
  lakes (`seasonal_life.dart`, drawn from the clock); 21c rain sends people
  home or under the eaves and fine evenings keep them out later
  (`Residents.wet`, `Residents.fine`); 21d lantern boats fish by fishing
  hamlets at night (`Harbour.nightBoats`, glow drawn in the night light
  pass); 21e lanes need three worn days and grass over after eight unused
  days. The performance check against 20c (DESIGN.md §21) found nothing
  slower.
- **16b** (owner's requests): the menu's Close, Save PNG, Pause, Mute,
  Controls, Back, New town and Open are pixel icons (`pixel_icons.dart`, no
  tooltips, screen-reader labels keep the words); Back is an arrow at the
  top left; a named town's seed shows in brackets in the menu title; the
  die no longer tumbles. Speed buttons keep ½ 1× 2× 4×.
- **Space + drag**: Space pressed mid-drag turns it into a pan, a click pans
  whenever the keyboard reports Space held, and the cursor is a hand while
  Space is held (`controls.dart`).
- **Milestone 19** (character of place), built from the owner's go-ahead:
  19a far hamlets take on a trade (fishing, woodcutting, farmstead) from
  their land; 19b residents wear trails into open ground (not saved; open
  land now costs 3 to walk instead of 5); 19c every landscape farms its own
  way; 19d each seasonal gathering gets its own tune, once per evening and
  never over another piece (approved by ear). Details in `docs/DESIGN.md`
  §19. Speed matched 18a in the Dart benchmark.
- **Listening pages** for gathering music: after a release build, write
  `build/site/listen-<name>.html` pages that put the seed-36 bonfire save
  (scratchpad `bonfire.json`, festival days 1, 8, 11, 18) into
  `localStorage` at day + .595 and open `?seed=36`; they are not committed.
- **Milestone 18a** (separate hamlets): roads no longer join every door
  however far apart. A doorstep's road is kept only if its weight is at most
  12 + 2√(doors on the larger side); boardwalks weigh as plain distance.
  Far groups keep their own lanes, and residents keep 9 in 10 outings in
  their own hamlet. Two departures from the agreed proposal are recorded in
  `docs/DESIGN.md` §18a (larger side, boardwalks as distance).
- **Milestone 17** (living edges and varied buildings) was built straight
  from the owner's go-ahead, in four commits: 17a varied walls, windows and
  doors by block shape; 17b farmland and paddocks at the temperate town's
  quiet edge; 17c gardens growing in corner nooks; 17d horse carts on land
  paths. A performance check against 16a is in `docs/DESIGN.md` (§17); no
  regression in frame time. Pieces drawn in code: none new apart from the
  existing field soil; every new piece is a Urizen sprite.
- **The opening screen** has no Back or Create Town button (the owner's
  decision: people don't go back to the town they came from). One button in
  the name field is a die (rolls a random name) while the field is empty and
  a send arrow once it holds a name; Enter also creates. To reach it from a
  town, use Menu → New town / recent towns → New town (`?new=1`). Its
  village picture is drawn from a fresh random seed each visit.
- **Profiling.** Add `?profile=1` to the URL (dev only; no effect without
  it). Every 10 frames the game writes per-part CPU timings in ms per frame
  to `window.roagProfile` (JSON: update parts, `ground`, `scene`,
  `scene.rows`/`scene.ground`/`scene.mirror` per redraw stage,
  `shadows+lights`, `mirror`, `layers`, `weather`, `zoom`, `refreshes`).
  `window.roagFrames` holds the engine's per-frame `[build, raster, total]`
  ms (last 4,000). The heavy test town is a 7c-style grid plus 170 water
  buildings (688 homes, seed 1); rebuild it with a throwaway test if the
  scratch copy is gone. A hidden Browser pane throttles to ~2 fps, so read
  engine timings, not frame rates, unless the owner has it on screen.

## Playtest fix and performance pass (after 15b)

- **Reflections** never show under boardwalk or bridge planks (the owner saw
  them through the gaps); they do show beside solid jetties. They're baked
  to one image per redraw (`SceneLayers.mirror`, `mirrorAt`).
- **Fine water effects** (ripples, glitter) are skipped below zoom 2.
- **The lag** was the scene redraw: about 330 ms in the browser on the
  heavy town, run after every edit, growth step, finished block animation
  or finished fade. `SceneCache` (in `scene.dart`, owned by the game) keeps
  each row's picture and everything it added to the scene, keyed by a
  signature of its details and moving blocks; the ground layer and the
  reflection image are cached the same way. Growth redraws took 2 ms warm
  against 28–76 ms cold in a Dart benchmark.
- **Zooming out** was GPU-bound (about 41 ms raster per frame, up to 73).
  Below zoom 2, rows and ground draw from images baked on first use
  (`SceneCache.rowImage`, `groundImage`): about 13 ms.
- **Edits** (milestone 22, DESIGN.md §22): a block shows at once and the
  layout follows (`RoagGame._follow`, `_Derived`), so `game.details` can lag
  the town for a moment; call `_refresh` before relying on it. Anything new
  that `_drawBuilding` reads must go into `_rowLooks`. Zoomed-out images cost
  [Unverified] roughly 10–100 MB of GPU memory on a large town.

## Code map (`apps/roag/lib`, about 15,300 lines)

**World and edits**

| File | What it holds |
|---|---|
| `rng.dart`, `noise.dart` | Deterministic 32-bit hashing (the same on the VM and the web) and value noise |
| `terrain.dart`, `terrain_image.dart` | Landscape generation per landscape type, and the ground painted once |
| `town_name.dart`, `new_town.dart` | Hashing a name to a seed, and the new-town screen (staggered entrance, `NameButton` die/arrow, random `_Village`) |
| `town.dart` | The player's edits: storeys per cell and build dates; what is buildable, and stilt lift |
| `boardwalks.dart` | `waterReach`: still water a boardwalk can reach (14a) |
| `harbour.dart`, `harbour_art.dart` | Boats (ferry, skiff, sail, island rowboat), leaping fish, ice collars, wet boardwalks, night window reflections |

**Emergent layout** (all pure, all rebuilt after edits)

| File | What it holds |
|---|---|
| `details.dart` | Paths (incremental Dijkstra, then `_hamlets` drops roads too long for what they join), gardens, lamps, jetties and so on |
| `architecture.dart`, `complexes.dart` | House tiles, shared roofs, and multi-row wings (12a) |
| `landmarks.dart` | Row patterns to landmarks, and aqueducts |
| `districts.dart` | Neighbourhoods (12b) |
| `wild_places.dart` | Where the wild places stand, from the terrain alone (32) |
| `transit.dart` | Railway, tram and cable routes, and where each car is by the clock (34) |
| `public_spaces.dart` | Squares, parks, promenades and fields |
| `harbour.dart` | Boat routes and trips |
| `growth.dart` | Growth as a function of the day |

**Drawing**

| File | What it holds |
|---|---|
| `scene.dart` | Rows recorded into pictures: buildings, shadows, lights; `SceneCache` keeps unchanged rows, ground and reflections, and bakes images for zoomed-out views and building tiles for zoomed-in ones |
| `house_art.dart`, `landmark_art.dart`, `harbour_art.dart`, `detail_art.dart`, `wild_art.dart`, `high_art.dart`, `transit_art.dart` | Code-drawn art on top of the sprites |
| `daylight.dart`, `seasons.dart`, `snow.dart`, `weather.dart`, `atmosphere.dart`, `moments.dart` | Light, season, snow, sky and occasional moments, each driven by the day |

**Life**

| File | What it holds |
|---|---|
| `residents.dart` | People, pets, ducks and yard animals |
| `street_life.dart` | Visits, visual occupations, neighbourhood outings (12c.1), places at a celebration (12c.2) and wildlife |
| `celebrations.dart`, `festival_art.dart` | The season's celebration and the land's own night: evening, venue, kind, lights and stalls (12c.2, 25a) |
| `high_life.dart`, `high_draw.dart` | What stands on roofs, and who is up there (33) |
| `transit_draw.dart` | Trains, trams and cabins in the frame loop (34) |
| `markets.dart` | Market mornings: days, stalls and buyers' places (25b) |
| `wader_art.dart` | Code-drawn herons, cranes, frogs and salamanders (25d-25f) |

**Audio**

| File | What it holds |
|---|---|
| `street_music.dart` | The lute or harp of one street musician, between pieces |
| `sound.dart`, `sound_web.dart`, `sound_stub.dart` | Web Audio behind a conditional import; the stub is silent for VM tests |
| `ambience.dart` | The ambient mix |
| `music.dart` | Seeded composer and scheduler: modes, bands, tunes, grooves, forms, landscape flavour (13a, 13b) |

**Shell and saves**

| File | What it holds |
|---|---|
| `game.dart` | `RoagGame`: camera, strokes, undo and redo (12d), clock, refresh, render |
| `main.dart`, `browser.dart`, `controls.dart`, `menu.dart` | Input, URL params (incl. `?profile=1`), touch and mouse, the corner menu (slides and fades; sections cross-fade), and the fade from naming into the town |
| `pixel_icons.dart` | The menu's code-drawn picture buttons (`Glyph`, `GlyphButton`) on a 12-pixel grid at 2x |
| `save.dart` | Local-storage saves |

Tests are in `apps/roag/test`, mostly one file per module. The web assets are
`web/audio/` (CC0, with `CREDITS.txt`) and the Pixeloid Sans font (SIL OFL,
licence included).

## Next work

Milestones 13 (more musical variety), 14a (building on deep water), 15
(water life and weather on water) and 16a (menu motion, the die/send name
button, a random opening village) and 17 (varied buildings, farms, nook
gardens, carts) and 18a (separate hamlets) are finished and deployed; 19
(hamlet trades, worn trails, landscape farms, gathering tunes) and 16b
(picture buttons) are finished and deployed, with the
playtest fix and performance pass above. 20a–d and 21a–e are finished and deployed. The owner approved 13a and 13b by
ear and played 15 once (reporting the zoom lag and reflections under
boardwalks, both addressed); nothing since has been played on real devices.

- **First, for a fresh session on a new machine:** read this file and
  `docs/DESIGN.md`, install Flutter exactly 3.50.0, run `make test` from the
  repo root (expect 271 passing).
- **Wild places, life up high and getting about** (DESIGN.md §32 to §34),
  live since 24 December 2026: thirty sights in the empty land;
  decks, people, birds, cats and window shapes; a railway, tram and cable car.
  Nothing new is saved. Not yet tried on a real phone.
- **Pastime sounds** (DESIGN.md §31), live since 24 December 2026: drums, a
  cooking fire and a punt pole, approved by ear.
- **Local pastimes** (DESIGN.md §30), live since 24 December 2026: two for
  each land, and a faster rare forest glow.
- **Rare sights everywhere** (DESIGN.md §29), live since 24 December 2026: a
  once-a-year sight for each of the seven older lands.
- **Speed pass** (DESIGN.md §28), live since 24 December 2026: rain and snow draw much faster, with no visible change.
- **Milestone 27 is built** (DESIGN.md §27) and live since 24 December 2026:
  seasonal rice, field work, and new skies and lights
  for the marsh, hills and island. The owner doesn't want simulated "daily
  lives" for residents, as it would be hard to keep fast; don't offer it.
- **Milestone 26 is built** (DESIGN.md §26) and live since 24 December 2026:
  fewer people out in big towns, better spread, fuller festivals, and no market
  on a festival day. With fewer walkers, trails and lanes also form more
  slowly there.
- **Milestone 25 is built** (DESIGN.md §25: festivals, market mornings, and the
  marsh, terraced hills and volcanic island) and live since 24 December 2026.
  Nobody has judged its music by ear, or tried it on a real phone. A new landscape needs an entry in every `switch` on
  `Landscape` (the analyser finds them) and in five maps it does not check:
  `_farms`, `_flavours`, `localFestivals`, `_lanternHues` and the landmarks.
- **Milestone 24 is built** (DESIGN.md §24: street music, sea life, ten new
  landmarks) and live. Nobody has judged its sounds by ear yet. Milestone 23 is finished. In general: get the owner's look at each
  layer before starting the next. Offer to
  confirm the performance pass on their phone first (the owner approved the
  feel of milestone 22 on 22 December 2026, and it is deployed). Offer a
  playtest pass first, then follow their direction, discussing any new
  milestone before building it. Don't propose guides or discovery features.
- **Choices made without an owner recommendation** (any can be revisited):
  - 12c adds no new audio, celebrations are evening only, pets don't join,
    and residential musicians play on ordinary doorsteps.
  - 12d's touch buttons are text labels, not drawn arrows.
  - No special celebration music.
  - 14a: shallows houses now get doors and boardwalks too; boardwalks
    carry no lamps, signs or benches; boardwalks cost 5 to route through.
- **The owner declined for now:** share links ("Copy link") and removing
  the first-play hint toast.
- **Ideas the owner was offered and hasn't picked yet:** none open.
  The owner's standing request is a playtest of 15–21 on
  their own devices before more features.
- A note recorded after milestone 9 about named towns and terrain
  exploration is covered by milestone 10.

**Unverified so far:**

- Milestones 20–21 on real devices and over long play: lane counts (67
  lane cells in 11 game days in the 120-home test village, more than the
  57 before 21e's slowdown, so the owner may want them slower still), how
  often moss and night boats show, and rain shelter in motion (only tested
  in unit tests; no screenshot)

- Milestone 19 in ordinary play: how often hamlets get trades, how fast
  trails show at ×1, other landscapes' farms on real maps, and the harbour
  night tune (no test town has a harbour)

- 18a on non-temperate maps (e.g. the owner's desert town) and how often
  hamlets appear in ordinary play

- Milestone 17 in motion and over a long session: farms only appear in
  temperate towns 2–4 days after their homes, nooks over 1–9 days, carts
  only once a town has 30+ land path cells
- The first-play "Click to build · right click to remove" hint toast is
  still shown; the owner declined removing it

- How 16a's motion feels on screen (the pane was hidden, so only start and
  end states were seen); every 16a animation is skipped under the system's
  reduced-motion setting

- Frame rate on low-end devices and on phones
- Touch on real devices
- How the sound comes across on a real iPhone. In the simulator, a drag as
  the very first touch stayed silent and sound began on the next touch
- Whether the buzz the owner heard in the audio is fully gone (7c)
- How 12c's dancing, anvil sparks, bunting and fires look in motion
- Frame rate with a full celebration (16 guests) on a large town
- 12c's mushroom-cap gatherings in a real town (only a unit test covers
  crystals and tundra fires)
- 12d's Undo and Redo buttons on real touch devices
- 14a foundations in deep sea (only a lake was screenshotted) and in the
  other landscapes; frame rate in a large water town
- 15's fish, glitter, ripples, wet decks and firefly reflections in motion
- How smooth zooming and growth feel on real devices after the performance
  pass; browser timings were taken with the pane hidden (engine timings only)

The 7c profile on an Apple M3 measured 59 fps with 1,509 blocks and 200
residents.
