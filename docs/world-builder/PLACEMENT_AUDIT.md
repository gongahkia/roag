# Settlement through placement

13 December 2026 · [Product direction](PROJECT_VISION.md) · [Sprite tranches](PLACEMENT_SPRITES.md) · [Balance and saves](PLACEMENT_BALANCE.md) · [Screen review](PLACEMENT_UI.md)

**Put the next useful action at the tile where the need is visible.** Building a
Market, reconnecting its lane or adding a home should each solve a different
problem. Residents decide who goes to work. The player should be able to see
whether the decision worked by watching that street.

**Try the [Build shelf](PLACEMENT_UI.md) at a riverbank.** One bank can invite a
Bridge, a Ferry Landing or a strip of habitat. Put the relevant tools within
one click, show what the far bank can reach and let the first crossing be
the reward. That creates a reason to try a different layout with the same
economy and art. These are proposals. The changes below start with the first
Market and carry through to the Regional Centre.

## Which decisions belong on the map?

A player should usually be able to point at the problem and make a change there.
The result should depend on the layout. A broken path is a useful setback if the
player can see who stopped walking and where. A perfectly good path beside a
closed shop needs a different clue.

- **Place or repair.** Give the player the building, bank, footprint or route.
  Show the consequence before charging for it.
- **Let residents act.** Choosing a worker, sending an individual to market or
  scheduling a repair shift would work against the [product direction](PROJECT_VISION.md).
- **Ask once when the future changes.** A choice of patron, a loan of scarce
  staff or the fate of a ruin can justify a letter. Use the inbox to remember
  the decision and return to the site. Keep routine upkeep on the map.
- **Let observation stay optional.** Looking inside a house, following a resident
  and browsing the Almanac all reward curiosity. They become chores if the town
  cannot function until the player opens them.

## What changed in this pass

### One street, three situations

| What you see | What you do | What residents do |
| --- | --- | --- |
| Two busy Farms beside an open stretch of road | Place a Market there. | A spare hand walks over between shifts. The cloth goes up when the stall is staffed. |
| One person at every workplace, nobody free | Place a Cottage on the connected road. | The new resident arrives and can fill the vacancy. Family members count towards population but do not each fill a post. |
| A ready Market, an isolated keeper and a gap in the lane | Lay a Path across the gap. | The keeper can finish the journey. Only actual work and completed shopping count towards income. |

The old checklist could ask the player to move a named farmer. With four occupied
Cottages, two full Farms and a new Market, everyone kept their old job. Work paid
normally but the Hamlet could stay a Hamlet indefinitely without intervention.
[The new shift rules](../../apps/settlement/lib/local_staffing.dart) give free
residents first chance. Between shifts a spare hand can leave a reachable,
supplied workplace if another local worker stays. The first uncovered Market has
priority, then walking distance and a stable building ID break ties. An assignment
is a plan. The resident must walk there and actually work to open the shop.

This excludes safety posts, emergency duty, the current builder and workers on
loan. No one abandons partial work to chase a vacancy. A broken road calls for
a path. If every workplace has just one worker, a connected Cottage can bring
another. The guide describes these options. The inspector and checklist no
longer assign jobs. [Regression cases](../../apps/settlement/test/local_staffing_test.dart)
cover interrupted access, in-flight saves, a missing input, new housing, active
shifts, staffing priority, coverage and crew return.

A free resident in a separate second village blocked a local shift in the first
version of these rules. Both villages had active roads, but the roads did not
meet. In seed `202` I removed the other village's Workshop, placed a Market by
two farmers and reloaded. After 180 simulated seconds the local Market was
still empty. The current check considers whether the worker can actually
reach the same workplace. The repeat left a farmer on the land, paid a local
keeper and kept the distant resident on the far side.

With a fifth home cut off, the old checklist could suggest waiting through a full
300 s even though nobody could reach the Market. The [guide](../../apps/settlement/lib/opening_guide.dart)
now checks both ends of the commute. A spare connected worker can take a vacant
post. If the only candidate or the existing keeper is cut off, it identifies the
home and its coordinates. Rejoin the path to resume work. The [two cases](../../apps/settlement/test/survival_pacing_test.dart)
cover a compact checkpoint before repair, plus a new arrival who can help only
when the stall is available.

| Survival opening | Before | After |
| --- | --- | --- |
| Four Cottages, one Farm, then a Market | 8/8 reached Village in 37.05–43.05 s | 8/8 in 37.05–43.05 s |
| Four Cottages, two full Farms, then a Market | 0/8 within 300 s | 8/8 in 45.05–53.05 s |

These timings measure simulated seconds in a controlled model run. Start a living
Survival town with the current research and connected-land rules. Use seeds
`1`, `5`, `202` and `birch` in Plains and Woodlands at 1× in 0.05 s steps.
Using zero-based model coordinates, build Cottages at (2–5, 14), Farms at
(2, 16) and optionally (3, 16). Queue the
Market at (5, 16) after construction empties and, for two Farms, all four workers
have jobs. Give no more orders. Measure from world start. In the two-Farm runs the
Market finished at 44.1–52.0 s. The one-Farm seed 202 run also chose a discovery,
paid for adjoining land and grew to Town with four more homes and a Park.

A staffed Market raises a striped awning and lights its window. A completed
shopping trip shows a basket on the way home for up to three simulation seconds.
After a Farm or Mushroom Farm shift, a barrow moves briefly across the plot.
The barrow holds still with reduced motion. The basket uses existing saved times.
The barrow uses a transient completion stamp and can disappear on reload.
These reactions have no effect on stock or pay. Both small props stay out of the widest view.
Speech now leaves more space above the speaker.
Survey Camp, trail marker and retaining wall art are loaded into the world.
The woodland commission, first discovery and trading-post directions now match
the current progression rules. A connected Cargo Wharf with a clear berth on the
Salt Coast or Tidal Isles charts the offshore harbour automatically. Sea trade
requires staff at both ports. The inspector explains that sequence and shows
base pay accurately, including 0.15 coins per second for a Wharf worker.

### Reading the street

At 820 × 540, a Farm placed over the road produced a warning under a speech
bubble and partly behind the sidebar. Zooming out scaled its letters down to
three pixels. [Map feedback](../../apps/settlement/lib/settlement_game.dart)
now wraps at a fixed text size, stays within the viewport and takes precedence
over the gathering caption. Speech leaves room for it. The
[layout tests](../../apps/settlement/test/placement_art_test.dart) cover
the side and top edges, a competing utterance, minimum zoom and panning away.

On a narrow screen the population, active plan, date and Town inbox now have
room to wrap as groups. The smallest views use shorter labels and retain the
longer accessible names. In release Chromium, I checked an active plan at
320, 360, 390, 412, 568, 640, 820 and 1,280 px widths. In a fully learned
Creative town I selected Bridge on the last page after checking all 107 tools
at 820 × 540, 640 × 375 and 390 × 844.

### An inbox that leaves the map alone

The [Town noticeboard](../../apps/settlement/lib/town_life_dialog.dart) held
a snapshot of offers while the clock ran and map controls remained active.
With three choices due to expire in five simulated seconds at 1×, I left the
board open for 8.1 real seconds. The earlier build still showed the card, but
the offer had expired and choosing it did nothing. Pressing `W` opened the
regional map over the board. Pressing `4` armed the Farm brush behind it.

The clock and shortcuts now wait while the board is open. All three offers
remained available in the repeat and the selected charter opened. Closing the
board restored the clock and keyboard controls. Reading an individual letter
hands control to that decision. The board preserves the selected game speed.
[Widget regression](../../apps/settlement/test/town_chronicle_test.dart) ·
[Release regression](../../apps/settlement/tool/survival_staffing_browser.cjs)

### A real route to Regional Centre

The [regional map](../../apps/settlement/lib/region_map.dart) had no caller for
the existing projects dialog. A qualifying Town with two Halls had no action
to raise its monument. Even a direct model call always chose the first eligible
Hall. The [inspector](../../apps/settlement/lib/main.dart) now lets the player
choose **Community Hall → Tile details → Wayfarer Monument**. The quote names
the town, Hall coordinates, local stock and cost. It explains an unmet condition.
The monument appears on that Hall, gold with access and grey without it.
A little gold obelisk uses the existing `regional-monument` frame.

The [project rules](../../apps/settlement/lib/regional_progression.dart) check
that same site again before spending anything. Damage, broken access, queued
work or an invalid selection blocks the charge even if another Hall is eligible.
In Survival, one Town spends 40 coins, six Materials and four Crafted Wares.
Creative keeps the existing goods requirement and waives the coin charge.
The regional limit is one. Moving the Hall preserves its identity. Demolition
removes the benefit and gives no refund. The project stays completed.

In release Chromium, I chose the second Hall at 1,280 × 868 and the first at
820 × 540. Both became Regional Centres. The right ID, project and single
payment persisted across reloads. **Region → Projects** also exposes Trade
Network and Resilient Region. The control appears from Town, with multiple
settlements or in Creative. I checked this view at 390 × 844 as well. In a
separate run the Trade Network left two Materials and three Wares. After
reloading, the monument was disabled and spent nothing.
[Selection, cost and recovery tests](../../apps/settlement/test/goal11_progression_test.dart)

### What happens when supplies run out

I compared 72 streets with a Kitchen, an Apothecary or both. The number that
served nobody fell from eleven to zero. They used more Provisions as a result.
After running out, all twelve paired streets resumed serving meals when I placed
a Farm. One still needed its Apothecary repaired. A full store of Crafted Wares
now lets a spare specialist move to the Market.

[Balance, speech and old worlds](PLACEMENT_BALANCE.md) covers these trials,
29 speech topics, checking households at each rank, interruptions on the road,
and the 761-resident save that failed after a visiting merchant paid the town.

## Does the extra Farm pay for itself?

I ran the two layouts above and a third that also queues a fifth Cottage after
the Market. Each used the same eight starts per build. I chose the first offered
discovery when one appeared and rejected a repeat of the same choice. No charter
or extra tool was bought. These are median treasury balances after 300 simulated
seconds, or two days. They include the cost of the buildings.

| Starting street | Cost | Before | After | First customer after the change |
| --- | ---: | ---: | ---: | ---: |
| Four homes and one Farm | 42 | 264.25 | 264.25 | 43.60–50.15 s |
| Four homes and two Farms | 50 | 251.69 | 280.48 | 53.45–60.20 s |
| Five homes and two Farms | 55 | 286.75 | 293.79 | 53.45–60.20 s |

The one-Farm opening was faster in these trials. The second Farm gives another resident a paid
shift. A fifth Cottage remains useful when the Market has a keeper. In every
case both releases reached 24 Provisions by the end. In the formerly stalled
layout, median paid work rose from 61.69 to 84.98 coins. Completed Market visits
added 1.50 coins and visitor income added 4. The two-day grant stayed at 40. All
48 closing balances matched starting money less costs plus the four recorded
sources of income. This includes the consequences of reaching Village earlier.
The price and reward tables are unchanged.

In the four mixed streets with a Farm, Market, Park, Kitchen and Apothecary,
completed meals and treatments increased from 84 to 87. The count of distinct
customers across them rose from 22 to 24. A larger trial could vary the walking
distance and number of homes independently.

The treasury tooltip used to omit visiting merchants. It now shows those
takings separately from Market visits. It also reports spending on civic support
and encores when present. This is a short breakdown of local activity. It does
not try to reconcile all regional purchases and trade.

I also set a disposable town's treasury to zero. With no workers, the grant
covered a five-coin Cottage in 37.5 s in both builds. Cancelling the plan restored
the reservation once. A second cancellation failed, and the requeued Cottage
brought a resident after a compact reload.

I repeated the refund check with mouse input at 1,280 × 868 and 820 × 540.
Four queued Cottages reserved 20 coins. I reloaded while the builder was on
the first site and right-clicked the last plan twice. The first click returned
five coins. The second returned zero. After another reload the builder finished
three homes. Excluding the continuous grant, both towns had 185 coins left
from the original 200.

## Where placement still breaks down

The last column describes possible follow-up work.

| Priority | What a player encounters | Recommended interaction |
| --- | --- | --- |
| 1 · Finding a tool | The first five shortcuts reflect past use. All 107 tools fit, but the expanded wheel takes 11 pages on an 820 × 540 screen or 21 below a 410 px short side. In the fully learned, no-history order, Food Stall is on page 6, Ferry Landing on 9 and Bridge on 11 at 540 px. | Keep familiar favourites. Reserve a contextual choice for the bank, broken approach, empty plot or damaged building. Reuse the 20 catalogue groups under More. On a bank, show the opposite end and what a bridge would block. |
| 2 · Creative | Current research rules expose nine founding tools on Plains, eleven in Caverns. Studies cost zero but the tech tree still gates construction. This conflicts with the unrestricted Creative direction. | Expose the full build and furnishing catalogue in Creative. Keep optional research for browsing and effects. Do not rewrite learned nodes, grants or Survival rules in old saves. |
| 3 · Interruptions | Discoveries, patron terms and some frontier reports can open automatically after a gesture. A Village can lead into multiple decisions while the player is finishing a neighbourhood. | Celebrate on the map, retain the exact saved offer and place one persistent letter at its source. Give a neutral “Later” action. Pause any associated deadline while a choice blocks progress. Keep one-off commitments explicit. |
| 4 · Crossings | Two legal Ferry Landings do nothing until explicitly paired. A road at both banks can look adequate even when a berth is blocked or neither bank has a keeper. | Show the course on the second placement. Auto-pair a unique valid match. Preserve manual routing for competing destinations and explicit disconnects. Show the staffed bank and cause of a hold. |
| 5 · Labour and supplies | The population tooltip now separates 12 home residents from 10 family members in the 22-person test Town. A disconnected, unstaffed, unsupplied or full workplace can look equally quiet. | While placing, show one immediate consequence, such as “One worker can switch after a shift”, “Needs a connected home” or “Kitchen needs Provisions”. Highlight the relevant road, supplier or home. Keep totals in inspection. |
| 6 · Losing the monument | Demolishing its Hall removes the benefit permanently under current project rules. That matters if the other Centre requirements arrive later. | Show the loss at the demolition preview. Offer Move first. Consider rehanging a displaced monument at a rebuilt Hall for the original town. Keep the project, price and reward single-use. |

## From the first lane to a region

| System | What already rewards building | Friction and the most useful next change |
| --- | --- | --- |
| [Plans and access](../../apps/settlement/lib/construction_work.dart) | Click an empty tile for the wheel. An armed brush supports a click or drag. Hold and drag an existing building to copy it. The first sites can use the charter builder. Orders reserve money and a worker travels to an accessible site. | A right-click cancels a plan and refunds its reservation. On the finished building the same click queues removal. Preview “Cancel plan · refund” or “Remove” at the pointer. Check for two quick clicks landing either side of completion. |
| [Streets](../../apps/settlement/lib/road_travel.dart) and [water](../../apps/settlement/lib/ferries.dart) | Twelve trips wear in a dirt tile and give it a 10% speed improvement. Lanterns influence night journeys. A ferry carries up to two passengers over unbridged water. | Preview the broken segment and the actual detour. Keep the boat physically in transit during disruptions. A link on the map alone cannot establish service. |
| [Families](../../apps/settlement/lib/households.dart) and [growth](../../apps/settlement/lib/region.dart) | Four settled households, three coins from work and a connected Market on shift make a Village. To become a Town, a Village needs eight settled households, 120 cumulative productive seconds, an accessible Park, Hall, Well Court or Fountain Square, and one delivery or 20 coins earned from work. Families grow, mature, help and mourn. | Count working households in the guide and keep family totals in the HUD. The difference belongs in the Cottage or workplace preview. Keep family care automatic. |
| [Headcounts](../../apps/settlement/lib/opening_guide.dart) | The guide and promotion checks require people to arrive at usable connected homes. The on-screen population includes family members too. The population tooltip explains the difference and points to connected housing. | Use the terms “homes connected”, “workers” and “people” consistently. Show why a particular household cannot reach a post when it matters. |
| [Research](../../apps/settlement/lib/regional_technology.dart) and [discoveries](../../apps/settlement/lib/regional_discoveries.dart) | With sufficient funds the current rules expose 57 tools by Hamlet, 106 by Village and 107 by Town. A study letter reduces the relevant price to four fifths rounded down. Other discoveries can change who arrives or where to settle. | Of 65 learnable nodes, 29 include tools. All studies together cost 4,179 coins in an undiscounted Survival probe, including optional studies. Town can be reached without buying them all. Surface a needed study and its real prerequisite from the placement preview. Keep the tech tree for planning. |
| [Workshops and kitchens](../../apps/settlement/lib/industry.dart) | Real shifts consume inputs and prepare goods or portions. A meal takes a real visit. A Community Kitchen with Grain Reserves can seal a Harvest Crock in autumn for two winter diners. | Show one empty shelf, a filled one or a waiting customer. Spend a portion only on service. Keep winter stores out of optional festivities. |
| [Fields](../../apps/settlement/lib/colony.dart), [waterworks](../../apps/settlement/lib/waterworks.dart) and [mines](../../apps/settlement/lib/mine_logistics.dart) | A working Apiary helps Farms within two tiles in fair spring and summer weather. Maintained water, straight troughs and cultivated beds matter. Mine Track must actually reach a Depot. | Highlight the farms served, last connected trough or unloaded cart. Preview which of the possible bonuses applies. |
| [Habitats](../../apps/settlement/lib/habitats.dart), animals and public life | Habitat patches already check connected plantings, wet ground, open water and trees within three tiles. Shared spaces attract visits and gatherings. | Let a sighting or a gathering reveal a relationship between two placements. Keep one entry in the Almanac and make the event repeatable through the layout. |
| [Rooms and commissions](../../apps/settlement/lib/room_layout.dart) | A furnishing needs a suitable craft workplace, an input and twelve seconds of actual craft work. | Picking the commission and coming back to place it is a second errand. Let the player mark the final footprint once. Fill it on completion, leaving the item available if the spot is occupied. |
| [Land and patrons](../../apps/settlement/lib/regional_patrons.dart) | A current connected charter costs 10 coins in Survival and adds land to the active settlement. A separate trading post is a 60-coin capital commitment with its own treasury. Patron terms depend on buildings in the right district. | Highlight the actual border and target lots from the letter. State which town pays. Retain a deliberate choice between independence and a pact. |
| [Trade](../../apps/settlement/lib/regional_trade.dart) and [the inbox](../../apps/settlement/lib/civic_mandates_dialog.dart) | Sponsored routes can form automatically. Freight needs goods, demand, funds, service and travel. A two-worker loan is temporary and the game selects the crew. | Keep accepting a contract, loan or risk as a town decision. Sluices, fair bookings, guild seats and pilot stations belong on the relevant Cistern, Market, workshop or Wharf. Let the inbox take players there. |
| [Frontier](../../apps/settlement/lib/frontier.dart) and [ruins](../../apps/settlement/lib/ruin_conservation.dart) | Extending access reveals sites. Conserving a ruin consumes one Material, one Ware and 24 supplied Archive seconds. Exploration rewards remain collected. | Keep consequential choices about a settlement or ruin. Put the claim, protection or conservation preview on the site and show what would change before accepting. |
| [Incidents](../../apps/settlement/lib/incidents.dart) and recovery | Protection depends on actual readiness. A working route, repair site and another home are meaningful recovery tools. A Town can reach Regional Centre with 12 settled households, two reliable partners, trained protection and a standing monument. | Highlight the uncovered street and the nearest usable response route. Keep repair guidance and the starter grant visible when funds or access are the problem. |
| [People](../../apps/settlement/lib/main.dart), speech and history | Follow and inspect are observation. The chronicle reports work, deaths, deliveries and visits. | A static import walk from `main.dart` reached 116 of 117 library files. `dialogue.dart` was outside it. Do not count its request, sponsorship or encore choices as live controls. The inspector can still locate an accepted request. Reuse speech to point to a site. |

## Checks on disposable worlds

The full development tree at the start already included uncommitted construction,
workforce, road travel and other changes. I retained them in both builds and
kept their changes out of the commits. A tracked-files-only archive of the
starting revision already fails analysis. The new code also uses these systems.
In isolated copies the analyzer reported 51 errors for the initial archive and
73 for the final one. The added diagnostics all reference local construction or
workforce types, members or activities. The complete working tree passed
analysis, 810 tests and the browser release build.

- [Continuity](../../apps/settlement/test/settlement_continuity_test.dart)
  covers an absent builder, a cancelled approach, the refund and interrupted
  unloading. [Trade](../../apps/settlement/test/goal11_trade_test.dart) checks
  a delivery in transit, an uncollected reservation, a real return journey
  and an obstruction that loses the cargo and returns the buyer’s money.
  [Discovery](../../apps/settlement/test/goal12_discovery_test.dart) tests
  older unlocks, pending offers, duplicates and corrupt checkpoints.

- Replayed 32 two-Farm openings at 4×. Plains, Woodlands, River and Wetlands
  each used `1`, `5`, `202`, `birch`, `8088`, `101`, `maple` and `1000`. A
  compact reload while the Market was queued still led to Village and both
  Farms retained an assigned resident in every case.
- Advanced a previously stalled save by 3,600 simulated seconds at each of
  1×, 2× and 4×. Each run used 121 alternating compact and portable reloads,
  including the starting checkpoint. Each ended with the same Market keeper,
  four active residents, 14 inhabitants and 1,168.52 coins earned from work.
  Each accepted two discovery choices and rejected both duplicate attempts.
- Checked seven save copies, including the two older repository town fixtures.
  Loaded each in both formats, advanced each copy by 180 simulated seconds and
  checked that serializing the restored state was stable. A separate disruption
  test cut the approach while the keeper was walking and verified zero earnings
  until access returned.
- [Browser opening](../../apps/settlement/tool/survival_staffing_browser.cjs)
  reached Village with a live plan on desktop and a reloaded plan at compact
  size. Both retained the same assignments and discovery after another reload.
  In two additional release cases the old checklist recommended waiting. Using
  the new Path action to repair the fifth home's lane let the five original
  workers reach Village. The discovery persisted through another reload.
- Replayed both modes of the starter, two-village, separate trading partner
  and sailing ferry fixtures, plus a legacy town, through the checkpoint checks
  in [small world replay](../../apps/settlement/tool/small_world_replay.dart).
  The nine initial files and their 18 later checkpoints were unchanged from
  the earlier pass when rerun after the final simulation edits.

## How to keep it fun and free

Use the time between placing something and seeing its first consequence as
part of play. During construction, let a visible builder explain the wait.
After the first working shift, let a customer carry the result past another
possible site. Later, the worn path or a familiar visitor can remind the
player that this became a busy corner.

For the riverbank, try the same pair of homes in three layouts. A bridge
makes a direct walk but can block a boat. Two Ferry Landings leave the water open.
One dockkeeper working at either end is enough for departures, but wind or snow
can keep the boat in port. A habitat uses space a player might build on.
Show the tradeoff at the bank. A sighting or a first crossing can
leave a memory in the Almanac, available again through play. The work poses,
lights and visitors in the [art plan](PLACEMENT_SPRITES.md) each make one of
these consequences easier to see.

## What to playtest next

Give a new player four homes and two busy Farms. Ask for a Village, then a
crossing and finally a meeting place on the far bank. Observe whether they watch
the worker switch, find a crossing without paging through unrelated buildings,
and diagnose a missing keeper by looking at the bank. Cut one approach, let them
repair it, then reload during the return trip. Repeat with a different bank layout.

The test of replay value is whether players voluntarily try another layout after
seeing the outcome. Record unnecessary menu openings, time to the first visible
response and whether they can explain the delay. Automated tests cannot measure
enjoyment. Keep all of this available through ordinary play, with no paid skips,
daily streak loss, timed login rewards or currency for seeing another outcome.
