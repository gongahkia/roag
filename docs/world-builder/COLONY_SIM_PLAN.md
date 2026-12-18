# ROAG Settlement · Colony simulation plan

Living plan for deepening ROAG into a colony-management simulation in the spirit of
Oxygen Not Included, Don't Starve and Songs of Syx. Update it as each layer lands.
[PROJECT_VISION.md](PROJECT_VISION.md) still holds the standing direction;
this document records the owner's December 2026 decisions that extend it.

## Owner decisions · 18 December 2026

- **Keep what exists.** New systems add depth; current gameplay stays.
- **Macro control only.** The player manages people through building, plus small
  decisions such as edicts. No direct job assignment or movement orders.
- **Two modes.**
  - **Survival is harsh.** Hunger, illness and death are real risks, and the tech
    tree gates construction.
  - **Creative is free-flow.** Building costs nothing, every building is available
    from the start, there is no tech tree, and events cannot destroy anything.
- **Clock.** An in-game 24-hour clock, not the player's wall clock.
- **Roads.** Hard block on removing a road that would strand people.
- **Families.** Household members stay abstract names for now (Layer 7).
- **Propaganda.** Player edicts or policies, a Town Office, a Propaganda Office,
  and a building that broadcasts messages (Layer 5).
- **Decisions.** Replace the fixed priority list with scored decisions in the
  manner of Songs of Syx (Layer 6).
- **Process.** Build one layer at a time. Discuss each layer's design before coding it.

## Principles

- **New rules are opt-in per world.** `Colony.lifeRules` records the rule version.
  Older saves keep their recorded rules and the existing tests stay valid. New
  worlds from New World and the first-launch world start at the current version.
- **Determinism.** The 50 ms fixed tick and seeded randomness stay. Replays remain exact.
- **Coarse vitals.** Per-resident needs update about once per simulated second in
  staggered cohorts, not every tick, so large towns stay affordable.
- **Truthful presentation.** Speech and inspection describe recorded state.

## Layers

| # | Layer | Status |
|---|---|---|
| 0 | Foundations: 24-hour clock, night shifts, road stranding guard, free-flow Creative | **Done** |
| 1 | Needs: per-resident hunger, energy, health and stress, driven by an activity table | Next · design discussion |
| 2 | Real food and goods: produced, stored and eaten | Planned |
| 3 | Health and medicine: illness, injury, treatment, death at zero health | Planned |
| 4 | Death and funerals: graveyard, processions, grief through relationships | Planned |
| 5 | Belief and culture: faith need, religions, festivals, edicts, Town and Propaganda Offices, broadcasts | Planned |
| 6 | Character depth: scored decisions, traits, relationships, memories | Planned |
| 7 | Families as real walking residents | Later |

## Layer 0 · Foundations (done)

Enabled when `Colony.lifeRules >= 1` (saved as `colony.lifeRules`; new towns copy
the capital's value), except the Creative change, which applies to every Creative world.

- **24-hour clock** (`DayCycle` in `lib/rules.dart`). One day is still 150 s; one
  game hour is 6.25 s, and 0 s is 06:00.

  | Phase | Hours | Seconds |
  |---|---|---|
  | Morning | 06:00–09:00 | 0–18.75 |
  | Day | 09:00–18:00 | 18.75–75 |
  | Evening | 18:00–22:00 | 75–100 |
  | Night | 22:00–06:00 | 100–150 |

  Day shifts run 06:30–18:00 and night shifts 20:00–05:30. The HUD and chronicle
  show the time as `HH:MM · Phase`. Legacy worlds keep the original phases
  (Morning 0–15 s, Day to 90 s, Evening to 125 s, Night to 150 s).
- **Night shifts** (`Place.nightShift`, `Colony._startNightShift`). The Bakehouse,
  Inn and Mushroom Farm work 20:00–05:30, and their staff sleep through the Day
  phase. Protective services stay on day duty because incidents start only during
  day work. Unemployed people are offered only jobs whose shift is active, and
  job switching keeps people on their own shift.
- **Road stranding guard** (`Colony.strandingIssue`, `LandscapeSession.stranding`).
  Removal is refused with a `Blocked · …` reason when it would cut a home off from
  the roads, or when someone stands on or is stepping onto the disconnected road.
  It covers preview, drag strokes, Undo and Redo. Incidents can still cut roads.
- **Creative** (`toolAvailable`, `furnishingAvailable`). Every building and
  furnishing is available from the start, and the tech tree button is hidden.
- **Tests.** `test/life_rules_test.dart`.
- **Balance note.** Under the 24-hour cycle the day work window shrinks from 87 s
  to about 72 s and the night grows from 25 s to 50 s. Survival is deliberately harsher.

## Layer 1 · Needs (to discuss before coding)

Draft for discussion; nothing here is implemented.

- **Vitals per resident (0–100):** hunger, energy, health and stress.
  Possible later additions: faith (Layer 5) and social.
- **Activity table.** Each `Activity` changes each vital per game hour, for example:
  working lowers energy and hunger and raises stress; resting restores energy;
  socialising and gatherings lower stress.
- **Effects.**
  - Low energy slows walking and work.
  - High stress reduces output and can start unrest.
  - Low health leads to illness (Layer 3).
  - Hunger needs real food (Layer 2). Until then, an interim rule could tie
    hunger to food work and services.
- **Decisions.** Urgent needs pre-empt the priority list, for example eating
  when hungry or sleeping when exhausted. This bridges to Layer 6's scoring.
- **Presentation.** Inspection shows vitals and their recent causes; speech
  bubbles report needs truthfully.

**Open questions**
- Should hunger wait for Layer 2's real food, or start with an interim rule?
- Should vitals show as numbers, or as descriptive states such as "Tired" and "Hungry"?
- How fast should needs fall within one 150 s day?
