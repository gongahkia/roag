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

The remaining 68 approved crops (mine logistics and textiles) are in progress.
No README edits, private-save access, public deployment or push is authorised.
