# ROAG Settlement · Product direction

ROAG is a fantasy settlement-building roguelite: relaxing, expressive construction
at first, with deeper societies, economies and regional consequences emerging as
the player develops the world. The active game is the Dart/Flutter/Flame application
under `apps/settlement/`. The Lua/LÖVE roguelike and combat experiments are historical
material, not the active settlement engine.

This document records the owner's standing design direction from the November 2026
handoff. [ROADMAP.md](ROADMAP.md) distinguishes implemented work from future ideas;
[ENGINEERING_GUIDE.md](ENGINEERING_GUIDE.md) describes the current implementation.

## How the player acts

The player shapes conditions through cottages, roads, workplaces, shared services,
protective infrastructure, regional development and occasional meaningful choices.
Inhabitants autonomously arrive, work, socialise, travel and respond to events.
Construction and observation should remain most of the experience. Ordinary early
building must be enjoyable before the player understands the deeper calculations.

Do not add individual job assignment, movement orders, household deliveries or
mandatory character scheduling. Explain complexity through visible activity,
truthful speech and contextual inspection rather than permanent rows of meters.
Preserve the approved miniature pixel-art appearance and responsive drag building.

## Design principles

- Make construction satisfying, responsive and consequential. Layout and access
  should change what the autonomous world can actually do.
- Keep causality honest. Work pays only for legitimate productive activity;
  freight delivers after actual travel; protection requires real access and staff.
  Speech and histories describe recorded conditions and experiences.
- Prefer interacting rules to isolated features. Weather affects roads, roads
  affect work and trade, and growth changes opportunities, services and exposure.
- Let complexity follow development and geography. Calendar age alone should not
  punish a starter settlement. Preparation helps, setbacks remain recoverable,
  and Creative preserves relaxed and unrestricted building.
- Make different runs develop different identities through persisted opportunities
  and choices. Random drafting must not gate indispensable infrastructure.
- Keep the world worth watching: readable journeys, pauses, reactions, seasons,
  visitors, communal activity, incidents and traces of earlier construction.
- Judge new ideas by their effect on construction, readable decisions, systemic
  depth, maintainability and performance. Correctness tests do not establish fun.

## Current gameplay direction

Survival and Creative are the two player-facing modes. Survival combines
earned development, seasonal discoveries and recoverable challenges. Creative
offers unrestricted building with a living town to watch. Sudo remains a separate
developer console. Older saves keep their recorded rules and progression.

Expand from the founding settlement by building roads into adjoining land and
new biomes. The centre can become a metropolis with connected residential,
industrial and social districts, while separate towns and trade remain available.
Oceans, ferries and harbours should extend that construction loop. Broader
seasonal choices and unpredictable but explainable events should change how towns
grow across runs. Dungeon crawling is outside this direction.

Use the canonical asset catalogue to find more peoples, animals, buildings and
social spaces. Give pets, wildlife and residents observable relationships to shared
work, journeys and leisure. Put detailed measures in optional town and district
inspection. [Gameplay expansion plan](GAMEPLAY_EXPANSION.md).

## Inspirations and their intended contribution

| Reference | Relevant quality |
|---|---|
| Townscaper | Direct placement and appealing, locally responsive compositions |
| Fields of Chess | A history of actions becoming a visual composition, not chess rules |
| SimCity | Managing conditions through construction and infrastructure |
| Dwarf Fortress / RimWorld | Explainable emergent situations, preparation and recovery |
| Songs of Syx | Fantasy communities, larger societies and regional economies |
| RollerCoaster Tycoon | Readable reactions and the pleasure of watching inhabitants |
| Roguelites | Random opportunities, consequential choices and distinct runs |

These are selective references, not specifications to reproduce another game.

## Population first, characters where useful

The intended architecture has three layers: population/community conditions;
visible, legitimate activity; and important individuals such as recurring visitors
or event participants. Avoid treating every new inhabitant as an elaborate RPG
character with its own expensive scheduler, personality tree and inventory.

The current implementation retains concrete existing residents and their saved
identities. Goal 12 adds shared concern calculations; it does not replace all jobs
and travel with cohorts. Further aggregation needs measured benefit, a stated
fidelity boundary and equivalent authoritative outcomes. A representative sprite
must never create extra labour, population, income or facility occupancy.

## Lessons and anti-goals

Poker actions, action cards, stamina hands, Boggle chaining and custom dice were
explored before settlement building became the chosen direction. Their lesson was
that the owner enjoys constructing interacting systems and watching consequences,
while repeated tactical puzzles and preparatory decisions become tedious. Do not
reintroduce these mechanics because their code remains available.

Other anti-goals are compulsory survival chores, inherent fantasy-species hostility,
arbitrary dramatic complaints, hidden economic shortcuts, endless multiplying
bonuses and a wholesale visual redesign. Unused verified artwork remains a source
of possible future content, not evidence that its deletion is desirable.

## Collaboration and future direction

Codex is the continuing local design and engineering collaborator. Verify repository
claims, distinguish proposals from implemented behaviour, challenge unnecessary
complexity and preserve the owner's final say on major identity changes. Routine
choices inside an approved goal can proceed autonomously; destructive cleanup and
major irreversible decisions need a concrete, reviewed scope.

The roadmap records the gameplay expansion sequence and the planned Goal 13
consolidation and release-stability work. Update these documents when approved
decisions change. [Roadmap](ROADMAP.md).

## Current owner priority · 23 November 2026

Both accepted sprite shortlists are integrated. The owner reports substantial
browser slowdown around two villages and two explored tiles, and wants game
optimisation next. Reproduce and measure this small expanded-world case before
adding more content or changing simulation fidelity. The first measured tranche
addresses repeated UI construction and offscreen expansion-label work. Further
performance work follows the recorded browser and replay evidence.
[Measurements and current limits](BROWSER_PERFORMANCE.md).
