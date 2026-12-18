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
| 1 | Needs: per-resident energy, stress and health, driven by an activity table (hunger moves to Layer 2) | **Done** |
| 2 | Real food and goods: produced, stored and eaten; adds the hunger vital | Next · design discussion |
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

## Layer 1 · Needs (done)

Enabled when `Colony.lifeRules >= 2` (`Rules.lifeRulesVersion`; new worlds start
there). Code: `lib/vitals.dart`. Tests: `test/life_rules_test.dart`.

**Owner decisions (18 December 2026)**
- Hunger waits for Layer 2's real food system.
- Players see descriptive states; the backend keeps numbers.
- Cadence is chosen to make Survival demanding but fair.

**Vitals.** Each resident has energy, stress and health on a 0–100 scale,
starting at 100, 10 and 100. They update once per simulated second and are saved
per resident (`vitals: [energy, stress, health]`).

**Activity table.** Changes per game hour (6.25 s):

| Activity | Energy | Stress |
|---|---|---|
| Working | −7 | +2.5 |
| Constructing | −8 | +3 |
| Walking anywhere | −3.5 | 0 |
| Visiting another household | −3 | −5 |
| Socialising | −1.5 | −7 |
| At a gathering | −1.5 | −9 |
| Resting | +11 | −2 |
| At home | −0.5 | −1.5 |
| Responding to an incident | −7 | +8 |
| Fleeing | −5 | +10 |
| Sheltering | 0 | +4 |
| Waiting for a path | −1 | +3 |

**Stress modifiers per game hour**
- +4 when the home is cut off from the roads.
- +3 when the resident has no work or no leisure available.
- +3 when happiness is below 40.
- −2 while any recent service benefit is active (meal, care, nature, civic, guests, gathering).

**Health per game hour**
- −3 when exhausted (energy below 10), or −1 when tired (below 25).
- −2 when stress is above 85.
- −4 when exposed to an incident without shelter.
- +5 during a care visit benefit.
- +1.5 recovery while energy is at least 40 and stress at most 60.

**States shown to players.** Inspecting a resident shows `Condition: Energy · Stress · Health`:
- Energy: Rested, Steady, Tired below 25, Exhausted below 10.
- Stress: Calm, Tense above 40, Stressed above 70, Overwhelmed above 90.
- Health: Healthy, Fair below 80, Unwell below 50, Ill below 25.

**Survival effects.** Creative shows the states but applies none of these.

| State | Work output | Walking speed | Mood |
|---|---|---|---|
| Tired | ×0.85 | ×0.85 | −4 |
| Exhausted | ×0.6 | ×0.7 | −10 |
| Stressed | ×0.85 | — | −6 |
| Overwhelmed | ×0.7 | — | −12 |
| Unwell | ×0.8 | ×0.85 | −5 |
| Ill | Cannot work | ×0.85 | −10 |

**Decisions.** Exhausted or ill residents go home and rest, re-checking every game
hour, and say why ("I need to rest", "I am not well enough to work"). Overwhelmed
residents look for company before work. This sits ahead of the ordinary
priority list and bridges to Layer 6's scoring.

**Measured baseline.** In a six-day run of a 4-person village with one Garden:
- Energy never fell below about 31; nights at home restore it.
- Health stayed at 100.
- Stress rose to about 62 by day 5, driven by unemployment (2 job places for 4 people).

So pressure comes from bad layouts, unemployment, disruption and incidents, not
from ordinary days. No death yet; zero health is handled in Layers 3 and 4.

## Layer 2 · Real food and goods (to discuss before coding)

Open questions to settle first:
- Which goods exist at first: food only, or food plus materials (wood, stone, cloth)?
- Where is food stored: in households, a granary or warehouse, or both?
- How does food move: carried by residents, or pooled town-wide once produced?
- What does hunger do: the same states and penalties as the other vitals, and
  eventually starvation feeding Layer 3's health?
- How should coins and goods relate: sale price, wages, or a separate economy?
