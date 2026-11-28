# Settlement sprite content

The first sprite picker shortlist contains 70 distinct selections from the Urizen one-bit set.
Each ID below expands to `urizen-onebit-` followed by the listed row and column.
The source crop is 12 × 12 at `(1 + 13 × column, 1 + 13 × row)` in
`assets/urizen/urizen_onebit_tileset__v2d0.png`.

All 70 selections have gameplay roles in Settlement. The first three groups
use 50 sprites. Working coasts and biome details use the remaining 20.

At town scale, each building plot shows one full-size exterior sprite.
Furnishings, fittings and stored tools appear at full proportions in the
building inspector. Use dedicated cells in the zoomed interior or deck
view for objects that occupy space. Actors use native 12 × 12 source scale on
terrain and roads and disappear from the exterior while sheltered.

## 1. Neighbourhood life and husbandry (13)

The Well Court and Dog Kennel give residents two outdoor leisure destinations. The dog reacts when guests arrive. The Livestock Pen and Chicken Coop use the same road, staffing, and safety rules as other workplaces. Their workers generate coins and regional Provisions. Test these facilities together in a compact, walkable street in Survival and Creative.

Outdoor animals use their native tile-size art in the same depth order as
residents. They emerge along the facility's road approach and go out of view
when they return to shelter. Residents similarly go out of view while at home
and remain inspectable from their cottage.

| Feature | Selected art and role |
| --- | --- |
| Well Court | `r25-c031` well, `r36-c006` shared table, `r36-c005` stool, `r10-c004` courtyard shrub |
| Dog Kennel | `r24-c009` shelter, `r14-c000` dog that greets actual visitors |
| Livestock Pen | `r16-c010` goat, `r16-c002` pig, `r31-c009` pitchfork at the yard |
| Chicken Coop | `r16-c007` chicken, `r24-c008` nesting area |
| Shared enclosure | `r40-c008` fence and `r40-c004` gate on the animal yards |

## 2. Farms, workshops and hauling (15)

Farms rotate crops with the seasons, show a brief harvest highlight and list
their tools in the inspector. A staffed Apiary boosts nearby Farms in spring
and summer by 20% during fair weather. The Forge provides two smith jobs and
produces Crafted Wares. A Loading Yard crew handles freight 50% faster at close
Markets that regional shipments reach through existing roads.

| Feature | Selected art and role |
| --- | --- |
| Field crop rotations | `r24-c000` wheat, `r24-c001` corn, `r24-c007` cabbage, `r24-c006` leafy crops |
| Farm work and access | `r24-c004` scarecrow on worked fields, `r31-c012` watering can, `r31-c013` wheelbarrow, `r13-c005` gravel loading yard |
| Pollination and cavern growing | `r15-c003` bee emerging from a working apiary in fair weather, `r10-c003` mushroom fruiting in a working cavern farm |
| Forge | `r25-c028` anvil, `r25-c026` boiler, `r31-c002` tongs |
| Local hauling | `r16-c000` horse and `r14-c005` llama at the staffed Loading Yard that handles regional cargo |

## 3. People, culture and denser streets (22)

Chimney Cottages, Clay Cottages and Row Houses have one resident per plot.
Adjacent Row Houses connect visually in pairs and retain separate saved
identities. A Fountain Square hosts gatherings, storytellers and town recognition.
A connected Gate Plaza, Reading Room or Music Hall attracts Wayfarers,
Lanternfolk or Bellkin respectively to newly placed homes and brings its own
visiting specialist. Guests follow roads, hold an activity and benefit residents
who stay to attend. New residents and guests appear at native tile scale.

| Feature | Selected art and role |
| --- | --- |
| New resident forms | `r21-c104` Wayfarer, `r26-c104` Lanternfolk, `r22-c104` Bellkin |
| Visitors and specialists | `r17-c104` guide at the Gate Plaza, `r24-c104` librarian at the Reading Room, `r16-c104` musician at the Music Hall |
| Social plazas and street orientation | `r40-c020` fountain, `r03-c029` bellhouse, `r20-c030` signpost, `r03-c028` stone entrance arch |
| Indoor gatherings and leisure | `r42-c001` hearth, `r31-c015` harp, `r31-c017` flute, `r36-c019` banquet table, `r36-c002` circulating library, `r42-c005` lantern |
| Housing variants and capacity | `r33-c006` paired dwellings, `r01-c030` chimney house, `r01-c037` clay house, `r01-c028` and `r01-c029` adjoining longhouse halves |
| District identity | `r02-c029` built-up city silhouette, reused as the regional marker when a town grows |

## 4. Working coasts (13)

Fishing Wharves provide two jobs and produce regional Provisions during actual
work. They need a connected road and adjacent navigable water. Working fishers
launch a skiff, and crabs emerge by the tidal inlet. Cargo Wharves need an
unbroken water route to the open sea. A connected Cargo Wharf can chart an
offshore harbour in the Region map. Found that settlement and staff Cargo
Wharves at both ends to send shipments. Cargo still uses reserved goods, paid
freight orders and delivery at the receiving berth. A bridge across the channel
can cut the sea route while leaving an inland fishing berth usable.

| Feature | Selected art and role |
| --- | --- |
| Fishing and wetland life | `r31-c003` fishing rod, `r14-c007` intertidal crab, `r09-c002` waterlily, `r09-c006` cane, `r08-c002` willow |
| Water and connections | `r41-c009` sea surface, `r41-c000` shore bend, `r41-c008` shore corner, `r40-c012` exterior deck shared by both wharves |
| Boats and gear | `r40-c017` local fishing skiff, `r40-c015` coastal and regional freight ship, `r40-c014` helm and `r40-c016` mast in the Cargo Wharf inspector |

## 5. Biome landmarks and encounters (7)

Tundra and Wetlands use distinct ground art. An open cavern shaft uses the cave
entrance. A road-connected Ruin Court provides four outdoor leisure places and
can host storytellers. Farms beside marshes can attract a Marsh Snake during a
wildlife incident. Cave spiders emerge at Mineral Works during cave disturbance
incidents, while Mushroom Farms keep their bats.

| Feature | Selected art and role |
| --- | --- |
| Terrain | `r34-c008` tundra ground, `r34-c009` glacier, `r34-c011` swamp |
| Landmarks | `r03-c030` cavern shaft entrance, `r03-c027` broken column at the Ruin Court |
| Biome-linked encounters | `r14-c002` Marsh Snake, `r15-c002` cave spider |

## Clickable interiors pilot

The `codex/clickable-interiors` branch begins with houses and cargo ship decks.
Click an existing house or a visible sailing ship, or use its building inspector.
Click the room or its header marker again, press Escape, or use Back to town to
return to the same town camera and selected tool. Dragging from a house still
builds; demolition, repair, landscaping, relocation and Alt-click inspection
retain their existing input. Entry and return are free in both player modes.

The house has an 11 × 9 floor plan with a bed, hearth, table, stool, bookcase,
chest and lantern. Its actual resident appears only while at home. The deck has
a shaped 9 × 15 plan, railing, mast, helm, cabin hatch, rope, barrel and cargo
chest. Furniture and residents each occupy separate 12 × 12 cells, enlarged by
the same integer zoom. Smaller viewports scroll instead of shrinking sprites.
The town simulation continues; the interior header retains pause/resume controls.

Nine additional verified source crops support these views:

| Role | Source ID |
| --- | --- |
| Plank floor | `r05-c003` |
| Plank wall | `r04-c000` |
| Plank window | `r04-c004` |
| Wooden door | `r01-c008` |
| Single bed | `r36-c000` |
| Closed chest | `r19-c026` |
| Wooden barrel | `r36-c011` |
| Rope | `r48-c007` |
| Cabin hatch, cast from downstairs | `r00-c023` |

Targets use existing stable home or wharf IDs and the owning Colony. The deck
represents that wharf's existing sailing ship, rather than a new fleet system.
Ship hit testing shares the vessel's live rendered position; an off-map ship
cannot be entered from the inspector. These read-only layouts are transient UI
and introduce no save fields. Reload returns to the town. Editable furnishings,
interior walking, other building types and ship cabins remain future work.

Verification passed all 320 Flutter tests, static analysis, the normal release
build, source-asset checks, nine storage codec checks and historical preservation.
Local Chromium checks covered both player modes, click/Escape/Back returns,
unchanged paused checkpoints and camera images, live pause/resume, inspection,
relocation, construction drags, demolition, resize and reload. Both houses and
the final fitted decks were reviewed visually. These used disposable authored
fixtures. Interior files pass formatting; the repository-wide check still flags
a pre-existing difference in `region_map.dart`, which this slice leaves intact.
[Verification record and local previews](evidence/clickable-interiors.json).

## Continuous local villages

Discovered settlements reuse the existing native cottage variants, Farm, Market,
Workshop, Park, road tiles and resident artwork. Eight irregular street families,
seeded orientation and plot placement, stable house colours and local arrival
roots place real communities on purchased land. Houses enter the existing live
interiors; joining roads enables physical travel between communities. No new
sprite crops or miniature overlays were introduced for this slice. Existing
regional village maps remain available in older saves.
[Rules, compatibility and verification](FRONTIER_LIFE.md).

## Follow-up scale navigation

Connect adjacent buildable districts while preserving the starting town and its roads. Use seeded elevation, moisture and temperature fields to match terrain at parcel edges. Validate local zoom independently of regional travel. At the regional scale show accessible biomes, kingdoms, towns and road or maritime connections. Reuse the city silhouette for the metropolis marker. Selecting a destination should open its local map and recover its previous camera. Test keyboard, mouse and touch transitions, browser resize, reload, tile seams, and comparative screenshots at every scale. The Caves of Qud reference here is the requested interaction direction. The original game's exact behaviour has not been verified.

## Round 2 selection

The new saved shortlist has 91 sprites, all assigned in an explicit
[implementation ledger](sprite-selections/round-02-plan.json). The first slice
uses 32: fourteen work/service props, sixteen furnishings and two full-size
exteriors for Weaver’s House and Carpenter’s Shop. Both workplaces use real jobs
and regional Crafted Wares production. Their live rooms accompany an Inn,
Farm work shed, Mineral Works and three home furnishing variants. Actors and
props retain separate native cells; double beds do not add household members.

The remaining slices cover 28 wildlife/inhabitant/habitat sprites, 19 civic/ruin
sprites and 12 coast/passenger-ferry sprites. The first 70 selections remain
bound. Source identities for proposed inhabitants and uncertain objects remain
distinct from their authored gameplay roles.
[Accepted gameplay grouping and current status](ROUND_2_CONTENT.md).
