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
| 2a | Real food: produced, carried, stored, spoiled and eaten; hunger vital; household tax | **Done** |
| 2b | Building materials: Timber and Stone delivered to construction in Survival | Next |
| 2c | Essentials: Firewood, Cloth and Herbs, tied to winter and Layer 3 | Planned |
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

## Layer 2 · Real food and goods

**Owner decisions (18 December 2026)**
- Goods are food, building materials and essentials that feed the town's story.
  Delivered in three steps: 2a food, 2b materials, 2c essentials.
- Storage lives both in each household (not customisable; only the outside of a
  building matters) and in storage buildings.
- Residents carry goods, as in Oxygen Not Included; pathfinding stays cheap.
- Hunger uses the same kind of states and penalties as the other vitals, and
  starvation damages health (Layer 3 turns that into real danger).
- Food is a separate economy from coins. A household tax adds income at a mood
  and stress cost, so taxing is a trade-off.
- Food spoils.
- Regional trade stays abstract (`TradeGood`) for now; it can deepen later.
- Building interiors were removed (commit `35e734f2`).

## Layer 2a · Food (done)

Enabled when `Colony.lifeRules >= 3` (new worlds start there). Code: `lib/goods.dart`
(food kinds and `FoodRules`), `lib/food.dart` (the `FoodEconomy` extension).
Tests: `test/life_rules_test.dart`.

**Food kinds.** Shelf life is in game hours; Honey keeps indefinitely.

| Producer | Food | Shelf life | Fills |
|---|---|---|---|
| Farm (Garden) | Produce | 72 | 35 |
| Fishing Wharf | Fish | 24 | 35 |
| Chicken Coop | Eggs | 96 | 35 |
| Pasture | Milk | 36 | 35 |
| Mushroom Farm | Mushrooms | 72 | 35 |
| Apiary | Honey | keeps | 35 |
| Bakehouse (cooks raw food) | Bread | 48 | 50, −5 stress |
| Community Kitchen (cooks raw food) | Meals | 24 | 50, −5 stress |

**Stores.** Every unit is in exactly one store or in one resident's hands.
- Workplace shelf: 4 units. A full shelf stops production.
- Cook input (`in:<id>`): 4 raw units.
- Household pantry (`home:<id>`): 6 units. Abstract family members eat from it too.
- Granary (new building, 1 porter, Husbandry research, village trades): 60 units.
  Food there spoils at a third of the normal pace.

**Production.** 1 unit per 4 s of productive work, scaled by the usual work
multipliers. Food work pays no coins. Farms and Apiaries produce nothing in winter.

**Carrying** (up to 2 units, new activities `fetching` and `hauling`).
- At shift end a food worker carries the shelf home, or to the nearest Granary
  with space once the pantry is nearly full. With nowhere to go, food stays on the shelf.
- A resident whose pantry holds fewer than 2 units fetches food, at most once
  every 2 game hours: Granaries first, so stored food rotates, then producer shelves.
  This sits ahead of the Layer 1 rest pre-emption, so ill people still eat.
- Porters leave the Granary to collect shelves holding 2 or more units, then return.
- Cooks fetch raw food when their input is empty and their shelf has room.
- Anything that cannot be delivered goes home with the carrier.

**Hunger** (`fullness`, a fourth vitals entry). It falls 3 per game hour. At home,
residents eat when below 60 (cooked food first, otherwise the oldest); a starving
carrier eats on the way. Family members eat 1 unit per 16 game hours each.

| State | Fullness | Work output | Mood | Other |
|---|---|---|---|---|
| Fed | 60+ | — | — | — |
| Peckish | 35–60 | — | — | — |
| Hungry | 15–35 | ×0.85 | −4 | +1.5 stress, no health recovery |
| Starving | below 15 | ×0.6 | −10 | −3 health down to 30 |

Unfed family members (2 or more owed meals) add +2 stress and "Family hungry" −4.
Starvation stops at health 30 until Layer 3 adds medicine and death; otherwise a
hungry town that falls ill can never work its way back.

**Household tax** (HUD button cycles None, Low, Normal, High; new worlds start at Low).

| Level | Coins per household per day | Mood | Stress per game hour |
|---|---|---|---|
| None | 0 | — | — |
| Low | 0.3 | −1 | — |
| Normal | 0.7 | −4 | +0.75 |
| High | 1.4 | −8 | +1.5 |

Tax income is counted separately (`taxEarned`) and does not count as productive work.

**Presentation.** The condition line adds Fed, Peckish, Hungry or Starving.
Inspection shows food stores at workplaces and Granaries, the pantry on Cottages,
and what a resident is carrying.

**Creative.** Food moves and hunger is shown, but there are no penalties.

**Measured baseline.** 24-day run of the 4-person test village (one Farm, one Granary):
- Summer and autumn: everyone stays Fed; the Granary fills to 60 by day 6.
- Winter (days 12–17): the Granary carries the town, then runs out near the end;
  residents reach Starving.
- Spring: the town recovers within about 2 days.
- About 44 units spoiled, mostly while the full Granary waited for winter.

**Known balance issue (Layer 1).** An unemployed resident's stress climbs to 100
in about a week, and then health falls to 0. Revisit with Layer 3 medicine and
Layer 6 decisions.
