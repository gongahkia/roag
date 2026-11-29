# After Round 7 · three further proposals

Historical proposal: the owner subsequently approved both the original three
systems and all three environment concepts. Their combined scope is 94 unique
crops (the original 88 plus six bodies); all are implemented. Read
[ROUND_8_CONTENT.md](ROUND_8_CONTENT.md) for current acceptance. The remaining
text preserves the original audit and proposal, including its then-unbound counts.

**Deferred after owner steering:** the next requested direction is new environments
and inhabitants. See NEW_ENVIRONMENTS_AND_INHABITANTS.md. Preserve this shortlist
for possible later use; it is not the recommended next implementation batch.

These are **unapproved future proposals**, separate from the 93 implemented Round
7 selections and from the completed loading/onboarding work.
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

The initial review covered 189 architectural, ruin and craft crops. A fresh
29 November review now covers **316 distinct unbound crops**, including all 55
terrain-classified Urizen entries, the two vegetation-labelled entries, relevant
nature/architecture/craft families and every shortlisted crop. The final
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

## Terrain and content refinement · 29 November

The owner requested another analysis after the completed loading work. This review
retains the existing **88-crop proposal**, with clearer terrain roles and gameplay
scope. The source selection JSON is unchanged; this is the same unapproved set.
Fresh audit and review evidence: `evidence/round-08-tranche-review.json`.

### What the remaining pool actually supports

The 4,951 Settlement-unbound Urizen entries include **3,260 actor entries** (65.85%)
and 1,691 other entries. The actor count is dominated by character/profession
matrices, rather than thousands of independent new species. Metadata was audited
across the pool; 316 selected crops were visually inspected. This does not claim
an individual visual review of all 4,951 entries. An actor-focused tranche could
be reviewed later as explicit body/pose families; swapping residents into a new
body whenever their job changes would conflict with stable identity.

Only **55 unused entries are classified as terrain**:

- 34 modern street/crosswalk tiles;
- eight metal deck/grille/floor tiles;
- eight ambiguous texture panels;
- two star-field tiles;
- three remaining ground textures: r05-c012, r06-c000 and r06-c001.

Visual review also found that the two vegetation-labelled entries r24-c002 and
r24-c003 depict agricultural implement forms; their classification is not evidence
of two new plants. The remaining curved green growth pieces are incomplete or
ambiguous assemblies, while the few unused nature/creature motifs need identity
review. Modern roads, metal panels and star fields are a poor fit for expanding
Settlement's existing pastoral/fantasy landscapes.

The code currently defines **11 EnvironmentPresets** and **five physical Terrain
classes** in `lib/terrain.dart`. Highlands explicitly have no simulated elevation;
water, impassable rock, forest clearance and marsh access already have distinct
rules. Round 6 added biome/river art and Round 7 added managed ground/waterworks.
[Inference] The strongest remaining art supports deeper use of these environments,
rather than three complete new biome art sets. A desert, volcano or new vertical
world belongs in a separate generation/gameplay proposal with an art-coverage
review, rather than a straightforward unused-sprite content pass.

### Three major tranches

The terrain assignments and new gameplay below are **design proposals/inferences**;
publisher identity confidence remains as recorded in the candidate JSON.

| Tranche | Crops | Strong terrain fit | Player-facing loop | Existing systems to extend |
|---|---:|---|---|---|
| Working frontiers: boundaries and gatehouses | 28 | Woodlands, Deep Forest, Pine Uplands, Harsh Frontier; stone treatments in Highlands/Tundra | Lay out an enclosure, provide a real entrance, manage gate access and maintain the boundary | Construction/history, roads/closures, Watchpost, condition/repair |
| Layered landscapes: ruins, restoration and remembrance | 30 | Caverns, Highlands, Harsh Frontier, woodland clearings; settled memorial gardens elsewhere | Reach a site, interpret it, choose conservation or restoration, then use/visit it | Frontier finds, existing restoration, Archive work, civic visits and chronicles |
| Regional crafts: household orders and civic commissions | 30 | Established plains/woodland towns; Highlands/Caverns for supplied materials, coast/river towns for delivery | Accept a finite order, reserve supplies, do actual work, deliver/install the result | Alchemy Workshop, Jeweller, Tailor, Carpenter, Wares/Materials, room ownership and freight |

#### Working frontiers · practical scope

Keep the 10 brown modular boundary forms, eight door pieces, four gate/tower
motifs, three stockade pieces and three bars/fence pieces together. Buildable
assemblies should establish their native footprint and entrances before adding
mechanical blocking. A wide gate retains both source cells. Brown colour alone
does not prove a specific material; timber/stone placement is proposed game casting.

In wetland/river/coastal towns, use these on dry approaches and yard edges, with
clear access to wharves, bridges and ferries. In tundra/highlands, sheltered-looking
yards are visual composition until an explicit shelter rule is authored; the
current engine has neither elevation nor a wind-simulation benefit for walls.
Gate closure must use the authoritative navigation graph and preserve travellers,
reserved cargo, ferry approaches and feasible return journeys. District borders
should not create another continuously simulated population or service graph.

#### Layered landscapes · practical scope

Keep 12 dungeon/stone/stair pieces, eight stone/block pieces, seven brick fragments
and three memorial markers. Author small ruins and room assemblies rather than
scattering isolated wall fragments over traversable land. Cavern stairs can mark
an existing entry/room target; the art alone does not establish additional floors.
Forest ruins should respect clearable corridors; coastal examples belong above
existing shore access, without redrawing water or adding unsupported sea ruins.

Current `frontier.dart` already restores explored themed finds through a paid
construction transaction; buried Archives require actual research work. A future
conservation-versus-restoration option must add a real choice to that flow, keep
exploration rewards collected, and record paid work/history. Materials and staged
work for additional conservation are proposed extensions, not existing behaviour.
Any heritage benefit must come from actual bounded visits, rather than stacking
another reward per wall crop. Existing saves retain their terrain and old find
identities; new procedural plans require explicit versioning.

#### Regional crafts · practical scope

Keep 14 fantasy vessel forms, seven material forms, four pendant forms and five
rings. These can become themed household/civic orders through existing workplaces,
with a real owner, input reservation, productive work, delivery and durable
completion record. The Alchemy Workshop and Jeweller already consume Materials
to produce Wares; the Carpenter already has paid furnishing commissions. Extend
those mechanisms instead of introducing an unrelated industrial economy.

Use wood/cloth forms for woodland commissions, mineral/metal forms for supplied
highland/cavern workshops, and journey containers/displays with real coastal or
river freight. This is regional supply context, not a hard biome placement lock:
a plains town can import Materials. Fantasy vessels retain their art identity
without fourteen newly invented potion effects. Rings and pendants stay full-size
native display/commission items; resident bodies and palettes remain stable.
Finished items and their paid inputs must survive relocation, road interruption,
Undo/Redo and reload without generating a second payout or refundable duplicate.

### Order and performance boundaries

**Implement regional crafts first, restoration second, boundaries last.** Crafts
reuse the newest paid-order/inventory machinery. Restoration extends an existing
finite find/visit loop. Blocking gates have the largest navigation and freight
regression surface and need an assembly/access prototype before full production.

Use the existing one-of-three discoveries for optional themed bundles if the
owner separately approves progression changes. Creative retains full availability;
older saves retain access. This proposal adds no tool gates by itself.

For any approved implementation, benchmark the existing small local-village and
separate regional-town fixtures before/after each tranche. Include actual new
orders, restoration visits and open/closed-gate journeys. Keep presentation cached
by world/layout revision, avoid per-tick scans per decorative piece, and compare
full authoritative replay/checkpoint outcomes. No source crop count is a promise
of another building, resource, resident or simulation subsystem.

### Research used in the refinement

The [publisher](https://vurmux.itch.io/urizen-onebit-tileset) confirms native 12×12
art, extensive profession variants and themes ranging from medieval/fantasy to
modern/sci-fi. That supports filtering the remaining pool by theme; it does not
resolve ambiguous individual identities.

The [NPS cultural-landscape overview](https://www.nps.gov/articles/cultural-landscapes-101.htm)
treats natural features and constructed landscape features together. Its
[Kuka'iwa'a survey](https://www.nps.gov/articles/archeology-at-kalaupapa.htm)
describes enclosures, terraces and platforms within their environmental context.
These sources informed the relationship between terrain, boundaries and layered
settlement history. They do not establish what a particular sprite depicts or
justify copying historical yield, shelter or water-management bonuses into ROAG.

### Verification scope

The fresh audit passes with 6,370 unbound records. All 88 candidates are still
unbound, native 12×12, disjoint from implemented selections, and distinct by both
RGBA and canonical foreground-mask hash. Source IDs, rectangles and hashes match
the catalogue. The accepted Round 1–7 selections, runtime assets, gameplay and
private saves were untouched. Runtime tests and browser-game benchmarks were not
rerun because this pass changes proposal/evidence documents only.
