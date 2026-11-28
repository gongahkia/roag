# Goal 12 · Seasonal Discoveries and a deeper fantasy society

**Implemented, tested and publicly verified on 22 November 2026 (Singapore time).** Goal 13 has not started. Human preference testing remains distinct from automated acceptance.

**Current availability:** the owner subsequently requested removal of the public
deployment on 22 November 2026. The Pages site is removed, its URL returns HTTP
404, and the combined Settlement build/deploy workflow is disabled. Local play
remains available. Future publication requires a new explicit request.
[Withdrawal record](evidence/goal-12/unpublished.json). The publication results
below describe the verified release before withdrawal.

## Launch and modes

This section records Goal 12's original controls. Current versions offer
Survival and Creative in New World. [Current gameplay plan](GAMEPLAY_EXPANSION.md).

With Flutter 3.50.0 / Dart 3.14.x, from the repository root:

```sh
make settlement FLUTTER_BIN=/var/tmp/roag-goal09-tools/sdk/flutter/bin/flutter
# local, disposable Sudo controls are an explicit development build:
SETTLEMENT_SUDO=true make settlement FLUTTER_BIN=/var/tmp/roag-goal09-tools/sdk/flutter/bin/flutter
# serve the last packaged release without rebuilding:
make settlement-serve
```

The server prints its localhost URL and chooses an available port. The
[former public address](https://gabrielongzm.com/roag/settlement/) is now unpublished.
Historical hosted verification and artifact hashes are retained below.

New worlds default to **Seasonal Discoveries**, with all pre-existing construction tools available. The new progression selector also offers **Free Build**, which provides free construction and all discoverable buildings, peoples and expansion environments. Existing saves keep **legacy** progression until the player explicitly enables discoveries. Its first offer then waits three days; historical second-town/network milestones do not queue rewards. Progression is regional and persists, with no account-wide requirements. The old `free` scenario ID remains compatible; its display name is now Open Settlement, separating optional scenario objectives from progression.

Normal controls remain construction, roads, inspection, relocation, Undo/Redo and regional planning. **Discoveries** and **Community** are compact buttons in the existing sidebar. There are no individual labour orders or additional permanent resource bars. A newly earned discovery opens its card choices once the current interaction is clear. The simulation pauses while the offer is open. Deferred offers can be reopened from **Discoveries** and keep their original choices on reload.

## Baseline and preservation

Started on clean `feat/settlement-debug`, HEAD `8c1fec3f`. All **248 baseline Flutter tests passed**. The independent catalogue suite reproduced **47 passes and one tracked-media ownership failure**. It remains a Goal 13 catalogue matter; neither its assertion nor the canonical catalogue has been changed.

Finalisation resumed from clean `15be2d55` on the same branch, retaining its implemented Goal 12 work, fixtures and verification records. Remaining harness corrections and release evidence are on `codex/settlement-goal-12-finalize`.

[Initial fingerprints](evidence/goal-12/preservation-initial.json) cover all six README files, 238 Lua files, 755 original artwork/catalogue files, 86 pre-existing app PNGs and four Lua storage files. No README may be created or modified, even temporarily. Browser work uses disposable contexts and generated or checked-in fixtures, never a private player profile.

## Discovery catalogue

Every entry has stable ID `discovery-<enum-name>-v1`. Each is a permanent, once-only regional selection. Selected IDs form a set; choosing does not grant currency. Offers, milestones and a separate Park–Miller RNG state persist before presentation. Inspection, reopening, cancellation and animation consume no discovery RNG.

Opening pending choices first checkpoints the exact regional offer. If storage
fails, the existing save-failure notice appears and the choice dialog stays closed;
the prior save and pending selection remain intact for retry/export. Sudo instead
inspects its intentionally disposable in-memory copy. This adds no choice RNG draw.

| Enum name | Discovery | Actual effect |
|---|---|---|
| commons | Shared Hearths | Unlock Commons, with 12 covered social places and real service use. |
| mineralWorks | Stonecraft | Unlock 2-worker Mineral Works beside cavern rock; actual work produces regional Materials. |
| mushroomFarm | Cavern Cultivation | Unlock 2-worker underground Mushroom Farms; actual work produces Provisions without surface seasons. |
| causeway | All-weather Causeways | Unlock raised roads with travel cost 1 regardless of wet ground/weather; flood closures exempt them. Connected Causeways at both towns' entrance approaches also remove snow closure of their regional passes. |
| lanternRoad | Lamplit Galleries | Unlock cavern roads at travel cost 1/1.35; they support loose-stone passages and repel nearby bats through actual spatial contact. |
| stonefolk | Stonefolk Delegation | New cottages may welcome a distinct Stonefolk community; preference for mineral work and increased cavern arrival eligibility. |
| rootkin | Rootkin Welcome | New cottages may welcome a distinct Rootkin community; preference for forestry, Parks and Deep Forest arrivals. |
| tundra | Northern Lights | Append and reveal a connected Tundra expedition site. |
| deepForest | Old-growth Trails | Append and reveal a connected Deep Forest expedition site. |
| caverns | Beneath the Hearth | Append and reveal a connected Underground Caverns site through a blockable shaft. |
| harvest | Seed Keepers | +15% actual surface Farm income and regional production. |
| craft | Artisan Exchange | +15% actual Workshop income and regional production. |
| routes | Wayfarer Agreements | Open regional links take 20% less time; actual Market collection and unloading remain necessary. |
| preparedness | Mutual Readiness | Incoming building damage ×0.8, with a persisted fractional remainder and actual loss recorded in incidents. |
| hospitality | Open Doors | Ordinary eligible visitor cooldown ×0.8; genuine arrival and service still required. |
| stewardship | Common Stewardship | Up to +6 to the relations target, proportional to actual shared service access. |

Core construction never depends on drafting. Mineral Works, fungal cultivation and Lantern Roads become eligible after a cavern opportunity is known. Surface Workshops, Markets, cottages, protective buildings, landscaping and ordinary roads remain available, including underground where terrain permits. No food-survival requirement is introduced.

The first offer arrives at Village recognition or three 150-second days, whichever comes first in a fresh discovery run. Later offers wait two six-day seasons after a choice. Founding a second town and completing Trade Network can grant additional offers. There is at most **one pending offer**, never an accumulated fast-forward backlog. A deferred choice retains its exact options. Sampling removes each chosen option from the eligible pool, giving three distinct entries when possible and fewer when fewer remain. Exhaustion grants nothing and creates no repeated rewards.

Production bonuses are separate, once-only 15% channels for Farm and Workshop work. Each workplace receives at most one such bonus; societal stability is separately capped at 0.95–1.05, so the combined maximum is 1.2075 before existing climate/condition factors. Grants, trade escrow, delivered payments and construction refunds receive no discovery production multiplier. Trade still transfers existing coins.

## Population and community architecture

Existing residents retain their IDs, homes, names, appearances, traits, promises, work, concrete movement and histories. No population is deleted or replaced with anonymous counters. Visitors and wildlife remain temporary actors, excluded from population, labour and workplace accounting.

`Society` performs one bounded pass every **five simulation seconds**, grouping existing residents by `PeopleKind`. Housing, labour, employed workers and productive workers derive from existing home usability, arrival, road access, work source, actual workplace position, activity and capacity. The pass performs no per-person route search. Existing shared reverse navigation fields and planning budgets remain authoritative for actual activity.

This is incremental aggregate processing, not a lower-fidelity background economy: every founded town still runs the same fixed 50 ms Colony model. Community concern calculations are shared; jobs, income and incident participation still require concrete actors. No visual representative earns income or consumes a second capacity slot. Timing measurements remain outside saves. Community confidence is retained even when that community temporarily has zero current residents.

### Concern rules

Let H be usable connected housing share, J reachable employed / available labour, V available connected social capacity / population capped at 1, and U the share completing actual social activity within one day. Shared service access A = clamp(0.65 U + 0.35 V H, 0, 1). Group service access uses its own housing and actual participation with the same shared capacity term.

Growth pressure decays ×0.98 each pass and receives positive population change / max(4, population), capped at 1. It is a temporary service-pressure contribution, not a survival resource.

- Satisfaction target: clamp(20 + 30H + 20J + 20A + bounded regional benefit − 0.1 anxiety − 5 growth pressure, 10, 95). Each pass moves 5/600 toward the target. Community confidence uses its own housing, work and service shares.
- Anxiety target: clamp(5 + 28(1−H) + min(30, 5 × damaged buildings) + min(25, recent serious-incident memory) + 28 during active destructive danger + 10 growth pressure − bounded actual protective/shelter provision, 0, 90). Recent damaging incidents contribute up to 14 each, fading over three days. Each pass moves 5/90 toward the target.
- Relations target: clamp(45 + 30A + 10H − 25 service/employment disparity − 10 growth pressure + stewardship × A, 15, 95). Disparity is the range of actual group service/employment access, not a species penalty. Each pass moves 5/900 toward the target.
- Labour is a count of actual arrived residents with usable connected homes; employed and productive counts are subsets. It is never a spendable parallel resource.

Societal productive stability is capped at ±5% and applies only to real work in discovery progression. It combines bounded satisfaction, anxiety and relations contributions. Confidence/anxiety also modestly affect actual visitor eligibility timing (0.9–1.15 before the discovery interval bonus). Relations modestly change the existing gathering probability (−0.05 to +0.10); a gathering still needs recent real work/leisure, reachable capacity, invitations and actual attendance.

Happiness retains its existing momentary work/leisure/incident contributions. High money does not directly increase satisfaction. Community inspection explains actual shortages; contextual speech uses the same computed concerns. Repair, roads, services, work and preparedness allow gradual recovery. Legacy progression preserves existing work output, while still exposing aggregate diagnostics and concerns.

## New environments and connections

The original eight terrain generation branches and all loaded concrete terrain are retained. New environments use terrain generation **5**; regional geography remains concrete version 1 with deterministic additive expansion sites `site-10` through `site-12`. Unlocking never overwrites or reassigns `site-00` through `site-09` or their original links. Terrain seeds use the existing bounded site seed formula independently of the discovery RNG.

- **Tundra:** frosty ground, a coherent wet/rock northern shelf, sparse vegetation and increased snow weights, including winter +60 snow weight. Farms cannot occupy the northern shelf; sheltered southern Farms remain viable. Surface farming has a modest 0.85 environment factor inside existing climate caps. Stone/Causeway roads and covered services matter; there is no personal temperature or starvation scheduler.
- **Deep Forest:** 82% ranked eligible woodland with a protected opening and winding clearable trail. Standing woodland supplies the existing real forestry catchment. Broad Clear strokes prepare a district; small seasonal marks do not require repeated individual removal. Rain is more likely.
- **Underground Caverns:** four seeded chambers linked by narrow, connected passages through impassable rock. Floors support real buildings and roads; mineral work needs adjacent rock. The distinct slate/wall-edge rendering, fungus compositions and lamplit roads use existing pixel style. Surface rain/snow do not fall inside. Mushroom Farms are season-independent; Workshops and regional trade remain viable alternatives.

A shaft link persists both anchors at zero-based **(1,15)** (display (2,16)), with a base traversal cost of **35 regional seconds**. Removing either approach road closes that connection. Freight actors walk to/from the persisted shaft entrance before/after regional travel; blocked approaches stop travel. New underground residents and ordinary visitors require an open discovered surface connection. A new cavern capital has actual surface links rather than ordinary untyped roads to surface sites. Founding a cavern requires its shaft approach to be accessible. Switching camera/town is navigation, not resident transport.

Older imported maps may have heights from 12 to 60. Their original terrain and
arrival remain untouched. Causeways use that actual arrival row; cavern expansion
from a nonstandard-height capital attaches to the standard surface site `site-01`,
which is revealed with the expedition, keeping both persisted shaft anchors valid.
A 40×26 legacy fixture verifies preserved terrain, founding, weather connectivity
and exact reload. Standard capital/world seeds and original sites remain unchanged.

No excavation, 3D physics, additional household inventory or independent time layer is introduced.

Causeways have a regional role distinct from existing Stone Roads: if both ends
of a pass are snowbound, a connected Causeway immediately east of each town's actual entrance
(zero-based (1,15), displayed (2,16) on standard 40×30 maps) suppresses that snow closure. Both founded
towns must supply real arrival-connected roads; one side or disconnected pavement
does not qualify. Brigands, blocked Markets and other independent closures still
apply. Local Causeways cost three coins and travel at ordinary dry-path speed,
versus two-coin Stone's 18% speed improvement. Their additional value is reliable
winter regional access, not a duplicate local road bonus.

## Verified artwork and ecology

Source: unchanged `assets/urizen/urizen_onebit_tileset__v2d0.png`. Actual crops were visually inspected at integer enlargement against the Goal 08 review and author-match metadata. Stonefolk and Rootkin are explicit game casting of distinct drawings, not claims about publisher species names. Existing source files, original catalogue entries, human assignments and old atlases remain intact. A new ecology atlas appends new bodies after all original human, visitor and rabbit positions.

| Runtime use | Verified ID | Source rectangle [x,y,w,h] |
|---|---|---|
| Stonefolk | `urizen-onebit-r13-c104` | [1353,170,12,12] |
| Rootkin | `urizen-onebit-r27-c104` | [1353,352,12,12] |
| Grove cat | `urizen-onebit-r14-c001` | [14,183,12,12] |
| Cavern bats | `urizen-onebit-r14-c008` | [105,183,12,12] |
| Fungal cultivation / cavern flora | `urizen-onebit-r10-c002` | [27,131,12,12] |

The exporter verifies **54 source crops and 13 actor bodies × four palettes**, including distinct keyed masks. Commons, Mineral Works, shaft markers and Lantern Roads are restrained compositions of already verified Hall, workshop, rock, gate, torch and route art. No source animation sequence is claimed; movement remains procedural over static silhouettes.

New arrivals alone can adopt unlocked peoples. Existing residents never reroll. Stonefolk receive a larger eligible arrival share underground and favour mineral work; Rootkin favour forestry and green spaces, with greater eligible Deep Forest arrivals. Preferences do not increase capacity or inherently improve work rates. No inherent inter-species hostility is encoded.

## Development and recoverable situations

One existing incident director owns all encounters, with at most one active incident per settlement. It retains warning, consent, participant travel, history and cooldown rules. Establishment, Growing Settlement, Regional Development and Mature Civilisation derive from actual population, productive income, accessible infrastructure and reliable trade partners. Calendar age alone does not promote an empty town. Mature, exposed regions gain bounded brigand weighting; eight selected discoveries can modestly increase that exposure. Severe anxiety and unfinished serious damage defer further danger.

Establishment lasts while population is below six or actual work income is below three coins. Regional Development needs twelve people and either a reliable trade partner or twelve workplaces/services. Mature Civilisation needs twenty-four people, 150 coins of actual work and either two reliable partners or eighty-five people. Other established towns are Growing Settlements. The director checks every thirty simulated seconds during work hours, subject to the existing grace/cooldown, ongoing gatherings, unusable buildings, six damaged structures and anxiety of sixty. These are opportunity gates, not a guaranteed incident on each check.

| Encounter | Eligibility and visible development | Response and bounded outcome |
|---|---|---|
| Cold front | Tundra, actual snow/winter, accessible Farm/Market, developed population for scheduling; six-second warning then marked district roads | Ordinary approaches close for 45 seconds; Stone/Causeway stays open. Vulnerable structure takes at most 8 damage; Refuges provide real shelter. Roads reopen, repair removes residual damage. |
| Loose cavern stone | Cavern Mineral Works, real approach and development; warning and marked passage | Ordinary approach closes for 45 seconds; Stone, Causeway or Lantern supports it. At most 8 damage, no permanent destruction; alternative roads and repairs restore work. |
| Cavern bats | Cavern resource workplace; real bat actor follows legal roads | Damage begins only after physical arrival, at most 8. A real trained guard or nearby Lantern Road drives it away. No tactical orders. |
| Grove cat | Deep Forest/Woodlands Park with genuine nearby woodland | Peaceful actor travels, rests and leaves. Only actual co-located social participants can receive a temporary visitor benefit. No worker, population, income or damage is created. |

Peaceful rejects the new destructive kinds. Free Build remains relaxing. Existing fire, flood, rabbit, brigands and caravan encounters remain. All outcomes record actual loss, including fractional readiness mitigation; reload and repeated callbacks cannot repeat damage/rewards already applied.

## Save, Undo and Sudo boundaries

The additive `discoveries` version-1 section extends regional schema 7; optional `society`, visitor entrance and mitigation fields extend existing Colony checkpoints. Concrete geography, terrain, residents, currencies, incidents, shipment ownership/escrow and clocks remain authoritative. Missing discovery state selects legacy progression and schedules no retrospective offers. Existing saves receive a one-time `before-discoveries-v1` backup of their **exact stored bytes**, including packed regions; backup failure pauses autosave.

Construction Undo/Redo still owns authored layout/repair edits. It never rewinds regional discoveries, founding, time, legitimate work, community experience, incidents, delivered payments or another town. Existing repair-use/damage-revision protections remain.

Sudo requires `SETTLEMENT_SUDO=true` at build time. The production build omits its entry and controls. Local Sudo retains its disposable deep-copy isolation, frozen original region and suppressed experimental autosave. Added controls advance one exact simulated day through normal ticks, inspect concerns/labour/discoveries, prepare explicit deterministic offer fixtures, select through the same regional transaction and trigger eligible new incidents. No arbitrary state-replacement API is added. Fixture IDs and grants are labelled in history.

## Automated verification

The final local suite passes **281 Flutter tests**: the 248-test starting suite,
32 discovery/society/biome/incident tests and one additional regional-inspection
regression. [Full log](evidence/goal-12/full-tests.log). Formatting checks 62 files
without changes; analysis reports no issues. The self-contained production build
passes with Sudo disabled. [Analysis](evidence/goal-12/analyze.log),
[format](evidence/goal-12/format.log), [storage](evidence/goal-12/storage-codec.log),
[asset validation](evidence/goal-12/assets.log).

Coverage includes seeded distinct offers, stable deferral/reload, eligibility,
exhaustion, no duplicate grants, Free Build and legacy access, actual production,
bounded modifiers, concern recovery/fairness, real labour/capacity, identity
preservation, frame-rate equivalence, physical route/shaft blocking, payment
conservation, active incidents and exact checkpoint continuation. The new biome
sweep tests **600 seeds each / 1,800 total**, including every cavern floor's
connectivity and viable protected starts. Existing terrain sweeps remain in place.

Nine JavaScript codec checks pass, including exact packed-byte discovery backup,
idempotence and quota failure preserving the previous save. Asset validation
checks 54 crops and thirteen actor bodies in four palettes. Original Lua bindings,
classic preservation and the original audit inventory also pass. The catalogue
suite remains **47 passes / one known media-ownership failure**; its unchanged
allow-list does not classify existing derived settlement/evidence images.
[Catalogue result](evidence/goal-12/catalog-tests.log). Goal 13 owns reconciliation.

A native 110% browser test exposed an existing read-side write: regional project
conditions called the default-creating `session.condition` getter. The narrow
correction reads `status(id)?.health ?? 100` for health predicates. Its regression
first failed exact paused checkpoint equality and now passes along with all five
existing project tests, including actual damage affecting eligibility. The full
281-test suite includes it. [Cause and result](evidence/goal-12/project-inspection-regression.json),
[focused log](evidence/goal-12/project-inspection-tests.log). Assertions were retained.

One later full-suite run stalled after 171 tests while a web build was running and
was interrupted; it was not counted as passing. The isolated four-worker rerun
passed, and the final Causeway-inclusive suite passes all 281 tests. Formatting
and analysis were also rerun after the final source changes.

Earlier development failures are resolved: the explicit Goal 10 flood RNG ticket
was corrected from 5 to 4 after director weighting changed, while all original
flood/warning/consent/cooldown assertions remain. A browser harness initially missed
a short cat visit by observing autosaves at 16×; it now observes the active phase
at 1× before fast-forwarding recovery. This changes observation, not simulation.

## Real browser journeys and recording

A recorded **paid Standard seed-5 run** creates its world and buildings using
ordinary Playwright mouse, wheel, keyboard and file controls. It receives and
defers the natural first three-choice offer, reloads it unchanged, chooses and
builds Commons, expands employment after actual labour pressure, founds a second
town and establishes paid freight. Later normal choices reveal Tundra, Caverns
and Deep Forest, attract Stonefolk, improve surface harvests and unlock mineral
and fungal work. It reaches five founded towns with completed deliveries and
real underground Materials production, diagnoses a naturally scheduled damaging
incident, repairs/builds protection, gains service-driven confidence, reloads and
continues construction/Undo/Redo. No developer grants, Free Build or forced events
are used in this journey. [Sixteen checks and timeline](evidence/goal-12/normal-journey.json).

Separate explicit-fixture browser journeys test every new encounter's warning,
active actor/closure, bounded outcome, Community inspection, repair and exact
reload; actual file export/import; all three exotic scenes; shaft-road removal
and Undo; pending choice persistence; and legacy single-town migration without
retroactive rewards. [Browser checks](evidence/goal-12/browser-edges.json). These use
the paid natural export and labelled authored warning/population fixtures, not a
private player's saves. No page errors or failed assets were observed. Final
rebuilt-release native checks and public verification passed, as recorded below.

Sudo's browser journey enters/exits through real UI, steps one exact day across
all copied towns, prepares a labelled deterministic draft, selects through the
normal UI, starts real cavern bats and confirms normal bytes are unchanged.
Exit, reload and stale API handles preserve the original. [Results](evidence/goal-12/sudo-results.json).
A Sudo retry initially encountered a stopped local HTTP server and could not load;
restarting it produced the passing final result. The production journey asserts that neither the Sudo menu entry nor active debug
API exists. Local compile-time Sudo is a separate build, not a public capability.

[Actual-game recording](evidence/goal-12/goal12-playthrough.mp4) is 148 seconds of
selected, original-speed rendered intervals. It shows early building, an offer
and Commons, labour pressure and a new Farm, regional trade, Tundra, incident
anxiety and protective construction, Caverns, Deep Forest, mineral work, real
cavern bats and recovery, then continuing development. The bat segment uses an
explicit warning fixture; other segments are the paid natural run. No synthetic
frames or retiming are used. [Cuts, source hashes and fixture provenance](evidence/goal-12/recording-cuts.json).
The long natural journey precedes the navigation optimisation; exact replay
comparisons establish its retained model outcomes. Later fixture views exercise
the subsequent release. This is automated functional play, not human preference testing.

Final browser checks also exercise a paid Causeway at each entrance in an explicit
snow fixture: the regional pass reopens and a real freight delivery completes.
Stone Roads retain their old snow-closure behaviour; one Causeway alone is not
enough. A focused model test verifies route removal/reopening, exact save/load and
physical Undo without rewinding the discovery.

Representative images: [discovery choices](evidence/goal-12/three-discovery-choices.png),
[Community inspection](evidence/goal-12/mixed-community-inspection.png),
[Tundra](evidence/goal-12/tundra-final-build.png),
[Deep Forest](evidence/goal-12/deep-forest-final-build.png),
[Underground](evidence/goal-12/underground-final-build.png),
[new peoples](evidence/goal-12/new-peoples-in-cavern.png),
[grove cat](evidence/goal-12/groveCat-active.png),
[cavern bats](evidence/goal-12/caveBats-active.png),
[obstructed passage](evidence/goal-12/caveObstruction-active.png),
[regional growth](evidence/goal-12/five-town-fantasy-region.png).

## Long-run simulation and performance

Five reproducible policies each run **four simulated years / 96 days / 14,400
seconds** with full fixed model ticks: prosperous Peaceful, mixed communities,
exploration, exposed four-biome trade and a five-town 761-resident Peaceful stress
region. The first three start from the naturally reached, paid first discovery;
the latter two are explicitly authored development/stress fixtures. Construction
policies pay ordinary costs, repair actual damage, add services/protection and
choose only offered discoveries. Incidents otherwise use the ordinary scheduler.

Every simulated day checks work/trade money conservation; six-day checkpoints
check exact save/load, clocks, identities, finite concern bounds, real labour and
bounded planning/history/shipment queues. There are **96 conservation checks per
case**. All five runs complete. Ordinary policies reach nine discoveries and the
exposed case exhausts all sixteen, without duplicate choices or pending queues.
The large fixture leaves its single offer deferred while all 761 identities remain
stable. [Settings, checkpoints and timings](evidence/goal-12/long-run-results.json).

Treasury growth remains earned work plus existing bounded grants and legitimate
visitor rewards, with conserved trade payments. There is no compound discovery
income or repeated event reward. This retains the original no-maintenance economy;
the long run does not establish that every strategy is equally enjoyable or balanced.
VM-only throughput ranges from about 594–1,206 simulated seconds/wall second in
the smaller runs to **27.95** in the 761-person case. These exclude rendering and
are not evidence of sustained browser 20×.

CPU sampling identified repeated physical access lookup and reverse-field churn.
The implementation caches access by immutable landscape/closure state and uses a
bounded 96-entry LRU field cache. At 500 residents the same replay needs **2,632
fields instead of 11,101**, with identical route-query counts. Measured mean tick
cost is 742 µs versus 2,069 µs in that run; shared-host timings are illustrative,
while field counts and exact checkpoints are deterministic evidence. Ten fixtures
run 200 simulated seconds each and produce byte-identical final checkpoints before
and after this optimisation, including active exotic incidents and 761 residents.
[Equivalence](evidence/goal-12/replay-equivalence.json),
[before](evidence/goal-12/replay-before.json),
[after](evidence/goal-12/replay-after.json),
[CPU samples before](evidence/goal-12/cpu-profile-before.json) and
[after](evidence/goal-12/cpu-profile-after.json).

Measured on the shared Arch Linux host, Chromium 155 / SwiftShader at 1024×640.
The 85/250/500-person fixtures have every resident arrived before sampling. Browser
sampling is ten wall seconds at 1×; these internal intervals are not physical input
or display latency. No other owned build or browser ran during sampling.

| Configuration | VM tick p95 (ms) | Concern pass p95 (ms) | Browser frame mean / p95 (ms) | Browser model p95 (ms) |
|---|---:|---:|---:|---:|
| society-scale-4 | 0.286 | 0.507 | 25.1 / 50.0 | 0.400 |
| society-developed-85 | 0.551 | 0.414 | 28.5 / 50.0 | 1.600 |
| society-developed-250 | 1.130 | 0.483 | 33.8 / 66.6 | 3.199 |
| society-developed-500 | 2.439 | 0.720 | 41.2 / 66.7 | 4.700 |
| four-biome-trade | 0.289 | 0.120 | 39.9 / 100.0 | 1.900 |
| society-region-761 | 1.898 | 0.298 | 72.0 / 150.0 | 11.500 |

The 761-person region advances 6.2 simulated seconds in the ten-second 1× browser
window, so this software-rendered large-world case remains slow. Switching to
another town is observed at about 1.01 seconds, including driver/serialization
overhead. VM full checkpoint encoding/decoding average 67.4/106.5 ms at roughly
1.20 MB; browser storage packing/unpacking measures 36.5/49.9 ms, and a usable reload
takes about 3.06 seconds. These measure different boundaries, not interchangeable
save/load claims. [VM timings](evidence/goal-12/performance-vm.json),
[browser distributions and protocol](evidence/goal-12/performance-browser.json).

The browser timing build predates the later discovery checkpoint guard and
Causeway pass capability. Those changes do not alter the sampled steady-state
interactions or Spring fixtures; the file records the exact measured bundle hash.
Rendered 20× was measured separately on local Sudo, including diagnostics and
snapshot overhead. The preserved pre-Goal-12 Sudo bundle and current build both
load the **same 755-person / four-town fixture**, checked by SHA-256: achieved
speeds are **4.25× before and 4.81× after**, about 13% higher in this single sample.
That is not a sustained-20× result or a universal performance claim. Current
opening/developed cases achieve **12.98× at four people**, **10.35× at 85** and
**5.67× at 761 / five towns**, despite requesting 20×. Every copied town clock
agrees, and normal save bytes are unchanged after measurement and Exit.
[Matched-save protocol](evidence/goal-12/fastforward-protocol.json),
[baseline](evidence/goal-12/fastforward-baseline-755.json),
[current 755](evidence/goal-12/fastforward-current-755.json),
[current populations](evidence/goal-12/fastforward-current.json).

These timing builds predate the last compatibility hardening for nonstandard map
heights. That boundary fix does not change their 40×30 fixture geometry. Rendering,
serialisation and scheduling remain candidates for Goal 13 profiling; no background
economy or reduced-fidelity movement shortcut was introduced.
Do not infer performance from a selected speed or compare unlike population
fixtures as a controlled regression benchmark.

Reproduce from `apps/settlement/` with the pinned SDK and externally provisioned
Playwright/Chromium:

```sh
dart run tool/goal11_fixture.dart /tmp/roag-goal12/fixtures
dart run tool/goal12_fixture.dart
dart run tool/goal12_simulation.dart /tmp/roag-goal12/fixtures bench
dart run tool/goal12_simulation.dart /tmp/roag-goal12/fixtures long
dart run tool/goal12_replay.dart
# SETTLEMENT_URL selects the normal release server, except Sudo tools below
node tool/goal12_browser.cjs
node tool/goal12_edges.cjs
# isolated DISPLAY, Xvfb and xdotool; genuine 110% browser zoom
node tool/goal12_native.cjs
node tool/goal12_performance.cjs
# select an explicitly local SETTLEMENT_SUDO=true server
node tool/goal12_sudo.cjs
node tool/goal12_fastforward.cjs
```

`SETTLEMENT_NORMAL_EXPORT` selects an unchanged paid journey export for edge
checks. Default fixture paths are disposable `/tmp/roag-goal12`; the stress
extension needs the preceding Goal 11 fixture generation. Keep timing runs
separate from owned builds and other test browsers. The machine's existing
Playwright dependency location is `/var/tmp/roag-goal09-tools/node_modules` via
`NODE_PATH`, not a new runtime dependency or generated repository README.

## Preservation and release status

All **1,089 baseline files** retain their hashes: six READMEs, 238 Lua files, 755 original artwork/catalogue files, 86 pre-existing application PNGs and four Lua storage files. No README was created, edited, renamed or temporarily rewritten. [Initial fingerprints](evidence/goal-12/preservation-initial.json), [final audit and all six README hashes](evidence/goal-12/preservation-final.json). Browser tests use disposable profiles/fixtures, and Sudo tests preserve normal save bytes.

The existing Pages environment enumerated releases 07–11. The approved exact branch `release/settlement-goal-12` was added to that allow-list, retaining the existing policy and workflow. [Policy record](evidence/goal-12/release-policy.json).

## Verified publication and known limitations

[Settlement CI and Pages publication](https://github.com/gongahkia/roag/actions/runs/44983494575)
pass for source commit `663dd734c6cd412efbceef7ca729ca2f8d314271` on
`release/settlement-goal-12`. At publication, the then-hosted [public game](https://gabrielongzm.com/roag/settlement/),
CI artifact and local production build all had JavaScript SHA-256
`6621c16e47f20c1e3ab4ae37e29b4d8789218178b4fb5d78d2290cab2ef30339`.
[Deployment record](evidence/goal-12/deployment.json),
[CI steps](evidence/goal-12/ci-result.json),
[artifact verification](evidence/goal-12/ci-artifact.json).

Fresh disposable public contexts pass **18 gameplay checks**: seven ordinary paid
opening/discovery/second-town/trade/construction/reload checks, plus eleven checks
using the earned five-town export and labelled encounter/weather fixtures. The
latter exercise all new biomes, physical shaft blocking/Undo, incidents and repair,
Causeway-supported winter freight, quota-safe offers, pending choices and both
legacy regional and single-town imports. The regional import retains concrete
geography/lots, money, every tested identity field and exact trade state. No page
errors or failed assets were observed. [Public ordinary run](evidence/goal-12/public-normal.json),
[public expanded cases](evidence/goal-12/public-edges.json). This complements the
longer natural paid run above; it does not claim every hosted case was naturally
reached without fixture setup.

The production smoke confirms default Discovery mode, no Sudo entry and no active
debug API. [Public gate](evidence/goal-12/public-gate.json),
[local gate](evidence/goal-12/release-gate.json). Local Sudo remains explicit and
disposable. Seven native XTest checks pass at genuine 110% zoom (931×582 CSS
viewport), including Community/discovery inspection, regional switching, camera
controls and exact paused Colony state. [Native result](evidence/goal-12/native-results.json).

The separate [classic workflow](https://github.com/gongahkia/roag/actions/runs/44983494642)
remains red on the same historical media-ownership assertion: **47/48 catalogue
tests pass**. Its subsequent Lua gameplay/GUI/package steps are skipped after that
failure; no claim is made that those CI steps passed. [Classic CI record](evidence/goal-12/classic-ci.json).
The original binding and preservation checks pass locally, including **1,163
classic-preservation checks**. [Preservation result](evidence/goal-12/classic-preservation.json).
The assertion is unchanged and reconciliation remains Goal 13 work.

No Goal 13 cleanup or additional roadmap goal has begun.

Known fidelity/platform limits: individual residents still own concrete work and
movement; there is no wholesale cohort economy or inter-town resident relocation.
Shaft freight is real, but underground is one connected site rather than an
excavation/3D-floor system. New communities have small preferences, not independent
species survival inventories or a complete diplomatic model. All tested ordinary
construction and services remain usable without drafting. Safari, Firefox,
mobile/touch ergonomics, audible playback and assistive-technology quality are
not established by these Chromium/headless tests.

For continuity, read [PROJECT_VISION.md](PROJECT_VISION.md),
[ROADMAP.md](ROADMAP.md) and [ENGINEERING_GUIDE.md](ENGINEERING_GUIDE.md). They separate
owner direction, implemented systems, verified evidence and unapproved backlog.
The next sensible design step is an owner playthrough, then
a bounded Goal 13 dependency/maintenance proposal, not automatic deletion.

## Human playtest questions · unanswered by automation

1. Do discovery choices make different runs feel different?
2. Do I look forward to the next discovery?
3. Does the early game remain relaxing?
4. Do the new societal concerns create interesting competing priorities?
5. Can I understand and address problems primarily through construction?
6. Do Tundra, Deep Forest and Underground feel genuinely distinct?
7. Do additional creatures and peoples make the world richer?
8. Does the late game develop interesting challenges without requiring micromanagement?
9. Do larger populations and multiple settlements remain responsive?
10. Do I want to start another region and make different choices?
