# ROAG Settlement · Roadmap and verified status

Status reviewed on 22 November 2026 (Singapore time). Implementation reports and
executable repository state determine completion; the owner's handoff determines
product intent. [PROJECT_VISION.md](PROJECT_VISION.md) holds that intent and
[ENGINEERING_GUIDE.md](ENGINEERING_GUIDE.md) maps the current code and workflow.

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
| 12 | Seasonal discoveries, societal concerns, Tundra/Deep Forest/Caverns, new ecology and contextual challenges | **Implemented and publicly verified.** [Goal 12](GOAL_12.md) records 281 Flutter tests, 18 hosted checks, migration, stress and release evidence. |

Older reports' counts describe their historical checkpoints, not independently
rerun historical branches. The current expanded suite passes **281 tests**, including
a new regression for the paused project-inspection side effect found during the
native-browser audit. Production/native browser checks and Pages publication pass
for source `663dd734`; the hosted bundle matches local and CI artifacts. The separate
classic workflow remains red on its known catalogue assertion. No Goal 13 work has started.

## Goal 12 acceptance and limitations

Sixteen once-only discoveries cover buildings, infrastructure, peoples, biomes and
regional modifiers. Offers use a dedicated persisted RNG, remain deferrable and do
not take away existing construction. Community-level satisfaction, anxiety,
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

## Next planned goal: 13 · Consolidation and final release stability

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
7. Verify public release stability and investigate additional browsers, touch,
   audio and accessibility where practical. Claim only tested support.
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

The recommended next design step after the current release gates is an owner
playthrough of the ordinary discovery run, followed by a bounded Goal 13 audit
proposal. A concrete regression takes priority over cleanup.

## Longer-term possibilities · unapproved backlog

Additional woodland/cold/cavern variants, volcanic/geothermal regions, ruins,
coastal/maritime development, more verified peoples/creatures/visitors, migration,
district priorities, inter-settlement trust, specialisation, multi-stage incidents,
new discoveries/scenarios/landmarks and creative sharing are possible directions.
No additional numbered goals are approved. Evaluate each against construction,
causal visibility, approachable controls, recovery, performance and maintainability.
