# Remaining art · three proposed content tranches

Subsequent owner decision: all 93 candidates below were approved as Round 6.
Implementation and verification are recorded in [ROUND_6_CONTENT.md](ROUND_6_CONTENT.md).
The original proposal below is retained as historical design context.

Fresh audit after all 91 Round 5 selections: **7,115 occupied catalogue records**,
504 bound source crops, 6 exact-pixel variants, 44 silhouette matches and **6,561
unbound records**. Of the unbound set, 5,142 are Urizen artwork; 633 are Godot UI
icons and 786 are input prompts. These are crop counts, not independent features.
The bound total includes base game art as well as the 438 approved selections.
See `evidence/round-05-unused-audit.json` for the complete summary.

**There is enough suitable art for three further coherent tranches**, with 93
source-verified, disjoint candidates in `sprite-selections/round-06-proposal.json`.
This is a proposal, not an approved implementation backlog. All rows were checked
against current unused status, exact source rectangles and canonical RGBA hashes.
The contact sheet permits review/export of checked IDs without touching the game
or any earlier accepted selection. Nothing in this proposal is integrated yet.

## 1. Wild regions and biome identity · 25 crops

Seven local ground textures (sand, rocks, stones, grit, two glacier forms and
boulders), thirteen overview biome symbols, and five river connection pieces.
The overview symbols cover forest/boreal/jungle/savannah/steppe/shrubland/deadwood,
hills, mountains, pinnacles and dunes. They belong in regional/overview presentation;
a mountain symbol alone is not a new local mountain biome.

Recommended scope: strengthen the identity of existing Woodlands, Highlands,
Tundra, dry regions and river landscapes; improve the regional map; add a coherent
river-edge renderer. Keep concrete saved terrain and traversal intact. Any new
terrain generation must be versioned for new worlds, with old seeded maps and
prepared parcels retained. River graphics must agree with water/bridge access;
five connection sprites are parts of one renderer, not five new mechanics.

This is the recommended first tranche: it improves exploration readability while
adding comparatively little simulation. Existing presets already provide the
necessary biome context; the proposal does not require thirteen new environments.

## 2. Cavern industry and mine logistics · 34 crops

Eighteen rail/station/cart pieces, four cave-wall forms, five rough stone walls,
six flagged/cobble floor pieces and a nailed hatch. These support an identifiable
subterranean settlement district using the existing Caverns environment and
Materials economy. The source's “dungeon” wall labels describe artwork; the game
scope remains settlement-building.

Recommended scope: furnished mine work rooms and geology-aware workplaces first,
then connected mine-track logistics. A cart must carry a recorded load along a
real connected route and deliver once. Junctions, blocked tracks, loading staff,
undo/history and interrupted trips need the same accounting discipline as ferries
and freight. Retain 12×12 cells and separate resident/prop positions. The track
pieces form one connected system, not fifteen separate buildable industries.

This is the highest engineering-cost tranche. Art availability supports it, but
it should follow a concrete route/accounting design and playability review.
Do not add train fleets, instant deliveries or a new ore inventory merely because
there are rail drawings. Modern locomotives and unrelated sci-fi assets are excluded.

## 3. Textiles and household life · 34 crops

Thirty-two complete garment/footwear silhouettes, one chest and one napsack.
The garments were visually inspected; their exact historical identities are
uncertain, so the proposal retains neutral silhouette labels rather than asserting
publisher-confirmed clothing names. The existing Weaver supplies a natural link.

Recommended scope: a tailor/wardrobe workplace, household service visits and
readable seasonal comfort, using existing Materials/Wares where possible. Display
full native garments on separate wardrobe/mannequin cells. Actual work and visits
should cause benefits; decorative samples are separate from authoritative stock.
Preserve each resident's body, palette and identity. These item icons must not be
shrunk or overlaid onto outdoor residents. They are not 32 new inventories or 32
new resident classes. Resolve benefit stacking and demand before implementation.

## Selection boundaries and research

The shortlist excludes already bound crops, exact/silhouette variants, UI/input
assets, modern/sci-fi machinery, combinatorial profession poses, and the nine
previously deferred tree/swirl forms. Modular rails/walls are explicitly identified
as connected construction pieces. No source animation sequence is assumed.

The [publisher's Urizen page](https://vurmux.itch.io/urizen-onebit-tileset) confirms
native 12×12 art and mixed fantasy, medieval, modern and sci-fi themes. That mixed
catalogue is why thematic filtering matters. Local catalogue metadata and direct
pixel inspection determine this shortlist; publisher-wide marketing claims do not
identify each uncertain garment or create gameplay requirements.

The temporary review is at
`/home/gongahkia/.codex/visualizations/2026/11/23/01a20645-3887-7703-9c47-4c0b31e61f46/next-three-tranches.html`.
Owner selection is required before any future implementation. Performance, controls,
onboarding and sustained Survival playtesting remain separate priorities.
