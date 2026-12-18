# ROAG handoff prompt (written 18 December 2026)

Paste this into a new Claude Code session on the Mac, from the repo root:

> Read `docs/HANDOFF.md` and `docs/DESIGN.md` in full, then continue ROAG
> development from where the handoff leaves off. Follow the working rules in
> the handoff. Start by asking me the open Milestone 7 questions.

---

## What ROAG is

A calm, goal-free town builder in the genre of Townscaper, built in
Flutter/Flame for the browser and deployed to GitHub Pages at `/roag/`. It is
original work: never copy Townscaper's look, names or content. The art is the
Urizen 1-bit sprite pack (CC0), with code-drawn art only where sprites don't
fit.

**The pivot (18 December 2026, which the owner called the final pivot).** The
repo used to hold "Settlement", a colony sim. It was removed and is only in git
history (last sim commits `8e6adff4` Layer 2a and `b66b6ea1` WIP 2b). The Urizen
sheets, asset catalogue, fonts, asset tools and serve/release/Pages tooling were
kept. Do not bring back the sim's systems: no needs, schedules, money or
inspecting people.

**Core decisions** (the full list is under "Owner decisions" in
`docs/DESIGN.md`):

- Left click places a block, right click removes one, and click-and-hold paints
  or erases. Clicking a building adds a storey.
- The player only adds or removes blocks. Everything else emerges from what is
  nearby: paths, gardens, lamps, jetties, boats, trees, ivy, residents, pets and
  ducks.
- Day and night, seasons and weather are visual only, and visuals are the
  priority. A day lasts 2.5 minutes at ×1, and time can be paused or set to
  ×½, ×1, ×2 or ×4.
- The interface stays nearly invisible.

## Working rules agreed with the owner

1. **Discuss before each milestone.** Lay out the design, your
   recommendations and the open questions, and wait for answers. Then build
   one layer at a time. Small fixes don't need this.
2. **Commit each agreed step after the gate passes.** The gate is `make test`
   (sprite check, `dart format` check, analyze, tests) plus
   `cd apps/roag && tool/release.sh /roag/`. Push only when the owner asks.
3. **Art rule.** Use Urizen sprites and textures wherever they work. Use code
   art only where sprites aren't the best fit: water, coasts, clouds, mist,
   rain and lighting. Always tell the owner which things on screen are
   code-drawn.
4. **Docs.** Add a section for each milestone to `docs/DESIGN.md` and update
   its milestones table.
5. **Style.** Keep diffs small. Comments are inline, lowercase and short. Keep
   the code dense.
6. **Honesty.** Label anything unchecked as [Unverified]. You can't hear audio,
   and you can't judge animation or feel in motion, so ask the owner.

## Environment

- **SDK.** The release script requires Flutter exactly **3.50.0** (Dart 3.14.x)
  and exits on any other version. On macOS, install that version, or pass
  `make play FLUTTER_BIN=/path/to/flutter`.
- **Make targets** (run from the repo root):
  - `make test`: the gate checks.
  - `make build`: the release build into `apps/roag/build/site`.
  - `make serve`: serves the build at its real `/roag/` prefix.
  - `make play`: build, then serve.
  - `make sprites`: repacks the atlas from `apps/roag/tool/sprites.json`.
- **Headless screenshots.** Run
  `node tool/screenshot.mjs URL OUT.png WAITMS [W] [H] [JS]` from `apps/roag`.
  - On a Mac, set `CHROMIUM` to the Chrome binary, for example
    `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome`.
  - `MOUSE='[["down",x,y,"left"],["up",x,y,"left"],["move",x,y],...]'` replays
    clicks and drags.
  - `WHEEL=dy` zooms.
  - The JS argument runs before the mouse events; use it for instrumentation.
  - Serve a copy of `build/site` under a `roag/` folder for it to load.
- **Dev URL params:**
  - `?seed=N`
  - `?daylen=SECONDS`
  - `?time=DAY`: 0–5 spring, 5–10 summer, 10–15 autumn, 15–20 winter; the
    fraction is the time of day (0 dawn, .3 day, .7 dusk, .9 night).
  - `?weather=clear|cloudy|rain|snow|fog`
  - `?audio=ambient|music|off`
- **Test seeds.** Seed 36 is the inland test town (no coast). Seed 1 has coast.
- **CI.** Pushing to `main` runs `.github/workflows/game.yml` (browser checks).
  `pages.yml` publishes to Pages only when run by hand (`workflow_dispatch`),
  and only after a successful `game.yml` run for that commit.

## Code map (`apps/roag/lib`)

| File | What it holds |
|---|---|
| `rng.dart`, `noise.dart` | Deterministic hashing and value noise |
| `terrain.dart`, `terrain_image.dart` | World generation; the ground painted once, with Urizen textures stamped over it |
| `town.dart` | The player's edits: storeys per cell and when each was built |
| `details.dart`, `detail_art.dart` | Emergent details (paths by incremental Dijkstra, gardens, lamps, jetties and so on) and how they are drawn |
| `growth.dart` | Growth as a pure function of the day |
| `scene.dart` | The scene recorded into pictures: buildings, roofs, windows, shadows, lights |
| `residents.dart` | People, pets, ducks and yard animals; A* routes; bedtimes |
| `daylight.dart`, `seasons.dart`, `snow.dart`, `weather.dart` | Light, seasons, snow and ice, and weather, each a pure function of the day |
| `sound.dart`, `sound_web.dart`, `sound_stub.dart` | Web Audio behind a conditional import; the stub is silent for VM tests |
| `ambience.dart` | The ambience mix from what is in view |
| `music.dart` | Seeded lo-fi composer, mood and scheduler (pure) |
| `game.dart` | `RoagGame`: camera, strokes, clock, refresh, render, audio hooks |
| `main.dart` | URL params, keys, pointer input, toast |

**Keys:**

- WASD or the arrow keys pan.
- Mouse: left builds, right removes, middle-drag pans, the wheel zooms.
  Trackpad pan and pinch work.
- Space pauses; `-` and `+` change the speed.
- M mutes.

The audio clips are in `web/audio/` (CC0; see `CREDITS.txt`).

## Status

Done and committed: M0, M1, M2, M3a and its revision, M3b, M4, M5a, M5b, M6a
and M6b. The details of each are in `docs/DESIGN.md`.

**Waiting on the owner:**

- The owner hasn't yet judged the generated music (M6b). If it's bad, tune it,
  or switch to CC0 tracks from OpenGameArt (the agreed fallback).
- To listen, open `?audio=music&seed=1` and click once. The first piece starts
  about 4 seconds later.

**Unverified so far:**

- Real interactive play
- Browser frame rate with big towns
- Animations in motion
- Stilt houses and benches on screen
- Season transitions over time
- Safari's Ogg decoding
- How all the audio sounds

## Next: Milestone 7 (discussed; the owner's answers are still open)

### 7a · Saves and the corner menu

- **What's saved:** the seed, the blocks and when each was built, the day, the
  speed, path wear, volumes and mute. Save them as JSON in local storage.
- **When:** about 2 s after an edit, every 30 s, and when the page is hidden.
- **Start-up:** the last world continues with no title screen. `?seed=` opens
  that seed's world, or creates it.
- **Worlds:** recommend keeping the 8 most recent worlds. "New world" never
  wipes an older one.
- **Corner menu:** a top-right button opening a panel with:
  - new world, the worlds list, screenshot
  - music and sound volume sliders
  - time speed
  - a controls help panel
- **Panel look:** the BigBlue font and the Urizen palette, with a code-drawn
  frame. Its icons could come from the CC0 Godot node icons (16 px) or the
  keyboard-key sheets listed in `assets/catalog.json.gz`.
- **First-run hint:** "Click to build · right click to remove", fading out after
  the first build.

### 7b · Screenshots and touch

- **Screenshots:** the P key or the menu saves a PNG of what's on screen,
  without the menu, named `roag-<seed>-<season>-day<N>.png`. A 2× crisp version
  is an option.
- **Touch:** tapping builds, tap and drag paints, two fingers pan and pinch.
  Recommend a build/remove toggle shown only on touch devices, because
  long-press would clash with hold-to-paint.

### 7c · Performance and polish

- **Loading:** the terrain paint takes about 0.8 s. dart2js has no isolates, so
  optimise it instead and aim for under 300 ms.
- **Frame rate:** profile a town of 1,000+ blocks with 200 people in Chromium.
- **Polish candidates:**
  1. water shimmer (code-drawn)
  2. chimney smoke at night and in winter (code-drawn)
  3. a small squash-and-stretch when a block is placed or removed
  4. birds crossing the sky, if Urizen has a suitable sprite
  5. any audio fixes after the owner's listen

  Recommended: 1–3, plus 4 if the sprite works.

### Open questions to ask first

1. The music verdict.
2. Saves: 8 recent worlds, or a single slot?
3. Touch removing: a toggle button, or long-press?
4. Which polish items?
5. Screenshots: as seen on screen, or a crisp 2× version?

### After Milestone 7

Deploy to GitHub Pages: push, wait for `game.yml` to pass, then run
`pages.yml` by hand. Do this only with the owner's go-ahead. After that, any
further features need a fresh design discussion first.
