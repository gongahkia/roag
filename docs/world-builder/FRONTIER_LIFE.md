# Connected frontiers and living houses

## Villages on the continuous local map

New village discoveries now contain physical houses, workplaces, shared spaces
and native-scale residents in the purchased parcel. Their local arrival points
support disconnected road networks; joining their lanes to the original town
allows ordinary work and social travel between both communities. **View village**
locates the actual street on the same map. Click any house to inspect its real
resident, use **Find resident** to locate them, and Escape or click again to return.
Meeting a connected village records contact without creating another regional town.

Eight irregular street families provide meandering lanes, crescent greens, forks,
courtyard loops, staggered lanes, offset crossroads, twin greens and crooked
ribbons. Seeded rotation, reflection, plot placement, four-to-six homes, housing
variants and stable exterior colours add variation. Placement favours clear land
and reserves foundations during new terrain generation. It leaves the original
town unchanged. Buildings, props and actors retain the existing native 12 × 12
cell scale; no village miniature is drawn over the houses.

Each village includes a Farm, Market, Workshop and Park. Its residents share the
owning town's simulation, treasury and ordinary work and social routines. There
is no separate grant or seeded community bank. Once local households have earned
at least 3 coins, a village can build one home per day on a reserved plot, up to
six homes. Survival pays the ordinary 5-coin construction cost; Creative is free.
Incidents, occupied plots, insufficient funds or conflicting construction history
postpone growth. Generated buildings and arrival points are preserved through
player Undo/Redo. Connecting roads keeps natural growth active; building or
relocating a structure within the village takes over future construction.

Previously saved regional villages retain their maps, residents and progress.
An unmet older marker can reveal a local village only in an untouched clearing;
existing buildings, roads and construction history are preserved. If there is no
safe footprint, the UI explains why the older marker cannot be converted. New
parcels still create local villages normally. Previously purchased land is not
regenerated or automatically backfilled.

`local_village.dart` owns the seeded footprints and strict version-1 local metadata.
`frontier.dart` stores these in optional version-2 frontier records on regional
schema 7; version-1 records and their regional village references remain readable.
`model.dart` stores optional local arrival roots and merges permanent community
construction through history. Residents continue to use the existing path and
job systems; there is no second village actor simulation.

Current slice on `codex/clickable-interiors`, requested on 22 November 2026.
These are initial balance values for playtesting. Villages remain bounded local
communities; independent factions, diplomacy and city planning are future work.

## Exploration follows local development

In discovery-based Survival regions, count usable connected housing, workplaces,
social/safety spaces, and connected upgraded road tiles. Ordinary dirt roads do
not count. Require at least three improvement types among housing, work, social
and safety; a Market alone does not count as a social space.

| Action | Local requirement | Coin cost |
| --- | --- | --- |
| First adjoining parcel | 8 improved tiles in this town | 40 |
| Each further parcel | 4 additional improved tiles | Previous price × 1.5, rounded up to whole coins |
| First regional scouting action | 12 improved tiles in the founding town | 10 |
| Each further known regional site | 4 additional improved tiles | 5 additional coins |

The existing Village development and distant-site trade requirements still
apply. Existing discovered sites, founded towns and purchased land stay open.
Legacy progression saves retain their earlier exploration rules and 2-coin
scouting price. Creative bypasses these progress and coin gates. All modes still
use physical roads for productive travel and reaching a frontier encounter.

## Discoveries on newly purchased land

Every newly generated surface parcel attempts to place ruins and a treasure
cache in separate clear, native-size cells alongside its physical village.
Positions derive from the terrain seed and parcel coordinates without consuming
gameplay RNG. Meadow, woodland, wetland and tundra use the same encounter system.

Reach ruins or treasure by road connected to the original arrival point, then
click the marker or open **Frontier finds**. Isolated village roads cannot bypass
this requirement. The list also locates discoveries hidden by later construction.
Markers do not draw over buildings, vegetation or unsuitable terrain; claimed
caches disappear. Real village houses replace the former world village icon.

- Ruins grant 4–9 coins and up to 2 Materials, subject to the 32-item storage cap.
- Caches grant 8–18 coins.
- Village contact requires a continuous road joining its lanes to the original
  town. Viewing houses and watching local work are available before contact.

Rewards are once-only, recorded separately from work income. Construction
Undo/Redo does not reset discoveries or issue their rewards again. The treasury
explanation reports coins earned from frontier finds.

## Houses and resident inspection

A house can be opened while its resident is elsewhere. Its live header shows the
actual activity and workplace, with current location and happiness below. A HUD
portrait identifies the resident. **Find resident** returns to the town and
locates the actual resident. An absent person is not duplicated inside the room.
Residents physically at home still occupy their own native-size interior cell.
Clicking the room/marker, Back or Escape retains the existing return flow.

Six muted house colours derive from the world seed and durable home ID. Exterior,
interior marker and interior walls share the house colour. Moving, loading,
changing the camera or resident activity does not reroll it. This is presentation
only: no new house fields, source-image edits or gameplay RNG draws.

## Seasonal choices

Pending seasonal offers require a choice. The Later button is removed, backdrop
and Escape dismissal are blocked, and a saved pending offer opens again after
reload/import. The three playing cards, icons, descriptions and coin celebration
remain. The empty discovery-history view can still return to building normally.

## Verification and follow-ups

The previous connected-frontier slice passed 327 Flutter tests and local browser
checks; its historical [verification record](evidence/frontier-life.json) describes
the earlier regional village pilot. The continuous-map slice passed all 339
model/widget tests, static analysis,
86-file formatting checks, the release build, source asset verification and all
nine storage codec checks. Both modes passed local Chromium checks at 1320 × 940
and 800 × 640, including two villages joined by roads on the same map and player
takeover/Undo retaining generated households. All eight
layout families and actual resident/house views were reviewed visually. The
[verification record](evidence/local-villages.json) includes commands, scope and
previews. These checks use disposable authored funded saves.

Repeat the current browser pass after building and serving locally:

```sh
# from apps/settlement; fixtures are disposable and explicitly funded
LOCAL_VILLAGE_OUT=/tmp/roag-local-villages flutter test tool/local_village_fixture.dart
# install/use tool/package.json's pinned Playwright; set NODE_PATH if needed
SETTLEMENT_URL=http://127.0.0.1:37612/roag/settlement/ node tool/local_village_browser.cjs
```

Continue with richer biome-specific encounters and community relationships after
a human pacing playtest. Independent governance, configurable interiors,
interior walking and broader scale navigation remain follow-ups.
