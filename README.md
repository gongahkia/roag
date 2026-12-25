[![Checks](https://github.com/gongahkia/roag/actions/workflows/game.yml/badge.svg)](https://github.com/gongahkia/roag/actions/workflows/game.yml)
[![Publish](https://github.com/gongahkia/roag/actions/workflows/pages.yml/badge.svg)](https://github.com/gongahkia/roag/actions/workflows/pages.yml)

# `ROAG`

<div align="center">
  <img src="./assets/readme/coast.png" width="85%" alt="A pixel-art town on a tropical coast, with thatched roofs, lighthouses and a river running to the sea">
  <p><strong>A calm town builder with no goals, made with Flutter and Flame.</strong></p>
  <p><a href="https://gabrielongzm.com/roag/"><strong>Play it in your browser</strong></a></p>
</div>

## Rationale

I started out making a roguelike and got a little carried away building a town.

[Townscaper](https://www.townscapergame.com) showed how much joy there is in a game where you only place blocks. `ROAG` starts from the same premise, with its own world, art and rules:

- You can add a block or remove one. That's all.
- Everything else, from bakeries to railways, comes from where the blocks sit.
- Nobody needs feeding, nothing costs money and there is no way to lose.

The game won't tell you what the blocks can become, either. If something surprising turns up, you built it.

## What it does

| Feature | What you get |
| --- | --- |
| 🏘️ **Towns that build themselves** | Blocks grow into houses, terraces, castles and more than 80 landmarks. Paths, squares, gardens, farms and harbours fill in around them. |
| 🗺️ **Ten landscapes** | Temperate, tundra, desert, mushroom forest, crystal highlands, autumn woodland, tropical coast, misty marsh, terraced hills and volcanic island. A town's name decides which one you get. |
| 🐈 **Neighbours** | People stroll, picnic, play cards and shelter from the rain. Cats walk the rooftops, and each landscape has pastimes of its own. |
| 🍂 **Days and seasons** | Day and night, four seasons, and weather from fog to northern lights. |
| 🏮 **Occasions** | Festivals, market mornings, and a rare sight or two if you happen to be looking. |
| 🚋 **Ways to get about** | Larger towns may grow a tram, a cable car or a small railway. |
| 🎵 **Sound** | Generated lo-fi music and ambience that follows what's on screen. |
| 💾 **Your towns are kept** | They save in your browser, with no account. |

## `ROAG` in pictures

<div align="center">
  <img src="./assets/readme/hills.png" width="49%" alt="Tiled roofs among flooded rice terraces in spring">
  <img src="./assets/readme/woodland.png" width="49%" alt="Timbered houses among red and orange autumn trees">
  <img src="./assets/readme/meadow.png" width="49%" alt="A temperate town at night during a festival, with lit windows and lanterns">
  <img src="./assets/readme/crystal.png" width="49%" alt="A town of glowing crystals at night">
</div>

## Using ROAG

Open [gabrielongzm.com/roag](https://gabrielongzm.com/roag/), name a town and click somewhere.

| Action | Mouse and keyboard | Touch |
| --- | --- | --- |
| Add a block | Click, or hold and drag | Tap or drag |
| Remove a block | Right-click, two-finger click or Control-click | Switch to Remove, then tap or drag |
| Undo / redo | Ctrl/⌘+Z / Ctrl/⌘+Shift+Z | Undo and Redo buttons |
| Move around | WASD, arrows, or Space and drag | Drag with two fingers |
| Zoom | Wheel or pinch | Pinch |
| Pause | Space | Menu |
| Slow down / speed up | - / + | Menu |
| Mute | M | Menu |
| Save a picture | P | Menu |

### Running it yourself

You need [Flutter](https://flutter.dev) 3.50.0, Python 3 and Make.

```sh
make play     # build it and serve it locally
make test     # run every check
```

## For the curious

- **How it works:** the [developer guide](docs/DEVELOPING.md), with a map of the code, the URL options and how releases are made.
- **Why it works that way:** the [design document](docs/DESIGN.md), with the rules behind every building, season and festival. It spoils the surprises.

## Reference

`ROAG` owes its name to [Rogue](https://en.wikipedia.org/wiki/Rogue_(video_game)), and its calm to [Townscaper](https://www.townscapergame.com). It isn't affiliated with either.

Special thanks to [Bob Nystrom](https://github.com/munificent) for [Hauberk](https://github.com/munificent/hauberk).

It also stands on [Flutter](https://flutter.dev), [Flame](https://flame-engine.org), the [Urizen 1Bit Tileset](https://vurmux.itch.io/urizen-onebit-tileset) by vurmux and [Pixeloid Sans](https://ggbot.net/fonts/) by GGBotNet. Full credits: [art and fonts](assets/CREDITS.txt) and [sounds](apps/roag/web/audio/CREDITS.txt).
