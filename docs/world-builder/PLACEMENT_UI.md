# Building from the street

13 December 2026 · [Gameplay audit](PLACEMENT_AUDIT.md) · [Sprite tranches](PLACEMENT_SPRITES.md) · [Release measurements](PLACEMENT_PERFORMANCE.md)

**The street now fills the window.** On a 1,280 px desktop the old sidebar
used 358 px. With the [Build shelf](../../apps/settlement/lib/build_shelf.dart)
at the bottom, the map gets that space back. At founding zoom this is about
seven more tiles across. The controls cover small parts of the edges.
Opening a room uses the window and hides the street controls.

Start with **Cottage**. Click along the road or drag out a row. A light
translucent copy of each building shows its footprint. The shelf folds into
a strip showing the brush, the quantity, the total and the next action.
A crew still has to travel to the sites and finish the work.

## Desktop controls

| Goal | How to do it |
| --- | --- |
| Start building | Choose Cottage, Path, Farm, Market or Remove. Build opens grouped plans with search, including Clear and Bridge when available. A grey choice is unavailable. |
| Lay a row | Drag and release. The brush stays in hand for another row. Press Escape during a drag to discard it. Select Done to put the brush away. |
| Skip some plots | Choose Select, click separate tiles and drag to add stretches. Click a marked tile again to drop it. Confirm the total with Plan or Enter. Cancel or Escape drops the draft. |
| Copy an existing building | With no tool armed, hold the building for a quarter of a second. Drag when the ring fills. The original stays in place. |
| Reopen a tile’s wheel | Click without an armed brush or press B. The wheel keeps its quick choices and More. Tile details includes Inspect and a shortcut to copy eligible plans. |
| Clear land | Choose Clear in Build, or hold right-click and drag after the ring fills. A quick right-drag pans. |
| Demolish | Choose Remove or press R. Drag a row or use Select for scattered sites. Red slashes mark existing art. The tray counts homes that would lose access. Crews remove buildings before roads and work toward the entrance. Removing a completed building is a new job. |
| Change one order | Click a planned tile to see its status and refund. Keep leaves the order in place. Right-click cancels immediately. |
| Undo a batch | Undo or Ctrl/Cmd + Z recalls only unfinished orders from the last group in this town. The group is local to this visit. After reloading, select an individual plan to cancel it. |
| See the accounts or people | Click the coins for Treasury or the population for Townsfolk. Alt-click on the map for inspection. I toggles inspection mode. |
| Read news or manage a world | The day opens the chronicle. Letters opens the noticeboard. The town name opens Region, Tech tree, Almanac, World files and Controls. W opens Region directly. |
| Control time | Pause holds the simulation. Click the speed to cycle through 1×, 2× and 4×. Resume uses the selected speed. T switches between 2× and 4×. Pause belongs to this session. |

[Street controls](../../apps/settlement/lib/street_controls.dart) use the
existing [world renderer](../../apps/settlement/lib/settlement_game.dart)
and [building layers](../../apps/settlement/lib/build_art.dart) for hover,
drag and selected tiles. A [selection](../../apps/settlement/lib/build_planning.dart)
stays separate from active work. The town can build earlier orders while the
player looks for another site. The game rechecks the treasury, occupation,
price and sites before taking money. When a plan changes, the player can
review the remaining selection. Undo identifies orders by identity so a
replacement at the same address keeps its own reservation.

A [desktop check](../../apps/settlement/web/desktop.js) asks for a computer or a
larger browser window below **768 × 480 CSS pixels** in either dimension.
The game waits to load on a small screen. Shrinking an active session suspends
play. Enlarging it returns to the same world. The check uses available space,
so browser zoom matters too.

## How to verify it

After the release build, use `make settlement-serve SETTLEMENT_PORT=8765`
from the project root. Point `SETTLEMENT_URL` at the local address it prints.
Browser saves belong to the profile, protocol, host and port. Return to the
same address or export a copy from World files before switching. Each
browser check below uses its own disposable context.

- [Shelf playthrough](../../apps/settlement/tool/build_shelf_browser.cjs)
  follows the treasury and order list through marking, cancellation, dragging,
  individual refunds, Undo, copying, inspection, demolition and reload.
  Both 1,280 × 868 and 768 × 480 passed against the unpacked release.
  Set `SHELF_OUT` to capture the game at each step.
- [Desktop check](../../apps/settlement/tool/desktop_gate_browser.cjs)
  exercises the boundary, verifies no startup writes below it and checks the
  clock while a running town is covered.
- [Placement cases](../../apps/settlement/test/build_planning_test.dart)
  cover a worker finishing during selection, a changed budget, a road removed
  under a proposed development and a different order at the same address.
- [Pixel checks](../../apps/settlement/test/placement_art_test.dart) compare
  the actual translucent Cottage with the sprite rendered over the ground.
  Clearing the preview restores the original grass. With a new empty town,
  the 48 × 48 px hover areas for Cottage, Farm, Market and Path matched the
  earlier release pixel for pixel at widths of 820, 1,024 and 1,280 px.
- [Progression](../../apps/settlement/tool/survival_staffing_browser.cjs) follows
  four houses, two Farms and a Market through an automatic staffing change,
  the Village discovery and a reload.

## Earlier screen review

The tables below record the earlier sidebar review and possible follow-ups.
They describe what was visible **before the shelf**. The controls above
describe the current game. The review covered 267 Chromium captures at three
sizes, including scroll and focus states, using disposable save copies.
The phone captures are historical. These observations have not been tested
with a human playtest group.

| Earlier viewport | Sidebar width | Width left for the map | Tiles across at 48 px |
| --- | ---: | ---: | ---: |
| 1,280 × 868 | 358.4 px · 28% | 921.6 px | 19.2 |
| 820 × 540 | 300 px · 37% | 520 px | 10.8 |
| 390 × 844 | 175.5 px · 45% | 214.5 px | 4.5 |


### Start and build

| Screen | What costs attention | Proposed response |
| --- | --- | --- |
| Founding audience | The greeting and naming step have character. After accepting, the move from the King to an empty road is abrupt. | End with a visible Cottage choice and point to the first legal stretch of road. |
| First street | A player can search an almost empty history before finding a building tool. | Show Cottage, Path and Farm. Leave history under the day and put the first house on the ground as the preview. |
| Opening checklist | Households, work earnings, Market staffing, controls and the grant compete in one dialog. | Keep one next action beside the road. Open the full checklist only on request. Point to the home or broken path when progress stalls. |
| Build wheel | Quick choices are close to the pointer. More can span 21 pages in the smallest layout. | Keep favourites. Add one local suggestion and browse by purpose. At water, surface a crossing immediately. |
| Plan a row | The cost and number of pieces are in the sidebar across from the drag. | Put one running total in the folded shelf. Keep a light preview on each tile, including the correct roof and entrance. |
| Copy a building | The hold gesture is useful but hidden. Copying can add clearing work. | Offer Copy on inspection as an alternative. During the hold, show what was picked up. Price any clearing in the same total. |
| Remove or clear | The same secondary click can cancel a plan, remove a building or clear a tree depending on the tile. | Keep the shortcuts. Name the effect and count homes losing access before release. Leave the building visible under a removal mark. |

### Watch the town

| Screen | What costs attention | Proposed response |
| --- | --- | --- |
| Busy street | Speech, a gathering notice, the moving log and the inbox can all compete with a worker arriving. | Give immediate problems priority over chatter. Keep a single unread count and put past news behind the day. |
| Inspect a tile | The inspector lives inside the chronicle. On a phone, each action wraps over several lines. | Anchor one panel to the selected house. Show occupancy, connection and one likely next step. Put Move and interior access on the same panel. |
| Townsfolk | Names, relatives, personal traits, work, earnings and mood compete for each row. | Show portrait, name, current action and place. Open the family and work record on selection. Let a player follow someone without assigning a job. |
| Find a worker | Search can narrow the list to a Market keeper. The result still reads like an entire profile. | Lead with the matched workplace. Offer Follow and Find workplace, then restore the previous search and scroll position. |
| Cottage interior | The dimmed sidebar takes nearly half the portrait view. The title stacks into a column of letters and the room disappears. | Use the full window. Keep the resident, room and exit visible. Return to the house at the same camera position. |
| Reading Room | Room details, occupant counts and two activities take priority over the room itself on a phone. | Use the same room header. Open the Field journal from its bookcase as well as a labelled action. |
| Ferry deck | Passenger and sailing details share the narrow room header. The deck is especially hard to see in portrait. | Use one route line with destination and passenger count. Give the deck the space below it. Keep a return to the landing. |
| Furnish room | Instructions and two pickers precede the cropped room. A commission competes with placing a finished object. | Lead with the room and a strip of owned furniture. Put commissions in the same strip with time and cost. Highlight blocked cells while moving. |
| Field journal | Collection rules and rows of items appear even when the first report is still missing. | Start with the latest observation or one way to obtain it. Let a tap reveal the next object and its source. |

### Read and decide

| Screen | What costs attention | Proposed response |
| --- | --- | --- |
| Town noticeboard | Pins and parchment belong in the world. Tall cards, separate counts and the scrolling chronicle compete for pending work. | Keep the board. Sort by consequence and deadline. Separate pending choices from completed news and make each letter return to its site. |
| Letters of charter | All three Accept buttons are available while only one complete offer is visible in portrait. | Compare direction, cost and connection in short rows. Show one matching action and Later. Highlight the offered land on the map. |
| Patron pact | The names of the senders and the effects of choosing them live in different places. | Keep each portrait and decisive sentence with its lasting effect. Name the destination and commitment on the chosen action. |
| Trade commissions | A speaker, several deliveries and a stack of buttons leave little room to compare the contracts. | Show requested goods, local stock, duration and benefit together. Confirm one commission under its terms. |
| Trading posts | A list of similar names and costs makes it hard to see what road the money buys. | Select a site to light up its approach. Show the opening cost and the funds remaining in each town. |
| Workforce request | Back, Decline and Send have similar emphasis. Two workers leaving for 60 seconds is a significant choice. | Show the affected town and how many hands remain. Keep sending a group explicit. Leave individual staffing to residents. |
| Seasonal discoveries | The celebration, narrator and persistent choice buttons share the screen. A later choice may sit below the fold. | Let the effect name its first useful building or place. Compare the three effects before a single commitment. Keep the existing offer on reload. |
| Frontier find | Both rewards can be grey while the way to open the cache is in the introductory text. | Put the missing road requirement beside Show on map. Show the actual reward that fits in storage after reconnecting. |
| Fire warning | The end of the warning, including its location control, is clipped by the portrait map. | Reserve a full-width line for Fire and Locate. Make the sign visible above the town and keep quieter notices in history. |
| Preparedness | A useful explanation of seasonal hazards is far from the street at risk. | Lead with the current building, cause and route. Keep the wider seasonal explanation below a disclosure. |

### Learn and connect

| Screen | What costs attention | Proposed response |
| --- | --- | --- |
| Regional map | Town names and roads work well. Projects and World files occupy opposite corners of a separate map. | Keep the names anchored at every zoom. Show the active town and next reachable settlement. Move files to the game menu. |
| Ferry routes | Choosing two coordinate pairs asks the player to remember the banks while the map is obscured. | Trace the course from the second landing. If more than one match is possible, pick a bank on the map. Show a blocked berth or missing keeper at its source. |
| Regional projects | A project can require choosing a Hall elsewhere. Its cost and the place to build it are separated. | Keep the Hall action. Link the regional entry to a suitable Hall or explain the first missing requirement. |
| Tech tree | The tree looks like part of the game. Its branches are easiest to understand once a player already knows the research name. | Start from a locked building. Highlight the shortest prerequisite chain, the next cost and what the player can place afterwards. |
| Fit the tree | At Fit many labels become tiny. Their detail is still drawn at a size where the entire tree just fits. | Switch to branch symbols with the selected path at Fit. Restore names on zoom. Always keep the selected name and benefit readable. |
| Almanac | The title breaks in the middle of words next to the record count. The 1,948-entry catalogue starts as a mixed list. | Use Almanac as the title. Move counts below. Open the entry for the selected item first, then allow search and browsing by use. |
| Chronicle search | Escape after a search leaves focus in the field. Pressing W changed River to Riverw at all three sizes. | Let the first Escape release the search and give focus to the map. Keep the query and a clear return to the filtered list. |

### Protect the world

| Screen | What costs attention | Proposed response |
| --- | --- | --- |
| World files | Export, import, sound and starting over are reached through the regional map. | Put saved state and Export beside the town menu. Group sound with preferences. Separate replacement actions from routine actions. |
| Replace a world | The confirmation correctly mentions all towns, but the destructive action gets the strongest fill. | Name the incoming and current regions where known. Keep Export available. Focus the safe exit and require an explicit replacement. |
| New landscape | The mode, terrain, seed and replacement warning fight for space. The biome picker only shows names. | Keep the exact seed editable. Give each terrain a miniature and its first constraint. Put continuing or exporting the current world beside the replacement warning. |

## Make it feel like the same game

- Keep BigBlue Terminal, forest green surfaces, gold enabled actions, grey
  unavailable ones and the existing sprite language. A letter can be parchment.
  Keep ordinary tool and inspection surfaces dark, with short square ends. Use
  the same sprite in the picker, the world, research and the Almanac.
- Give gold different weights through area. Use one filled gold action for
  commitment, gold text for navigation, and a grey disabled control with the
  reason visible. Use a symbol and words as well as colour. Avoid mixing
  standard rounded browser-style dialogs with the pixel noticeboard.
- Keep the readable type size. Move a count to a second line before it can split
  the title. Give icons a generous hit area and an accessible name
  that stays stable when a tooltip appears. At low height, scroll the body while keeping the current
  selection and exit in view. Preserve the list position when returning.
- Use one Back action per layer. Escape releases search, dismisses the top
  panel or drops the current stroke. Keep Space for panning. The game exposes
  1×, 2× and 4×, and T switches between 2× and 4×. Pausing keeps the
  last chosen speed.
- Keep the start of a sentence on screen long enough to read it. When two
  things happen at once, let a building animate while a nearby person speaks.
  Do not make speech a required step in a work order.

## What still needs a playtest

Give a new player a street with a broken approach. Ask them to find Bridge,
reconnect the Market, watch its keeper arrive and open the Cottage. Then ask
them to read a letter, explain its terms and return to the same block.

Record missed terms, unexpected demolitions, extra menu openings and whether
the player recognises the consequence on the street. Browser tests can check
that a button works. They cannot tell us whether someone knew to look for it.
