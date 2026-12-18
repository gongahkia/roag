# ROAG Settlement · Roadmap and verified status

Status reviewed on 1 December 2026 (Singapore time). Implementation reports and
executable repository state determine completion; the owner's handoff determines
product intent. [PROJECT_VISION.md](PROJECT_VISION.md) holds that intent and
[ENGINEERING_GUIDE.md](ENGINEERING_GUIDE.md) maps the current code and workflow.

**Current direction (18 December 2026):** layered colony-simulation depth is tracked
in [COLONY_SIM_PLAN.md](COLONY_SIM_PLAN.md).

**Current hosting decision:** public Pages was removed at the owner's request on
22 November 2026; its URL returned 404 in the recorded removal verification and the combined Settlement build/deploy
workflow is disabled. Continue locally. Do not republish without a new explicit
request. Historical release verification remains recorded in Goal 12.

## Current content and performance checkpoint

Round 10 implements all **60 approved crops** in raised timber districts, webbed
ruin studies and waterside workshop courtyards. There are 43 new commissioned
furnishing designs and nine native regional overview glyphs, using existing
world environments, work, supplies and save rules. **850 accepted selections
across ten rounds are implemented**, with 916 source bindings and 6,131 unbound
canonical records. Unselected art remains outside the approved scope.

The performance pass covers generated maximum land and 628 residents, multiple
local villages versus separately founded towns, actual expansion, panning,
interiors/catalogues, saves, navigation, background work, allocation, traced GC
and process PSS. The closed selector bounds hidden-label layout. A room layer
caching trial was measured and removed after mixed raster results. Exact
replay/pixel and both-mode
release flows pass. Timings include regressions and substantial same-binary host
variance; instrumented stress repeats show CPU/memory/I/O contention and unequal
model advancement. Performance equivalence remains unverified; no universal FPS,
hardware-GPU or low-memory acceptance is claimed.
[Round 10 content, measurements and limits](ROUND_10_CONTENT.md),
[retained measurements](evidence/round-10-content.json).

The following Round 9 checkpoint is historical.

Round 9 implements all **72 approved crops**: fifteen regional resident bodies,
living habitats, native camp enclosures/objects and assembled weathered landmarks.
There are 26 new commissioned furnishing designs and optional pure landscape
surveys. Existing environments carry the setting; no terrain preset is added.
New player worlds enable journey content; old worlds explicitly welcome regional
communities without rerolling residents. **790 accepted selections across nine
rounds are implemented**, with 856 bound source crops and 6,192 unbound canonical
records. Remaining unused art is not an approved backlog.

All **590 app tests**, clean analysis, scoped formatting, asset and nine codec
checks pass. Survival/Creative release browser flows, mobile surveys, explicit
old-world opt-in and 27 exact legacy maximum replay checkpoints pass. The new
visible prop Picture cache removes repeated stationary grid/draw setup and
preserves three complete screenshots exactly. Matched headless run orders show
equal 33.3 ms frame p95 and slightly slower paint/raster means; no general FPS or
total-render-time gain is established. T3 failed during this pass, so these are
isolated Chromium checks, not new visible-T3 or physical-device acceptance.
[Round 9 content, verification and limits](ROUND_9_CONTENT.md),
[retained measurements](evidence/round-09-content.json).

The following Round 8 checkpoint is historical.

Round 8 implements **94/94 unique approved crops** across all six authorised
groups: Working Frontiers, Regional Craft Commissions, Layered Ruins and Remembrance,
Sunlands/oasis peoples, Emberlands/ash peoples and Tidal Isles/coastal peoples.
The scope is the earlier 88 crops plus six new bodies; the two proposal lists
were overlapping. **718 accepted selections across eight rounds are implemented.**
All **553 tests**, clean analysis/formatting, 694 native atlas crop checks, nine
storage checks, **64 byte-identical complete replay checkpoints** and **14
final-release content browser flows** pass. Visual review covers both modes,
new environments, native interiors, ferries, boundaries, crafts and conservation.
[Round 8 scope and acceptance](ROUND_8_CONTENT.md),
[measured rendering work and limits](ROUND_8_PERFORMANCE.md).

A bounded derived terrain viewport cache follows CPU-renderer profiling; native
source scale, individual simulation, background towns, saves, paid work and
construction history remain authoritative. The matched release performance report
distinguishes local villages from founded towns and includes generated native
worlds and a 96-resident stress fixture. Consult its final matrix before making
whole-game FPS, memory or throughput claims. Hardware GPU, other browser engines,
touch, the private player save and human Survival pacing remain unverified.

Rounds 6 and 7 are complete historical checkpoints: 93 crops each, respectively
531 and 624 accepted selections. Their original proposals are retained as design
history, not an unimplemented backlog. [Round 6](ROUND_6_CONTENT.md),
[Round 7](ROUND_7_CONTENT.md), [Round 7 performance](ROUND_7_PERFORMANCE.md).
Final 30-second CPU-renderer comparisons lower mean running frame time by 7.5%
(local Survival), 18.6% (two founded towns, Creative) and 29.8% (96 residents).
Pan/room timings remain mixed, including recorded regressions; there is no general
FPS/memory or hardware-GPU claim. The final release hash starts ff466fc5; the
counter probes verify zero cache work during held pans and release the cache in
rooms. [Complete evidence](evidence/round-08-complete.json).
The remaining unused catalogue is available for future selection; there is no
approval to implement every unused crop. Next priorities are measured performance,
controls/onboarding, balance and sustained human Survival playtesting.

The following Round 5 checkpoint is retained as historical context.


All **438 accepted selections across Rounds 1–5** are implemented. Round 5 adds
60 food/hospitality crops, 17 specialist crops and 14 frontier crops through real
supplied services, accountable crafting, woodland work and bounded fauna. All
482 tests and six final-release content E2Es pass; all 16 matched authoritative
states are byte-identical after the rendering optimisation. The native static
atlas reduces startup image requests 238→3; six matched small-world cases record
median startup 8.14→5.94 seconds. Frame pacing remains variable; overall simulation
throughput and memory gains are not established. See [Round 5 content](ROUND_5_CONTENT.md)
and [release performance evidence](ROUND_5_PERFORMANCE.md).

The historical post-Round-5 re-audit proposed **93 crops across three tranches**: wild
regions/biome identity (25), cavern industry/logistics (34), and textiles/household
life (34). [Scope and selection boundaries](NEXT_THREE_CONTENT_TRANCHES.md).
Those candidates were subsequently implemented in Round 6. Next priorities remain measured performance,
controls, onboarding, balance and sustained Survival playtesting. The sections
below retain the historical first-performance-tranche evidence.

## Immediate priority · browser performance

The following records the historical first performance tranche; Round 8 results
and current limits are linked above. That first tranche addresses repeated construction-catalogue rebuilding
and offscreen expansion-label painting. Six authored normal-release cases cover
both modes, a four-person starter, two discovered local villages on one expanded
map, and two separately founded regional towns with freight. In the two-village
case, 1× p95 frame time changed from 133.3 to 100.0 ms in Survival and from 116.6 to
66.7 ms in Creative. Alternating normal runs also recorded lower after p95 values.
Exact authoritative checkpoints match across nine replay scenarios.
[Measurements, reproduction commands and verification limits](BROWSER_PERFORMANCE.md).

Software-rendered Chromium still has substantial frame cost. Continue measured
performance work before optional feature expansion, with particular attention to
CanvasKit rendering, construction raster invalidation and synchronous save work.
The exact player save, hardware-accelerated browsers and physical display latency
remain unverified. Preserve native scale, identities, fixed ticks, deterministic
outcomes, background work and economic accounting when selecting further changes.

At the historical Round 9 checkpoint, all 790 selections were complete. The remaining
unused catalogue is available for future selection. The local-only hosting
decision continues. [Continuation and remaining scope](LOCAL_CODEX_HANDOFF.md).

## Established milestones

| Goal | Implemented scope | Evidence and verification boundary |
|---|---|---|
| 01–02 | Cottage/path construction, traces, Undo/Redo, persistence, drag brushes and arriving residents | [Tranche 01](TRANCHE_01.md), [02](TRANCHE_02.md); retained functionality covered by current regression tests |
| 03–04 | Work, income, happiness, routines, gatherings, resident variety and speech | [Tranche 03](TRANCHE_03.md), [04](TRANCHE_04.md); existing model/presentation regressions retained |
| 05–06 | Workplaces, roads, events, scaling, relocation, inspection, promises and civic choices | [Tranche 05](TRANCHE_05.md), [06](TRANCHE_06.md); retained regression coverage |
| 07 | Seeded terrain, landscaping, bridges and public release | [Goal 07](GOAL_07.md); versioned concrete worlds and migration retained |
| 08 | Seasons/weather, Imps/Djinn and genuine visitors | [Goal 08](GOAL_08.md), [asset review](GOAL_08_ASSET_REVIEW.md) |
| 09 | Fire/wildlife, staffed protection, shelters, damage and repair | [Goal 09](GOAL_09.md); actor, accounting and migration tests retained |
| 10 | Wetlands/Highlands/Frontier, flood/brigands/caravan incidents, histories/scenarios | [Goal 10](GOAL_10.md) |
| 11 | Ten original regional sites, multiple towns, production, autonomous freight, development/projects | [Goal 11](GOAL_11.md); last pre-Goal-12 Pages workflow verified successful at `1fbcf9f2` |
| Sudo follow-up | Disposable regional copies, diagnostics, deterministic steps and 20× controls | [SUDO_DEBUG.md](SUDO_DEBUG.md); separate from the original Goal 11 release |
| 12 | Seasonal discoveries, societal concerns, Tundra/Deep Forest/Caverns, new ecology and contextual challenges | **Implemented and verified; subsequently unpublished at the owner's request.** [Goal 12](GOAL_12.md) records 281 Flutter tests, 18 historical hosted checks, migration, stress and release evidence. |

Older reports' counts describe their historical checkpoints, not independently
rerun historical branches. The Goal 12 suite passed **281 tests**, including
a new regression for the paused project-inspection side effect found during the
native-browser audit. Production/native browser checks and Pages publication pass
for source `663dd734`; the hosted bundle matches local and CI artifacts. The separate
classic workflow remains red on its known catalogue assertion. No Goal 13 implementation has started; current browser performance is the next priority.

## Goal 12 acceptance and limitations

Sixteen once-only discoveries cover buildings, infrastructure, peoples, biomes and
regional modifiers. Offers use a dedicated persisted RNG and do not take away
existing construction. The current UI requires choosing a pending offer; older
Goal 12 reports describe the previous deferral flow. Community-level satisfaction, anxiety,
relations and labour derive from actual residents/access/activity every five
simulated seconds. The three new environments have concrete generation rules;
shaft roads gate cavern access and real freight. Stonefolk/Rootkin and grove
cats/cavern bats use verified distinct drawings and existing actor pipelines.

Recorded verification includes a paid natural five-town browser journey, 1,800
new-biome seeds, active-event save continuation, financial conservation and five
four-year simulation cases including 761 residents. Production/native browser
checks, measured performance and hosted verification are complete. Goal 12 retains
the precise testing boundaries, source hashes, limitations and release records.

The population model is incrementally aggregated, not a complete cohort replacement.
Underground is a connected regional site with chambers and shafts, not excavatable
3D layers. No inter-town resident relocation system or per-household inventory was
introduced. Human judgement of pacing, clarity, distinct runs and enjoyment remains
outstanding even when automated acceptance passes.

## Current gameplay and remaining work

The 70-sprite shortlist is integrated, including working fishing and sea freight.
Local Survival/Creative Chromium checks accompany each gameplay slice. Contiguous
expansion now supports repeated purchases on all four edges of a surface town, with rising prices and animated biome reveals. The expansion
plan records its boundaries and follow-ups.

The house and cargo ship deck pilot is implemented on
`codex/clickable-interiors`. Click-to-enter and click/Escape/Back-to-return retain
the town camera and selected tool. Props and residents occupy native-size cells
in separate floor plans. These are read-only views with no new save fields;
editable furnishings, more building types and regional scale navigation remain
follow-ups. [Interior scope and source art](SPRITE_CONTENT_TRANCHES.md#clickable-interiors-pilot).

Mandatory seasonal choice, connected local-development gates, rising scouting
prices, seeded ruins/treasure encounters, live house-resident inspection and stable
house colours are implemented. New discovered villages now share the expanded
local map: eight varied street families, real houses and services, autonomous
residents and actual commuting after roads are connected. Previously saved
regional villages remain intact. Local village growth remains bounded to six homes.
Legacy exploration rules and existing unlocked places remain available.
[Current rules and boundaries](FRONTIER_LIFE.md).

Round 2’s **91 selected sprites are integrated** across all four slices: 32
craft/interior, 28 wildlife/inhabitant/habitat, 19 civic/ruins/discovery and 12
coast/passenger-ferry sources. Staffed two-passenger ferries connect normal town
journeys between paired landings, with real boarding, native decks, physical
returns and durable in-flight checkpoints. All 388 model/widget tests, final
27-test ferry/interior/coast regressions and both player-mode browser checks pass.
The original 70 selected sprites remain bound. Editable furnishings, interior
walking, independent animal populations and human pacing/balance playtests remain
follow-ups. [Accepted content plan and verification](ROUND_2_CONTENT.md).

1. **Art and play modes.** The catalogue audit is complete. New World offers
   Survival and Creative, existing saves keep their rules, and Sudo remains a
   separate developer console. Goal 12's human pacing questions still apply.
   [Unused sprite audit](GAMEPLAY_SPRITE_AUDIT.md).
2. **Make towns livelier.** Add a small set of verified peoples, pets, wildlife,
   buildings, jobs and leisure spaces whose behaviours overlap. Start optional
   inspection with travel, service, trade and shared-activity measures.
3. **Expand the existing town.** Let players build roads into adjoining tracts
   and multiple tundra districts, with the original centre growing into a hub.
   Repeated 16-tile strips now expand each edge with rising prices, terrain
   reveals, coin bursts and purchase sounds. Richer biome transitions and
   regional scale navigation remain follow-ups.
4. **Connect the coast.** Establish navigable water, fishing and a working ferry,
   then extend the existing freight system to harbours and ocean routes.
   Fishing, harbour freight and local passenger ferries are implemented.
   Ship collisions and richer maritime events remain follow-ups.
5. **Build variety into each playable slice.** Add meaningful seasonal choices
   and contextual events when the relevant animals, services, terrain or boats
   can affect real outcomes.

This order puts a useful local feature in players' hands before the larger change
to world generation. The [gameplay expansion plan](GAMEPLAY_EXPANSION.md) records
20 checked sprite candidates, proposed metrics and the dependencies for each step.

## Goal 13 · Consolidation and final release stability

This is the last confirmed goal of the existing thirteen-goal roadmap. Planning
does not authorise deletion. After Goal 12 acceptance, prepare an evidence-backed
dependency and usage map, then agree any material removals with the owner.

Planned workstreams:

1. Trace active application, CI/release, assets, migrations and meaningful tests.
   Classify historical Lua, poker, dice, Boggle and superseded tooling by actual use.
2. Propose safe archival/removal of irrelevant code, identifying unique material,
   asset provenance, attribution, active dependencies and recovery through Git.
3. Reconcile catalogue aliases, duplicate semantic bindings, omitted sheets and the
   existing tracked-media ownership assertion at its root cause. Preserve source
   art; do not weaken assertions or discard unused artwork as a shortcut.
4. Simplify demonstrated duplication/coupling without changing gameplay or rewriting
   working systems for conceptual purity.
5. Profile active/background work, routes, aggregate concerns, incidents, rendering,
   loading, saves and fast-forward. Compare exact outcomes before/after optimisation.
6. Exercise historical saves, corrupt inputs, exact backups, deterministic
   discoveries, trade, events, repair and forward-only construction history.
7. Verify local production-build stability and investigate additional browsers,
   touch, audio and accessibility where practical. Separate CI validation from
   optional publication; public deployment requires a new explicit request.
8. Maintain concise architecture, schema, testing, release and limitation documents.
   Every README.md remains immutable, including during consolidation.

## Known debt and deferred work

- The historical catalogue suite still fails its media-ownership assertion while
  its other 47 tests pass. The classic CI workflow therefore skips later Lua checks;
  local preservation and Settlement's separate asset exporter check pass.
- Fully detailed towns continue to consume model time in the background. Browser
  fast-forward must be measured; neither a 20× selector nor VM throughput proves
  sustained rendered 20× performance. In the matched 755-person Sudo sample, achieved
  speed is 4.25× before versus 4.81× after; the 761-person case reaches 5.67× on
  the shared software-rendered host. These are not universal hardware results.
- Safari, Firefox, mobile/touch ergonomics, assistive-technology quality and audible
  playback need their own verification; Chromium automation is not those tests.
- Cohort labour allocation, independent community relationships and inter-town
  population migration are future design/architecture choices, not existing systems.
- Human playtesting should decide whether discoveries differentiate runs, concerns
  are understandable through construction, exotic biomes feel distinct and the
  early game remains relaxing. Use Goal 12's recorded questions.

Fold the remaining owner playthrough into the first gameplay slice. Keep the
Goal 13 audit and maintenance work visible alongside gameplay development. The
asset ownership and save audits can support the early slices. Revisit scale and
cross-browser verification when contiguous land and boats can be exercised.

## Longer-term possibilities · unapproved backlog

Volcanic and geothermal regions, ruins, deeper migration and inter-settlement
trust, further cavern variants, multi-stage incidents, landmarks and creative
sharing remain possible directions. The gameplay sequence above has no new
numbered goal. Evaluate further ideas against construction, causal visibility,
approachable controls, recovery, performance and maintainability.
