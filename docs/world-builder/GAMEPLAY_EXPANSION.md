# ROAG Settlement gameplay expansion

Planning baseline reviewed on 22 November 2026. Goal 12 shipped 16 seasonal
discoveries, 11 environments, regional freight and community simulation. People
and freight use authoritative paths and existing buildings generate real work,
leisure and social visits. Goal 12 exposed separate progression, scenario and
incident choices. Ordinary settlements are generated as 40 × 30 maps. The region
connects separate sites, including three sites added by discoveries. Public Pages
is unpublished. The plan below describes future work. [Goal 12](GOAL_12.md),
[roadmap](ROADMAP.md), [current world generator](../../apps/settlement/lib/world_generation.dart),
[current New World dialog](../../apps/settlement/lib/world_creation.dart).

## 1. Asset audit and two player modes

The completed catalogue audit compares all 7,115 occupied records against
Settlement's 57 distinct source crops, including actor atlases. It flags exact
duplicates and known silhouette matches, and records 20 visually reviewed
candidates with source rectangles and possible roles. Use it when choosing the
next assets and review the footprint or anchor before adding a binding.
[Unused sprite audit](GAMEPLAY_SPRITE_AUDIT.md).

All 70 saved picker selections now have gameplay roles, from housing and
husbandry through working coasts and biome encounters.
[Sprite content tranches](SPRITE_CONTENT_TRANCHES.md).

- **Survival** starts with the existing earned economy, seasonal choices and
  development-driven challenges. Keep the forgiving opening and recoverable
  setbacks. Use the name for that existing loop before proposing new needs.
- **Creative** starts with the existing Free Build capabilities, unrestricted
  construction and the living simulation. Use non-destructive events as the
  default so the player can build and watch inhabitants at their own pace.
- New World now offers only these modes, with seed and starting environment as
  world options. The separate progression, scenario and incident selectors and
  the live building and incident toggles have been retired. For existing saves,
  the displayed mode follows the saved construction flag. Incident consent,
  objectives, discovery progression and unlocks retain their saved values. The
  original checkpoint schema still carries these fields.
- Sudo stays separate from the player mode picker. The local build flag enables
  its disposable copy for testing options and forcing events.
  [Sudo developer controls](SUDO_DEBUG.md).

Local Chromium verification used ordinary input in both modes. Survival charged
for cottages and restored the same naturally generated discovery offer on reload.
Creative charged nothing, ran resident arrivals and retained its peaceful rules
and biome access on reload. A legacy single-town fixture imported and reloaded
exactly. The normal build exposes neither the Sudo menu nor its browser API.
The separate Sudo build passed its browser checks for discovery fixtures, exact
day stepping, a cavern incident, and byte-identical normal save data after exit
and reload. All 284 Flutter tests and nine storage codec checks passed.
[Mode browser check](../../apps/settlement/tool/play_modes_browser.cjs),
[Sudo browser check](../../apps/settlement/tool/goal12_sudo.cjs).

Before adding more simulated actors, use the existing timing fixtures as a
baseline. Human playtesting should check opening pace, tool discovery and whether
added options are visible without HUD clutter.

## 2. Add one interconnected set of people, animals, buildings and activities

Start with a dog, goats and bees, a pasture and a well court. Dogs could accompany
existing resident walks and gatherings, goats could use pasture and produce
Provisions through staffed work, and hives near suitable planting could support
production. A well court would give residents another reason to meet and linger.
This tests meaningful interactions among pets, livestock, wild fauna, people,
jobs and social spaces using a familiar town layout. Add resident peoples and
specialist visitors in small batches, each with a readable preference or role
and visible interactions. A keeper, beekeeper or artisan is a job. A new people
needs a distinct silhouette and a reason to appear in that town. Social ties and
species preferences should come through visits, shared work and shared spaces.

This initial shortlist comes from the pre-expansion audit. Each source rectangle
matched the catalogue's RGBA hash and was reviewed at enlarged pixel scale.
Several now serve the playable tranches above. The IDs below use the prefix
`urizen-onebit-`. [Source sheet](../../assets/urizen/urizen_onebit_tileset__v2d0.png).

| Candidate art | Source IDs | Possible use and limits |
|---|---|---|
| Dog, hawk, crab, bee | `r14-c000`, `r14-c006`, `r14-c007`, `r15-c003` | Household pet, upland wildlife, coastal wildlife and pollinator. Different movement rules and places to encounter each. |
| Goat, duck, horse | `r16-c010`, `r16-c009`, `r16-c000` | Grazing and keeper work, pond visits, and a later pack or stable role. Check visibility at play scale. |
| Two neutral figure bodies and a robed figure | `r21-c104`, `r26-c104`, `r17-c104` | The first two are distinct-looking silhouettes with uncertain publisher identities. Consider original fantasy peoples after a same-scale silhouette check. The robed figure is catalogued as a monk and could support a specialist visitor. |
| Double building, anvil, loom | `r33-c006`, `r25-c028`, `r20-c033` | Denser housing, smithy and weaving workshop. The two props need building compositions. |
| Well, table, fountain, bell | `r25-c031`, `r36-c006`, `r40-c020`, `r03-c029` | Well courts, outdoor meals, plazas and festival or civic gathering spots. The props are ingredients for spaces with their own uses. |
| Sailing ship, small boat, fishing rod | `r40-c015`, `r40-c017`, `r31-c003` | Freight, ferry and fishing work. Dock edges and connected shore tiles need a composition review. |

Extend the slice with smithing, weaving, fishing and harbour work as the relevant
buildings arrive. Give leisure distinct reasons to use a place, such as games,
shared meals, pet walking or seasonal festivals. Use RollerCoaster Tycoon's
readable guest activity and SimCity's service coverage as design references for
making those interactions visible in the town.

Start optional town and district inspection with four measures derived from
real activity. Review them with the first playable content slice before adding
scoring, penalties or permanent displays.

| Proposed measure | What a player can do about it |
|---|---|
| Typical commute and share of jobs reachable | Shorten journeys, connect a crossing or put housing nearer work. |
| Service access and use by district or community | Relieve crowded venues and give underserved areas nearby places to meet. |
| Import dependence and delivery reliability | Build local alternatives, diversify routes or protect an exposed connection. |
| Shared activity across communities | Place spaces and events that bring people from different homes and jobs together. |

Use existing labour, satisfaction, anxiety and relations to show outcomes. Add a
separate measure only when it explains a decision those values cannot already
explain. Later candidates include seasonal food reserves and habitat pressure if
the underlying work, consumption and ecology warrant them.

## 3. Grow the founding settlement into adjoining land

Surface towns can now buy adjoining parcels along their north, south, east and
west edges. Each purchase adds a strip 16 tiles deep along the selected boundary.
Original world coordinates, building identities and the arrival point remain
fixed. Survival requires Village development and pays from the active town.
Prices start at 40 coins and grow by 50% after each purchase, rounded up to whole
coins. The first five prices are 40, 60, 90, 135 and 203 coins. Creative unlocks land freely. The selected
terrain can be meadow, woodland, wetland or discovered Tundra.

Expand land previews the chosen edge, biome and current price. The saved purchase
precedes the terrain ripple, coin burst and purchase sound. Reduced motion reveals
the terrain immediately. The mute control applies to purchase audio. Roads,
housing, workplaces, forestry and marsh travel use the continuous landscape.
The districts share the town's seasonal weather. Map growth is currently bounded
to 120 × 110 tiles per town, supporting ten additional strips for a normal town.

An expansion version-2 record stores the original dimensions and ordered parcel
rectangles. Loading validates the complete edge-by-edge layout. Existing towns
and earlier one-parcel saves remain readable and can expand further. Construction
Undo/Redo carries purchases forward. Coordinates can be negative after north or
west expansion. Navigation, actor checkpoints, camera bounds and rendering use
those world coordinates consistently. Terrain derives from seeded coordinate
fields, inherits the existing boundary and reserves interior building corridors.

Nighttime resting residents now emit rising z symbols above their own houses.
These are cosmetic and use the existing resting state. Paused and reduced-motion
views show static symbols. HUD, dialogs, world labels, speech and the loading
screen use the repository's unmodified BigBlue TerminalPlus font, distributed
with its existing CC BY-SA 4.0 licence and attribution.

Verification passed 315 Flutter tests, Settlement static analysis, the release
build, asset checks and nine storage codec checks. Local Chromium exercises
covered four purchases in each mode, increasing Survival costs, free Creative
unlocks, original tile preservation, construction and travel west of the original
map, Undo/Redo, reload, next-purchase quotes, BigBlue font loading, nighttime sleep
indicators, reduced motion and a narrower viewport. One Creative run was
interrupted by an unexpected Chromium closure. Its complete rerun passed.


Connect new tracts to the active town's continuous map. An expansion milestone
can reveal an adjacent tract, then the player can extend an existing road straight
into it and keep building from the same camera and tools. Support multiple tundra
districts and transitions from the founding landscape into colder land. A hub
metropolis can emerge when the original centre retains dense housing, services and
markets while connected outskirts specialise. Preserve existing districts, actor
identities, buildings and saved roads. Regional sites remain useful for independent
towns and trade. Test a single adjoining tract before widening the expansion.

Use two independent pieces of generation. For **landforms**, prototype layers of
seeded, world-coordinate fields for elevation, moisture and temperature. Use a
sea-level threshold, a reachability pass that distinguishes connected ocean from
inland water, and downhill river flow or explicit drainage to the coast. Derive
biomes from those fields and blend their margins. Reserve viable founding land,
road exits and buildable corridors. Stable coordinates and separate seed streams
make a shared edge depend on the seed and coordinates rather than discovery order.
Persist generated parcels and edits with a versioned save contract. Start with
bounded expansion and benchmark construction latency, memory, routes and save size.
Local generator references include Settlement's interpolated coarse fields and the
older RPG's gradient fields, terrain constraints and connectivity checks.
[Settlement code](../../apps/settlement/lib/world_generation.dart), [earlier RPG generation notes](../WORLD.md).

For **appearance**, revisit Townscaper's contribution using the local design and
art audit. It documents direct placement and locally responsive composition. I
cannot verify the shipped generator from local sources. Apply that reference by
prototyping rules keyed to neighbouring tiles for ROAG's own roads, shorelines,
quays and clusters of denser buildings. Test explicit tile joins with the current
2D art. Use constraints or Wave Function Collapse only for bounded decorative
layouts if those rules benefit from it. Determine coastline shape and route
connectivity in the land model. [Local Townscaper and pixel-art audit](ASSET_AUDIT.md).

## 4. Put working boats on the coast

Fishing Wharves now produce Provisions through staffed work and launch a local
skiff. Cargo Wharves with connected roads and a clear route to the open sea can
chart a second harbour and send freight after both ports are staffed. Sea
shipments reuse the existing cargo reservations and delivery accounts. A blocked
approach can interrupt the crossing.

A ferry remains a follow-up. It should visibly carry residents between two
road-connected landings and let them reach real destinations. Evaluate transfers
between sea and land freight routes, and how seasons and storms should interrupt
voyages with a visible reason and a way to recover.

## 5. Broaden choices and incidents as systems arrive

Add seasonal discoveries with each playable slice. Examples are an orchard and
apiary pairing, a cold-weather service upgrade and a harbour specialisation.
Offer different town strategies through synergies, trade-offs and dependencies.
Keep basic building and essential links reachable across seeds. Retain persisted,
seeded offers and add opportunities tied to land, people and recent town history.
The rewards develop a town or region through construction, work and relationships.

Expand the existing incident director in the spirit of RimWorld's emergent
situations. Add favourable, mixed and disruptive events whose timing varies but
whose eligibility follows actual conditions. Examples include a travelling fair,
an animal migration, a pasture shortage, a stranded ferry or a coastal storm.
Use varied event pools, weighted context, cooldowns and a shared pacing budget
for surprises and recovery. Show causes and consequences through the town and
give the player responses through routes, staffing, buildings or policies. Add
land events with the ecology slice and maritime events once boats operate.

## 6. Open buildings and ship decks

The first interior slice is implemented on `codex/clickable-interiors`: click a
house or a locally visible cargo ship to open a dedicated furnished floor grid.
Click the room or its marker again, press Escape, or use Back to town to return
to the unchanged camera and tool. Both modes use the same free inspection flow.
Every prop and resident uses native 12 × 12 proportions, with separate floor
cells and integer zoom. A house shows its actual resident only while at home.
The live town keeps running and the header offers pause/resume. The ship deck
uses the selected mast and helm plus verified new cabin fittings. Layouts are
read-only; editing, walking, other building types and additional vehicle rooms
remain follow-ups. Existing saves need no migration. Source IDs and boundaries
are recorded in [sprite content tranches](SPRITE_CONTENT_TRANCHES.md).

All 320 Flutter tests, static analysis, the release build and local Chromium
house/deck checks in Survival and Creative passed. Both modes were visually
reviewed, including a narrow deck view. The repository-wide formatter still
flags the pre-existing `region_map.dart` difference; interior files pass.
[Verification record](evidence/clickable-interiors.json).

## Round 2 · selected town content

The second saved shortlist contains 91 sprites, split into four content slices.
The first 32 add real Weaver and Carpenter jobs, both producing the existing
Crafted Wares, two native exteriors and live interiors for these workplaces, the
Inn, a Farm work shed and Mineral Works. Three stable home furnishing layouts
reuse actual resident identities. Objects and present workers/visitors each
occupy separate native cells. Road access, productive work, simulation modifiers,
stock, trading, construction history and save loading use the ordinary systems.
The other 59 selected sprites are also integrated: wildlife/inhabitants/habitats,
civic buildings/restorable discoveries, shore joins and staffed passenger ferries.
Round 2 is complete at 91/91, with the original 70 retained and both modes checked.
Ferries carry actual actors between paired landings, with native clickable decks
and durable interrupted/return journeys. Editable furniture, indoor walking and
natural pacing/balance playtests remain follow-ups. [Accepted grouping and status](ROUND_2_CONTENT.md).

## Carry-over work

The connected-frontier slice extends the interior pilot with mandatory seasonal
choice, local improvement gates and rising scouting prices, seeded ruins,
treasure and populated village encounters on new land, bounded natural village
growth, live resident status from houses, and stable cosmetic house colours.
Discovered villages now occupy the same expanded local map, using eight seeded
street families and real native-scale houses, services and residents. Roads join
their initially independent lanes, enabling actual job and social travel between
communities. Existing regional village saves are retained; safe older unmet
markers can reveal local settlements without replacing player construction.
[Current implementation and balance values](FRONTIER_LIFE.md).

Goal 12 still needs human playtesting focused on pacing, the clarity of settlement
problems, and whether discoveries make repeated runs feel different. Fold that
playtest into the first slice. Carry forward Goal 13's dependency and archival
audit, catalogue ownership fix, save and Undo/Redo regressions, profiling and
cross-browser checks. Record separate CI validation from optional publication in
that maintenance work. Cohort labour, deeper community ties and inter-town
migration remain follow-ups. The contiguous map and ferry pilots can provide
evidence about which of those should follow. [Roadmap and deferred work](ROADMAP.md).
