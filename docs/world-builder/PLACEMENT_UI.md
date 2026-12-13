# Give the street the screen

13 December 2026 · [Gameplay audit](PLACEMENT_AUDIT.md) · [Art plan](PLACEMENT_SPRITES.md)

**Choose the Build shelf.** Let the player start a street with one tap on a
visible Cottage. Fold the shelf down to the plan, the cost and the way out
while they draw. When they let go, leave the same tool in hand. A keeper arriving
at a Market should be the thing that catches the eye.

The Tool rail can use exactly the same brush. Its strongest case is a short,
wide window and a player who switches tools after every couple of tiles. It
still occupies a strip beside the street and its icons need labels for new
players. The shelf can show a name, picture and price together, makes room for a
thumb, and leaves the long side of a phone free for streets. At a low window
height, fold it to one line immediately after a choice. Keep the tile wheel as a
shortcut. The Quiet map is attractive once players know the catalogue. It hides
the first move.

These are **design proposals**. The game still has the sidebar. The sample
controls, prices, pauses and selections in the mockups do not write a world.
The [gameplay audit](PLACEMENT_AUDIT.md) describes the changes in the release.

## What makes the current screen hard to read

I visited the same tasks at 1,280 × 868, 820 × 540 and 390 × 844 in Chromium,
using disposable saves. Evidence includes 267 captures across the three sizes,
including scroll, focus and intermediate states. The captures show the game at
the time of the UI review. Subsequent gameplay and speech changes can affect
the scene. The recommendations are design judgements, without a human usability
study.

| Viewport | Sidebar width | Width left for the map | Tiles across at 48 px |
| --- | ---: | ---: | ---: |
| 1,280 × 868 | 358.4 px · 28% | 921.6 px | 19.2 |
| 820 × 540 | 300 px · 37% | 520 px | 10.8 |
| 390 × 844 | 175.5 px · 45% | 214.5 px | 4.5 |

The [layout](../../apps/settlement/lib/main.dart) uses 28% of the window, a
300 to 380 px range and a 45% cap. On a phone, hiding that strip gives back
nearly four tiles. Even in an empty world the controls, chronology, search and
checklist all take space. The player has to discover the building tools inside
the map. On a busy street the same strip also contains inspection and news.

### Three changes to test first

1. **Give rooms the full window.** In portrait the Cottage title wrapped one
   letter per line while the dimmed sidebar kept 45% of the screen. The room
   was pushed out of sight. The Reading Room and ferry deck have the same
   problem. First give the room its own canvas, with a short header, one
   contextual action and a visible return to the same tile.
2. **Put the commitment beside its terms.** At 390 px the charter shows
   all three gold Accept buttons. The first offer occupies y = 314–561. Only
   63 px of the second fits. The third starts at y = 856, beyond the window.
   Compare short summaries first. Pin the selected name, cost, effect and a
   single matching action. Keep Later available where the rules allow it.
3. **Leave space for the road and the warning.** The fire message runs
   under the right edge of the map in portrait. Names, speech and idle log
   entries should yield to a serious warning. Let one tap take the player to
   the trouble and offer a practical tool at that tile.

## Build shelf and brush

Keep First Hearth, treasury, population and time in two small corners.
Put a single Letters count beside time. Use the town name for Region, research,
records and files. Show only one useful prompt, such as “Join the lane to the
Market”. New notices go into history without moving the camera. Selecting a
resident or building replaces that prompt with one compact inspection panel.
The shelf returns when inspection closes.

| Gesture | Current release | Proposed interaction |
| --- | --- | --- |
| Tap a plot or press B | Local wheel with quick choices and More | Keep it. Offer a relevant road or shore tool alongside favourites. |
| Pick a brush and drag | Plan a continuous stroke | Keep the stroke. Fold the picker, show the running count and total, and leave the tool armed. |
| Hold a building and drag | Copy the tool after 250 ms | Keep the timing. Show the picked building and any clearing cost before release. |
| Remove | R or 3 selects Remove. Paint a row. | Keep the gesture. Mark removals on the existing art. Count disconnected homes before release. Keep Clear separate. |
| Change one plan | Right-click a plan to cancel it | Keep it. Also tap the plan to see its refundable amount and cancel on touch. |
| Mark scattered tiles | The live stroke follows the path between points. | Select toggles individual tiles. Drag adds a row. Show the combined amount and confirm once. |
| Back out | Escape cancels an active stroke. | Cancel drops a selection. Undo releases remaining reservations in the last stroke once. Done puts the brush down. |

The selected tool belongs on the shelf. **The preview on the ground is the
actual translucent sprite.** Use the existing [world renderer](../../apps/settlement/lib/settlement_game.dart)
and [shared art](../../apps/settlement/lib/build_art.dart). The game draws
building layers at 75% opacity and the gold inset at 13%. Overlapping layers
can look denser. Although the preview asks for 80% on paths, only the end
caps and isolated dirt tiles honour it. Connected dirt roads use the default
full opacity for their painted pixels, with gaps between them. Keep the
existing variation, approach and joins. Let the ground show around the sprite.
A blocked tile keeps its existing contents, a short reason and a distinct
mark. The same rule applies to hovering, copying a row and reviewing a batch.

The mockups use actual rendered sprite layers over two saved views of the same
street. Their simplified checks illustrate the interaction. Both designs
showed the same Cottage while aiming, dragging and reviewing the plan.
At 1,280 px a five-tile path included both straight variants between its joins
and end cap. At 320 and 390 px I verified placing by touch and undoing the plan.

The [hover test](../../apps/settlement/test/placement_art_test.dart) compares
the rendered Cottage with its planned sprite layered over the existing ground.
Clearing the preview restored the original grass. I also compared the 48 × 48 pixels
under the pointer in both release builds for a Cottage, Farm, Market and Path
at 390, 820 and 1,280 px. All twelve pairs matched on empty plots. An earlier
comparison on an occupied street also picked up residents and their speech.

A live shelf would use the existing plan validator for each affected tile and
check again at release. Costs, refunds, staffing, terrain and timing belong to the
simulation. Keep worker travel and construction visible. A built Cottage is no
longer a reservation. Removing it goes through the normal demolition rules.

## Screen review

Each row gives an observed point of friction and a proposed response. The aim is
one place to look for the next move. Secondary detail remains reachable.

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
  the title. On touch, give small icons a generous hit area and a text equivalent
  to each tooltip. At low height, scroll the body while keeping the current
  selection and exit in view. Preserve the list position when returning.
- Use one Back action per layer. Escape releases search, dismisses the top
  panel or drops the current stroke. Keep Space for panning. The game exposes
  1×, 2× and 4×, and T switches between 2× and 4×. A visible pause in the
  mockup is a proposal. A pause should preserve the last chosen speed.
- Keep the start of a sentence on screen long enough to read it. When two
  things happen at once, let a building animate while a nearby person speaks.
  Do not make speech a required step in a work order.

## Scope and next test

The source also contains handlers for help, history, town renaming, simulation
detail, community welcome and society, plus a conversation system. A handler
alone does not establish a visible route. I could not verify an ordinary entry
point to each of those screens in this review. In particular, a resident click
leads to inspection. The resident quote in the mockup is illustrative. Avoid
adding a permanent control for every dormant handler. If help returns, reconcile
the shortcut text with the [current keyboard handler](../../apps/settlement/lib/main.dart).

Start with the shelf, the three full-width rooms and one complete letter.
Test with a mouse, a small touch screen and a short landscape window. Keep the
current game available for comparison. Use the same saved street in each.

1. Place four Cottages, skip an occupied tile, remove two plans and check the
   amount refunded. Then try the same task with two non-adjacent tiles.
2. Find a Bridge, inspect a closed Market, repair the path, watch the keeper
   arrive and return to the previous tool without losing the camera.
3. Find a resident, enter the Cottage, move a chair and return to the street.
   Open a letter and explain each cost before accepting. Press Escape after
   searching for River, then W.
4. Measure time to the first correctly placed home, unwanted removals, extra
   menu openings, missed terms and how often the player loses their place.
   Ask which change they saw in the street. Use this to decide how much
   guidance to keep.

The first choice is reversible. Both layouts can share the same gestures,
prices, selection and validation. If the shelf gets in the way on a wide but
short screen, reuse its tools in a rail there. Keep the same world preview.
