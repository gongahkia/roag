# Developing ROAG

How to run, check and ship ROAG. [DESIGN.md](DESIGN.md) has the rules of the
world and the reasons behind them.

## Setup

You need Flutter exactly 3.50.0 (Dart 3.14), Python 3 and Make. Run these from
the repo root, adding `FLUTTER_BIN=/path/to/flutter` if Flutter isn't on your path:

| Command | What it does |
|---|---|
| `make play` | Builds the release and serves it |
| `make serve` | Serves the last build |
| `make build` | Builds into `apps/roag/build/site` |
| `make test` | Checks sprites and formatting, analyzes, runs every test |
| `make sprites` | Repacks the atlas from `apps/roag/tool/sprites.json` |

## Shipping

Pushing to `main` runs `game.yml`, which tests and builds. Publishing is by hand,
and only works once `game.yml` has passed on that commit:

```sh
gh workflow run pages.yml --ref main
```

After a Flutter upgrade, check that the engine choice in `web/index.html` still
matches `flutter_bootstrap.js`, or first visits download the engine twice.

## URL options

| Option | Effect |
|---|---|
| `?seed=N` | Opens the town with that seed |
| `?time=DAY` | An empty town on that day, never saved. The fraction is the time: 0 dawn, .375 noon, .7 dusk, .86 night. Seasons last five days, from spring |
| `?weather=` | `clear`, `cloudy`, `rain`, `snow`, `fog`, `dust`, `spores`, `glints`, `storm`, `windy` or `rainbow` |
| `?daylen=SECONDS` | Length of a day |
| `?audio=` | `ambient`, `music` or `off` |
| `?new=1` | The naming screen |
| `?profile=1` | Timings in `window.roagProfile` and `window.roagFrames` |

## Checking in a browser

- `node tool/screenshot.mjs URL OUT.png [WAITMS] [W] [H] [JS]`, from `apps/roag`,
  takes a picture in headless Chrome. Set `CHROMIUM` to the browser's path.
  `MOUSE` and `WHEEL` replay input; the file's header explains them.
- Headless Chrome plays through the speakers, so add `?audio=off`.
- A town is stored in `localStorage` as `roag.v1.world.SEED`. Set it from the page,
  then open `?seed=SEED`.
- `roagFrames` holds `[build, raster, total]` in ms for each frame, and
  `roagProfile` the CPU time of each part. A hidden browser tab is throttled, so
  read these rather than the frame rate.

## Things to know before changing code

- **Saves.** Blocks, build dates, paths, the day, speed and landscape are saved, and
  everything else is worked out from them. Old towns must keep loading, so avoid
  new save fields.
- **Drawing.** `SceneCache` keeps each row's picture and redraws it only when its
  signature changes. Anything new that `_drawBuilding` reads must go into
  `_rowLooks`.
- **Edits.** A block shows at once and the layout follows, so `game.details` can lag
  the town for a moment. Call `_refresh` before relying on it.
- **Landscapes.** A new one needs an entry in every `switch` on `Landscape`, which
  the analyzer finds, and in five maps it doesn't check: `_farms`, `_flavours`,
  `localFestivals`, `_lanternHues` and the landmarks.
- **Sound.** Safari can't decode Ogg Vorbis, so each clip needs an `.ogg` and an
  `.m4a`. `web/audio/CREDITS.txt` says how to make them.
- **Tests.** The tests in `controls_test.dart` share one game, so they only pass in
  their written order.

## Not yet tried

Real phones: frame rate, touch and sound have only been checked in the iPhone
Simulator and at phone size on a Mac.

## Code map (`apps/roag/lib`)

Numbers in brackets, here and in code comments, are sections of [DESIGN.md](DESIGN.md).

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
| `sprites.dart` | The packed Urizen atlas and its outlines |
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
| `company.dart`, `together.dart` | People walking in company, and what neighbours do together (23) |
| `pastimes.dart`, `pastime_art.dart`, `pastime_sound.dart` | Each land's own pastimes and their sounds (30, 31) |
| `seasonal_life.dart`, `land_life.dart` | Seasonal animals and people on water and land (21b, 23) |
| `land_moments.dart`, `rice.dart`, `skies.dart`, `rare_sights.dart` | The lands' own lights, fields and skies, and their once-a-year sights (27, 29) |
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

Tests are in `apps/roag/test`, mostly one file per module.
