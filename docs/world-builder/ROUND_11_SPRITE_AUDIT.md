# Round 11 terrain review · Painted Badlands

I recommend one new terrain preset, **Painted Badlands**. Lay out long mineral
bluffs and isolated mesas around dry, buildable terraces. Connect the starting
terrace to an inland pocket through a narrow pass and a longer route around the
bluff. Put a small spring beside one terrace so settlements have a reason to spread
towards it. The generation should vary the shape and direction of the draws, the
passes and the terrace pockets. Keep the passes and routes readable on the overview.

The current fourteen presets already include broad upland ridges, cold shelves,
spring-fed oases, volcanic shelves, two coast types, island channels and underground
chambers. Badlands would add a surface environment organized around long dry
corridors and pockets of buildable space. Its topology would be the main source
of variety. The proposed sprites would describe the exposed edges, dry washes and
landmarks at route decisions.

## Audit results

All 850 accepted picks across Rounds 1–10 have source bindings. The current audit
counts 7,115 occupied canonical records. Of those, 916 are bound, 8 match bound
pixels, 60 match bound silhouettes, and 6,131 are unbound. The unbound count
includes 4,712 Urizen crops, 633 Godot icons and 786 input prompts.

The visual pass covers 286 distinct unbound Urizen crops, including all 53 tagged
terrain and both tagged vegetation. Most terrain labels belong to road markings,
metal floors and similar textures. The strongest native uses outside that category
are a few layered structural shapes, plausible ground details and small carved
slabs. The local Kenney Roguelike RPG sheet also has useful contour tiles, but its
16×16 grid differs from Settlement's native 12×12 grid. It remains in the picker
as separate review material.

The shortlist contains **12 distinct 12×12 candidates** with separate pixel and
foreground-mask hashes. Each remains unbound. Names describe visible shapes,
and the picker gives a proposed landscape use. The proposal manifest retains
the catalogue name as well.

| Picker group | Crops | Proposed use |
| --- | ---: | --- |
| Terrace rock faces | 5 | Layered ledges, pale strata and weathering on the edge of blocked rock. |
| Dry washes and springs | 4 | Sparse hardpan, dry-wash and spring-edge detail over existing terrain roles. |
| Pass landmarks | 3 | Carved stones at distinctive forks or near existing discoveries. |

Use already bound rock and ground art for the bulk of the landscape, with passes
open to ordinary roads and rock still blocking construction. Keep the dark panel
and two angular floor patterns conditional on a play-scale read. They are plausible
texture experiments. The concept previews native sprites with prototype tints
and a hand-authored layout. It is a design sketch.

## Implementation sequence after selection

Prototype a seeded starting landscape in Creative and verify viable starter
building lots, connected passes, a distinct route around one bluff and a reachable
spring across varied seeds. Before exposing it through Survival or adjoining land,
check saved-world compatibility, regional discovery and parcel seams. Adjoining
land currently has four allowed biomes, so that use needs explicit generation and
unlock work. Reuse existing movement, water, costs, histories and terrain chunk
caching. Compare an expanded Badlands release fixture against the standing-slot
performance baseline before calling the terrain pass complete.

## Picker and checks

The active loopback picker is http://127.0.0.1:38781/. The recommended view opens
with 12 cards. Selections go to the new `sprite-selections/round-11.json` and can
also be exported. The page started with zero picks. A separate browser test
verified desktop and mobile layout, exact shortlist save and reload, export IDs
and source hashes, and isolation from the live shortlist.

The asset check passes. The picker builder verifies source hashes for all
displayed crops. The audit only stages proposals. Game tests and timing samples
belong to the implementation pass.

```sh
python3 -B apps/settlement/tool/audit_unused_sprites.py --inventory
python3 -B apps/settlement/tool/sprite_picker/build.py --round 11 --out /var/tmp/roag-round11-audit.AaQzxG/picker
python3 -B apps/settlement/tool/sprite_picker/serve.py --port 38781 --out /var/tmp/roag-round11-audit.AaQzxG/picker
```
