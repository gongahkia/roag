# ROAG · Calm town builder design

Living design document. It replaces the Settlement colony simulation, which stays
in git history (last commits `8e6adff4` Layer 2a and `b66b6ea1` WIP 2b).
Update it as work lands.

## Owner decisions · 18 December 2026

- **The game.** A calm, goal-free town builder in the genre of Townscaper. It is
  original work: it does not copy Townscaper's look, names or content.
- **Platform.** Browser first, built with Flutter and Flame, deployed to GitHub
  Pages at `/roag/`.
- **What stays from Settlement.** The Urizen sprite sheets, the asset catalogue and
  name map, the fonts, the asset tools, and the serve, release and Pages tooling.
  Everything else in Settlement is removed.
- **Controls.**
  - Left click places one block.
  - Right click removes one block. So does a two-finger click or a
    Control-click on a trackpad.
  - Click and hold places blocks, or removes them, along the drag.
  - The game decides what grows from the surroundings.
- **Emergence.** The player only adds or removes blocks. Paths, gardens, trees,
  lamps, jetties, boats and other details appear on their own from what is nearby.
- **View.** A tilted top-down view. Each block shows its roof and its front wall.
  Clicking a building adds a storey; right-clicking removes the top storey.
- **Missing art.** Roofs, coastline edges, shadows and light are drawn in code
  using the pack's palette.
- **World.** The name determines the landscape. Temperate grasslands,
  tundra, desert, mushroom forest and crystal highlands can all have a
  coast. Building controls stay the same.
- **Residents.** People drawn with Urizen's 12-pixel figures move in and wander.
  They have no schedules, needs or money, and cannot be inspected.
- **Time.** Day and night, seasons and weather are visual only. Visuals are the
  priority. A full day lasts about 2–3 real minutes (default 2.5). Settings let the
  player pause time or slow it down or speed it up.
- **Name.** The game stays ROAG.
- **Music.** Generated lo-fi loops first. If they do not work out, use tracks
  from OpenGameArt.

## Sprite source

- `assets/urizen/urizen_onebit_tileset__v2d0.png`: CC0, 12×12 tiles on a 13-pixel
  pitch (1-pixel margin and spacing), 206 × 50 slots.
- No official per-tile names exist for the v2.0 sheet.
  - The itch page and devlogs list only themes.
  - The GitHub metadata dates from 2021 and describes older separate sheets.
- `assets/reference/urizen-names.json` matches 1,017 tiles to those older author
  labels by exact pixels. We extend it with our own mapping.
- **Useful for the game:**
  - Wall pieces with doors and windows in brick, plank and stone.
  - About 20 single-tile house icons, plus trees, plants, flowers, fences,
    benches, lamps, boats, wells, water blobs and ground textures.
  - People and animals.
- **Missing:** roofs, edge and corner sets, height variants, and coastlines.
  Code draws these.

## Pillars

1. **Calm.** No goals, failure, costs, timers or pop-ups.
2. **Every click delights.** Something visible changes immediately, then keeps
   growing over time.
3. **The world explains itself.** No inspection panels and almost no UI.
4. **Deterministic.** The same seed and the same edits always produce the same town.

## World

- A tile grid with seeded generation:
  - Fractal noise with domain warping for elevation and moisture.
  - A continent mask to place ocean.
  - Rivers carved downhill to the sea or into lakes.
  - Rock outcrops on high ground.
- Open land, groves, wetlands, beaches, shallows and deep water. The
  landscape determines the local plants, materials and weather.
- **Placement:**
  - Build on open land, forest (trees are cleared), wetlands, beach and
    coastal shallows (on stilts or a pier).
  - Deep water, lakes, rivers and rock stay clear.
- The town name determines its seed. You can also open a numeric seed.

## Growth rules (first pass)

| Situation | What appears |
|---|---|
| A single block | A small cottage. Plank walls, a door and a window, chosen by seed. |
| Neighbouring blocks of the same height | They merge into one building with a continuous roof. |
| Taller stacks | Brick, then stone, more windows, and a chimney. Very tall stacks get a bell or clock tower. |
| An empty cell enclosed on 3 or more sides | A courtyard garden: flowers, a tree or a well. |
| Space between doors | Paths form and connect into a network. |
| Path corners and long paths | Lamps and benches. |
| A building next to water | A jetty, then a moored boat. |
| Two houses one cell apart | A washing line can appear. Taller pairs share a walkway. |
| Over time, near homes | Trees, flowers and vegetable plots spread. |
| Removing blocks | Details that no longer fit fade out. |

## Residents

- Each storey adds about one person, who arrives along a path.
- They wander, visit other doors, sit on benches, fish from jetties, and gather in
  squares.
- At night they go inside and the windows light up.

## Time, weather and visuals

- **Day and night.** Dawn, day, dusk and night lighting. Windows and lamps glow
  after dark.
- **Seasons.**
  - Spring: blossom.
  - Summer: green.
  - Autumn: coloured leaves.
  - Winter: snow on roofs and ground, and frozen shallows.
- **Weather.** Clear, cloudy, rain, fog, snow, and fireflies on summer nights.
- **Polish.** Cloud shadows, water shimmer and gentle animation everywhere.

## Audio

- Generated lo-fi in the browser (Web Audio) with chord progressions, soft
  drums and a gradual fade into each piece.
- Ambient sounds: waves near the coast, birds by day, crickets at night, and a
  soft sound when a block is placed.
- Separate volume controls for music and sound, plus mute.

## Interface

- **Type.** Pixeloid Sans Regular 1.0 by GGBotNet, chosen on 19 December
  2026 after the 8b playtest build. The menu, hints and loading message
  use 18 px and the loading title uses 45 px, both multiples of the
  nine-pixel grid. Keyboard shortcuts use separate columns because the
  font is proportional. Flutter and the HTML loader share the unmodified
  [itch.io font](https://ggbot.itch.io/pixeloid-font) and the release
  includes its SIL Open Font License 1.1 in `assets/fonts/LICENSE-Pixeloid.txt`
  within the Flutter asset bundle.
- Nearly invisible: a small corner menu with new and recent towns, screenshot (PNG),
  volume controls, and time speed (pause, ×½, ×1, ×2, ×4).
- Camera: WASD, arrows, middle drag, Space-drag or two fingers to pan.
  Zoom with the mouse wheel or pinch.
- The world saves automatically in the browser.

## Milestones

| # | Milestone | Status |
|---|---|---|
| 0 | Remove Settlement; set up the new app; extract the sprites it needs; deploy | **Done** |
| 1 | Terrain generation, camera and tile rendering | **Done** |
| 2 | Placing and removing blocks; buildings that shape themselves; storeys and roofs | **Done** |
| 3a | Emergent details that appear at once (paths, gardens, lamps, jetties and so on) | **Done** |
| 3b | Slow growth over time (spreading greenery, paths wearing in); a game clock | **Done** |
| 4 | Residents | **Done** |
| 5a | Day and night, lighting, moving shadows, residents at night | **Done** |
| 5b | Seasons and weather | **Done** |
| 6a | Audio engine, ambient sound and effects | **Done** |
| 6b | Generated lo-fi music | **Done** (owner approved the music) |
| 7a | Loading screen, local saves, corner menu and controls help | **Done** |
| 7b | Crisp 2× PNGs, touch controls and Space-drag panning | **Done** |
| 7c | Performance, visual polish and sound refinements | **Done** |
| 8a | Eight storeys, house shapes and neighbourhoods | **Done** |
| 8b | Special buildings and landmarks | **Done** |
| 8c | Architectural animation and seasonal details | **Done** |
| 9a | Streets and public spaces | **Done** |
| 9b | Waterfront life and navigable boat routes | **Done** |
| 9c | Street life, visual occupations and wildlife | **Done** |
| 9d | Occasional atmospheric moments | **Done** |
| 10a | Name a town and generate its landscape | **Done** |
| 10b | Tundra and desert | **Done** |
| 10c | Mushroom forest and crystal highlands | **Done** |
| 11a.1 | Regional house silhouettes and façades | **Done** |
| 11a.2 | Eight new building types shared by every landscape | **Done** |
| 11a.3 | Five landmarks each for temperate land, tundra and desert | **Done** |
| 11a.4 | Five landmarks each for mushroom forest and crystal highlands | **Done** |
| 11b | Regional streets, gardens and building connections | **Done** |
| 11c | Regional atmosphere | **Done** |
| 12a | Multi-row buildings and connected wings | **Done** |
| 12b | Neighbourhoods shaped by nearby buildings and terrain | **Done** |
| 12c.1 | Local activities in each neighbourhood | **Done** |
| 12c.2 | Occasional seasonal celebrations | **Done** |
| 12d | Undo and redo by stroke | **Done** |
| 13a | More musical variety: harmony, melody and instruments | **Done** (owner approved by ear) |
| 13b | More musical variety: groove, form, landscape flavour and no repeats | **Done** (owner approved by ear) |
| 14a | Building on deep sea and lakes | **Done** |
| 15a | Water life: fish, fishing, rowboats, ducks | **Done** |
| 15b | Weather on water: reflections, glitter, ice collars, wet boardwalks, mist, fireflies | **Done** |
| 16a | Menu motion and a single dice/send button for naming towns | **Done** |
| 17a | Varied buildings: the block's shape picks its walls, windows and doors | **Done** |
| 17b | Farms and fields grow outward from the town's quiet edge | **Done** |
| 17c | Corner nooks grow little gardens over the days | **Done** |
| 17d | Horse carts roll along the land paths | **Done** |
| 18a | Far groups of buildings keep their own lanes as hamlets | **Done** |
| 19a | Hamlets take on a trade from the land around them | **Done** |
| 19b | Trails wear into the grass where people walk | **Done** |
| 19c | Every landscape farms its own way | **Done** |
| 19d | Each seasonal gathering gets a tune of its own | **Done** (approved by ear) |
| 16b | Menu picture buttons and an instant die | **Done** |
| 20a | Speed buttons as pictures | **Done** |
| 20b | Hamlet lanterns and evening mist by fishers | **Done** |
| 20c | Well-worn trails become lanes | **Done** |
| 20d | A gentler first minute | **Done** (owner approved by ear) |
| 21a | Old houses gather moss and taller ivy | **Done** |
| 21b | Seasonal life: ducklings, dragonflies, skaters | **Done** |
| 21c | Residents react to the weather | **Done** |
| 21d | Lantern fishing boats at night | **Done** |
| 21e | Lanes form more slowly and grass over when unused | **Done** |
| 22 | Building stays smooth in large towns | **Done** (owner approved the feel) |

## Milestone 0 · Setup (done)

- **App.** `apps/roag` is a Flutter 3.50 / Flame 1.38 web app. For now it shows a
  placeholder meadow with mouse-drag panning and wheel zoom.
- **Sprites.**
  - `tool/sprites.json` names tiles by their row and column on the Urizen sheet.
  - `tool/sprites.py` packs them into `assets/sprites/atlas.{png,json}`. `--check`
    verifies the committed atlas; `make sprites` rebuilds it.
  - It starts with 197 tiles taken from Settlement's names: ground, trees, plants,
    props, animals, house icons, wall pieces, and white townsfolk figures that the
    code can tint.
- **Kept.**
  - Fonts: BigBlue TerminalPlus and MEKSans.
  - CC0 ambient and building sounds in `web/audio` (unused until milestone 6).
  - `tool/serve.py`.
  - A redirect from the old `/roag/settlement/` address.
- **Commands.** `make play`, `make test`, `make sprites`.
- **CI.** The `game.yml` workflow checks and builds the app. `pages.yml` deploys
  that build to Pages when triggered manually.

## Milestone 1 · Terrain, camera and rendering (done)

- **Map.** 128 × 96 cells, each 12 pixels. `Terrain(seed)` in `lib/terrain.dart`.
  Hashing uses 32-bit integer maths only (`lib/rng.dart`), so the VM and the web
  build generate identical worlds. This was checked by comparing digests from
  both.
- **Elevation.** Domain-warped fractal value noise plus a broad layer. On 75% of
  seeds the land slopes into an ocean on one random side, with a roughened
  coastline; the other 25% are inland.
- **Sea level.** Set so the ocean covers 16–30% of coastal maps. Land is then
  flattened (t^1.5) so gentle meadows dominate.
- **Water.** A priority flood from the ocean and the map edges fills basins.
  - Basins 6 cells or larger become lakes.
  - 2–5 well-spaced high springs run down the steepest of 8 neighbours to the
    sea, a lake or the map edge. Flow widens a river where streams join.
- **Ground types.** Deep water, shallows, lake, river, beach (within 1–2 cells of
  the sea), rock (the top 10% of land elevation, patchy), wetland (near fresh
  water and moist), forest (moist), and meadow.
- **Rendering** (`lib/terrain_image.dart`). The map is painted once into a
  1536 × 1152 image.
  - Cell fields are sampled at noise-warped positions so the grid never shows.
  - Ground colours blend between cells, with hillshading lit from the north-west.
  - Shorelines have foam and wet sand. Water deepens from turquoise to navy.
  - Rivers are smoothed, meandering lines whose width follows their flow.
- **Props.** Trees, flowers, grasses, reeds, willows, boulders, palms and water
  lilies are chosen per cell by seed and drawn in one batched, back-to-front call.
- **Camera.** Middle-drag, WASD or arrow keys, or a two-finger trackpad drag to
  pan. Wheel or pinch to zoom (×1–×8), easing in towards the cursor. The view is
  clamped to the map. Left and right click stay free for building.
- **Seed.** Random on each load for now; `?seed=N` in the URL picks one. Saves
  come in milestone 7.
- **Dev aids.**
  - `tool/preview_terrain.dart` writes raw terrain for offline previews.
  - `tool/screenshot.mjs` captures the running build in headless Chromium.
    `WHEEL=dy` sends one zoom step first.
- **Known cost.** Painting takes about 1.5 s in JavaScript (about 0.5 s on the
  VM), behind a loading message. Worth optimising, or moving off the main
  thread, later.

## Milestone 2 · Blocks, storeys and roofs (done)

- **Model** (`lib/town.dart`). The only player state: storeys per cell (1–6).
  Buildable on meadow, forest, wetland, beach and shallows (on stilts, lifted
  5 px). Not on deep water, lakes, rivers or rock.
- **Controls.** Left click adds a block, or a storey when the pointer is on a
  building. Right click removes the top storey; clicking on in the same place
  clears that building to the ground, and nothing behind it. Holding either paints: each cell
  changes at most once per stroke, and the stroke stays on the roof level where
  it started, so dragging across roofs raises them all by one. Pointer movement is
  interpolated in 3 px steps so fast drags skip no cells. The browser context
  menu is disabled. A faint outline marks the roof or ground cell under the
  pointer.
- **View.** Straight-on oblique: each storey is one 12 px wall tile stacked above
  its cell, and the roof sits on top. Everything is drawn row by row, back to
  front, so trees and buildings overlap correctly.
- **Shaping** (`lib/scene.dart`).
  - Walls by height: planks (1–2 storeys), brick (3–4), stone (5–6), using
    Urizen wall, window and door tiles. Their transparent pixels are filled with
    a mortar or glass colour.
  - Ground floors that face open land to the south get doors (at least one per
    connected structure). Windows are scattered on other floors.
  - Equal-height runs split into houses: roofs at most two cells deep, and seams
    along a row where a hash says one house ends. Each house picks its own roof
    colour and wall variant.
  - Code-drawn gabled roofs: an east–west ridge highlight, a darker back slope,
    tile courses with staggered joints, a dark eave and gable edges.
  - Soft shadows fall east, with a contact shadow below each front wall. Props
    on built cells are hidden.
- **Cost.** The scene is recorded into one picture whenever the town changes.
  About 20 ms on the VM for 1,163 built cells (slower in JavaScript). Per-row
  caching is an option in milestone 7 if big towns hitch.
- **Dev aid.** `tool/screenshot.mjs` replays mouse input from
  `MOUSE='[["down", x, y, "left"], ["move", x, y], ["up", x, y]]'`.

## Milestone 3a · Emergent details (done)

Owner decisions (18 December 2026): split milestone 3 into 3a (instant details)
and 3b (slow growth); one town-wide path network; dirt paths turn to cobbles
where they are busy; code-drawn bridges are fine; draw whatever the sheet lacks
in code; lamps stay unlit until milestone 5.

- **Model** (`lib/details.dart`). `Details(town)` derives everything from the
  terrain and the blocks, so the same seed and edits give the same town. Each
  detail has a stable key while it exists.
- **Paths.** Each door's doorstep joins one network. A single incremental
  Dijkstra run (4 directions) reaches each doorstep from the nearest part of the
  network. Costs: meadow 1, beach 1.4, forest 1.8, wetland 2.5, gardens 6, river
  8 (a bridge), plus slope. Water, rock and buildings are impassable. Paths use
  the Urizen road set (row 11: straights, corners, T-junctions, crossroads;
  half a straight for dead ends), recoloured to dirt with a darker lip. Busy
  paths, near tall buildings or in dense blocks, fill the road shape with the
  sheet's cobblestone pattern.
- **Along paths.** Lamps (Urizen streetlamps) at corners, junctions and about
  every sixth cell, kept apart. Signposts at some junctions. Code-drawn benches
  beside gardens or water.
- **Courtyards.** An open cell walled in on 3–4 sides becomes a garden (a well,
  a tree, a pot and a table, or flowers and a shrub). Doorsteps take priority.
- **Water.** Each structure touching the sea, shallows or a lake gets one jetty
  of 1–3 planks. Jetties of 2 or more get a moored skiff.
- **Houses.** Washing lines across one-cell gaps between houses. Chimneys on
  some roofs. A belfry on any 5–6 storey stack taller than all 8 neighbours.
  Fenced yards with vegetables, chickens, goats or dogs beside small houses.
  Barrels and crates by doors near water, flower pots elsewhere.
- **Props.** Wild trees and flowers make way on path, garden and yard cells.
- **New sprites.** `streetlamp-a/b`, `bridge-ew/ns`, `signpost`, `flower-pot`,
  `garden-table`, `road-*` (13), `cobble-a/b` and the `tex-*` ground textures,
  found by searching the old Urizen labels.
- **Animation.** New details pop in with a slight overshoot and removed ones fade
  out over 0.4 s. They are drawn over the scene while animating, then recorded
  into it.
- **Cost.** About 30 ms on the VM to derive details for an extreme town (1,287
  blocks, 490 doors). Small towns cost far less.

### 3a revision · Urizen ground and roads (done)

Owner decision (18 December 2026): a hybrid art rule. Use the Urizen sheet
wherever it works; draw in code only where it does not fit (water depth, coasts,
rivers, roofs, shadows, and later clouds, mist, rain and lighting). Say clearly
which is which.

- **Ground textures.** `tool/sprites.py` writes 1-bit masks of the sheet's ground
  tiles into `atlas.json` (`masks`). The painter stamps them over the painted
  colours, darkening by 8–16%: grass on meadow, leaves and grass on forest, the
  swamp tile on wetland, sand and gravel on beaches, stones and grit on rock.
  Each cell picks a variant, mirrors it and shifts it by hash, and some patches
  stay bare, so the pattern never reads as a grid. Faint ripple marks (r5c18–19)
  sit on some open-water cells.
- **Paths** now use road tiles (see above) and route in 4 directions.
- **Still code-drawn:** water colours, foam, coasts, rivers, hill shading, roofs,
  shadows, jetties, benches, washing lines and chimneys.

## Milestone 3b · Growth over time (done)

Owner decisions (18 December 2026): time controls on keys now (the settings
menu comes in milestone 7); trees take about 12–20 real minutes at ×1 to mature;
unused paths are grassed over slowly; faint code-drawn ivy is fine; no wild
growth away from the town until seasons.

- **Clock.** One game day is 150 s at ×1. Space pauses; `-` and `+` step
  through ×½, ×1, ×2 and ×4. A small label in the lower left shows the new speed
  for a moment. The day has no visual effect yet (that is milestone 5).
- **Age only.** `Town.builtAt` records the day each cell was first built (extra
  storeys keep it; removing the last storey clears it). `Growth(details, day)`
  in `lib/growth.dart` decides everything from the seed, the blocks, their ages
  and the day; it also reports the next day anything changes, so the scene is
  only re-recorded then. Nothing is simulated step by step.
- **What grows** (Urizen sprites unless noted):
  - ½–1 day: flowers either side of each doorstep, and extra garden flowers.
  - 1–3 days: vegetable plots beside some small houses.
  - Trees seed themselves 2–4 cells from homes (14%, 10% and 6% of cells by
    distance; meadow, forest and wetland only; never beside a path): a shoot at
    1–2 days, a shrub at 3–4, then an oak or a round tree at 5–8.
  - Ivy (code-drawn) creeps up the ground floor of a third of houses after 5–8
    days, and higher 5 days later.
- **Paths wear in.** New path cells start at 35% opacity and become solid over a
  day, in eight steps. Busy paths stay dirt for 3 days before turning to cobbles.
  A path left unused by an edit is grassed over across half a day, unless built
  on (then it goes at once). When a route changes, a short piece of the Urizen
  crossroads keeps the old branch joined to the new road until it fades.
  This detail only affects the drawing.
- **Dev aid.** `?daylen=SECONDS` shortens the day, to watch growth quickly.
- **Not yet.** Nothing is saved, so a reload starts a fresh town (milestone 7).

## Milestone 4 · Residents (done)

Owner decisions (18 December 2026): residents step out of their own doors; one
per footprint plus one per two extra storeys, at most 200; humans only; the list
of places below; their routes are not part of the deterministic town; cats, dogs,
ducks and moving yard animals are in.

- **Who** (`lib/residents.dart`). Each built cell of a structure with a door
  houses `1 + (storeys - 1) ~/ 2` people, arriving from half a day after it is
  built (0.2 days apart). Sprites are the sheet's white humans (rows 0–1), tinted
  in eight clothing colours; 60% are empty-handed, the rest carry the item in
  their column. A dark 1 px outline and a soft shadow (code-drawn) keep them
  readable.
- **Moving.** A* over the grid in 4 directions: paths and jetties cost 1,
  gardens and yards 2, open land 5, rock 8; buildings and water are blocked.
  Walkers bob 1 px per step and face where they go; speed follows the time
  controls, and pause stops them.
- **What they do,** chosen at random with no schedule: visit a door, sit on a
  bench, fish from a jetty end (with the sheet's rod), tend a garden or yard
  (with a pitchfork), stand at a junction, step off to a grown tree, go home and
  indoors for a while, or stroll to any path. Two walkers who meet sometimes stop
  and face each other for a few seconds.
- **Edits.** Someone standing where you build steps to the nearest open cell; a
  route that gets built over is re-planned. When a home goes, its residents walk
  to the nearest door and go in (or fade where they stand if none is left).
- **Animals.** A cat or dog per eight structures (up to six) roams the paths and
  sits about. Up to six ducks paddle on lakes and shallows near the town. Yard
  animals shuffle around their yards instead of standing still.
- **Drawing.** The scene is now a base picture plus one picture per cell row;
  people and animals are drawn between the rows, so they pass behind buildings
  further south.
- **Cost.** For a 680-house town (200 people, 112 animals): about 19 ms to
  re-sync after an edit and 0.16 ms per frame to move everyone, on the VM.
  Drawing is about 1,500 small sprite draws per frame; browser frame rate not
  yet measured.

## Milestone 5a · Day, night and lighting (done)

Owner decisions (18 December 2026): split milestone 5 into 5a (day and night)
and 5b (seasons and weather); a day of dawn 10%, day 55%, dusk 10%, night 25%;
a readable blue night; seasons of 5 days starting in spring (5b); weather mostly
clear (5b); patchy winter snow (5b); the speed label will also show the season
and day (5b).

- **Daylight** (`lib/daylight.dart`), from the fraction of the day only. The
  world is multiplied by a tint: white by day, warm peach at dawn and dusk, and
  `#6c7cb0` at night (about half brightness, bluish). The game now starts
  mid-morning.
- **Lights** (code-drawn). Windows and doors glow warm: each switches on at a
  hashed time in the evening and off at a hashed time in the night (some stay
  on until dawn), so the town goes dark bit by bit. The frame pixels stay dark,
  so the window shape shows. Lamps light a soft pool on the ground. Lights are
  recorded row by row, each row first erasing the lights its buildings hide, so
  nothing shines through a house in front; the picture is added over the
  darkened world and re-recorded every 1/96 of a day at night.
- **Shadows** are their own picture now, re-recorded 24 times a day: they fall
  west in the morning and east in the evening, longest at dawn and dusk, short
  at noon, and gone at night.
- **Residents at night.** Each goes home at a hashed time around dusk and stays
  in until a hashed time after dawn; one in ten are night walkers.
- **Dev aid.** `?time=F` starts at that fraction of the day (0 dawn, 0.8 night).

## Milestone 5b · Seasons and weather (done)

- **Year** (`lib/seasons.dart`). Four seasons of 5 days (a year is about 50
  minutes at ×1), starting in full spring. Each later season blends in over its
  first half day. The speed label now reads e.g. "×2 · Spring, day 3".
- **Ground.** The painted ground is recoloured as it is drawn (a colour matrix
  blended by season weight), not repainted: fresher in spring, warmer in autumn,
  muted and cool in winter.
- **Plants** (sprites, recoloured). Each plant turns at its own hashed moment:
  - Spring: pink blossom on some trees; extra flowers across the meadows.
  - Autumn: leaves orange, gold or red; some grasses gold.
  - Winter: deciduous trees become the sheet's bare `oak-winter`; grasses,
    spruces and vegetables frost; flowers and water lilies disappear.
- **Snow and ice** (`lib/snow.dart`, code-drawn). A layer at 4 sub-pixels per
  cell (3 px each), using the terrain painter's warp so ice edges follow the
  shore. Snow is patchy on land and builds over winter's first day, in eighths;
  lakes and shallows freeze; the sea and rivers stay open. It melts over
  spring's first half day. Paths stay clear. Roofs collect ragged rows of snow,
  more on the back slope. About 20–30 ms on the VM per level.
- **Weather** (`lib/weather.dart`, code-drawn). One sky per half day, by seed:
  clear 50%, cloudy 25%, rain 15% (snow in winter), fog 10%; the first is always
  clear, and each blends in from the last. Effects are anchored to the world
  so they do not slide with the camera, and move in real time:
  - drifting cloud shadows (more and darker when cloudy) and a slight dim;
  - rain streaks and rings on water; falling snowflakes;
  - banks of fog and a pale wash;
  - falling leaves in autumn; fireflies on summer nights.
- **Dev aids.** `?time=DAY` starts on any day (0–5 spring, 5–10 summer, 10–15
  autumn, 15–20 winter; the fraction is the time of day). `?weather=NAME` fixes
  the sky (clear, cloudy, rain, snow, fog).

## Milestone 6a · Audio engine, ambience and effects (done)

- **Engine** (`lib/sound.dart`). Web Audio through the official `web` package,
  behind a conditional import, so tests on the VM get a silent stub. It starts
  on the first click or key press, because browsers block audio before that.
  The clips in `web/audio/` (CC0, Ogg, with AAC copies
  for Safari; see `CREDITS.txt`) are fetched and
  decoded then. Very first clicks can be silent while the clips load.
- **Ambience** (`lib/ambience.dart`, pure and tested). About 400 cells in view
  are sampled four times a second, and each loop eases to its new level
  (about 1.5 s):
  - waves (spaced one-shots every 2.5–5 s) by how much coast is in view;
  - river (and lakes, softer) by water in view;
  - birds by day near trees and meadows, quieter in rain and winter;
  - night insects, except in winter;
  - rain with the rain;
  - wind always faintly, more with cloud, fog, snow and winter.
  Zooming in brings near sounds forward a little. Each loop starts at a random
  offset.
- **Effects.** A soft knock when building (pitch rises with the storey), a
  softer one when removing, a faint scrape when a new path appears (at most
  every 1.5 s). At most two effects per quarter second during strokes.
- **Controls.** M mutes and unmutes everything (with a toast). Dev aid:
  `?audio=ambient|music|off` (`off` starts muted).
- [Unverified] How the mix sounds (not heard by the
  builder of this step).

## Milestone 6b · Generated lo-fi music (done)

- **Composer** (`lib/music.dart`, pure and tested). Each piece is seeded by
  the world seed and its number:
  - a key, 68–79 bpm (slower at night), swing, and a 4-bar progression of
    jazzy 7th and 9th chords (major or minor pools);
  - rootless electric piano voicings, each led smoothly from the last;
  - a rhythm for the chords, a 2-bar pentatonic tune, and whether a pad plays.
  The form is intro, then A, A, B, A, break, A, B, B and so on to 3–5 minutes,
  then an outro and a held last chord. Bars are written just in time, so the
  current mood shapes each one.
- **Mood** (`Mood.at`). Time of day and the sky set:
  - energy: full drums with hats by day; kick and snare only when low (night,
    fog, rain);
  - brightness: the low-pass on the music opens by day and closes at night
    and in rain;
  - the chance of a minor key: higher at night, in autumn, winter and rain.
  Seasons add colour: wintry chords hang (maj7#11, sus), summer's stretch
  (13ths); spring and winter favour a bell for the tune.
- **Player.** The first piece starts 4 s after sound starts. Each piece is
  followed by 1–3 minutes of ambience only. Notes are scheduled 0.6 s ahead of
  the audio clock; if the tab was hidden it picks up afresh. Ambience drops to
  70% while music plays.
- **Synth** (`lib/sound_web.dart`, all code-made):
  - electric piano: soft FM (a sine pushed by a fading sine); bell: FM at
    3.5×;
  - bass: sine plus a little triangle; pad: two detuned saws, low-passed;
  - drums: pitch-dropping sine kick, noise snare and hats;
  - shared tape wobble (6 cents), a small generated room, a soft compressor;
  - the original vinyl crackle was removed in 7c after the playtest.
- Checked in headless Chromium: plays without errors, output peak about 0.3.
  The owner approved the generated music on 19 December 2026.

## Milestone 7a · Loading, local saves and the corner menu

Owner playtest (19 December 2026). Keep the generated music and the current
look and feel. Make camera controls easier to find and let towns develop more
varied architecture from placement, surroundings and height.

- **Loading.** The HTML screen stays up until the first world render, then
  fades away. The title sits above Urizen trees, houses and a walking
  resident from the game's atlas. CSS draws the ground line and animates the
  walker and loading text. Reduced motion disables those animations.
- **Worlds.** Browser local storage holds one JSON record per seed and a list
  of eight recent seeds. Opening the base URL resumes the most recent world.
  Open an older world by entering its seed or using `?seed=N`. New random
  worlds skip occupied seeds. Clearing site data removes the saves.
- **Autosave.** Save at first render, two seconds after edits or settings
  changes, every 30 seconds, on hide and before switching. Save heights in
  insertion order, build dates, active and fading paths, day, speed and pause.
  Volumes, mute and the first-build hint are shared across worlds. A damaged
  save is left intact. The `?time=` developer preview starts empty and unsaved.
- **Interface.** Top-right menu with a code-drawn frame, world picker, time
  controls, separate music and sound sliders, mute and controls help. Escape
  or click outside to close. The hint fades after the first successful build.

## Milestone 7b · Screenshots, touch and camera controls

- **Screenshots.** Press P while playing or choose Save PNG in the menu.
  The game renders the same view at twice the logical width and height,
  without the interface or pointer outline. The download uses
  `roag-<seed>-<season>-day<N>.png` with the day within the season.
- **Touch.** The code-drawn Build / Remove switch uses the existing menu
  frame and palette. Tap to edit, or drag to paint or erase. The first
  contact waits for release or 8 logical pixels of movement before editing.
  A second finger ends the stroke. Pan and pinch together around the midpoint
  until a finger lifts. Lift both before starting another edit.
- **Mouse.** Hold Space and left-drag to pan. Releasing Space without a pan
  toggles pause. Middle drag, keyboard panning and trackpad gestures remain.
  A stroke beginning on a wall follows the row of the picked building, just
  as a stroke beginning on its roof does.

## Milestone 7c · Performance, visual polish and sound

- **Terrain.** Reuse interpolated noise rows between lattice boundaries.
  Sample depth, light and ground colour from the same four cells. Resolve
  texture shifts once per cell. The RGBA output matched 7b byte for byte on
  seeds 1, 36 and 42.
- **Drawing.** Skip offscreen rows and movers, allowing for tall buildings
  and smoke. Draw the six code-made roof colours at both depths once into
  a small sheet. Snow and seams still depend on the building.
- **Motion.** Edited buildings squash and stretch around the base for 240 ms.
  Removing the last block shrinks the cottage away. The town changes at once
  and saves contain no animation state.
- **Atmosphere.** Code draws short water glints below ice and boats, and
  chimney smoke at night and in winter. Smoke follows the chimney cap and
  renders behind nearer houses. It turns cool grey against daytime snow
  and pale after dark. A pair of Urizen hawks (row 14, column 6) glides
  west in daylight, fading out in rain and snow.
- **Audio.** Keep the seeded composer and four-second lead-in. Ease in the
  ambient loops and fade each piece in from silence. Remove the vinyl hiss,
  clicks and pops. Building uses a quieter, low-pass filtered CC0 sample
  with varied pitch, gain and cutoff, plus a short descending sine that
  also works before the sample loads. [Unverified] how the mix feels and
  whether the buzz the owner heard is entirely gone.

### Chrome profile · 19 December 2026

Profiled before the last smoke colour adjustment. Headless Chrome ran the
release builds at 1100 × 700 on seed 1 with clear weather, starting on day
3.3, default zoom. The fixture had three storeys on each buildable cell in
columns 42–85 excluding multiples of five, on even rows 32–62. That gave
503 homes, 1,509 blocks and 200 residents. Timings cover the terrain paint
alone. Frame rates sample animation callbacks for five seconds after warmup.

- With software rendering, three runs per build gave median terrain times
  of 3,016 ms for 7b and 373 ms for 7c. The 7c range was 302–382 ms, above
  the 300 ms goal. Frame rates varied from 5–13 fps and 11–12 fps respectively.
- With the default Apple M3 Metal renderer, one run per build measured
  45.7 fps for 7b and 59.2 fps for 7c. The 7c terrain paint took 366 ms.
  These short samples describe this workload only.

## Milestone 8a · Houses and neighbourhoods

Owner decisions (19 December 2026). Keep adding and removing blocks as the
only building actions. Use predictable shapes and surroundings, with seeded
cosmetic variation. Give neighbourhoods their own character. Raise the limit
to eight storeys. Architecture is derived on load and after edits, so older
towns keep their blocks, ages and paths in the same save format.

- **Houses.** Line up two equal stacks on the same level for a shared roof.
  Three or more across form a terrace with alternating gables and dormers.
  Two-storey pairs across and two-storey terraces get balconies. An isolated
  2×2 square of equal height shares a single hipped roof. Land and stilts
  have different base levels and keep separate roofs.
- **Gardens.** Step down from a taller stack to a single or paired roof on
  its left, right or front for a planted deck. Leave an open land cell with
  at least three built neighbours for a courtyard. An arch frames its open
  southern end or sits on the front wall. Doorsteps keep their paths.
- **Neighbourhoods.** Look within two cells of the north-west roof tile.
  Beaches and sea give weathered timber up to three storeys and favour
  teal and slate. Elsewhere, six or more built cells in that square give
  brick even at low heights, with more slate and plum. Rural homes favour
  warm terracotta and ochre. Tall stacks still turn to stone.
- **Art.** Urizen supplies the walls, windows, doors, plants and a recoloured
  arch (row 3, column 28). Code draws roof profiles, dormers, planted decks,
  rails, shutters and flower boxes. Snow spans the shared roof.

## Milestone 8b · Special buildings and landmarks

All thirteen forms are visual. The game derives them from the blocks, terrain,
paths, courtyards and jetties each time the layout changes. Edits can undo a
landmark. No new controls or save fields are needed.

### Building guide

Numbers below are storeys. Read a row from west to east. For a church or
castle, leave both ends of the row clear. An isolated stack has no other
buildings within two cells, including diagonals. A peak is taller than all
eight immediate neighbours.

| Building | How it appears |
|---|---|
| Farmhouse | Isolated 2 on a 3×3 patch of meadow |
| Windmill | Isolated 3 on a 3×3 patch of meadow |
| Watchtower | Isolated 4 away from the sea |
| Bell tower | Peak of 5–8 with fewer than three other built cells within two cells |
| Clock tower | Peak of 5–8 with at least three other built cells within two cells |
| Lighthouse | Peak of 4–8 in or touching the sea or shallows, ahead of other towers |
| Boathouse | 1 or 2 on stilts in shallow water |
| Harbour warehouse | Two or more adjoining land stacks of the same height (1 or 2), with a jetty on that frontage |
| Market hall | The same low frontage facing a courtyard to the south, ahead of a warehouse |
| Shop | A remaining 1 or 2 with a door on a connected busy path, even before cobbles wear in |
| Church | 2–4–2 on land |
| Castle | 5–3–5 or 5–3–3–5 on land. Either outer tower can be up to 8 |
| Aqueduct | Two land stacks of 3 across one to three empty water cells on the same row |

The aqueduct spans open water without occupying it. Jetties stay clear of
the piers. Raising a block in the shallows under a span breaks it.

### Art

Urizen supplies the clock, bell, cross, lookout, battlements, stall, hanging
sign, wheat, wheel, boats, cargo, arches and wall pieces. Code draws the
striped cloth, produce, timber framing, sails, flags, spires, stained glass,
lighthouse bands and lantern, shutters, channel and piers. Covered windows
stay dark behind new façades.

## Milestone 8c · Architectural animation and seasonal details

- Windmills turn once every 20 seconds. Flags ripple and hanging signs
  swing from fixed brackets. Like smoke, these keep moving while paused.
  The game paints them between cached rows so nearer buildings hide them.
- Clock hands follow game speed and pause. Noon falls halfway between the
  middle of dawn and the middle of dusk, at day fraction 0.375.
- At dusk, shop and market awnings glow and lighthouse lanterns light up.
  A slow sweep follows the nearby sea and shallows beneath the buildings.
- Snow gathers on spires, battlements, ledges, awnings and aqueduct rims
  using the existing winter cover. Two-storey balconies sprout leaves after
  one to two days and bloom after three to five. Flowers retreat in winter.
  The seed and the cell’s original build date determine growth.
- Urizen supplies the signboard and post, clock rim, shoots and flowers.
  Code draws the bracket, sails, flags, clock hands, snow and lighting.

## Milestone 9a · Streets and public spaces

Owner decisions (19 December 2026). Public spaces emerge from the buildings.
Keep boat routes navigable, occupations purely visual and occasional moments
grounded with a little whimsy. Look for complementary CC0 pixel art on itch.io
where Urizen falls short. The existing sheet covers 9a.

### Building guide

- Leave a square of clear land with buildings along at least two thirds of
  each of three sides. A **3×3 or 4×4** opening gets a paved square and a
  fountain. A **5×5 to 7×7** opening becomes a park. Larger openings take
  priority where candidates overlap. A single enclosed cell stays a courtyard.
- Roads go around fountains. People can linger beside the water and sit
  on benches. Lamps, trees and planting line the edges where space allows.
- A river crossing starts as a wooden footbridge. After three game days on
  the same route it turns to stone if at least six building cells lie in
  the surrounding 7×7 area. Rural crossings keep their planks.
- Leave a strip of one or two dry cells between at least three buildings
  in a row and a straight stretch of sea or lake for a promenade. On the
  north side leave two cells behind one-storey houses so the walk clears
  the roofs. It has lamps and benches, and leaves the water open for jetties.
- Leave space beside a market hall for stalls or a shop for outdoor tables.
  Both keep off paths, courtyards and doorsteps.
- Isolated meadow farmhouses get fruit trees on one side and grain on the
  other. Windmills get corn and wheat. Plots give way to buildings and paths.
  Fruit trees blossom in spring and crops disappear under winter snow.

All placements follow the blocks and terrain. Bridge wear uses the existing
path dates. There are no new controls or save fields.

Urizen provides the fountain, bridges, cobbles, lamps, trees, flowers, crops,
awning, chairs and tables. Code draws the fountain basin, pavement borders,
lawn tint, boardwalk, benches, crop furrows, fruit, stall stripes and produce,
table accents and bridge decks beneath the sprites.

## Milestone 9b · Waterfront life and navigable boat routes

- **Docks.** Build at the edge of the sea or a lake. One jetty grows from
  each connected structure. Harbour warehouses get a wider timber pier up
  to three cells long with a crosspiece where the water is clear.
- **Ferries.** Build two separate waterfront structures along connected
  water. A ferry with a red roof shuttles between free berths, pausing at
  each end. The boats are scenery and carry no simulated passengers.
- **Fishing.** Skiffs take the remaining berths, head out up to 6–10 cells
  and return. A seabird circles each skiff away from shore by day. Up to
  three sailboats drift along uninterrupted stretches of deep sea.
- **Navigation.** Rebuild routes on edits. Search seas, shallows and lakes
  across cell edges, keeping clear of land, buildings, docks, aqueducts
  and crossings. River channels are too narrow for boats. Each trip has
  its own water cells. Up to 16 docks with free berths participate, in
  map order. Routes can change immediately when the shoreline is edited.
- **Time.** Boat positions follow the game day, speed and pause. The seed,
  layout and build dates reconstruct trips on reload. Routes touching
  shallows or lakes hold at the dock from half snow cover until thaw.
  Bobbing, birds, reflections and waterwheels follow real time like smoke.
- **Watermills.** A two-storey building without another landmark gets a
  turning wheel beside an open river to its south, east or west. Bridges
  and aqueducts take priority. A river cell fits one wheel.
- **Art.** Urizen supplies the skiff, sailboat, wheel, timber planks and
  recoloured bird. Code draws pier posts, wheel backing, cabin, pennants,
  wakes, ripples and broken reflections beside lit waterfront buildings.

## Milestone 9c · Street life, visual occupations and wildlife

- **Street life.** In daylight, residents sometimes walk to a nearby park
  or promenade, or pause facing a fountain or café table. Each stopping
  spot takes one visitor at a time. Passers-by can still walk through.
- **Occupations.** Watch for baskets on the way to shops, market halls
  and stalls, crates bound for warehouse doors and pitchforks in the
  fields. Farmers bend over the crops and stop visiting when the snow
  covers them. These are chance outings. Nobody has an assigned job,
  inventory or schedule.
- **Wildlife.** Up to five rabbits hop through meadow and forest near
  town and up to four crabs scuttle on beaches. They keep clear of paths,
  buildings and public spaces. Up to six golden butterflies flutter around
  orchards and flowers in spring and summer daylight.
- **Time and edits.** Movement follows game speed and pause. Removing a
  destination cancels the visit. Animals fade out if they lose their
  habitat. Like other wanderers, they start fresh on reload.
- **Art.** Urizen supplies the people, pitchforks, baskets, crates, rabbits,
  crabs and recoloured butterflies. Code draws the outlines and shadows,
  moves the sprites and folds the butterfly wings.

## Milestone 9d · Occasional atmospheric moments

- **Timing.** Each five-day season has two chances for a daytime moment,
  one for lanterns, one for shooting stars and one quiet day. The seed sets
  the order and start times. Rain, fog and snowfall hide the effects.
  Everything follows the saved day, including pause, with no extra save
  fields, prompts or rewards.
- **Daytime.** A spring breeze carries pink petals. In summer, balloons rise
  from a fountain, market stall or park. Seven birds cross in a V in autumn.
  Winter sunlight catches patches of snow and ice beneath the town.
- **Evening.** Five lanterns drift up from a fountain or dock at dusk.
  On a clear night three shooting stars can pass overhead. The flock and
  stars pass near the first remaining block, or the map centre on empty land.
  Without a launch site, balloons and lanterns skip their turn.
- **Art.** Urizen supplies the balloons, hawks, sparkles and lanterns.
  Code draws the petals, lantern light, halos and shooting stars.
- **Preview.** Use seed 36 and clear weather. The day values for petals,
  balloons, birds, frost, lanterns and stars are 0.381, 7.28, 12.289, 15.38,
  8.795 and 6.923 respectively. The unsaved `?time=` preview starts empty,
  so use a town with a fountain for balloons and lanterns.

## Milestone 10a · Named towns

- **Creation.** First play and **New town** open a village at dusk. Type up
  to 24 characters or try **Random name**, then press Enter or **Create Town**.
  An unfinished name creates no save. Returning players resume the last town.
- **Landscape.** The name alone determines the seed. Trim and collapse
  whitespace, then hash the lowercase UTF-16 units with the same 32-bit
  arithmetic as the terrain. Set the high bit to stay clear of the old random
  seed range. Keep the player's capitalisation for display.
- **Saves.** Check the seed directly in browser storage, even outside the
  eight recent towns. Offer **Reopen Town** or **Choose another name** for
  an occupied seed, including a collision with another name or numeric
  world. Existing saves and numeric links keep their original seeds.
- **Art.** The trees, houses, council house and skiff are tinted Urizen
  sprites. Code draws the sun, clouds, hills, shoreline, water, reflections
  and form controls. The screen shares Pixeloid Sans and the loader palette.
- **Next landscapes.** 10a uses the temperate generator. Add tundra and
  desert in 10b, then mushroom forest and crystal highlands in 10c. Give
  each distinct landforms, plants, weather and building materials. Keep
  the same building controls and preserve the land under saved towns.

## Milestone 10b · Tundra and desert

- **Selection.** The menu shows the landscape alongside the season. Named
  seeds occupy the upper half of the 32-bit range. Remainders 0 and 1 after
  division by five give tundra and desert respectively. The other three
  gave temperate land in 10b. Seeds outside that range stay temperate.
- **Saved land.** Save the landscape with the town. A missing landscape
  means temperate, including named towns from 10a. Restore this choice before
  generating terrain and checking buildings. A new player can therefore get
  different land from an older save of the same name. Unknown landscapes
  leave the original save untouched.
- **Tundra.** Long ridges enclose meltwater lakes. Spruce, clusters of pines,
  low shrubs and heather grow between patches of stone. Fog and snow are
  frequent. Summer brings rain and a thaw. Low houses use weathered timber,
  taller ones use grey stone, with red and blue roofs.
- **Desert.** Wind-shaped dunes surround deep basins and a single river.
  Palms cluster by fresh water. Cacti and dry grasses grow on open sand.
  Dust drifts across the ground, rain is rare and winter stays free of snow.
  Houses use clay brick and sandstone with baked clay and glazed tile roofs.
- **Art.** Urizen supplies the cactus, pine cluster and two sand textures
  alongside the existing plant, stone and wall sprites. Code shapes and
  shades the land and draws the water, weather, dust, snow, ice and roofs.
- **Preview.** Try **Frostfall** (3793781010) and **Amber Dunes** (3307111766).
  Use `?seed=3793781010&time=1.3&weather=snow` or
  `?seed=3307111766&time=1.3&weather=dust` for an unsaved weather preview.

## Milestone 10c · Mushroom forest and crystal highlands

- **Selection.** New named towns now use all five remainders. Tundra (0),
  desert (1) and temperate land (2) keep their assignments. Mushroom forest
  uses 3 and crystal highlands uses 4. Existing saves keep the landscape
  recorded in 10b, including temperate worlds with remainders 3 and 4.
- **Mushroom forest.** Rounded hollows hold ponds surrounded by willows,
  moss and groves of spotted caps. Rain, fog and drifting golden spores
  alternate with clear spells. The forest stays snow-free. Buildings use
  reddish timber and dark brick with cap-red and moss-green roofs.
- **Crystal highlands.** Steep faces separate shelves of lavender grass,
  indigo spruce and crystal outcrops. Light glints across the slopes between
  clear spells, clouds and showers. Winter brings snow. Pale stone houses
  have violet, blue and turquoise roofs.
- **Art and light.** Urizen supplies both mushroom shapes, two crystal
  layers, foliage, sparkles, ground textures and walls. Code shades the land,
  water, roofs and sprites, draws airborne spores and adds warm or cool
  halos to large specimens at night. Tall props shrink near doors and paths. Their
  glow returns when the space opens up. Building and removal work as before.
- **Preview.** Try **Toadstool** (2547446903) or **Quartz Peak** (3929933799).
  Use `?seed=2547446903&time=.86&weather=spores` or
  `?seed=3929933799&time=.86&weather=glints` for unsaved night previews.

## Milestone 11 · Regional architecture

The owner chose both regional styles and more kinds of buildings. Keep the
three natural landscapes grounded and give the two fantasy landscapes more
magic. Players discover buildings by experimenting with blocks. There are
no unlocks, placement previews or in-game guide. Existing towns take on the
new art automatically, keeping their seed, terrain and placed blocks.

## Milestone 11a.1 · Houses

- **Temperate.** Pitched tile roofs have stepped ends. Timber posts and
  braces frame the walls. Shutters, flower boxes and ivy remain.
- **Tundra.** Steep gables carry snow over heavy timber posts, small windows
  and stone footings.
- **Desert.** Arched sandstone openings sit below a flat terrace with a
  raised rim and striped shade cloth.
- **Mushroom forest.** Rounded spotted caps sit over curved timber frames
  and honey-coloured panes.
- **Crystal highlands.** Faceted roofs carry crystal spires. Pale columns
  flank arched windows with blue light at night.
- **Joining.** A pair or a two-by-two house shares a single silhouette.
  Shops can tuck their awnings under it. Other landmarks keep their roof
  treatment. Stepped blocks still grow planted terraces. The clickable
  area stays the full block, including the corners above a sloping roof.
- **Art.** Urizen supplies walls, doors, windows, the spotted cap cut from
  the mushroom sprite, both crystal layers and plants. Code draws the roof
  slopes, tile courses, cap undersides, facets, parapets, shade cloth,
  braces, posts, footings, trim, chimneys, shadows, snow and light.

## Milestone 11a.2 · Eight shared buildings

All five landscapes use the same shapes. The roof, materials and windows
come from the local house style. Read each complete row of dry land stacks
from west to east. Changing a height or extending a row can change the
building immediately. A shop can join a row, but a watermill, aqueduct or
other existing landmark takes priority. These rules stay out of the game UI.

| Building | Storeys | Details |
|---|---|---|
| Bakery | 1–2–1 | Loaf, wheat, striped awning and smoking chimney |
| Blacksmith | 1–3–1 | Anvil, glowing forge, iron beam and smoking chimney |
| Inn | 2–3–2 | Tankard between two lanterns that light at night |
| Schoolhouse | 2–1–2 | Clock, school bell and open book |
| Library | 3–2–3 | Open book between tall shelves |
| Theatre | 2–3–3–2 | Harp and lute, velvet curtains and a lighted marquee |
| Courthouse | 3–4–3 | Scroll, stone arches and pale columns |
| Guild hall | 4–3–4 | Gold banners and a central shield |

The school clock follows the same time as the clock tower. Signs cover
upper windows, leaving ground-floor doors and windows available. Saved
towns derive the buildings from the same blocks with no new save fields.

Urizen supplies the emblems, instruments, shelves, banners, wheat, flames,
bell, lanterns, clock face and stone arches. Code draws the shopfronts,
awning stripes, beams, book colours, curtains, columns, marquee, clock
hands, chimneys, smoke, snow and night lighting.

## Milestone 11a.3 · Landmarks of the three natural landscapes

Five new rows have a different meaning in each landscape. The same
recognition rules as 11a.2 apply, including priority for existing
landmarks. A row can face either way. The saved landscape determines
the result even when the name would generate different land today.

| Storeys | Temperate | Tundra | Desert |
|---|---|---|---|
| 1–2–2–1 | Greenhouse | Bathhouse | Oasis pavilion |
| 2–4–4–2 | Town hall | Mountain lodge | Domed palace |
| 1–1–2 or 2–1–1 | Vineyard | Icehouse | Windcatcher |
| 2–1–1–2 | Water garden | Timber longhouse | Caravanserai |
| 1–4–1 | Clockwork workshop | Hearth hall | Minaret |

The town hall clock follows the day. The workshop cog keeps turning
while paused. Bathhouse chimneys and the hearth hall use the existing
smoke effect. The hearth glows at night. All are visual details derived
from the blocks. There are no additional controls, unlocks or save fields.

Urizen supplies the plants, fruit, barrels, fountains, busts, banner, clock
face, cog, boilers, tubs, peaks, logs, shields, hearth, flame, wagon and
arches. Code draws glass panes, trellises, pools, roof slopes, domes,
ice blocks, chimneys, vents, awnings, balconies, stonework, trim, clock
hands, shadows, smoke, snow and light.

## Milestone 11a.4 · Landmarks of the two fantasy landscapes

The five shapes from 11a.3 now have local forms in every landscape.
Existing towns use their saved landscape. The same rules for complete
rows, mirrored placement and waterfront priority apply.

| Storeys | Mushroom forest | Crystal highlands |
|---|---|---|
| 1–2–2–1 | Mushroom library | Crystal observatory |
| 2–4–4–2 | Lantern tree | Crystal cathedral |
| 1–1–2 or 2–1–1 | Hollow stump inn | Floating shrine |
| 2–1–1–2 | Glowcap nursery | Geode hall |
| 1–4–1 | Spore tower | Prism tower |

Golden spores rise over the tower. The shrine hovers above a fixed
plinth and a glint crosses the prism. These details keep moving while
game time is paused. Night lighting gives the tree, nursery and spore
tower a warm glow. The cathedral, shrine, geodes and prism glow blue.

Urizen supplies the mushrooms, trees, books, lanterns, tankard, stars,
telescope, globe, cave mouths, arches and crystals. Code draws the roofs,
stump rings, beams, shrine frame, ledges, trim, snow, light, drifting
spores and moving glint. All five landscapes keep the same block controls.

## Milestone 11b · Regional streets, gardens and building connections

Busy roads still take three days to turn from dirt into paving. Squares
use the local paving too. Stone bridges, gates and lamp posts pick up
local colours. Crystal lamps cast blue light at night. Court and park beds,
doorstep flowers and balcony plants follow the saved landscape, including
while they fade in. Wild plants keep their existing seasonal rules.

| Landscape | Paving | Plantings | Upper walkway |
|---|---|---|---|
| Temperate | Cobbles | Shrubs and flowers | Timber rail with flowers |
| Tundra | Slate flags | Pines and heather | Covered timber with a snowy top in winter |
| Desert | Sandstone brick | Cacti and sage leaves | Stone rail under a teal awning |
| Mushroom forest | Woven pattern | Coral and mint mushrooms | Spotted cap over timber |
| Crystal highlands | Diamond tiles | Crystals and lilac flowers | Crystal crest over stone |

Two stacks of at least two storeys facing across one dry cell east to west
share a walkway above the lane. It leaves the ground open for paths, people
and building. Lower pairs can still hang washing. Courts, public spaces,
stilts and water crossings keep their own details. Filling the gap removes
the walkway. Opening it restores the connection without extra save data.

Urizen supplies the road shapes, five paving patterns, plants, lamp posts,
arches, bridge, fence, awning, cap and crystal sprites. Code clips the paving
to the road, colours the sprites and draws path edges, bridge decks, walkway
beams, trim, snow, lamp glass and light.

## Milestone 11c · Regional atmosphere

Dawn, dusk and night take their colours from the saved landscape. Full
daylight stays white. Day length, shadow direction, window timing and the
half-day weather cycle stay the same.

| Landscape | Light | On a clear day or night |
|---|---|---|
| Temperate | Peach to blue | Morning mist rises over wetlands, rivers, lakes and shallows. It recedes as snow builds. |
| Tundra | Icy blue and pink | A green and violet aurora moves across the snow at night. |
| Desert | Gold and burnt orange | Midday heat ripples through the sand beneath the town. |
| Mushroom forest | Amber to plum | Golden lights spiral up from tall caps after dark. |
| Crystal highlands | Aqua to violet | Tall crystals cast fans of coloured light at night. |

The effects fade with the weather. Their motion follows real time, even
while paused. Mist and heat sit beneath roads, boats and buildings. Night
effects share the lamp layer so buildings hide the light behind them. Only
the large mushrooms and crystals still visible after an edit emit light.

Urizen supplies the sand textures, caps, crystals and sparkles. Code draws
the changing light, mist, aurora, heat shimmer, floating lights and rays.

For unsaved previews, use `?weather=clear&seed=36&time=.09` for the mist,
seed 3307111766 at .38 for heat, or seeds 3793781010, 2547446903 and
3929933799 at .86 for the three night effects.

## Milestone 12 · Towns with character

The owner chose all four layers. Buildings can occupy up to 5×5 cells
per wing. Neighbourhoods emerge from nearby buildings, density and terrain.
They share themes across landscapes with local architecture, decoration
and activities. Small activities happen regularly and larger celebrations
occasionally. Keep the art to Urizen and ROAG's existing procedural
techniques throughout this milestone.

## Milestone 12a · Multi-row buildings

Use the same add and remove controls. Each complete group of blocks
connected along their edges is read in both directions. The forms below
can turn or mirror. Keep the stacks at equal height unless indicated.

| Footprint | Result |
|---|---|
| L with one-cell-wide arms | Corner house with a gallery wrapping the roof edge |
| U with three complete sides | Courtyard residence with lanterns |
| Hollow rectangle | Cloister with a row of arches and a garden on free interior cells |
| Solid rectangle at least 2×3, one or two storeys | Manor with dormers |
| Same rectangle, three to eight storeys | Civic hall with columns, banners and a regional crest |
| Solid rectangle with at least three levels, stepping by one storey per row or column | Roof gardens on the lower steps. Descend towards the viewer or sideways for the clearest view |
| Ring or filled rectangle with at least two corner towers of five to eight storeys and all other stacks three high | Castle with flags, battlements and local emblems |
| A U or ring around water, or a level group in one of these shapes or a rectangle on stilts | Canal houses with timber landings and ship's wheels |

A level 2×2 on land keeps its hipped roof. Larger solid, level rectangles
divide into adjoining wings of up to five cells per side. Other unmatched
shapes retain the existing house and landmark rules. Roofs join at the
same height and lift. A stilt roof stays separate from one on dry land.
Roads and public squares have first claim on garden space. Water stays
open for the existing docks and routes. Individual blocks remain editable.
Loading a town derives the group from its saved blocks without new fields.

Urizen supplies the walls, windows, plants, arches, lanterns, shields,
banners, busts, wheels, towers and regional emblems. Code draws roof
profiles and joins, dormers, rails, columns, landings, trim, flag motion,
shadows, snow and light.

## Milestone 12b · Neighbourhoods

Build a blacksmith (1–3–1) and put a few homes three rows in front.
Lower its middle stack once to make a bakery. The nearby homes trade
copper trim for striped awnings. Raise it again to bring the workshop back.

Each roof or multi-row wing looks up to four steps north, south, east or
west in total from its bounding rectangle. It needs at least three built
cells including its own and at least one other roof or wing. Nearby
landmarks carry the most weight, followed by docks, public spaces, shops
and courtyards. Influence drops by one per step. Ties between sites go
to the northernmost, then the westernmost. Water, beaches, forest and
wetland within two cells on each axis also influence the result.

| Neighbourhood | Examples | Ordinary homes and doorsteps |
|---|---|---|
| Harbour | Docks, canals, promenades and shores | Blue rails, barrels and crates |
| Market | Bakeries, inns, stalls and low dense streets | Striped awnings, bread and baskets |
| Craft | Blacksmiths, workshops, watermills and guild halls | Studded copper bands, logs and anvils |
| Garden | Parks, cloisters, roof gardens and woodland | Local plants on the eaves, shrubs and flowers |
| Civic | Halls, schools, libraries, squares and tall dense streets | Stepped cornices, busts and lanterns |
| Castle | Fortified walls and watchtowers | Battlements, red pennants and shields |
| Residential | Quiet groups without a stronger influence | Timber brackets, pots and shoots |

Eight nearby built cells count as dense. Three or more of them at least
three storeys high favour a civic centre. Roof colours follow the local
landscape palette. Landmarks and multi-row wings keep their own fittings.
Doorstep decorations leave public spaces and existing street furniture
alone. Edits and reloads recalculate neighbourhoods from the layout.
The controls, routes and save format stay the same.

Urizen supplies the plants and doorstep objects. Code draws the coloured
eaves, rails, awning stripes, brackets, pennants, plinths and shadows.

## Milestone 12c · Local activities and celebrations

Owner decisions (20 December 2026): the recommendations were accepted.
Build it in two layers. Activities and celebrations stay visual, with
no rewards, prompts or save fields.

## Milestone 12c.1 · Local activities

Each structure with a door gets one small doorstep outing from its
neighbourhood. A landmark's own neighbourhood comes first. Residents pick
these by chance, like the 9c outings, one visitor per spot.

| Neighbourhood | Outing | When |
|---|---|---|
| Harbour | Carry a barrel or crate to the door | Day |
| Market | Carry bread to the door | Morning |
| Craft | Hammer at an anvil outside a landmark, or carry logs to a home | Day |
| Garden | Bend over a potted plant | Day |
| Civic | Sit and read a book or scroll on the step | Day |
| Castle | Stand guard with a shield | Day and evening |
| Residential | One home in four has a musician with a lute or harp | Afternoon and evening |

- Café tables and jetty ends hold an evening drink. Half the park lawns
  hold a picnic of grapes.
- Morning runs to .35 of the day, daytime to .66 and evening from .55 to
  .76. Outings already under way finish first. Bedtimes still win.
- **Landscapes.** In the tundra, one residential or garden home in three
  lights a small fire outside at dusk. In the desert, many people go
  indoors from .3 to .45 of the day. In the mushroom forest, people gather
  beside tall caps at dusk. In the crystal highlands, they polish tall
  crystals by day. Up to 12 caps or crystals within six cells of town
  take part.
- **Art.** Urizen supplies the barrels, crates, bread, logs, anvil, pot,
  books, scrolls, shields, lute, harp, mugs, grapes, hearth and sparkles.
  Code draws the anvil sparks, the fire's glow and the sparkle's blink.

## Milestone 12c.2 · Celebrations

- **When.** Once a season, on the evening of the 9d lanterns, from .6 to
  .87 of the day. The lanterns become the finale. If rain, fog or snow is
  due that evening, the celebration and its lanterns move to the next
  evening, once. The seed and the saved day decide this, not the `?weather`
  preview.
- **Where.** The town needs room for 12 residents, counted from the homes,
  and a venue. In order: a fountain square (the cell south of the
  fountain), a park lawn, the front of a market hall, the front of a
  castle, then a promenade. Ties go north, then west.
- **Who.** About two in three residents are invited each evening. Up to 16
  walk over and take one cell each in two rings, facing in. The cells
  straight south stay clear so the centrepiece shows. Bedtime waits for
  them. The first two places are musicians, four on a music night. Everyone
  else dances on the spot. When the evening ends, or the venue is built
  over, they walk home.

| Season | Celebration | Centrepiece | Some guests bring |
|---|---|---|---|
| Spring | Blossom fair | Flowers and a potted plant | Flowers |
| Summer | Harbour night with a harbour neighbourhood, otherwise a music night | Two banners | Mugs on a harbour night |
| Autumn | Harvest feast | A table with bread, grapes and a mug | Mugs |
| Winter | Bonfire | Logs and a flame with a warm glow | — |

- **Bunting.** Two strings of pennants hang over every celebration in
  the landscape's colours.
- **Art.** Urizen supplies the flowers, pot, banners, bread, grapes, mugs,
  logs, flame, lute and harp. Code draws the bunting, the table top and
  the fire glow.
- **Preview.** Seed 36 with a fountain square has its celebrations on days
  1, 8, 11 and 18 (spring to winter). Save a town and set its day to
  that value plus .6, since the `?time=` preview starts empty.

## Milestone 12d · Undo and redo

Owner decisions (20 December 2026): the recommendations were accepted.

- **Steps.** One click-and-hold stroke is one step, and a click or tap is
  a one-cell stroke. A stroke that changes nothing is not recorded. Each
  step keeps the storeys and build date of every cell it changed, before
  and after.
- **Undo and redo** put those cells back exactly. Redo restores the
  original build dates, so residents, growth and anything else that
  depends on age return as they were. Paths that come back keep their
  old dates, wear and stone. Everything else is derived again from the
  blocks. The clock, weather and seasons do not rewind.
- **Rules.** A new stroke clears redo. Nothing happens in the middle of a
  stroke. The history keeps the last 100 strokes for this session only.
  A reload or another town starts it empty. Undo saves like any edit, and
  the save format is unchanged.
- **Controls.** Ctrl+Z or Cmd+Z undoes. Ctrl+Shift+Z, Cmd+Shift+Z or
  Ctrl+Y redoes. In touch mode, Undo and Redo buttons sit beside Build
  and Remove and dim when there is nothing to step to. The help lists
  the keys.
- **Feedback.** Changed cells squash and stretch and play the usual
  build or remove sound.
- **Art.** None. The buttons are text in the menu's style.

## Milestone 13 · More musical variety

Owner decisions (20 December 2026): keep the approved lo-fi style and widen
it. Music comes before deep-water building. No guides of any kind are to be
added anywhere in the game. 13a covers harmony, melody and instruments;
13b covers groove, form, landscape flavour and avoiding repeats.

## Milestone 13a · Harmony, melody and instruments

- **Modes.** A piece in the major family is major (60%), lydian (20%) or
  mixolydian (20%). One in the minor family is minor (65%) or dorian (35%).
  The mood still sets the chance of the minor family.
- **Chords.** 32 progressions across the five modes, some eight bars long.
  New shapes: 6/9, m11, add9 and 7sus. The B section takes a different
  progression from the same mode. One piece in five lifts the key a whole
  step from its last A section to the end. Seasons still colour the chords.
- **Tunes.** A and B have tunes of their own, two or four bars long, on the
  mode's five-note scale. A hums a few notes of its tune in some bars. B
  plays its tune phrase by phrase: as written, moved up or down the scale,
  with some notes left out (sometimes a whole phrase rests), then answered,
  ending on the home note.
- **Bands.** Each piece picks the chords from electric piano (50%), nylon
  guitar, vibraphone or organ; a different lead from electric piano, bell,
  flute, marimba, vibraphone or guitar (spring and winter favour the bell);
  and a round electric bass (60%) or a plucked upright. The guitar strums
  its chords a little slower; the organ holds them.
- **Synth.** All code-made in Web Audio. Marimba: a quick FM knock.
  Vibraphone: two sines with a tremolo. Guitar: a triangle and a soft saw
  through a closing low-pass. Flute: a sine with vibrato, a little reed
  and band-passed breath. Organ: three sine drawbars. Upright: a plucked
  sine and triangle.
- **Checked.** Headless Chromium played seeds 4, 8, 10 and 16 (covering
  every new voice) for 95 seconds with no errors and output peaks of
  0.32–0.44. The owner listened and approved it on 20 December 2026.

## Milestone 13b · Groove, form, landscape and no repeats

- **Grooves.** Each piece picks lazy kick and snare (40%), brushes and a
  shaker (25%), half-time (17%), no drums (10%) or a rare 3/4 waltz (8%),
  which also comps and phrases in threes. When the mood is up, most
  sections end with a short three-note fill on hand drums.
- **Forms.** AABA (45%), ABAC (25%) with a third progression and tune for
  C, through-composed (20%) where the drums, bass or chords sit out some
  sections, and an ambient drift (10%) with no drums, long chords, a pad,
  a sparse tune and bass in only half the sections.
- **Tempo and length.** 60–86 bpm, slower at night. Pieces last two to five
  minutes; a drift lasts two to three.
- **Landscapes** lean the choices without forcing them:

| Landscape | Leans towards |
|---|---|
| Temperate | Electric piano and guitar chords |
| Tundra | No drums or brushes, drifts, bell and vibraphone, more pads |
| Desert | Hand drums for the kick and snare, mixolydian and dorian, guitar, flute |
| Mushroom forest | Lydian, marimba, half-time and waltzes |
| Crystal highlands | Lydian, vibraphone chords, bell, drifts, more pads |

- **No repeats.** The player remembers the piece before. The next one
  avoids its chords (when the mode is the same) and its pair of chord and
  lead instruments. Nothing is saved.
- **Synth.** New code-made drums: a low-passed noise brush, a high-passed
  shaker, and a low and a high hand drum that drop in pitch.
- **Checked.** Muted headless Chromium played seeds 2 (half-time), 5
  (brushes), 9 (waltz), 30 (drift) and 3307111766 (desert hand drums)
  one at a time for 95 seconds each, with no errors and output peaks of
  0.29–0.38. The owner listened and approved it on 20 December 2026.

## Milestone 14a · Building on deep water

Owner decisions (20 December 2026): deep sea and lakes become buildable;
rivers and rock stay clear. No new save fields: everything below comes
from the blocks.

- **Where.** Shallows, deep sea and lakes all take buildings at stilt
  height (5 px). The shallows keep their wooden posts; deep sea and lakes
  stand on a stone foundation.
- **Boardwalks.** Open still water within 8 cells of dry ground, or of a
  building already reached that way, can carry a boardwalk
  (`waterReach` in `boardwalks.dart`). A building standing in water gets a
  door onto that water and walks home over a boardwalk; land buildings
  still need dry ground in front of their door. Boardwalks cost 5 to route
  through, so roads only cross water where the way round is much longer.
  Boardwalks stay bare: no lamps, signs or benches.
- **Islands.** A building in water beyond that reach has no door and no
  boardwalk, only the jetty every waterside building already gets. Adding a
  building between can bring it within reach.
- **Boats and jetties.** Boats already keep to open water, so they route
  round new buildings and boardwalks. Jetties never sit on a boardwalk.
- **Stilt houses change too.** Houses in the shallows used to have no door;
  now they get one, with a boardwalk, when the water in front is in reach.
- **Art.** Straight boardwalks use the Urizen timber footbridge. Code-drawn:
  the plank deck at corners and junctions, the foundation's wet band, top
  edge and foam. The foundation face is cut from Urizen stone wall sprites.
- **Checked.** 3 new tests (buildable water, reach and islands, a house
  between reaching an island) plus the existing water-walking test. A muted
  headless screenshot of a lake town (seed 3) showed foundations,
  boardwalks with residents on them, and an island.

## Milestone 15 · Water life and weather on water

Owner decisions (20 December 2026): accept the recommendations. Visual
only, no save fields, no sound, no wading birds. 15a adds life on the
water; 15b adds weather on it.

## Milestone 15a · Water life

- **Leaping fish.** Open deep water and lakes within 5 cells of a building
  (`Harbour.leaps`). Every 7 seconds there is a one-in-four chance (one in
  eight in the tundra) that a fish in view jumps: a 1.4-second arc with a
  ring where it leaves and lands. Never at night, in fog or on a frozen lake.
- **Rowboats.** Each island (a building in water that no boardwalk reaches)
  rows from its jetty to the nearest landing: open water beside a boardwalk,
  dry ground or another jetty. Slow, with a long wait at each end, and held
  by ice like the other boats. Islands get no ferries or skiffs. An island's
  jetty faces south when it can, so the boat isn't hidden behind it.
- **Fishing from boardwalks.** One boardwalk cell in three with open water
  beside it (east or west) is a fishing spot, alongside jetty ends.
- **Ducks** also paddle in deep water within 2 cells of a building in water.
  They never sit on a boardwalk, a jetty or a building.
- **Fixed from 12c.** Street-life stops on water were always rejected, so
  the evening drink at jetty ends never happened. Decks (jetties and
  boardwalks) now take stops.
- **Art.** Urizen: `initiative-pilot-boat` for rowboats and
  `habitat-dolphin-fish` (drawn at 8 px, tinted silver) for fish.
  Code-drawn: the splash rings.
- **Checked.** 3 new tests (island rowboat route and leap cells, fishing and
  drinks on decks, ducks beside buildings). A muted screenshot of the seed 3
  lake town showed the island's south jetty and its rowboat at the shore.
  [Unverified] how a leaping fish looks in motion.

## Milestone 15b · Weather on water

- **Reflections.** Any building with open water directly south (standing in
  water or at the waterline) reflects its lowest two storeys, flipped at the
  waterline and clipped to at most two open water cells below: never under
  a boardwalk, bridge or jetty, where it showed through the planks. They are
  baked once with the scene into one image (`SceneLayers.mirror`), then
  drawn each frame in a single call at 32% opacity, dimmer at night (to a
  quarter), in rain and in fog, with two thin moving light lines per cell
  for ripples (only from zoom 2 in). Frozen lakes and shallows (snow of .5
  or more) reflect nothing; deep sea and rivers still do.
- **Sun glitter.** Bright twinkling pixels on deep water and unfrozen lakes
  from .25 to .62 of the day, peaking in between, fewer under cloud or fog.
  Desert water glitters more; crystal highlands glitter lilac. Skipped below
  zoom 2, where single pixels can't be seen. The existing general shimmer
  stays.
- **Ice collars.** In a hard winter (snow from .5, from .35 in the tundra)
  ice rings each foundation that stands beside open deep water. Rowboats
  always wait out the ice.
- **Wet boardwalks.** Planks darken with a pale sheen at the edges in rain,
  drying over a tenth of a day (the last six weather samples, .02 apart,
  re-read every 1/500 of a day).
- **After the owner's playtest (20 December 2026).** Reflections showed
  through boardwalk planks, and zooming out and in felt laggy. The fixes
  above (no reflections under decks; a baked image instead of a per-frame
  layer; no glitter or ripples far out; cached wetness) address both.
  [Unverified] that the lag is gone on the owner's machine.
- **Mist and fireflies.** Dawn mist (temperate) also drifts over deep water
  and lakes within 5 cells of the town. On summer nights fireflies also
  hover over lake and shallows cells at the shore, with a faint dot
  reflected 4 px below. Mushroom-forest fireflies glow lilac.
- **Art.** All code-drawn except the reflections, which reuse the buildings'
  own Urizen art, flipped.
- **Checked.** 1 new test (collars and decks, rowboats freeze, reflections
  only over open water, none on a frozen lake). Muted screenshots: midday on
  the seed 3 lake (reflections, people fishing from boardwalks) and winter on
  seed 2 deep sea (ice collar, open water, reflection). [Unverified] the
  glitter, ripples, wet decks and firefly reflections in motion, and the
  frame-rate cost of the reflection layer on a large water town.

## 16a · Menu motion and the name button

The owner asked for animations on the menu and the opening screen, a die in
place of "Random name", and no Back or Create Town buttons: people don't go
back to the town they came from.

- **Name button.** One 48 px button inside the right end of the name field.
  With the field empty or only spaces it is a die: a click tumbles it for
  0.4 s (a pixel flip through faces with a 3 px hop, no smooth rotation),
  then fills in a random name and lands on a random face. With a name in it,
  it is a send arrow that creates the town, as Enter does. Clearing the field
  turns it back into the die. They swap over 120 ms. Screen readers hear
  "Random name" or "Create town". Matching empty space on the left keeps the
  name centred. The die and arrow are code-drawn at the UI's 2x scale;
  Urizen has no dice sprite.
- **No Back or Create Town.** The "already saved" screen keeps Reopen Town
  and Choose another name.
- **Opening screen.** The title, village, prompt, subtitle and field fade in
  one after another, each rising a few pixels, over 700 ms. Naming a town
  fades into it over 400 ms instead of cutting.
- **In-game menu.** The panel fades in while sliding down slightly (180 ms,
  ease-out) and out a little faster (140 ms). Its sections (main, Controls,
  New town / recent towns) cross-fade while the panel resizes (150 ms).
- **Reduced motion.** With the system's reduced-motion setting, every one of
  these is instant.
- **A new village each visit.** The little scene on the opening screen is
  drawn from a fresh random seed every time the screen opens: the sun's
  place, clouds, hill line, the two shores and the bay between them, 2–4
  houses (Urizen cottages, sometimes the council house) in varied colours on
  the wider shore, spruces and oaks on the other plots, and usually a skiff
  or sailboat. Same palette and 12-pixel scale as before.
- No sound and no hints.

Checked: tests for the die, the arrow, rolling, creating and clearing back to
the die; screenshots of the opening screen with the die, with a name and the
arrow, and the menu's sections. [Unverified] how the motion feels on screen:
the Browser pane was hidden, so frames were throttled.

## 17 · Living edges and varied buildings

The owner asked for all four suggestions after the sprite audit: varied
buildings, farms and fields, gardens in gaps and horse carts, each its own
layer, then a profiling pass. Everything is derived from the blocks, day and
landscape: no save fields, controls, goals or hints.

### 17a · Varied buildings

- **More Urizen pieces.** Plank gains four wall variants, framed and
  shuttered windows, and paneled and half-glazed doors; brick gains three
  wall variants and a wide window. Broken, cracked and barred tiles stay
  unused: they read as ruins.
- **Shape picks the look** (temperate fronts; other landscapes keep their
  regional windows and doors):
  - a terrace (three or more in a row) shares one wall and window along the
    whole run, and its doors alternate between two;
  - a pair under one roof has a plank double door;
  - a block with no neighbour east or west is a cottage with shutters when
    low and plank, or a tower with arched windows when 4+ storeys and brick;
  - houses of 3+ storeys light their top storey with an attic window (a
    lattice in plank, an arch in brick) where it has one.
- Saved towns change look: existing walls reshuffle across the larger sets.

Checked: a test of towers, cottages and terraces; screenshots of a lake
tower (arched windows, attic light) and the dense test grid (each terrace
run reads as one street front, neighbouring runs differ).

### 17b · Farms and fields

- **Where.** Temperate meadow 2–3 cells from homes, never on or beside a
  path, and not where more than 8 homes stand within 3 cells (the busy middle
  stays open). Cells group into 3x3 blocks; a block needs 4+ such cells.
  Other landscapes keep their wild edges.
- **What.** Of every ten blocks, five become crops, two paddocks and three
  stay meadow. A block starts 2–4 days after the oldest home near it.
  - Crops (wheat, corn, cabbage or vegetables) are tilled soil first, then
    sprouts a day later, then ripe a day or two after that. A ripe block gets
    a scarecrow, and hay a few days later. Fields stay hidden in winter, as
    the farmhouse fields already did.
  - Paddocks get a fence along the front row, a water trough and 1–3 cows,
    pigs, hens or horses. The animals walk like yard animals do.
- Farmland is laid out before self-seeded trees, so trees grow around it.
- New Urizen mappings: cabbage, sprouts, scarecrow, hay, cow, pig, hen and
  a trough (`tool/sprites.json`); paddocks reuse the yard fence.

Checked: tests for the three stages, scarecrows and troughs, paddock animals
walking, and no farmland outside temperate; a screenshot of a nine-day-old
village edge (pig paddock, wheat, corn, cabbages).

### 17c · Gardens in gaps

Courtyards (open cells walled on three or four sides) already had gardens,
and larger enclosures already became squares and parks, both fully formed
the moment they appeared. The gap left without anything was the corner
nook: an open cell with exactly two walls meeting at a right angle (two
facing walls make an alley and stay clear).

- A nook grows a garden tucked into its corner, timed from the younger of
  its two walls: a flower bed after 1–2 days, then a shrub or flower pots
  after 3–5 days, and in some, after 6–9 days, a young oak or a well.
- Pieces reuse existing art and the landscape's planting looks (flowers and
  trees change species and season like other gardens).
- Nooks are laid out before vegetable plots and self-seeded trees.

Checked: a test of the stages and of alleys staying clear.

### 17d · Horse carts

- One cart for every twenty structures, at most three, once the town has 30
  or more land path cells. A small village has none.
- A cart (the Urizen horse pulling the works wagon) rolls one path link at
  a time at 7 px/s, keeps straight on 70% of the time where it can, turns
  back only at a dead end, and rests 4–12 s after a trip of 6–15 links. It
  stays on land paths: never over bridges, boardwalks or jetties.
- The wagon sits behind the horse along the road it is on, sharing one long
  shadow. Urizen's horse looks left on the sheet, so it is mirrored like
  the rabbit.
- Not saved: carts are part of the residents, placed from the seed.

Checked: tests that carts appear only in larger towns, stay on land paths
over 300 s and travel more than ten cells; a screenshot of a cart in the
village (horse facing its way, wagon behind).

### 17 · Performance check

Measured against the build before milestone 17 (`90874677`), same machine:

| | before | after |
|---|---|---|
| Growth pass, 518-home grid (Dart) | 4.7 ms | 6.1 ms |
| Growth pass, 120-home village (Dart) | 0.6 ms | 1.4 ms |
| Cold scene redraw, grid / village (Dart) | 44 / 7.7 ms | 29 / 6.4 ms |
| Warm scene redraw, grid / village (Dart) | 1.6 / 1.8 ms | 0.9 / 1.3 ms |
| Residents per frame, village (Dart) | 0.15 ms | 0.09 ms |
| Headless browser, village, build / raster p50 (zoomed in) | 4.5 / 44 ms | 4.7 / 44 ms |
| Headless browser, village, build / raster p50 (zoomed out) | 5.5 / 31 ms | 5.8 / 31 ms |

The growth pass runs only when a stage is due (every several seconds), not
each frame. Nook search was limited to cells beside buildings and the
farmland's homes count uses a summed-area table, which halved their first
cost. Headless raster is software-rendered, so its absolute numbers are
far above a real GPU; only the before/after comparison is meaningful.

## 18 · Hamlets

### 18a · Separate hamlets

Roads used to join every door into one network however far apart. Now the
road search records each doorstep's road (its cells and what it weighs)
and keeps it only if it is short enough for the places it joins:

- **Limit:** 12 + 2√size in road weight, where size counts the doors on the
  larger side. Two lone cottages join within about 14 meadow cells; a lone
  cottage joins a 25-door village within about 22. Cheap roads are judged
  first, so clusters form before their long links are weighed.
- **Weight:** the usual road cost (meadow 1, beach 1.4, forest 1.8,
  wetland 2.5, river 8, slope), except boardwalks count as plain distance:
  whether a boardwalk can reach a building is already settled by the
  layout's reach, and islands beyond it already row to shore.
- **A dropped road** keeps the stretch from its doorstep out to where other
  kept roads branch from it, so a hamlet keeps its own lanes. Building
  towards a hamlet joins it up when the gap closes.
- **Residents** go out within their own hamlet nine times in ten and now
  and then walk across open country to another. Carts stay on the network
  they start on; each network still needs 30+ path cells for a cart.

Departures from the proposal: the limit uses the larger side, not the
smaller (the smaller would cap every lone cottage at 14, contradicting the
agreed example); boardwalks count as distance, not their route cost of 5,
because at 5 a short boardwalk to a sea house went over the limit.

Checked: tests that a near cottage joins, a far one keeps only its
doorstep, a far hamlet has lanes between its own doors, and a 25-home
village reaches a cottage 20 cells away that a 4-home one does not; the
existing boardwalk and harbour tests still pass; a screenshot of a lone far
house with no road through the forest.

## 19 · Character of place

### 19a · Hamlet trades

Every hamlet apart from the biggest road network (18a) takes on a trade from
the 9x9 cells around its first doorstep: fishing with 8+ water cells,
woodcutting with 12+ forest cells, otherwise a farmstead. Each door gathers
up to two tools of that trade, beside the door or a step out from the
doorstep, 2–5 days after it was built:

- fishing: a drying net, a barrel, a coil of rope;
- woodcutting: a log pile, a saw, an axe;
- farmstead: hay, a bucket, a sack.

`Details` now records each doorstep's hamlet (`hamlets`, `mainHamlet`).
New Urizen mappings: net, rope, saw, axe, bucket, sack. Checked: a test of
the three trades and of the town staying as it is; a screenshot of a forest
hamlet's axe.

### 19b · Worn trails

- Each time a resident crosses an open land cell that is not a lane, it
  wears a little (0.06, up to 1.2). A trail shows at 0.15 (about three
  crossings), deepens at 0.4 and is well worn at 0.8. Every worn cell grasses
  over by a unit per quarter-hour of game time (it scales with game speed).
- To let people cut corners at all, open land now costs 3 to walk instead
  of 5 (lanes cost 1); with 5, a 15-minute test saw almost no crossings.
- Drawn in code as speckles of the landscape's lane dirt, 6/12/18 per cell
  by level, at 70% opacity, fading out under lying snow. The trails are one
  picture, re-recorded only when a cell changes level.
- Not saved, like residents: trails wear in again as people walk. A lane or
  building over a trail replaces it.

Checked: a test that 15 minutes of walking leaves trails only on open land,
and that they are gone after half an hour with no one out; a screenshot
after 2.5 minutes at ×4 shows the first faint trails.

### 19c · Landscape farms

17b's farmland now grows in every landscape (same placement rules), each
with its own crops, herds and the marker that stands in a ripe field:

| Landscape | Crops | Herds | Marker |
|---|---|---|---|
| Temperate | wheat, corn, cabbage, vegetables | cow, pig, hen, horse | scarecrow |
| Desert | vines, carrots; 2 in 10 blocks are date-palm groves | goat, llama | well bucket |
| Tundra | cabbage, carrots | goat, pony | drying rack (net) |
| Mushroom forest | mushroom beds | pig, hen | sacks |
| Crystal highlands | carrots, cabbage, vegetables | llama, goat | scarecrow |

A grove plants a palm on every other cell, one more about every 0.7 days.
New Urizen mappings: llama, carrot. Checked: a test per landscape that only
its own crops and herds appear (and palms in the desert); a screenshot of a
desert village with vines, a bucket, hay and llamas.

### 19d · Gathering tunes

When a seasonal gathering (12c) begins, the music plays a tune written for
it, once per evening:

- **Never two at once.** A piece already playing skips to its outro at the
  next 4-bar phrase, keeping the beat; the gathering's tune starts 2 s
  after that piece's last note. If nothing is playing it starts at once,
  without waiting out the usual 1–3 minute gap.
- **Its own flavour.** About a minute long, 10 bpm livelier than usual,
  never an ambient drift or drumless, no pad, and in a major mode except at
  the bonfire, which is dorian:

| Gathering | Groove | Keys | Lead |
|---|---|---|---|
| Blossom fair | mostly waltz | guitar | flute |
| Music night | brushes or lazy | electric piano, guitar | vibes, guitar |
| Harbour night | mostly waltz | organ | bell, flute |
| Harvest feast | brushes | guitar | flute, marimba |
| Bonfire | half-time | guitar | marimba, guitar |

- The mood during it is lifted to at least 0.7 energy and brightness.

Checked: tests of each gathering's tune and that it follows the previous
piece without overlapping and plays once. Performance against 18a: same
within noise (Dart benchmark, grid and village).

### 16b · Picture buttons and an instant die

At the owner's request, the menu's Close, Save PNG · 2×, Pause, Mute and
Controls buttons became pictures drawn in code on the die's 12-pixel grid at
2x (`pixel_icons.dart`): a cross, a camera, pause bars (a play triangle
while paused, highlighted), a speaker (crossed out while muted,
highlighted) and a keyboard. They keep the word buttons' size and spacing,
show no tooltip, and screen readers read their old words. The speed
buttons keep their ½ 1× 2× 4× labels.

The die beside the town name no longer tumbles: a click shows a new face
and fills in a name at once.

Then also: Back became a left arrow at the top left of the menu (shown on
the Controls and towns pages), New town a plus, and Open a right arrow
(greyed until a seed is typed). A named town's seed now sits in brackets
after its name in the menu's title, instead of on its own line.

Space + drag panning, after the owner found it unreliable (it worked in a
headless check, so the cause was not reproduced): Space pressed during a
drag now turns the rest of the drag into a pan instead of building; a click
pans whenever the keyboard reports Space held, even if the key press went to
another element; and the cursor is an open hand while Space is held and a
closed hand while dragging the view.

## 20 · Finishing touches

### 20a · Speed pictures

The speed buttons became pictures like the rest of the menu: a hollow
arrow for half speed, then one, two and three arrows. The pause button now
always shows pause bars (highlighted while paused) so it is not mistaken
for normal speed. Screen readers say "Half speed", "Normal speed", "Double
speed" and "Four times speed".

### 20b · Hamlets after dark

Every hamlet apart from the main town keeps a street lantern by its first
doorstep (unless a lamp already stands within two cells), so a far cluster
has its own light at night. A door no road can reach, such as one on an
island, now counts as a hamlet of its own. The hamlet's trade is decided in
`Details` (it was in growth), and the water within four cells of a fishing
hamlet's doorstep gathers a soft mist around dusk, in clear weather and
without snow. The mist reuses the temperate ground-mist drawing.

### 20c · Trails become lanes

A trail cell that stays deeply worn (wear 1.0 or more, about 17 crossings
kept up) for two game days, and touches a road or another lane, becomes a
lane: it joins the road network, links to whatever road or lane it touches,
and wears in like any new path. So lanes grow out from the roads along the
ways people actually walk. Lanes are kept in a new optional `lanes` list in
the save, the first new save field since 10b: unlike everything else they
come from where residents happened to walk, so they cannot be derived again.
Saves without it load with no lanes. A building over a lane hides it, and
the lane returns if the building is taken away (undo included). Lanes are
never removed otherwise.

Checked in the browser: the 120-home test village run at four times speed
from day 9.3 to day 20.5 kept 57 lane cells in its save.

### 20d · A gentler first minute

Every load fades the ambience in over ten seconds instead of starting at
full volume. A town that is empty when it loads (a new town) also:

- starts with a soft breeze and, in daylight, birdsong, held for a minute
  and easing back to the usual mix over the next twenty seconds;
- waits 45 seconds before its first tune instead of 4;
- lets its first six raised blocks settle in over half a second instead of
  a quarter.

There are no prompts or hints.

## 21 · Towns that live longer

### 21a · Graceful age

Houses keep changing long after they are built:

- **Ivy** on a house of two storeys or more climbs on up the second floor
  about two weeks after it first appears (a third stage).
- **Moss** gathers on about half the visible house roofs in temperate and
  mushroom-forest towns, from day 14 to 22 after building, thickening ten
  days later. It is code-drawn speckles on the roof and hides under snow.
  Desert, tundra and crystal towns stay free of moss; they age in their own
  ways since 23a.

Both follow the blocks' build days like all growth, so nothing is saved.

### 21b · Seasonal life

Each season brings its own visitors to the water near the homes (the same
still water ducks use). Autumn already had its passing flock.

- **Spring:** about half the ducks lead two to four ducklings (the Urizen
  duck at half size), fading out as spring ends.
- **Summer:** on dry days, up to six dragonflies hover and dart over that
  water. They are code-drawn: a dark body and two pale wings that flicker.
- **Winter:** once a lake near the homes has frozen, up to three residents
  skate slow loops on the ice by day. They are drawn from the clock, not
  sent there, so no one's day changes.

Everyone is indoors after dark, and nothing is saved (`seasonal_life.dart`).

### 21c · Weather people feel

The game tells the residents how wet it is and how fine the evening is.

- **Rain** (above 0.4): no visits. About half of each choice is home,
  where people stay up to twice as long; the rest wait under the eaves on a
  doorstep for 10 to 25 seconds. Walkers hurry, up to 60% faster in heavy
  rain.
- **Fine evenings** (clear, no rain, fog, snow or cloud): from 0.6 of the
  day, three in ten outings are to a bench, and bedtimes move up to 0.05 of
  a day later.

### 21d · Night fishing

After dark, up to three rowing boats with a lantern on a pole drift in slow
loops on the water by fishing hamlets (20b's fishers' water). Their
moorings are open water cells with water all around, one in five picked by
the seed. The hull is the Urizen rowing boat; the pole, the lantern and its
light trembling on the water are code-drawn. If the one in five misses every
spot with room, as on small lakes, one boat still goes out. The light is drawn in the
night light pass, so it glows rather than being darkened. Boats stay in
when their lake is frozen; open sea keeps them out in winter.

### 21e · Lane tuning

20c's lanes appeared quickly (57 cells in about 11 game days in the
120-home test village), and never went away. Now:

- a trail must stay deeply worn for three game days (was two) before it
  becomes a lane;
- a lane nobody walks on for eight game days grasses over, fading like any
  unused path. Use is counted from when the town was loaded, since the save
  keeps lanes but not when they were last walked.

Checked in the browser with the same village and run: 67 lane cells by day
20.5 (57 before). The slower rule delays each lane but did not lower the
count over eleven days, since the busiest routes stay worn regardless; the
grassing-over only shows once routes change.

A trail does not become a lane when that would only fill a two by two patch,
so lanes stay narrow. It still does when it joins roads that do not yet meet
(added after the long-session check, 22 December 2026).

### 21 · Performance check

Compared in headless Chromium (software rendering, so absolute frame times
are high) against the 20c build, one run at a time, on the 518-block test
town and the 120-home village:

| Case | 20c | 21 |
|---|---|---|
| Heavy town zoomed out, game code per frame (`layers`) | 6.1–6.9 ms | 4.7–6.8 ms |
| Heavy town zoomed out, whole frame (avg) | 112–122 ms | 100–116 ms |
| Village zoomed in, whole frame (avg) | 88 ms | 69 ms |
| One edit in the heavy town: scene rows / details, 10-frame average | 20–23 / 4.8–8.5 ms | 16–23 / 4.7–6.5 ms |

Nothing got slower; the differences are within run-to-run noise. The
largest remaining cost is still rebuilding the scene rows after an edit
in a very large town.

## 22 · Smooth building in large towns

In a large town every placed block used to stop the game for about 300 ms,
and again when its bounce ended, because the whole town was worked out and
drawn again. Now:

- **The block comes first.** It shows, bounces and joins its neighbours in
  the next frame. Paths, lamps, gardens, shopfronts and residents follow once
  the hand has rested for 0.16 s, one part a frame. During a long stroke they
  catch up about every 0.6 s, so a road trails a drag by a few houses. Saves,
  screenshots, undo and redo always catch up first.
- **Only what changed is drawn again.** Each row of buildings, shadows and
  roads keeps its picture with a fingerprint of everything its drawing reads.
  `_rowLooks` in `scene.dart` must list anything new `_drawBuilding` starts to
  read; `scene_cache_test.dart` compares cached and fresh rows after random
  edits to catch most omissions.
- **Working the town out is cheaper**: flat grids replace maps for heights,
  neighbourhood themes, the distance to homes and fishing water.
- **The first click no longer stalls.** The audio device is opened, silent,
  behind the loading screen; sound still starts with the first click.

The settled town looks the same as before.

Measured on a 1,070-block town, headless Chrome with the M3's GPU, replaying
eight clicks and a 25-cell drag (three runs after):

| | before | after |
|---|---|---|
| Drag: time lost to frames over 34 ms | 3,449 ms | 33–67 ms |
| Drag: longest frame | 367 ms | 50 ms |
| Clicks: time lost | 2,533 ms | 0–250 ms |
| Clicks: longest frame, first click included | 833 ms | 33–83 ms |
| Work for each block, all parts (Dart) | 211 ms | 26 ms |

Checked: 42 whole-map pictures (seven towns, all landscapes, with shadows and
lights) match the build before pixel for pixel; tests of the new timing and
of random building while drawing. Not tried on a phone.

## 23 · More variety

The owner's go-ahead (22 December 2026) covers six layers, built one at a
time: ageing in every landscape, seasonal life on land, more people, things
people do together, weather, then new landscapes. No hints or lists announce
any of it. Pack sprites come first; what is drawn in code is named here.

| Layer | What | State |
|---|---|---|
| 23a | Old houses age in every landscape | **Done** |
| 23b | Seasonal life on land | **Done** |
| 23c | People | **Done** |
| 23d | Things people do together | **Done** |
| 23e | Weather | **Done** |
| 23f | New landscapes: autumn woodland, then a tropical coast | **Done** |

**23a.** The same half of the old houses that gather moss in temperate and
mushroom towns now age elsewhere too, from day 14–22, with a fuller stage ten
days later. `_patina` in `detail_art.dart` draws it; nothing new is saved.

- **Desert:** sun-bleached speckles on the roof and sand drifted against one
  side of the wall. Drawn in code.
- **Tundra:** pale and orange lichen on the roof when it is clear of snow, and
  icicles under the eaves when it is not. Drawn in code.
- **Crystal highlands:** small crystals on the roof, a violet one joining the
  first later. These are the pack's crystals, recoloured.

Temperate and mushroom towns look as before.

**23b.** `land_life.dart` works everything out from the clock, like the
skaters of 21b: nothing is simulated or saved. `LandSites` picks the places
when the town changes. Each cell is chosen by its own hash, so building in one
part of town never moves what is already in another.

- **Spring:** bees over flowers and orchards, indoors when it rains (drawn in
  code). Snails cross the grass by the homes in temperate and mushroom towns,
  and more come out in the rain.
- **Autumn:** fallen fruit under trees near the homes: apples and acorns,
  just acorns in the tundra, oranges in the desert, pumpkins in the mushroom
  forest and grapes in the crystal highlands.
- **Winter:** snowmen near the homes wherever snow lies, so not in the desert
  or the mushroom forest (drawn in code).
- **All year, by day:** shy animals five to eight cells beyond the last house:
  deer in the temperate and mushroom lands (the pack's llama recoloured, some
  with antlers drawn in code), white bears in the tundra, tortoises in the
  desert and unicorns in the crystal highlands. Each spot is empty about two
  thirds of the time.

The pack has no fox, snowman or antlered deer.

**23c.** `company.dart` adds five kinds of people. About one home in four has
a child or two from its second day (at most 40). They are extra residents, so
the adults stay as they were. They run about near home, go in when it rains
and to bed early, and wear no trails. Now and then someone fetches a
neighbour for a stroll, side by side. Painters set up an easel facing water
or plants, up to four in a town. Lute and harp players stand near corners,
and passers-by stop to listen. In towns with long enough roads, one or two
riders pass by day. The child (cut from a family tile), easel, instruments
and rider are pack sprites. The music notes and the picture filling in on the
canvas are drawn in code, and the rider is recoloured to stand out from the
horse.

**23d.** `together.dart` has someone with nothing on ask a few neighbours over
every so often, on its own timer and its own random numbers. They walk to a
clear spot in plain view, off paths and farmland, stay for half a minute or so
once everyone is there, then go their ways. Rain or building there breaks it
up. Nothing is saved.

- **By day, unless snow lies:** picnics (children come too), meals at a long
  table and card games.
- **From dusk:** stories by a small fire. Children stay up for them, then walk
  home to bed. Fires are out, and strolling pairs turn in, by late evening.
- **In the rain:** about half the adults have an umbrella. They don't hurry,
  and are out more than the rest.

The tables, food, basket, book and campfire are pack sprites. The picnic
blanket, the cards, the fire's glow and the umbrellas are drawn in code: the
pack's umbrella lies on its side and its cards fill a whole tile.

**23e.** `skies.dart` adds four kinds of sky on top of the ones already picked.
The seed and the day decide them, so nothing is saved and no old sky changes.

- **Rainbow:** when rain gives way to a dry half-day, a faint bow stands over
  the middle of the town for a while, by day only.
- **Distant lightning:** some rain (most of all in summer) has a soft glow at
  the edge of the view about every thirteen seconds. It swells once and fades,
  and never flickers. There is no thunder.
- **Windy days:** some dry half-days (most of all in autumn). Leaves, petals,
  sand or snow blow past in gusts, with curls of air. Windmills and clouds go
  faster, smoke leans, and the wind is a little louder. Dry bushes bowl over
  open desert.
- **Great northern lights:** the tundra already had an aurora on clear nights.
  About one night in three it is now taller and brighter, in rays.

All of it is drawn in code. `?weather=` also takes `storm`, `windy` and
`rainbow`.

**23f, first half: autumn woodland.** A sixth landscape. About one new name in
six opens one (`Landscape.forSeed`). The rest keep the landscape they always
had, and saved towns keep theirs whatever the name says. Try **Maplewood**
(3007690079), **Amberwood** (3884931446) or **Copperwood** (3905461218).

- **Land:** folded hills with many brooks and ponds, deep woods and golden
  clearings, rarely the sea. Tree stumps, bracken and pale mushrooms stand
  among oaks, tall poplars and a few dark yews.
- **Seasons:** the leaves are always turning. Spring and summer bring some
  olive green, autumn is the fullest, and in winter most trees are bare under
  snow while a few keep their leaves.
- **Air:** leaves drift down all year, mist lies in the hollows at dawn, and
  low sun slants between the trees morning and late afternoon. More fog than
  elsewhere.
- **Houses:** half-timbered walls with cream plaster, and hipped shingle roofs
  in russet, amber, wine and moss. Lanes are paved with planks.
- **Landmarks,** for the five regional shapes: cider mill (1-2-2-1), harvest
  hall (2-4-4-2), woodcutters' yard (1-1-2), orchard court (2-1-1-2) and
  treetop lookout (1-4-1).
- **Life:** pumpkin and corn fields, pigs and goats, fallen acorns, shy wild
  boar past the last houses, moss on old roofs. The music leans to guitar,
  flute and slow waltzes in a dorian mode.
- **Pack sprites:** all trees, stumps, mushrooms, pumpkins, the boar, planks,
  and the emblems on the landmarks. **Drawn in code:** the roofs, beams and
  plaster, the landmarks' frames, falling leaves, mist and sunbeams.

**23f, second half: tropical coast.** A seventh landscape. One in six of the
names that aren't woodlands opens one. Try **Coral Cove** (2532348604), **Palm
Cove** (2927216141), **Pearl Bay** (4141011508) or **Lagoon** (3631164414).

- **Land:** an island set to one side of the map, so a beach lies near the
  opening view. Wide pale sand, shallows that slope gently and stay turquoise,
  coral under the water, small rivers and jungle inland.
- **Seasons:** green and in flower all year, and never any snow. Summers are
  dry; warm rain comes more often the rest of the year.
- **Night:** small waves glimmer blue in the shallows.
- **Houses:** pale posts, woven cane, shutters in the roof's colour and short
  stilts. Thatched roofs dip in the middle and rise at each end, bound with
  coral, lagoon or mango cloth. Lanes are paved with shell stones.
- **Landmarks,** for the five regional shapes: fruit pavilion (1-2-2-1),
  island hall (2-4-4-2), net loft (1-1-2), lagoon baths (2-1-1-2) and pearl
  tower (1-4-1).
- **Life:** bananas, rice and palm groves, pigs and hens, fallen
  coconuts, crabs on the sand, and shy elephants past the last houses. The
  music leans to guitar, marimba and flute in bright, lazy pieces.
- **Pack sprites:** palms, trees, flowers, coral, fruit, shells, elephants,
  paving and the emblems on the landmarks, many recoloured. **Drawn in code:**
  the thatch, posts and stilts, the landmarks' frames, the shell spire, and the
  night glimmer.

## 24 · Sounds, sea and new landmarks

**24a · Sounds of the town.**

- **Street musicians are heard.** Someone playing a lute or harp in view gets
  a small tune of their own: four phrases, the first coming back round, then a
  rest. Only one is heard at a time, the nearest to the middle of the view, and
  softer from further off or zoomed out.
- **Never over the music.** Tunes play only in the quiet between pieces, and
  only start if there is time to finish before the next piece. They keep the key of the piece before. They
  follow the music volume.
- **The coast has its own sound.** Waves there are slower, deeper and further
  apart. By day in dry weather a jungle bird calls every 7 to 19 seconds when
  jungle is in view: a falling whistle, a rising trill or a low coo.
- Everything new is made with Web Audio, so there is nothing more to download.

**24b · Life on the water.**

- **Whales** come up in open sea away from the homes, in every landscape that
  has some. Each spot has a one in three chance every 70 seconds. A whale rises,
  blows twice and dives in 16 seconds. None at night or in fog.
- **Beach days** need warmth, daylight and a fine sky: all year on the coast,
  summer in most places, all but winter in the desert, never in the tundra
  (`Seasons.warmth`, `Residents.beach`). A few people walk down to a towel and
  parasol, others swim in the shallows, and sandcastles stand on the sand.
  Everyone packs up when it rains.
- **Pack sprites:** the whale's back and tail, and the people. **Drawn in
  code:** the spray, ripples, towels, parasols, sandcastles and swimming arms.

**24c · New landmarks.** Three for every landscape, and one more regional
shape:

| Row | Landmark |
|---|---|
| 1-2-3 | Tea house, everywhere |
| 3-1-1-3 | Pottery, everywhere |
| 2-3-4-3-2 | Museum, everywhere |
| 1-3-3-1 | Honey house (temperate), smokehouse (tundra), spice house (desert), potion brewery (mushroom forest), jeweller (crystal highlands), weavers' mill (woodland), boat hall (coast) |

As with earlier landmarks, a finished town with one of these exact rows shows
the new building when it is next opened. The emblems are pack sprites. The
roofs, frames, hives, spice heaps, hanging cloth and canoes are drawn in code.

**24 · Performance check** (23 December 2026, Claude's built-in browser, a busy
Mac, each measured against the version live that day). Milliseconds a frame:

| Town | Before | After |
|---|---|---|
| Lagoon, 154 homes, 1500×1000 | 11.9 | 11.9 |
| Coral Cove, 109 homes, 1500×1000 | 9.5 | 9.5 |
| Coral Cove, phone size (375×812) | 8.2 | 4.2 (noise: nothing here got faster) |
| Lagoon, processor at quarter speed, headless | 34–40 | 30–33 |

## 25 · Festivals, markets and three new lands

**25a · Festivals.** Four seasonal gatherings already existed (12c.2), but most
towns never held one: they lacked a square, park or hall.

- **Any town can gather.** Without one of those venues, people meet on the
  liveliest open green.
- **The four are bigger.** Lanterns hang over nearby streets and food stalls
  stand around the gathering. Up to 16, 24 or 32 people come, by the size of
  the town.
- **Each land has a night of its own**, on a dry day at least two days from the
  season's gathering. A season with no such day goes without.

| Land | Its night |
|---|---|
| Temperate | Maypole |
| Tundra | Lights in ice |
| Desert | Star night |
| Mushroom forest | Spore night |
| Crystal highlands | Singing stones |
| Autumn woodland | Pumpkin night |
| Tropical coast | Pearl night, with floating lanterns |
| Misty marsh | Firefly night, with floating lanterns |
| Terraced hills | Lantern feast |
| Volcanic island | Ember dance |

- Nothing announces any of them. **Drawn in code:** lantern strings, stalls,
  the maypole, ice lights, jars and floating lanterns. The rest are pack
  sprites.

**25b · Market mornings.** Up to twice a season, on dry days with no festival, three to eight
stalls stand along the busiest street from early morning until midday
(`markets.dart`). They sell the land's crops, bread, flowers and pots. People
keep the stalls and look round. A town needs eight buildings. The seed and the
day decide, so nothing is saved.

**25c · Which names open them.** Names that were already temperate, tundra,
desert, mushroom or crystal are split again: three in seven now open one of the
new lands. Woodland and coast names are unchanged. Saved towns keep their land.
Examples: Mistmere (marsh), Kettle Isle (hills), Ember Isle (island).

**25d · Misty marsh.** Low ground with winding pools, reeds, willows and lily
pads. Mist lies on it at dawn and dusk, and fog is common. Houses are weathered
boards on short stilts under deep reed roofs, along boardwalks. Fields grow
cranberries and cress. Frogs hop in the wet ground and herons stand further out.

**25e · Terraced hills.** Hillsides are cut into steps, and the wider ones are
flooded and planted with rice. The steps are painted on: building works as
anywhere else. Bamboo groves, spring blossom and red autumn maples grow there.
Houses are white plaster in dark frames under tiled roofs with raised corners.
Fields grow rice and radishes. Cranes walk beyond the last houses.

**25f · Volcanic island.** An island of dark soil and black sand, green all
year. Warm cracks split the rock, large rocks glow and spark at night, and
steam rises from pale hot springs. Houses are lava stone under low slab roofs
with a glowing vent. Fields grow berries and peppers. Fire salamanders wander.

| Row | Marsh | Hills | Island |
|---|---|---|---|
| 1-2-2-1 | Ferry inn | Rice barn | Glassworks |
| 2-4-4-2 | Lily hall | Hill temple | Ember hall |
| 1-1-2 | Reed yard | Bamboo workshop | Obsidian yard |
| 2-1-1-2 | Frog pond | Blossom court | Hot springs |
| 1-4-1 | Heron tower | Pagoda | Beacon tower |
| 1-3-3-1 | Lantern maker | Noodle house | Foundry |

- **Pack sprites:** plants, crops, farm animals, paving, the red gate,
  braziers, and the emblems on the landmarks, many recoloured. **Drawn in
  code:** the terraces, rice, cracks and steam; walls, stilts and roofs; the
  landmarks' frames; and the herons, cranes, frogs and salamanders, which the
  pack does not have (`wader_art.dart`).

**25 · Performance check** (23 December 2026, headless Chrome at 1500×1000 on
the owner's Mac, against the version live that day). Milliseconds a frame:

| Town | Before | After |
|---|---|---|
| Lagoon, 154 homes | 10.7 | 10.7 |
| Coral Cove, 109 homes | 7.8 | 8.4 |
| Coral Cove, processor at quarter speed | 38.1 | 29.6 (noise) |
| Misty marsh, 99 homes, misty morning | – | 11.1 |
| Terraced hills, 109 homes | – | 8.3 |
| Volcanic island, 103 homes | – | 8.7 |
| The three on a festival night | – | 10–11 |
| Marsh and island at quarter speed | – | 28–31 |

All mist now shares one gradient. That took a festival night in the marsh from
14.5 to 10 ms.

## 26 · Calmer big towns

In towns of 100 homes or more, 150 to 220 people were out at once, nearly one
for every road cell. Three in four were only walking, and about half
overlapped someone.

- **Room on the streets.** About 12 people plus 28 for every 100 path cells can
  be out, and never fewer than 24 (`Residents.room`). The rest stay in and take
  turns. Small towns don't reach the limit.
- **Closer outings.** People pick the nearest of a few places, skip any where
  somebody already stands, and stay longer once there.
- **Keeping to one side.** Walkers keep to the right, so people going opposite
  ways pass each other.
- **Festivals fill up.** Guests set out a little before the start and walk
  briskly. Six test towns with room for 32 now have 25 to 30 at the peak. They
  had 5 to 13, as most were still on their way.
- **One event a day.** Market mornings no longer fall on the day of a festival.
  About four in ten did.

Daytime averages over three game days, before and after:

| Town | Out | Overlapping |
|---|---|---|
| Lagoon, 154 homes | 217 → 96 | 43% → 24% |
| Maplewood, 146 homes | 220 → 86 | 51% → 22% |
| Kettle Isle, 123 homes | 184 → 85 | 54% → 28% |
| Mistmere, 111 homes | 166 → 83 | 46% → 28% |
| Coral Cove, 109 homes | 155 → 75 | 44% → 23% |
| Frostfall, 103 homes | 150 → 69 | 50% → 22% |
| Small, 14 homes | 19 → 19 | 22% → 19% |

## 27 · More for the new lands

Agreed with the owner on 24 December 2026: two new moments for each of the
marsh, hills and island, plus one rare sight a year. The seed, the day and the
clock decide all of it. Nothing is simulated or saved.

| Land | Moments | Once a year |
|---|---|---|
| Misty marsh | Pale lights over wet ground, about every other night. A bank of fog rolls across, about one morning in three | A night when still water glows |
| Terraced hills | Rice that follows the seasons. People plant it in spring and cut it in autumn | An afternoon when a great flock of cranes passes |
| Volcanic island | Ash-pink sunsets, about one in three. Steam off the ground when it rains | A night when the mountain glows, far off |

- **27a · Rice.** Flooded in early spring, planted, green by summer, gold in
  autumn, then stubble under the snow. The terrain painter marks the rice
  pixels once, in a second image the size of the map. One colour matrix turns
  the marks into the season's colours each frame (`rice.dart`). The owner agreed
  to this change to how existing hills towns look.
- **27b · Field work.** Up to three groups of three, in straw hats, on open
  fields near the homes where nothing tall hides them. They are drawn like the
  skaters of 21b, so they borrow residents' looks but aren't residents. They work
  dry mornings on two days of each season. Sheaves stay out until the snow.
- **27c · Rare sights.** `LandMoments.rareDay` picks a dry day that isn't a
  festival. It tries another season if the first has none, so about one year in
  a hundred goes without. Rain hides all of these moments except the steam.
- **Drawn in code:** all of it but the people and the sheaves, which are pack
  sprites. The hats and the flying cranes are drawn in code too.

**Performance** (24 December 2026, headless Chrome at 1500×1000 on the owner's
Mac while it was busy; median milliseconds a frame):

| Town | Live version | With 27 |
|---|---|---|
| Kettle Isle, 123 homes, summer | 13.2 | 13.6 |
| Mistmere, 111 homes, fog bank | 13.7 | 13.6 |
| Ember Isle, 88 homes, rain | 17.5 | 18.4 |
| The rare sights | – | 14–16 |
| Phone-sized screen, fog or sunset | – | 8–9 |

## 28 · Speed pass

The slowest scenes were rain and snow, above all zoomed right out. Nothing is
meant to look different.

- Rain streaks and snowflakes go to the canvas in one call per frame (two for
  snow, one per flake size) instead of one call each.
- Fireflies, spores, glints and the lights of 27 share one gradient per colour
  (`_orb`) instead of making a new one each time.
- An open umbrella is drawn once per colour and side, then reused.
- Cloud shadows and firefly glows take some strength from the colour last left
  on the shared `_paint`. Rain and snow therefore put that colour back when
  they finish. Take care when changing anything that draws with `_paint`.
- **Check:** the weather was rendered with the old and new code, alone and in
  sequence, at three zooms. The largest difference in a colour channel was 10 of
  255, on a few edge pixels of snowflakes.

Median milliseconds a frame (24 December 2026, headless Chrome at 1500×1000 on
the owner's Mac while it was busy; one run each, so rough):

| Scene | Before | After |
|---|---|---|
| Ember Isle, rain | 19.9 | 14.4 |
| Ember Isle, rain, zoomed right out | 56.4 | 30.2 |
| Kettle Isle, snow, zoomed right out | 36.8 | 19.2 |
| Mistmere, night, zoomed right out | 24.4 | 23.7 |

Still slow when zoomed right out: rain on the island (steam) and marsh nights.
Both draw many soft shapes that each have their own size and strength.

## 29 · Rare sights everywhere

The seven older lands each get a sight that comes about once a year, like the
marsh, hills and island in 27. The seed and the clock decide them all, so
nothing is simulated or saved. `LandMoments.rareDay` picks the day.

| Land | Sight | When |
|---|---|---|
| Temperate | Dozens of falling stars, for most of a night | Summer, or autumn |
| Tundra | 22 reindeer, calves among them, cross near the town | A winter morning, or spring or autumn |
| Desert | Flowers cover the sand from morning to dusk | Spring, or summer |
| Mushroom forest | The forest floor and giant caps glow in drifting colours | An autumn night, or summer or spring |
| Crystal highlands | Giant crystals light up one after another, outwards from the town | A winter night, or spring or autumn |
| Autumn woodland | Leaves rise into one great slow turn over the town | An autumn afternoon |
| Tropical coast | Seven whales pass along the coast | A summer afternoon, or spring or autumn |

- The later seasons are tried only if the first has no dry day free of
  festivals. Some years still go without.
- Two of these grew from things the game already had: single whales (24b) and
  three shooting stars a season (9d).
- `openLane` finds the clear stretch nearest the town for the herd (land with no
  homes) and the pod (deep sea). It runs once, on the day.
- The desert's flowers are painted into one image the size of the map when they
  open. It is dropped when they close.
- **Pack sprites:** the whales, the reindeer (the recoloured llama of 23b) and
  some of the flowers. **Drawn in code:** antlers, spray, small blossoms,
  leaves, stars and all the glows.

## 30 · Local pastimes

Each land has two pastimes of its own, on top of the shared picnics, meals,
cards and stories (23d). They work the same way: a few free neighbours gather,
stay 25 to 45 seconds and wander off. There are no routines and nothing is
saved. `pastimes.dart` holds the rules and `pastime_art.dart` the drawing.

| Land | Pastimes |
|---|---|
| Temperate | Lawn bowls · toy boats on a lake |
| Tundra | Ice fishing · snowball fights (both only when snow lies) |
| Desert | Flying a hawk · a pebble game in the sand |
| Mushroom forest | Soup from one big pot · catching glowing specks in jars at dusk |
| Crystal highlands | Rainbows through a prism · hunting for gems |
| Autumn woodland | Jumping in leaf piles · roasting chestnuts |
| Tropical coast | Beach ball · drums at dusk |
| Misty marsh | Punting · frog races |
| Terraced hills | Kite flying · tea outdoors |
| Volcanic island | Soaking in a hot spring · cooking on warm ground |

- **How often.** When someone has an idea, it is a local one about half the
  time, in place of a usual one. The limit on gatherings at once is unchanged,
  so streets are no busier.
- **Where.** On open ground clear of fields, gardens, paddocks and market
  stalls. Toy boats, ice fishing, punting and bathing need a lake near the
  homes, and beach ball needs sand, so towns without them never see those.
- **Moving about.** Nobody's real position changes: `Person.dx`, `dy`, `hop` and
  `sink` only shift where they are drawn. Punts and baths finish before anyone
  leaves, even in the rain, so nobody jumps back to the bank.
- **Pack sprites:** toy boats, bucket, fires, mugs, jars, prism, gems, teapot,
  cups, cooking pot, rods and hawk. **Drawn in code:** kites, balls, bowls,
  snowballs, punts, drums, frogs, leaf piles, soup pot, pan, mats and steam.
- **Sounds** came later, in 31.
- **Speed.** Two big towns took the same time per frame as before (about 4 to
  5 ms). Kites and jars in full swing added nothing measurable.

The mushroom forest's rare glow (29) is now drawn in one call. Zoomed right
out it adds under 1 ms a frame, where it used to add about 2.5 ms on the same
Mac.

## 31 · Pastime sounds

Three quiet sounds for the local pastimes (30). The owner approved them by ear.

- **Drums at dusk** (coast): a low and a high hand drum in an eight-beat
  pattern that turns round every fourth bar. They play only between pieces of
  music and street tunes, and fade out before the next piece. No street tune
  starts over them.
- **Cooking fire** (soup and chestnuts): uneven crackles over a low breath.
- **Punt pole** (marsh): a soft splash and a few drops at each stroke.
- **In time with the picture.** `PastimeSound` works from the pastime's own
  clock, and the drawing uses the same beat and stroke. Nothing plays while
  paused.
- **Only the nearest is heard,** softer from further off and silent when zoomed
  far out. They follow the sound volume, not the music volume.
- Made with Web Audio (`Sound.hit`), so there is nothing more to download.

## 32 · Wild places

Rare things to come across in the empty land. First of three tranches the owner
picked together, with 33 and 34.

- **Three for each landscape**, thirty in all: a ruin, standing stones and a
  barrow in the meadows; a frozen fall, an ice cave and whale bones in the
  tundra; a buried statue, a rock arch and broken columns in the desert; a hollow
  stump, a mushroom ring and a fallen log in the forest; a geode cave, floating
  stones and a crystal spire in the highlands; an ancient oak, a forgotten well
  and a lost gate in the woodland; a sea arch, a wreck and rock pools on the
  coast; a sunken tower, a great willow and a lost punt in the marsh; a
  waterfall, a hillside shrine and a bamboo grove in the hills; a lava tube, rock
  pillars and mineral pools on the island.
- **Up to five on a map**, at least 24 cells apart and 16 from the middle, where
  towns begin. They follow from the terrain alone, so nothing is saved.
- **Never announced.** There is no name, sound or marker.
- **They give way.** Building or running a path where one stands, or right behind
  it, removes it; clearing the cells brings it back. Building beside it leaves it.
- **Old towns gain them** in land they left empty. The owner chose this.
- **Cheap.** Each is drawn once into an image and baked with its row. Only
  falling water and sea foam move. Caves, spires and rings share the night glow
  their land's big plants already have.
- **Art.** Columns, vines, gates, corals, mushrooms, reeds and the shrine's hall
  are Urizen sprites. Rocks, stonework, trunks, crowns, the hull, bones,
  bamboo and water are drawn in code.

## 33. Life up high

Roofs, balconies and lit windows have life of their own. It all follows from
the layout, each building's age and the clock, so nothing is simulated or
saved, and older towns gain it too.

- **Roofs** fill in over three to ten days. Among houses of two storeys or more
  that nothing in front hides, about one in six gets a deck and one in six a
  single piece. Planted step-down roofs are furnished in two cases out of
  three. Landmarks, grand buildings and roofs with a chimney are left alone.
- **Each land furnishes its own way:** beehives and awnings (temperate),
  braziers and logs (tundra), awnings and pots (desert), glowing jars
  (mushroom), telescopes (crystal), pumpkins (woodland), reclining chairs
  (coast), drying reeds (marsh), tea and paper lanterns (hills), strung peppers
  (island). A third of them dry washing in the land's own colours. Single
  pieces include weathervanes, wind towers, nests and carp streamers.
- **People** step out on balconies, sit on terraces and cross walkways in fine
  weather, never more than fourteen in view.
- **Birds** circle and settle in each land's plumage, and a **cat** walks along
  level roofs.
- **Windows:** after dark a shape now and then passes behind a lit window. It
  only takes light away, so it never shows through a building in front.

People, birds and cats draw from zoom 1.5 and window shapes from zoom 2; further
out they would be specks. Drawn in code: decks, furniture, washing, birds and
window shapes. From the pack: people, cats, and some pots and plants.

## 34. Getting about

Larger towns grow ways to get about. Where each one runs follows from the
blocks, and where each car is follows from the clock, so nothing is simulated
or saved. Change the layout and they change with it.

- **Railway.** One small train between the main town and the furthest hamlet it
  can reach, for towns of forty buildings or more with a hamlet of at least two
  doors 14 to 60 cells away. The line has few bends, crosses roads and rivers
  square on, and keeps off gardens, yards and wild places. Each end has a halt
  that nothing in front hides. The train waits 24 seconds at each.
  People, carts, cyclists and animals stop short of the track while it comes
  and passes, and nobody lingers on it. Lines start at the town's edge, so few
  cross a road; most of those who wait are cutting across open ground.
- **Tram.** One tram on the longest straight east-west street, if that is at
  least fourteen cells long in a town of fifty buildings. People step aside.
- **Cable car.** Two cabins between two towers of four storeys or more, 9 to 34
  cells apart, with only low roofs between. One line, or two from 160 buildings.
  Windmills never carry one. Cabins follow the land: baskets, gems, paper
  lanterns, spotted caps.
- **On the roads.** Cyclists by day, except in the tundra, desert and marsh. A
  second and third cart pull a hay wagon and a covered carriage.
- **Art.** The rails, engine, carriages, wagons and cyclist are Urizen sprites.
  The tram, cable car, halts, bridges and end-on carriages are drawn in code.

**Speed of 32 to 34**, against the build before them, on the owner's Mac in the
app's own browser, median build plus raster per frame: a 140-home town close up
12.6 to 13.3 ms; at phone size 4.5 to 5.0 ms; zoomed out 12.4 to 13.7 ms (level
in headless Chrome). The slowest frame while placing blocks went from about 130
to 140 ms. The pane was hidden, so treat these as comparisons only.
