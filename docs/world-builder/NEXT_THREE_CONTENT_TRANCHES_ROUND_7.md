# After Round 6 · three further content proposals

[Inference] The verified art families support three coherent further tranches. The
fresh shortlist has **93 new candidates: 30 water/landscape, 40 home/community,
and 23 travel/scholarship crops**. These source IDs are disjoint from all earlier
accepted selections. They are proposals awaiting selection, not an approved
implementation backlog. No game code, assets, saves or performance behavior were
changed by this audit.

## Verified remaining inventory

Audit command: `python3 -B apps/settlement/tool/audit_unused_sprites.py --inventory`.
Here, unused means unbound by Settlement, rather than unused by every app in this repository.
The current tree contains 531 accepted selections across Rounds 1–6.

| Catalogue measure | Records |
|---|---:|
| Total catalogue records | 11,887 |
| Blank/guide/annotation records excluded | 4,772 |
| Occupied sprite records | 7,115 |
| Bound source crops | 597 |
| Exact-pixel variants of bound crops | 7 |
| Silhouette matches of bound crops | 46 |
| Currently unbound | **6,465** |

Of the unbound set, 5,046 are Urizen records, 633 Godot UI icons and 786 input
prompts. The type classifier includes 3,260 actors and 147 glyphs. Actor records
include many profession/pose permutations; these counts are not independent
features or proposed resident populations. The bound count also includes base
art and actor poses beyond the accepted selection lists.

The previous audit had 6,561 unbound records. Round 6 binds 93 source crops;
one additional exact-pixel match and two additional silhouette matches account
for the remaining difference. The refreshed total is 6,465, not 6,468.

I visually reviewed **277 distinct crops** across terrain, architecture, furnishings,
water pieces, containers, vehicles and scholarly props. The shortlist contains
93 distinct RGBA hashes, with exact source rectangles/hashes checked against the
canonical catalogue and current unbound status. `round-07-proposal.json` retains
source names, display labels, identity confidence, role and tranche per crop.
The remaining 6,372 unbound records are outside this curated shortlist; none is
automatically assigned to implementation.

The game currently defines **11 environment presets**. Its default regional geography has
13 sites with some repeated environments. New surface textures and overview art
do not imply a new environment for every crop.

## 1. Managed soils and waterworks · 30 crops

**Art:** 22 earth/soil, blue-pool, silt, moss and grit textures; six straight trough
and end pieces; a round water-vessel candidate and a washtub. The terrain labels
are deliberately neutral visual interpretations, not confirmed soil species or
publisher-named fertility levels.

**Player loop:** choose where to cultivate and maintain ground, connect a working
water source to short trough lines, and support existing farms/pastures or a
staffed communal wash place. Distinguish actual maintained plots from ordinary
wild soil. Start with presentation; add functional irrigation only through real
access, work and bounded maintenance. Reuse Materials/Wares and existing farm
accounting where possible; the art does not require a fourth tradable Water good.

**Terrain fit:** River Country, Wetlands and Salt Coast support water courts and
bank treatments; Plains/Highlands/Frontier support cultivated or dry surfaces;
Deep Forest supports damp/mossy variants. Keep terrain traversal and bridge/ship
access authoritative. A visual blue patch is not automatically navigable water.
Any new generation must be versioned for new worlds; existing concrete worlds
and prepared future parcels must not be resampled on load.

**Limits:** the six trough crops provide straight runs and ends, with no supplied
elbow/T/cross set. Propose constrained straight-fed beds, not an unrestricted canal
network. The round vessel's exact identity remains uncertain. Keep benefit caps
shared with relevant existing farm support; no independent bonus per texture.
Cache connectivity after construction/source changes and avoid one NPC per trough.

This is the recommended first art tranche once implementation resumes: it deepens
land use without requiring another independent population or transport system.

## 2. Adaptable homes and community rooms · 40 crops

**Art:** 23 masonry, timber, window, door and parquet variants; 13 modular long-table
pieces; two small-table forms, a timber slab/tabletop candidate and a tall-backed
furnishing candidate. Crumbled masonry should
represent actual condition or a deliberate restoration choice. Material variants
and table connectors are not forty new building types.

**Player loop:** commission furnishings through actual workshop work, place them
in compatible native room cells, and adapt homes, inns and communal dining rooms.
Native wood/brick treatments can give neighborhoods a distinct character. This
addresses the documented unfinished editable-furnishing goal rather than merely
adding another read-only room with a new name.

**Terrain fit:** timber settlements and forest towns, brick/stone districts and
sheltered cold-region homes. Appearance choices must preserve each resident's body,
palette and identity. New room item IDs need a separate namespace; furnishing a
room should not advance housing/resident identity sequences.

**Limits:** retain 12×12 components and explicit multi-cell footprints for joined
tables. Protect actor slots, doors and necessary space; do not shrink furniture
to fit. The table set does not supply every arbitrary junction. Persist optional
layout/commission records, validate bounds and ownership, and test input
reservations through move/remove/Undo/Redo/reload. Use a capped household/service
benefit rather than a mood bonus for every furnishing or window. Old unedited rooms
must retain their defaults. Layout revision should drive painter invalidation.

This has substantial UI, save and history work. The unresolved Creative-room
slowdown in `ROUND_6_PERFORMANCE.md` makes profiling/benchmarking this tranche
particularly important before implementation.

## 3. Caravans and field scholarship · 23 crops

**Art:** two vehicle forms (carriage and wagon), globe/telescope, seven book/scroll
forms, six banners, four travel-container silhouettes, a lantern candidate and
a brazier. The two vehicles are types, not an inferred animation or H/V sequence.
Some books/scrolls are explicitly magic-themed in the catalogue; retain that
fantasy identity without inventing a combat spell system. Container/banner/lamp
labels marked as visual interpretations remain open to owner correction.

**Player loop:** improve existing regional freight/waystations and commission
field reports from genuinely completed journeys. Travel observations and survey
records can inform route planning, exploration journals and scholarly work. This
would give Reading Rooms/Archives a link to real exploration, distinct from their
existing social visits and static atlas illustrations. A globe/telescope alone
does not justify a large research tree or revealing unseen concrete terrain.

**Terrain fit:** frontier roads, mountain/cavern approaches, coastal overland
trade and established routes between founded towns. Vehicle appearance can project
existing freight state; reuse regional route/arrival/handling logic rather than
adding a fourth transport engine alongside freight, ferries and mine carts.

**Limits:** show a wagon/load only for recorded cargo on an actual journey;
preserve merchant/resident identities and deliver exactly once. Keep full native
vehicle and actor cells. Banners and containers are props, not six new factions
or four new inventories. Reports should require actual travel/attendance and
use bounded records. A copied report must not repeatedly award the same discovery
or income. Observatory-like services need a concrete informational benefit and
real work before adding a building merely to house the instrument sprites.

## Filtering, iteration and research

The shortlist excludes bound/exact/silhouette variants, UI/input/font assets,
profession-grid permutations, weapon/combat expansion, modern/sci-fi machinery,
ambiguous monitor-like forms, incomplete tent assemblies, and the nine previously
deferred tree/swirl fragments. A first broad visual pass was narrowed after seeing
that some book-like rectangles could be modern devices, and that the trough/table
families have specific component limits. No missing connectors or animation order
are assumed. There is no need to force every remaining crop into these themes.

The [publisher's Urizen page](https://vurmux.itch.io/urizen-onebit-tileset) confirms
12×12 art and a mixture of fantasy, medieval, modern and sci-fi themes. This supports
thematic filtering; its general description does not identify every uncertain
crop. The local canonical catalogue/master PNG determines source coordinates and
hashes. No new pack version was downloaded or substituted.

[Historic England's water-landscape guidance](https://historicengland.org.uk/advice/technical-advice/parks-gardens-and-landscapes/lakes-and-water-features/)
describes millponds, industrial water systems and water meadows among historic
landscape features. [Inference] That provides a coherent thematic basis for
managed water/ground features in a settlement game. The proposed benefits and
maintenance rules above are game design, not claims about real agricultural yields.

## Verification and next decision

Every shortlisted ID is currently unbound, distinct from accepted IDs and unique
within the proposal; all source rectangles and RGBA hashes match. The review sheet
has 93 native cards, marked uncertain labels, selection counts and JSON export.
An isolated local-file smoke test passed checkbox selection and exact exported
IDs with zero script errors. Three broad contact sheets and all three final groups
were visually checked. Pillow was unavailable; the repository's existing PNG
reader/encoder and HTML preview provided the contact sheets instead.

See `evidence/round-06-unused-audit.json` and
`sprite-selections/round-07-proposal.json`. The local review artifact is
`/home/gongahkia/.codex/visualizations/2026/11/23/01a20645-3887-7703-9c47-4c0b31e61f46/round7-three-tranches.html`.
No accepted Round 7 list has been created. Owner selection is required before new
implementation. Performance and sustained Survival playability remain the
priority before another implementation pass. Runtime tests/benchmarks were not
rerun for this documentation-only analysis; the game and packaged release are
unchanged.
