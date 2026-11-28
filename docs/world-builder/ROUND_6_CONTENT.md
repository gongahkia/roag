# Round 6 · approved 93-crop implementation

The owner approved all 93 candidates from `sprite-selections/round-06-proposal.json`.
The original proposal remains intact. `round-06.json` records accepted IDs and
`round-06-plan.json` tracks implementation. No other unused art is authorised.

## Wild regions and biome identity · 25 crops

Seven native textures decorate existing rock, Tundra ice, coastal ground and
exposed Highlands/Frontier ground. Thirteen native overview symbols surround
only discovered regional sites; they describe existing environments, not thirteen
new biome types. Five river pieces follow actual cardinal water connectivity;
unsupported junctions retain existing water, while ocean art remains separate.
No terrain generation, concrete saved cells, traversal or simulation changed.

Three focused tests cover all 25 source bindings, all 16 water masks and reachability
of every ground/overview variant without saved-world mutation. Native atlas raster
checks pass. Static analysis is clean. All twelve supplied-service/outpost replay
checkpoints remain byte-identical. Release SHA and matched browser measurements
are retained in `/var/tmp/roag-round6`. The baseline separates discovered villages
on one expanded map from two independently founded regional towns. Browser timing
uses isolated Chromium with SwiftShader and remains subject to shared-host load.
One initial after sample overlapped a brief shared preview navigation and must be
excluded from any performance conclusion; a clean repeat is required.

## Cavern industry and mine logistics · 34 crops

Mine Tracks and a staffed Mine Depot opt existing Mineral Works into durable cart
loads. Twelve productive seconds create one Material; it enters storage only
when a real cart reaches its staffed depot. One cart per mine makes an empty
return before another load. Broken tracks, missing construction and unavailable
staff pause saved loads. Removing a depot does not discard pending Materials.
World/closure-aware route caching bounds repeated route searches. Fixed regional
ticks update active and background towns. Existing towns without this system
retain their previous production path.

Fifteen native cardinal track forms, two cart orientations and the depot exterior
are live world art. Four cave-wall variants, five mine-room walls, six floors and
a nailed hatch retain native cells. Six model tests pass, including both modes,
real production/delivery conservation, exact resumed saves, road cuts, Undo/Redo
and malformed checkpoints. Atlas raster and biome checks also pass; analysis is
clean, and all twelve old content replay checkpoints remain byte-identical.
The isolated `build/round6-mines` release is available for browser verification.

The remaining 34 approved textile crops are in progress. Final broad tests,
two-mode browser/visual checks and matched performance evidence remain required.
No README edits, private-save access, public deployment or push is authorised.
