# Round 2 · selected gameplay content

The accepted shortlist contains 91 distinct sprites. Its original file remains
unchanged; the [implementation ledger](sprite-selections/round-02-plan.json)
records every selected source ID, rectangle and assigned slice. Treat all 91 as
the content plan, implemented in coherent slices with mode and visual checks.

| Slice | Selected sprites | Scope | Status |
| --- | ---: | --- | --- |
| 1 | 32 | Village crafts and furnished interiors | Complete |
| 2 | 28 | Wildlife, inhabitants and habitats | Complete |
| 3 | 19 | Civic buildings, ruins and discoveries | Complete |
| 4 | 12 | Coastlines and passenger ferries | Complete |

## First slice

The first slice adds a Weaver’s House and Carpenter’s Shop with real resident jobs and Crafted
Wares production. The selected round-roof hut and pointed-roof building serve as
full-size exteriors. Both reuse ordinary path access, prices, production accounting,
construction history and trade. Tools and fittings belong in the zoomed interior
or inspector, without miniature exterior overlays.

Native-cell interiors open for both craft buildings, the Inn, a Farm work shed
and Mineral Works. These read-only venue views project actual arrived workers
and visitors onto separate floor cells using their existing identities and
activities. They do not simulate interior walking. Home views retain resident
inspection and locate, with three stable furnishing layouts without
changing household capacity or creating extra residents. No interior walking or
editable furniture is introduced in this slice. Click again, marker/Back and
Escape return to the same camera and selected tool.

Weaver’s House costs 18 coins and supports one 0.35-coin/second job;
Carpenter’s Shop costs 16 coins and supports one 0.4-coin/second job. Both produce
the existing Crafted Wares through productive work with the ordinary stock cap
and condition, society and discovery modifiers. Weather still affects travel. Separate textiles/wood inventories and
input-consumption chains are deferred. Creative builds free. These prices are
initial playtest values, not a claim that economy balance is settled.

Tool art is used in workshop, Farm-shed and Mineral Works interiors or existing
inspectors. The cooking fire, pantry, baskets, tableware and sofa furnish the Inn;
cabinets, chairs, closet, candle, bookcase, double bed and sofa diversify homes.
A double bed remains cosmetic and does not add household members. Prop layouts
use the stable home ID and seed without consuming gameplay RNG or save fields.

All props and actors occupy separate 12 × 12 floor cells at common integer zoom.
The sofa’s three selected pieces are a full-cell assembly, not a smaller sprite
placed on another object. Keep only Survival and Creative and retain Sudo isolation.

The verification pass covers construction prices, path access, actual work and
wares, legacy saves, exact continuation, relocation and Undo/Redo, present and
absent actors, layout bounds, separate actor/prop cells, all selected source
bindings and narrow views. [Verification record](evidence/round-02-crafts.json).

## Remaining selected content

Slices 1–3 now integrate **79 of the 91** selected source sprites. The remaining
**12** are assigned to the coast/ferry slice. The original 70-sprite shortlist
remains fully bound. Civic sites, themed ruins, restoration and more varied new
village building choices are implemented; saved communities retain their lots.

Slice 4 combines the selected boat hull, anchor, cargo fittings, bridge variant
and shore joins with a real passenger-ferry pilot. Validate physical landing
access, carried residents, destination routes and interruptions; the current
fishing and freight systems remain the baseline.

## First slice verification

All 347 model/widget tests pass, including eight new craft/interior tests. Static
analysis, 88-file formatting, the normal Sudo-disabled browser release, all asset
crop checks and nine storage codec checks pass. Local Chromium checks pass in
Survival and Creative at 1320 × 940 and 800 × 640. They exercise paid/free craft
construction, Undo/Redo, real productive work and Wares, disconnection, occupied
and empty venues, exact reload, all three home layouts, live Inn visitors, the
Farm shed and Mineral Works. Visual review confirms common native cell scale.

The full suite took 5m37s. A temporary-files quota interrupted one fixture compile;
regenerating it with compiler scratch under `/var/tmp` passed. A running fixture
was corrected to start paused for exact cost comparisons. Browser attendance
checks compare actual paused activity rather than assuming workers remain at a
venue after their shift. Final mode checks pass with no page or HTTP asset errors.

Reproduce from `apps/settlement` after building and serving the release:

```sh
TMPDIR=/var/tmp/roag-round2-tools-tmp flutter test --no-pub tool/round2_crafts_fixture.dart
NODE_PATH=/path/to/playwright/node_modules node tool/round2_crafts_browser.cjs Survival Creative
```

The original shortlist is unchanged. Source art, the earlier 70 bindings, saved
regional villages and existing gameplay systems are retained. No README, public
deployment or commit was changed by this slice. Safari, Firefox and touch need
separate checks; the current rooms are read-only venue projections, not interior
walking or editable furnishings. Economy pacing still needs human playtesting.

## Slice 2 · living habitats

All 28 selected sprites are integrated as a connected habitat slice: nine animal
forms, eight authored inhabitant communities and eleven native plant sprites.
Shade and Palm Groves, Meadows, Reed Gardens and Dry Gardens each show
one full-size plant per plot. Duck Ponds produce Provisions through a real
keeper job and provide leisure. Hippo Sanctuaries need a substantial water
patch, with a real keeper and visits. Existing Pastures gain cattle and Coops
gain roosters. Warm meadow pollinators and beetles support nearby farms; grazing
plantings help livestock, wet gardens support snails, and groves shelter young
rabbits and hawks. Habitat benefits require actual connected land and relevant
working staff. No bonus comes from an inaccessible or merely assigned workplace.

Completed nature visits record species observations and a bounded temporary mood
benefit. Eight selected body silhouettes become Hearthlings, Mosslings, Glenfolk,
Reedkin, Claykin, Burrowfolk, Thistlefolk and Ironbound. These are authored game
identities, not publisher-confirmed species. Existing residents keep their saved
identities; only new arrivals are attracted by connected relevant facilities.
They use ordinary jobs, roads, houses, leisure, social visits and live interiors.

All creatures retain native 12 × 12 proportions. New land animals travel on real
path cells; ducks and hippos use real water cells and retreat out of view before returning.
Plants occupy their own native plot cells. Never draw miniature fauna or plant
fittings over a building sprite. The complete model/widget suite, strict optional-state decoding, saved identity
compatibility, history, exact continuation, full source coverage and both player
modes have passed the checks below.


### Habitat rules and boundaries

The five planting tools cost 2 coins for either grove and 1.5 coins for a Meadow,
Reed Garden or Dry Garden. Their eleven selected plant forms vary stably with
plot identity and seed, without consuming gameplay RNG. Relocation and Undo/Redo
retain that identity. Each plot has two nature-visit spaces. Plant sprites fill
one native source cell; variants are automatic rather than an editable planting
palette. Groves also count as standing woodland for existing forestry access.

A Duck Pond costs 8 coins, requires adjacent unbridged water, supports one keeper
and three visitors, and pays 0.16 coin/s plus existing Provisions while actually
worked. A Hippo Sanctuary costs 14 coins, requires three unbridged water cells
within two tiles, and supports one 0.1-coin/s keeper and four visitors. Both lose
service and their new fauna when disconnected or lacking their water source.
Creative builds free. These are initial playtest prices, not validated balance.

Connected plantings within three tiles modify actual staffed production: Meadow
grazing gives Pastures +10%; wet Reed Gardens give Duck Ponds +8%. Warm, clear
Meadows add +8% pollination to Farms, and nonwinter Meadows/Dry Gardens add +4%
compost. Wet Reed Gardens near Farms bring −5% snail pressure, removed by an
actually working sanctuary keeper within four tiles. Groves bring −3% rabbit
pressure unless two nearby trees and fair weather support hawks. The habitat
factor is bounded to 85–115% and combines with existing weather, society,
condition and staffed Apiary effects. No habitat factor comes from mere job
assignment or disconnected plantings. Existing pasture/coop work supplies their
new cattle/rooster activity; duck and hippo activity requires actual keeper work.

Completed six-second nature visits record observed new animal forms only when
physically visible. One visible form or two distinct nearby plant forms grants
+4 Nature visit mood for 75 seconds. The Calendar & forecast displays connected
planting plots, completed nature visits and distinct observations out of nine;
ordinary building inspection explains local ecology and current habitat output.
No new coins or trade inventory are granted by looking at an animal or opening
an inspector. These are bounded habitat effects and cosmetic excursions, not
independent breeding, feeding, hunting or animal-population simulations.

New home arrivals can be attracted to Hearthlings by a Carpenter, Mosslings by a
Meadow, Glenfolk by a Shade Grove, Reedkin by a viable Duck Pond, Claykin by a
Weaver, Burrowfolk by a Pasture, Thistlefolk by a Dry Garden and Ironbound by a
Forge or Mineral Works. Facilities need connected usable access; water/mineral
jobs also need their real source. Newcomers have existing trait-aware work and
leisure preferences, use real road travel and share the established social
systems. Attraction never rerolls existing residents.

### Habitat verification · 23 November 2026

All **357 model/widget tests** pass, including ten focused habitat tests. Analysis,
110-file formatting, all 177 ordinary source crops and 29 actor bodies × four
palettes, the full catalogue binding audit, nine storage codec checks and the
Sudo-disabled release build pass. All 28 source IDs map to loaded runtime art;
the accepted shortlist hashes are unchanged. The earlier 70 sprites remain bound.

Local Chromium checks pass in Survival and Creative at 1320 × 940 and 800 × 640:
seven real construction tools, water restrictions, exact paid/free prices,
Undo/Redo, reload, real keepers and Provisions, completed nature rewards, all
eight new inhabitants, actual occupied night-time homes, click/Escape return,
and road disconnection stopping work and visits. Screenshots were visually
reviewed for native scale, separate actor/prop cells and water-side creatures.
The authored funded test towns do not establish natural Survival pacing. Safari,
Firefox and touch remain untested. [Evidence and artifacts](evidence/round-02-habitats.json).

Reproduce with the existing release and localhost server:

```sh
flutter test --no-pub --concurrency=2 --reporter expanded
flutter test --no-pub tool/round2_habitats_fixture.dart
NODE_PATH=/path/to/playwright/node_modules node tool/round2_habitats_browser.cjs Survival Creative
```

Use a writable `TMPDIR` under `/var/tmp` if this host's `/tmp` quota is exhausted.
No README, public deployment or commit was changed by this slice. Subsequent slices cover **19 civic/discovery sprites** and **12 coast/ferry sprites**;
their completion is recorded below.


## Slice 3 · civic life and restored ruins

This slice integrates all 19 selected sources: Gabled Cottage and Courtyard
House exteriors; thirteen civic/heritage exteriors; and a bell, torch, ladder and
hatch used as separate native floor cells in civic interiors. Both new houses
cost 5 coins for one resident and retain normal colours, stable identities,
relocation, Undo/Redo, live home inspection and night-time occupancy. Ten civic
buildings open read-only interiors using actual arrived workers and visitors.
Ladders and hatches are furnishings in this slice; they do not add another floor.

| Civic site | Coins | Jobs | Visitor spaces | Weather |
| --- | ---: | ---: | ---: | --- |
| Forum | 12 | 0 | 6 | Covered |
| Archive | 16 | 1 | 3 | Covered |
| Chapel | 9 | 0 | 4 | Covered |
| Domed Sanctuary | 9 | 0 | 4 | Covered |
| Stepped Shrine | 7 | 0 | 2 | Covered |
| Tiered Shrine | 10 | 0 | 4 | Covered |
| Civic Palace | 22 | 1 | 6 | Covered |
| Citadel Hall | 18 | 0 | 8 | Covered |
| Ancient Column | 4 | 0 | 2 | Outdoor |
| Ceremonial Gate | 8 | 0 | 4 | Outdoor |
| Wayside Chapel | 5 | 0 | 2 | Covered |
| Star Chapel | 5 | 0 | 2 | Covered |
| Memorial Garden | 4 | 0 | 2 | Outdoor |

Survival can select **Scribes’ Charter** to unlock Archive construction and
**Civic Stewardship** to unlock Palaces through the existing mandatory seasonal
card offers. Stored pending offers retain their saved choices. All other new
sites are ordinary construction; Creative has immediate free access. These
prices are initial values requiring human economy playtesting.

An archivist earns 0.2 coin/s through actual work. Thirty productive seconds
establish research at that Archive. A Palace steward earns 0.15 coin/s. Both use
ordinary travel, work capacity, condition and staffing; visitors wait for real
staff. A completed six-second civic visit grants +3 fellowship mood for 75 seconds.
A researched usable Archive within six tiles adds +2, and an actually working
Palace steward within four tiles adds +1. Nearby support needs a continuous road
route between the sites, including when separate communities have independent
arrival roots. The bounded award is saved on the real resident. No research or
fellowship is awarded by construction, job assignment or opening a view.

The ordinary inspector displays actual research, completed site visits and
current support. Calendar & forecast reports connected civic sites, visits at
those standing sites and researched Archives. Existing community access and
weather-aware leisure selection include these venues. Source architecture is
used for authored civic roles; distinct religious or military subsystems are
outside this slice.

### Ruin discovery and restoration

New parcel ruins have four deterministic saved themes: Lost colonnade, Forgotten
ceremonial gate, Buried archive and Abandoned star chapel. Their full-cell markers
use selected column, gate, hatch and chapel sources. Old unthemed discoveries keep
their original marker, rewards and exploration behavior. New village generation
can mix both new home types and one of nine social/civic services into the eight
existing street families. Existing saved village lots remain as they are; later
ordinary growth can use the new home styles.

Exploration still requires a connected road and awards its existing coins and
two Materials once. The separate **Restore heritage site** action builds an
Ancient Column, Ceremonial Gate, Archive or Star Chapel at the clear site, charging
that building’s ordinary price in Survival and nothing in Creative. Buried Archive
restoration first needs actual research at a town-connected Archive and its
construction charter. Restoration rejects roads, trees and occupied cells until
the player clears them; it does not overwrite buildings or alter another plot.

Restoration uses normal construction history, so Undo refunds its construction
price and Redo restores the same building identity. The explored outcome stays
saved throughout; coins and Materials are not replayed. A restored Archive starts
with zero research and has a real new job. Its workers, visits, condition and
clickable interior follow the existing simulation. Ruin themes use optional
version-3 frontier metadata; version-1 and version-2 records remain readable.
Optional per-resident `heritage` fields validate the finite timer and 3–6 strength
without changing existing colony/region schema numbers. Old checkpoint output
omits these fields until a real completed visit awards them.


### Civic verification · 23 November 2026

All **370 model/widget tests** pass, including thirteen civic tests. Analysis,
114-file formatting, deterministic source exports, the catalogue binding audit,
nine storage codec checks and the normal Sudo-disabled release build pass. All
19 selected source IDs are bound to loaded runtime art; At this slice’s completion, Round 2 had 79/91 bound
sources and the original 70/70 remain bound. Both accepted shortlist files retain
their hashes.

Local Chromium checks pass in Survival and Creative at 1320 × 940 and 800 × 640.
They cover eight actual construction tools, a 76-coin Survival total versus free
Creative, new house types, Undo/Redo, exact reload, mandatory new charter cards,
real archivist/steward attendance, full-cell civic interiors, research and
fellowship inspection, night-time house attendance, narrow native rooms,
themed frontier markers, paid/free Archive restoration, preserved explored
outcomes through Undo/Redo, and road cuts stopping work and visits. The visual
review confirms common native scale, separate actor/prop cells and full-size
restored structures. [Evidence and screenshots](evidence/round-02-civic.json).

The expanded discovery pool changed the fixed seed used by one existing pending
offer test. Its fixture now uses seed 26 to retain the same biome/Commons choice
assertions; no assertion was removed. Visual fixtures use separate naturally
simulated paused shifts for archivists and stewards rather than assuming both
workers remain at work together. Inspector checks use the existing Alt-click
shortcut; normal building clicks continue to open interiors.

The fixtures are funded disposable towns, not Survival pacing playtests. Safari,
Firefox and touch were not checked. No README, public deployment or commit was
changed. Existing uncommitted work and the private player profile were retained.

```sh
flutter test --no-pub --concurrency=2 --reporter expanded
flutter test --no-pub tool/round2_civic_fixture.dart
NODE_PATH=/path/to/playwright/node_modules node tool/round2_civic_browser.cjs Survival Creative
```

Use the existing localhost release server and a writable `TMPDIR` under `/var/tmp`
on this host. The final **12 selected coastline and passenger-ferry sprites** are covered below.


## Slice 4 · coastlines and local passenger ferries

This slice uses all twelve accepted sources: six shoreline joins, an open-water
wave, the Ferry Landing exterior, passenger hull, anchor, barrel and crate.
Shore art is selected from actual terrain neighbours; open-water waves are stable
seeded variations. All exterior, actor and interior drawings keep the common
12×12 source cell. Props furnish separate deck/landing floor cells; passengers
are not miniatures on the hull.

Build two **Ferry Landings** beside connected, unbridged water, then use the new
**Ferries** control to pair them. Each costs 12 coins in Survival and includes a
local road approach when needed. Creative construction is free, and pairing has
no extra charge. A distant approach remains disconnected until paired; it does
not create a new settlement or independent resident-arrival point. Normal roads
can then grow from the connected approach into the same expanded town map.
These are initial prices, requiring human pacing playtests.

A real dockkeeper working at either landing runs departures. Boats board up to
two actual actors, sail a bounded water course, unload at the captured road
approach and reposition to collect passengers on the other side. Residents and
visitors retain their identities and resume ordinary work, visits and home
routines after arrival. Waiting or sailing itself awards no work/service.
Graph access represents a configured connection; it does not imply that a crew
or boat is immediately available. Decorative fauna stay on physical land paths.

The Ferries panel reports the real queue, manifest, completed passenger journeys
and voyages. Pause stops new departures; wind and snow also hold departures.
Click the native hull or **View ferry deck** for its actual passengers on separate
floor cells with full-size furnishings. Click again or Escape returns to town;
the landing itself opens a read-only worker room. Resident whereabouts follows
the real boat while aboard. Existing regional cargo and fishing remain separate.

An obstacle added farther along a voyage makes the boat wait. Construction,
Undo and Redo reject a bridge beneath its occupied water cells. Removing a
landing/road stops new departures without relocating an active boat. If its
arrival road is removed, passengers remain aboard. **Return to departure landing**
reverses continuously along the travelled course, pauses departures, and awards
no successful deliveries. The player must restore physical access when a course
or both landing roads are blocked. Empty moored connections can be removed.
There is no ship collision simulation or automatic teleport rescue.

Limits are eight connections, two passengers per boat and 128 water steps per
course. Optional version-1 ferry/manifest fields retain the existing save schema;
legacy saves omit them. Mid-voyage checkpoints preserve real actors, progress,
destination, returns and counts. Decoding rejects malformed geometry, capacity,
progress or manifest ownership. Ordinary landing construction remains in paid/free
Undo/Redo history; connection controls are explicitly saved management actions.

### Ferry verification · 23 November 2026

All **388 model/widget tests** pass, including eighteen ferry tests. After the
final shoreline-colour and deck-status polish, all **27 focused ferry/interior/
existing-coast regression tests** pass. Static analysis, 119-file formatting,
208 deterministic ordinary source crops, 29 actor bodies × four palettes, the
full catalogue binding audit, nine storage codec checks and the Sudo-disabled
release build pass. Round 2 is now **91/91 integrated**, and the original **70/70**
remain bound. Both accepted shortlists and all six README hashes are unchanged.

Local Chromium construction checks pass in both modes: two real landings cost
24 coins in Survival versus free Creative; the remote apron, Undo/Redo, pairing,
pause/resume, landing room and exact reload work. Both modes were rechecked on
the polished release for the actual two-person manifest, native occupied deck,
boat picking, click/Escape return, narrow 800×640 view, in-flight reload, physical
return/unload without delivery credit, actual remote work and all coastal joins
and waves. The wide view is 1320×940. Browser and asset error lists are empty.

Visual review corrected a plains gallery that exercised river art instead of
ocean art; the final fixture asserts a coastal renderer and valid regional
round-trip. Shore pixels now share the open-water colour, removing square colour
halos. Harness readiness now waits for the loaded canvas, and its Farm title
uses the actual work-shed label. These earlier harness failures were corrected.
The final post-polish browser run skips unchanged construction checks, whose
full two-mode results are retained separately.

The authored funded fixtures do not establish natural Survival pacing. Safari,
Firefox and touch remain untested. No README, public deployment or commit was
changed; existing work and the private player profile were preserved.
[Evidence and reviewed screenshots](evidence/round-02-ferries.json).

```sh
flutter test --no-pub --concurrency=2 --reporter expanded
flutter test --no-pub tool/round2_ferries_fixture.dart
NODE_PATH=/path/to/playwright/node_modules node tool/round2_ferries_browser.cjs Survival Creative
```

Use the existing localhost release server and a writable `TMPDIR` under `/var/tmp`
on this host. All four accepted Round 2 slices are complete. Editable furniture,
interior walking, independent animal populations and natural pacing/balance
playtests remain follow-ups; no additional sprite batch has been selected.
