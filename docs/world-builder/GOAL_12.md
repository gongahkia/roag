# Goal 12 · Seasonal Discoveries and a deeper fantasy society

Implementation and verification are in progress. This document records implemented rules and verified evidence; it is not a completion or publication claim. Goal 13 has not started.

## Launch and modes

With Flutter 3.50.0 / Dart 3.14.x, from the repository root:

```sh
make settlement FLUTTER_BIN=/var/tmp/roag-goal09-tools/sdk/flutter/bin/flutter
# local, disposable Sudo controls are an explicit development build:
SETTLEMENT_SUDO=true make settlement FLUTTER_BIN=/var/tmp/roag-goal09-tools/sdk/flutter/bin/flutter
# serve the last packaged release without rebuilding:
make settlement-serve
```

The server prints its localhost URL and chooses an available port. Existing deployment remains at <https://gabrielongzm.com/roag/settlement/>; Goal 12 has not yet been deployed or verified there.

New worlds default to **Seasonal Discoveries**, with all pre-existing construction tools available. The new progression selector also offers **Free Build**, which provides free construction and all discoverable buildings, peoples and expansion environments. Existing saves keep **legacy** progression until the player explicitly enables discoveries. Its first offer then waits three days; historical second-town/network milestones do not queue rewards. Progression is regional and persists, with no account-wide requirements. The old `free` scenario ID remains compatible; its display name is now Open Settlement, separating optional scenario objectives from progression.

Normal controls remain construction, roads, inspection, relocation, Undo/Redo and regional planning. **Discoveries** and **Community** are compact buttons in the existing sidebar. There are no individual labour orders or additional permanent resource bars. Pending discoveries never open a modal automatically.

## Baseline and preservation

Started on clean `feat/settlement-debug`, HEAD `8c1fec3f`. All **248 baseline Flutter tests passed**. The independent catalogue suite reproduced **47 passes and one tracked-media ownership failure**. It remains a Goal 13 catalogue matter; neither its assertion nor the canonical catalogue has been changed.

[Initial fingerprints](evidence/goal-12/preservation-initial.json) cover all six README files, 238 Lua files, 755 original artwork/catalogue files, 86 pre-existing app PNGs and four Lua storage files. No README may be created or modified, even temporarily. Browser work uses disposable contexts and generated or checked-in fixtures, never a private player profile.

## Discovery catalogue

Every entry has stable ID `discovery-<enum-name>-v1`. Each is a permanent, once-only regional selection. Selected IDs form a set; choosing does not grant currency. Offers, milestones and a separate Park–Miller RNG state persist before presentation. Inspection, reopening, cancellation and animation consume no discovery RNG.

| Enum name | Discovery | Actual effect |
|---|---|---|
| commons | Shared Hearths | Unlock Commons, with 12 covered social places and real service use. |
| mineralWorks | Stonecraft | Unlock 2-worker Mineral Works beside cavern rock; actual work produces regional Materials. |
| mushroomFarm | Cavern Cultivation | Unlock 2-worker underground Mushroom Farms; actual work produces Provisions without surface seasons. |
| causeway | All-weather Causeways | Unlock raised roads with travel cost 1 regardless of wet ground/weather; flood closures exempt them. |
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

No excavation, 3D physics, additional household inventory or independent time layer is introduced.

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

## Verification status and remaining work

Verified so far:

- Baseline 248 tests and catalogue baseline failure reproduced.
- Nine new discovery tests, nine societal/biome tests and eight incident/trade/Sudo tests pass independently.
- 600 seeds per new biome (1,800 total) reproduce, retain viable starts and give distinct layouts; every cavern floor is connected.
- Exact active cold/cavern/bat, pending-offer and surface/underground shipment round-trips and continuations pass.
- Real work bonuses, payment conservation, shaft blocking/reopening, gated construction, resident preservation, anxiety recovery and service-driven confidence pass.
- Nine JavaScript storage checks pass, including exact packed-byte discovery backup, idempotence and quota failure.
- Original README/Lua/source/catalogue/storage and pre-existing app PNG fingerprints still match the initial baseline.

The first full expanded suite had 273 passes and one failure in an obsolete test-only flood RNG ticket after director weighting changed. Its expected flood/warning/consent/cooldown assertions remain intact; changing the explicit ticket from 5 to 4 passes the focused 25-test Goal 10 suite. The original eight-preset vegetation sweep remains unchanged in its assertions; a separate exotic sweep covers cavern rock rather than requiring underground trees. Goal 08's original three peoples remain asserted, with gated new communities covered separately.

Still required before completion: final full gates, release browser journeys and screenshots/recording, multi-year simulation, measured population/browser performance comparisons, final preservation audit, authorised Pages deployment and actual hosted verification. No human preference result is inferred from automated playtests.
