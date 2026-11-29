# After Round 7 · three further proposals

These are **unapproved future proposals**, separate from the 93 implemented Round
7 selections and from the owner's newly requested loading/onboarding work.
Performance and playability should precede another implementation pass.

## Fresh inventory

`python3 -B apps/settlement/tool/audit_unused_sprites.py --inventory` records
11,887 catalogue records, 7,115 occupied records, 690 bound source crops, eight
exact-pixel matches and 47 silhouette matches. **6,370 remain unbound:** 4,951
Urizen, 633 Godot UI icons and 786 input prompts. The remaining count includes
profession/pose grids, glyphs and unrelated modern/science-fiction art; it is not
a count of independent gameplay features. Round 7 adds 93 source bindings; one
additional exact match and one additional silhouette match explain the 95-record
reduction from 6,465.

I visually reviewed 189 distinct architectural, ruin and craft crops. The final
shortlist has **88 distinct source crops and foreground masks**, all currently
unbound and disjoint from the approved selections. Source rectangles, pixel
hashes, mask hashes and confidence labels are retained in
`sprite-selections/round-08-proposal.json`. No runtime bindings were added.

## 1. Boundaries and gatehouses · 28 candidates

Ten timber components, eight door/gate components, two gate motifs, two towers,
three stockade pieces and three bars/fence pieces can support actual district
boundaries and controlled entrances. Wide gates retain two native cells; paired
pieces must remain paired. Reuse existing roads and authoritative closures rather
than introducing a second navigation graph. An entrance needs real access and
must retain routes, cargo reservations and return journeys when closed.

[Inference] Woodland/frontier settlements suit timber stockades; plains, highlands
and cavern approaches suit gatehouses and barred openings. This is a construction
and access feature, not a combat expansion. Connector completeness and collision
footprints need an assembly prototype before implementation; no arbitrary
junctions should be inferred from isolated art.

## 2. Restoration and memorial landscapes · 30 candidates

Twelve dungeon/stone components including stairs, eight stone/block components,
seven fragmented brick components and three memorial markers can deepen existing
ruins, restoration and local remembrance. Damaged art should correspond to real
condition or an explicit conservation choice. Actual work and Materials can
restore a structure; persistent history should distinguish stabilising a ruin
from replacing it. Memorial visits can share existing bounded heritage benefits.

[Inference] Caverns, highlands and frontier sites provide suitable settings, with
memorial gardens also fitting established towns. No new biome is implied. Unknown
masonry pieces retain neutral labels; stairs alone do not justify new underground
floors. Bone/web families were reviewed but excluded from this shortlist, along
with incomplete tent assemblies and previously deferred tree/swirl fragments.

## 3. Material crafts and town commissions · 30 candidates

Fourteen fantasy vessel forms, seven material forms, four pendant forms and five
rings support local orders and crafted displays through existing Alchemy,
Jeweller, Tailor and Carpenter workplaces. Reuse Materials/Wares, actual productive
work, explicit input reservations and durable commission IDs. Orders can originate
from actual households or civic venues, with bounded fulfilment and no repeated
reward from copying an item. Individual vessel colours do not imply fourteen
confirmed potion effects or new tradable goods.

[Inference] Established plains/woodland districts and supplied coastal/highland
workshops suit this loop. The materials link timber, cloth/thread, bandages and
metal forms; these are display/recipe candidates, not approval for seven new
inventories. Preserve full native props and resident bodies rather than shrinking
accessories onto identity-stable actors. Modern hats, ambiguous devices and weapon
expansion were excluded.

## Research and limits

The [publisher's Urizen page](https://vurmux.itch.io/urizen-onebit-tileset) confirms
12×12 art and mixed fantasy, medieval, modern and science-fiction themes. That
supports thematic filtering, but does not identify every ambiguous individual
crop. Local source pixels and catalogue metadata determine the shortlist. No new
pack was downloaded and no historical yield or architecture claim is needed for
these game-design proposals. Terrain fits above are labelled inferences.

The art supports three coherent systems if the owner wants them. It does not
justify another automatic 88-feature backlog. Review and owner selection remain
required before any further sprite implementation.
