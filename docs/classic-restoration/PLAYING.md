# Playing Roag Classic

The dungeon waits for you. Move one tile, commit an attack or wait to
advance the turn. Take as long as you like to read a menu. Pick from fifteen
classes, explore seven two-floor biomes and look out for 103 boons.

Install [LÖVE 11.5](https://love2d.org/) and Python 3.10 or later. From the
repository root, run `make game`. The direct launcher is `./roag.sh`.
Set `LOVE_BIN` to the full path of LÖVE if it’s installed elsewhere.

## Controls

| Keys | Action |
| --- | --- |
| `W` / `S` or arrows, then Enter | Choose and confirm a menu option. |
| `C` / `N` / `U` at the title | Continue a save, quick-start the selected class or view achievements. |
| Arrows or `W` / `A` / `S` / `D` in the class chooser | Browse classes. `1`–`9` choose the first nine. Enter starts the run. |
| `W` / `A` / `S` / `D` or arrows | Move one tile. Walk into an enemy to attack or into a chest or exit to inspect it. |
| `F` / `R` / `X` | Aim a basic attack, special or movement skill. Wayfinder’s `X` returns immediately if a beacon exists. |
| Direction, then Enter | Choose an aim and commit. `Q`, `E`, `Z` and `C` also aim diagonally. |
| `P` or controller LB while aiming | Toggle Pilgrim’s Vow when owned. Only a committed attack costs HP. |
| Space, `.` or keypad `5` | Wait one action. |
| `I` / `V` | Open boons and stats or open and advance the boon page. |
| Arrows or wheel in the boon panel | Browse boons and pages. Enter inspects, `I` or Escape closes. |
| `E` while exploring | Inspect nearby objects and services. |
| `U` | Inspect or use the carried utility. When aiming an Escape Scroll, `1`–`3` choose the distance. |
| `1`–`3` or arrows, then Enter at a chest or route | Choose an offer or route. Escape cancels without spending. |
| Arrows, then Enter at a room service | Select, inspect and confirm. Escape goes back. |
| `Tab` | Toggle the minimap. |
| `F1` / `F3` / `F5` | Show help, show diagnostics or refresh art and audio without changing the run. |
| Escape | Cancel aiming, close a panel or open Pause. |
| `S` or `2` in Pause | Save & Quit. Press `3` for Settings. |
| Left / right in Settings | Adjust an option. `Tab` or `]` advances a category and `[` goes back. |
| Left click / drag | Select menu options and nearby objects or adjust volume sliders. Double-click a boon to inspect it. |
| Controller D-pad, A / B, Start / Back | Move or aim, confirm or cancel, pause or toggle the minimap. |
| Controller X / Y / RB | Aim a basic attack, special or movement skill. |
| Controller LB / left stick click / right stick click | Open or advance boons, inspect nearby services or use a utility. |

## Preview a floor

Run `make spectator` for fully revealed maps and an invulnerable character.
This mode uses disposable runs and leaves your regular save alone.
You can also use `./dev preview`, `./roag.sh --spectator` or
`love dist/roag.love --spectator` after packaging the game.

Close the running game before relaunching to load code changes.
Check for **SPECTATOR** at the bottom before pressing `M`. During ordinary
play that key asks to replace your current run.

| Key | Spectator action |
| --- | --- |
| `G` | Switch between your character and the free camera. |
| `J` / `K` / `L` | Change biome, floor or class. |
| `M` / `N` | Generate a new seed or restart the current one. |
| Arrows or `W` / `A` / `S` / `D` | Pan the free camera. Hold Shift to speed up. |
| Escape | Close an inspection menu or quit. |

The experimental modes have their own launchers. Try `make card-trial`,
`make card-fixed`, `make boggle-trial` or `make dice-trial`.

## Tests, artwork and packaging

Use a full Git clone and install LuaJIT for `make test`. Some historical
gameplay tests read their original sprite sheets from the preserved Git
revision. Those sheets stay out of the game package. Run `make gui` with
a display to exercise LÖVE input and save continuation. `make package`
builds `dist/roag.love`.

To change a sprite, choose an ID from [the catalogue](../../assets/catalog.json.gz)
and edit its [role mapping](../../assets/classic-bindings.json). Run `make assets`
and restart. Some roles share a crop. Neighbouring tiles do not necessarily
belong to the same animation. Run `make assets-check catalog-test preservation`
to check the mapping and the original artwork.

See the [restoration notes](RESTORATION.md), [mapping guide](ART_MAPPING.md)
and [art credits](../../assets/CREDITS.txt).

## Earlier artwork

These screenshots show the original Kenney artwork. The current game uses
the Urizen catalogue, Godot icons and BigBlue Terminal.

<div align="center">
  <img src="../../asset/reference/1.png" width="45%" alt="A Sentinel stands in the Overgrown Ruins.">
  <img src="../../asset/reference/2.png" width="45%" alt="An Adventurer explores a crossroads with a chest to the south.">
</div>

<div align="center">
  <img src="../../asset/reference/3.png" width="45%" alt="A Boon Chest offers Crescent Reach, Thorn Mirror and Perfect Guard.">
  <img src="../../asset/reference/4.png" width="45%" alt="An Adventurer equipped with the Storm Conductor boon.">
</div>
