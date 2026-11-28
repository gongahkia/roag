# Round 3 · accepted content

The owner supplied 146 distinct selections in the exported Round 3 shortlist.
`round-03-export.json` preserves its exact original bytes. `round-03.json` records
its ordered IDs; `round-03-plan.json` records each source rectangle, pixel hash,
assigned slice and implementation state. Every exported source rectangle/hash was
validated against the audited catalogue. No unselected art becomes a backlog.

The owner identifies `r14-c009` as an elephant, `r15-c007` and `r15-c015` as
butterflies, and `r15-c004` as a hornet. Earlier corrections identify `r14-c003`
as a mouse and `r14-c015` as a dolphin/fish, with precise species intentionally
open. `r01-c031` and `r01-c032` are windmills; neither was selected. Picker
identity overrides retain these corrections without rewriting canonical artwork.

| Slice | Selections | State |
| --- | ---: | --- |
| Shared interiors | 21 | Implemented; verification recorded separately |
| Resident work tools | 10 | Complete |
| Craft stalls, fittings and blade stance | 9 | Complete |
| Music Hall theatrical stances | 54 | Complete |
| Wildlife and planting | 22 | Complete |
| Civic landmarks | 5 | Complete |
| Market produce displays | 8 | Complete |
| Inn provisions | 11 | Complete |
| Travel atlas illustrations | 6 | Complete |

## Shared interiors

Reading Rooms, Music Halls and Markets now open native-cell interiors, using the
existing click, marker and Escape return flow and actual attendance projection.
Each contains seven selected furnishings. Records, calendar, flower sign and
seating furnish the reading room; instruments, lighting and place settings
furnish the music hall; chests and serving ware furnish the market.

Props and residents occupy separate floor cells at the common 12×12 scale.
These rooms are views of existing venues, with their existing jobs and visitor
rules. Furnishings do not create new inventories, production, residents, bonuses
or income. In particular, a full chest is an authored furnishing, not a live
stock meter. No recipe, farm product, new species behaviour or landmark mechanic
is claimed by this slice. All 146 accepted selections are now integrated.

The original home layouts, resident identities, construction rules and save
schema remain unchanged. The two-mode test compares exact encoded state and
matched 300-tick continuation while repeatedly projecting these rooms.

## Verification

All 398 tests, static analysis, formatting, asset checks and nine storage checks
pass. Release-build Chromium checks pass in Survival and Creative for all three
rooms, their 21 labels, return controls, unchanged paused saves and exact reload.
The local release at `http://127.0.0.1:37612/roag/settlement/` is updated with
Sudo disabled. [Evidence](evidence/round-03-interiors.json) records commands,
artifacts, corrected verification issues and limits. No commit or deployment.

## Wildlife and planting

The second batch integrates 12 plants through Wildflower Bed, Plant Nursery and
Conifer Grove tools, with two nature-visit spaces each. Survival prices are 1.5,
2 and 2 coins per plot; Creative builds free. Plot identity and seed select a
stable full-cell plant, including after relocation or Undo/Redo. Existing plant
families and their assignments are unchanged. These are outdoor nature venues,
not additional farm production or new resource inventories.

The ten selected animal forms join existing habitat presentation and observations:

- Wildflower Beds attract the two butterfly forms in fair spring/summer weather.
- Nurseries host mice and warm-season hornets. A nearby connected nursery lets
  Dry Gardens host lizards in the same fair weather.
- Conifer Groves support the authored spiny woodland visitor and existing grove
  fauna outside winter.
- A nearby Wildflower Bed enriches a working poultry yard with turkeys.
- A nearby nursery enriches a working Duck Pond with one stable aquatic visitor
  form: dolphin/fish or the blue aquatic visitor. Three nearby water cells are
  required; both forms move only on actual water cells.
- A working sanctuary beside connected Conifer Groves and at least three nearby
  trees can host an elephant on its road approach, alongside the hippo on water.

These are bounded habitat visitors, using the existing retreat/return cycle and
real connected path/water positions. They are not independently saved animal
populations. Actual completed nature visits record observations and use the
existing bounded mood benefit. No extra production or income is invented for
these visitor forms. Species benefits still require relevant physical work and
access. Uncertain source identities remain authored visitor labels.

The regional drawings now appear as travel-atlas illustrations in Reading Rooms.
They do not add a desert biome or change regional geography.

### Wildlife and planting verification

All 404 model/widget tests, static analysis, formatting, asset checks and storage
codec checks pass. Both 1,200-tick legacy habitat replays match the pre-edit
encoded state byte for byte. The release-browser checks pass in Survival and
Creative for construction, costs, history, observations, inspector labels,
reload and disconnection. One initial browser attempt timed out during world
preparation; the rerun after the full suite used a longer readiness allowance.
The shell runner later terminated after Creative construction passed, so its
remaining populated-scene checks ran separately against the same release.
[Evidence](evidence/round-03-habitats.json) records the verification and limits.
Conifer Groves also count as nearby timber for the existing forestry job; they
do not earn or generate resources without actual work.

## Resident work tools

The third batch integrates ten selected static work stances for the existing
plain resident body: hammer/carpenter, pick/mineral worker, spade/farmer,
broom/innkeeper, forked tool/poultry or livestock worker, vessel/pond or sanctuary
keeper, container/firehouse worker, short tool/smith, axe/forester and fishing
rod/fisher. Uncertain tool identities remain descriptive authored work equipment.

A stance appears only for an active, arrived, unsheltered plain-body resident
who is stationary at the connected approach of their assigned workplace and is
actually working toward that same destination. Other activities and body styles
keep their ordinary art. No resident gains or changes a job, body, name, trait,
palette or production rate because of a pose. Travel, response actions and sleep
retain their existing presentation.

The four existing palettes and both facing directions are baked into appended
rows of the existing culture atlas. All old atlas pixels, frame positions and
frame records remain unchanged. World rendering retains the existing batched
atlas draw; interiors use the same guarded work image for actual attendees.
Portraits remain ordinary identity portraits. All source crops remain 12×12.
These static drawings are not a source animation strip and do not add simulation
or save fields. The other 54 selected stances now serve as Music Hall theatrical stances.

### Work tool verification

All 409 tests, static analysis, formatting, source asset checks and nine storage
codec checks pass. The original atlas pixels and frame records are unchanged;
all new facing pairs match their mirrors. Both 1,200-tick authoritative legacy
replays remain byte-identical. The final normal release passes Survival and
Creative Chromium checks with an actual naturally assigned worker: native world
and room poses, identity/palette, unchanged paused saves, exact reload, and the
end of work. [Evidence](evidence/round-03-work-poses.json) records the corrected
accessibility/test-selector issue, commands, source coverage and limits.

## Craft stalls and fittings

The fourth batch uses all three selected awnings as native, single-cell Pottery,
Leather and Tool Stalls. Each costs 18 coins in Survival, builds free in Creative,
and provides one artisan job plus two covered visitor spaces. A present worker
is required before visitors can use the stall. Base productive income is 0.35
coin/second; actual productive time also feeds the existing regional Crafted
Wares counter, progress and stock cap through the ordinary production callback.
These values are initial content prices, not a claim of settled economy balance.

Pottery interiors show the selected urn and pot, leather interiors the stretched
hide casting, and tool interiors the knife and bucket. All fittings occupy
separate 12×12 floor cells. A physically working plain-body leatherworker can
use the selected short-blade stance; pottery and tool workers reuse already
integrated vessel and hand-tool stances. Other body styles keep ordinary art.

The stalls are local craft/leisure venues, not new regional freight endpoints.
They use generic Crafted Wares and existing income accounting. No clay, leather,
metal or water inventories, tanning timers, recipes or raw-input consumption are
claimed by this batch. Interior supplies are authored fittings, not stock meters.
No passive production comes from an empty or disconnected stall. Existing
resident identities, old source bindings and old world outcomes remain intact.

### Craft stall verification

All 416 tests, static analysis, formatting, source checks and nine storage checks
pass. Both 1,200-tick legacy habitat replays remain byte-identical. Release-browser
checks pass in Survival and Creative for construction, paid/free pricing,
Undo/Redo, actual artisans and Wares, the blade stance, all interiors, exact
reload and disconnection. [Evidence](evidence/round-03-craft-stalls.json) records
the staff-gating correction, fixture adjustment, commands, artifacts and limits.

## Civic landmarks

The fifth batch uses five selected drawings as authored civic buildings. Each is
an enterable native 12×12 exterior with four interior fittings on separate floor
cells and the existing live attendee projection.

| Landmark | Survival price | Visitor places | Shelter |
| --- | ---: | ---: | --- |
| Pyramidal Hall | 12 coins | 4 | Covered |
| Domed Pavilion | 9 coins | 4 | Covered |
| Terraced Shrine | 7 coins | 2 | Covered |
| Fortified Gate | 8 coins | 4 | Outdoor |
| Stone Retreat | 10 coins | 4 | Covered |

Creative construction is free. These venues have no jobs or productive income.
A completed physical six-second visit earns the existing civic fellowship:
+3 mood for 75 seconds, with the existing +2 researched-archive and +1 working-
steward support rules. Empty, inaccessible or merely constructed venues do not
grant the visit benefit. Existing visit counts survive relocation and history.

The names and roles are game castings of the selected silhouettes. Fortified
Gate is a civic gathering place, without new guard/defence mechanics. Stone
Retreat opens a quiet native-cell room, without new underground traversal.
Existing frontier generation, saved finds, rewards and restoration themes are
unchanged. The camp and regional-terrain drawings now furnish the Reading Room travel atlas.

### Civic landmark verification

All 427 tests, static analysis, formatting, source checks and nine storage checks
pass. Four authoritative before/after checkpoints match byte for byte, including
expanded worlds with existing finds and villages. Survival and Creative release-
browser checks pass for all five constructions, paid/free prices, history, real
fellowship, interiors, inspector, exact reload and disconnected visit counts.
[Evidence](evidence/round-03-civic-landmarks.json) records the corrected lazy-test
record and browser-harness issues, passing reruns, commands and limits.

## Market produce displays

Batch 6 adds eight selected provision drawings to the existing Market interior:
mushroom, carrot, apple, cherries, pumpkin, pear, cabbage and strawberry. Each
occupies one native 12×12 floor cell in the display row, separate from the seven
existing furnishings and all attendee cells. Their accessible labels identify
them as displays. These authored provisions are not stock meters, new recipes,
food inventories or new production/trade rewards. Resident identities, work,
prices and accounting remain unchanged.

All 428 tests, analysis, formatting, asset and storage checks pass. Both 1,200-
tick before/after outcomes are byte-identical. Survival and Creative release
browser checks cover all 29 shared-room labels, Escape, unchanged paused saves
and exact reload. [Evidence](evidence/round-03-market-produce.json) records the
commands, source preservation, screenshots and verification limits.

## Inn provisions

Eleven native Inn provision displays; no stock, recipe, production or trade changes.

Batch 7 retains existing furnishings and separate actor cells. Source/room tests,
analysis and Survival/Creative release-browser checks pass, including exact saves
and reload. [Evidence](evidence/round-03-inn-provisions.json) records scope and limits.

## Travel atlas illustrations

Six native Reading Room travel-atlas illustrations: desert, hills, plains, camp, tent and volcano. These are map illustrations, not new playable biomes or expedition mechanics.

Batch 8 retains existing furnishings and separate actor cells. Source/room tests,
analysis and Survival/Creative release-browser checks pass, including exact saves
and reload. [Evidence](evidence/round-03-travel-atlas.json) records scope and limits.

## Music Hall theatrical stances and completion

Batch 9 integrates the final 54 selected humanoid silhouettes as static stage
stances during actual Music Hall social visits. An identity/venue hash chooses
a stable silhouette, preserving palette and resident identity. Only the matching
plain body uses these drawings; other bodies retain their ordinary art. Moving,
sheltered, absent or disconnected actors do not use a stage stance. Leaving the
visit restores ordinary activity art. Portraits remain identity portraits.
Uncertain held objects have neutral stage labels; no combat or animation-order
mechanics are inferred. The existing actor atlas gains append-only rows.

All **146 Round 3 selections are integrated**, along with all 161 earlier picks.
All 435 tests, analysis, formatting, assets/storage and final Survival/Creative
release-browser checks pass. Both 1,200-tick before/after outcomes are byte-
identical. Tests cover all 54 reachable stances, four palettes, both mirrors and
actual visits with matched 300-tick continuation. Browser checks cover live
stance labels, identity, room return, exact reload and ordinary art after leaving.
Every old frame record and actor-atlas pixel is retained. The local release is
updated with Sudo disabled. [Completion evidence](evidence/round-03-complete.json)
records batch commits, commands, corrected test issues and limits. No deployment.
