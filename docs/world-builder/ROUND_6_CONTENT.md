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
a nailed hatch retain native cells. Eight model tests pass, including both modes,
real production/delivery conservation, exact resumed saves, road cuts, Undo/Redo
and malformed checkpoints. Background-town outcomes match active-town outcomes,
and temporary closures invalidate cached mining routes. Atlas raster and biome checks also pass; analysis is
clean, and all twelve old content replay checkpoints remain byte-identical.
The isolated `build/round6-mines` release is available for browser verification.

## Textiles and household life · 34 crops

The Tailor uses one Material per Ware after twelve productive seconds. The
Wardrobe uses one Ware per prepared fitting after eight productive seconds;
actual staffed six-second visits consume a fitting and grant +3 comfort for
75 seconds. This shares the existing care channel and never adds a second care
bonus. Both workplaces stop earning work credit when input/output budgets are
exhausted. Garments are year-round display samples; no clothing inventory or
new actor-overlay system is implied. The covered venue is usable in winter.

All 32 garment/footwear silhouettes and the chest/napsack are native room props,
separate from resident cells. Five focused tests cover both modes, the real
lumber-to-Materials-to-Wares-to-fitting chain, actual attendance, inventory
conservation, exact resumed saves, no-input behavior, disconnection and Undo/Redo.

All **93/93** accepted crops are integrated; total approved selections are **531**.
The full **498-test** suite passes, as do analysis, formatting, all-513 native atlas
pixel/padding checks, nine storage-codec checks and sixteen byte-identical old
replay checkpoints. Source frame records, actor atlas and README hashes are
retained. The final release has Sudo disabled. All four new release-browser scenarios pass
in Survival and Creative, including actual mining delivery, actual fitting visits,
exact reload and retained records after disconnection. Native interiors and the
all-known regional map were visually inspected. Four matched before/after release
pairs and a reverse-order regional Creative repeat are complete; see
[ROUND_6_PERFORMANCE.md](ROUND_6_PERFORMANCE.md) and
`evidence/round-06-complete.json`. A repeated Creative room slowdown remains
unresolved, including a slower map in the repeat. Content completion does not
establish uniform browser performance or human balance.
No README edits, private-save access, public deployment or push is authorised.
