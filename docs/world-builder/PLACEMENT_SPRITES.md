# Sprites for a town worth watching

12 December 2026 · [Gameplay audit](PLACEMENT_AUDIT.md) · [Source credits](../../assets/CREDITS.txt)

**Start with work poses, then let two well-placed Ferry Landings create a
crossing.** Both changes tell the player something about a street. The Wayfarer
Monument now appears on the selected Hall. A pennant would help it stand out at
a distance.

## What is available

The catalogue has 11,887 records. Removing blank space and guides leaves 7,115
occupied crops. Matches below are relative to the current Settlement bindings.
A foreground match is a shared silhouette, which may still have a different tint.

| Source | Bound | Same pixels | Same silhouette only | Available for review | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| Urizen 1-bit, native 12 × 12 | 952 | 5 | 0 | 4,594 | 5,551 |
| Urizen 2-bit sample | 0 | 2 | 44 | 79 | 125 |
| Godot node icons | 4 | 0 | 16 | 633 | 653 |
| Keyboard and controller prompts | 0 | 0 | 0 | 786 | 786 |
| **Total** | **956** | **7** | **60** | **6,092** | **7,115** |

The [inventory tool](../../apps/settlement/tool/sprite_surplus.py) reports
4,599 spare native crops. Five repeat pixels the game already uses, leaving
4,594 for review. Keep the other packs separate for palette experiments,
interface symbols and input hints. The native candidates have 4,589 unique pixel
hashes and 4,567 foreground masks. The source sheet contains repeated art even
after removing matches against the game. All 865 selected IDs from rounds 1–11
are already bound. This snapshot supersedes older counts for this working tree.

| Native review tranche | Crops | How to use the group |
| --- | ---: | --- |
| Actor and creature profession sheets | 2,978 | Match heads, hands and silhouettes to existing bodies. The sheet combines poses, clothing and props. Do not count these as thousands of new residents. |
| Other people and creatures | 203 | Check individual silhouettes for a habitat visitor, returning merchant or animal. |
| Goods and equipment | 444 | Prefer visible production, a carried load or a prepared serving over a new collectible. |
| Symbols and effects | 354 | Reserve for a brief state change. This group includes letters and digits. |
| Modular parts | 278 | Reassemble frames and banners before judging them. |
| Household props and fittings | 187 | Furnish a frequented room or show an active service. |
| Buildings and fittings | 57 | Check doors, anchor, scale and street silhouette before proposing another build tool. |
| Terrain, plants and crops | 47 | There is only one plant-tagged candidate. Use existing variation and seasonal states first. |
| Transport | 45 | Check against road geometry and water access. Several images belong to modern settings. |
| Unresolved | 1 | Leave the isolated pixel unassigned. |

This is a non-overlapping partition by catalogue form, splitting the 2,503
people and 678 creatures by atlas section. Form and suggested use are search
aids. For example, two plausible grazing animals are tagged as people. The
shortlist below was visually reviewed. Every spare crop in it has a distinct
pixel and foreground hash. Names for proposed uses are design suggestions.

## In the game now

The original Market (`r33-c004`) gains a small painted awning and window while
a vendor is present. A shopper carries `room-basket` (`r36-c020`) and the
harvest uses `plot-wheelbarrow` (`r31-c013`). All three already belonged to
the game. The Wayfarer Monument now displays `regional-monument` (`r25-c035`)
on the chosen Hall. The inspector already used this obelisk. Survey Camp
(`r06-c064`), trail marker (`r06-c056`) and retaining wall (`r25-c038`) were
packed but absent from the world loader. These changes use existing sheets,
licences, staffing rules and saved data.

## Five proposed tranches

These 22 spare crops are a review list. They have no new runtime bindings and
were kept out of the accepted picker selections. Prefix each coordinate with
`urizen-onebit-` for its full catalogue ID. Row and column start at zero.

### 1. Tools in hand · 7 crops

Use the same resident, palette and job. Longhair with hammer `r01-c105`, Hood
with pick `r02-c106` and Cap with hammer `r03-c105` are the first builder
matches. Try Emberkin with spade `r06-c166`, Reedkin with fork `r07-c111`,
Tidefolk with fishing line `r12-c118` and Coilfolk with bowl `r14-c112`.
Compare each with column 104 in its own row. The spade here is a visual pick.
The default actor uses column 109 for earthwork and 166 among the stage poses.

[WorkAppearance](../../apps/settlement/lib/work_appearance.dart) currently limits
these whole-body work poses to `plain-v1`. Append only proven matches. Fall back
to the resident's normal body while moving, absent, displaced or off duty. Check
silhouettes in all four palettes and at street scale before adding more rows.

### 2. Lamplighter’s Crossing · 4 crops

Let the second Landing preview and complete a unique valid ferry pair.
Keep the existing technology, cost, road, berth, course and dockkeeper rules.
Use facing lamps `r03-c075` and `r03-c076` at the banks. Test `r43-c029` as
departure foam and `r43-c032` as a wake. These are separate dot clusters.
Give them meaning through actual boat movement.

A bridge helps walkers and blocks sailing through its tile. A ferry needs a
keeper at either end and can be held by weather. Show why the lamp is out.
Retain manual choice at forks, explicit pauses and disconnects, and safe returns.
Test a blocked waterway, a missing keeper and a reload with passengers aboard.

### 3. Wayfarer Hall · 4 crops plus a bound middle tile

Keep the new obelisk on its Hall. Try an open ledger `r14-c036` for its terms,
then raise a three-part pennant with `r45-c029`, existing `festival-r46-c029`
and `r47-c029`. Try one gold glint `r44-c030` at completion. First check that
a tall banner clears the roof and nearby speech.

A healthy, connected Hall competes with other uses for 40 coins, six Materials
and four Crafted Wares. The existing benefit attracts visitor opportunities.
A selected Hall already keeps the monument through reload. The pennant and a
way to rehang a displaced monument are proposals. Test removal, undo, replacement
and reload for one charge and one regional reward.

### 4. Supper on the Green · 3 crops

Try a table on the Park edge by a working Community Kitchen. Show a dish
`r17-c005` when a spare serving is available and a cup `r18-c069` while a
neighbour eats. The yellow rack `r24-c003` is a tentative table-edge detail.
Drop it if the silhouette reads as grain at game scale.

Spending a spare portion here competes with feeding a kitchen visitor. Reuse
real walking, seating and service time. Reserve the winter crock. When the cook
leaves or supplies run out, the Park still works. Test the last portion with
two arrivals, season change and reload. A player never schedules dinner.

### 5. Hedgerow guests · 4 crops

Give a Meadow and Shade Grove near water a repeat visitor at dusk. Try a brown
grazer `r42-c115` or spotted grazer `r42-c113`. Review the branching figure
`r42-c111` and curled marsh visitor `r42-c116` for different biomes. They are
alternative silhouettes. Each would need its own movement treatment.

Leaving the bank open competes with fitting another Wharf. Reuse the existing
[habitat patch](../../apps/settlement/lib/habitats.dart) and record a first
sighting in the Almanac. Let visitors return when the patch recovers. A missed
evening should cost nothing. Keep the encounter optional, local and repeatable.

## How to verify a candidate

Run these from `apps/settlement` with the project environment.

```sh
python3 -B tool/audit_unused_sprites.py --inventory
python3 -B tool/sprite_surplus.py /tmp/settlement-surplus.html
python3 -B tool/assets.py --check
python3 -B tool/runtime_atlas_test.py
flutter test --no-pub test/placement_art_test.dart
```

The [surplus viewer](../../apps/settlement/tool/sprite_surplus.py) builds
a local, searchable catalogue from the current source sheet. Compare
[manifest](../../apps/settlement/assets/manifest.json) IDs and source rectangles,
then check [atlas definitions](../../apps/settlement/tool/assets.py), generated
keys, [world loading](../../apps/settlement/lib/settlement_game.dart) and
[build art](../../apps/settlement/lib/build_art.dart). A text search alone misses
palettes, computed variants and shared sources. The winter crock `r09-c071` and
grain `r24-c002` already have roles even though earlier idea lists include them.
The apparent marsh figure `r14-c188` belongs to the Coilfolk pose row.

The current 1,320 manifest keys include 830 prop frames, 472 actor keys
(53 bodies and 65 poses in four palettes), 13 signets and five initiative keys.
The world requests 821 distinct props after this pass, up from 817. The art tests
check every thumbnail and exterior key in the loaded world and compare the
rendered Market with and without a vendor.

I checked all nine packed prop keys outside the world loading list separately.

- `djinn`, `imp` and `storyteller` share their source rectangles with actor
  palettes. `coin` is loaded directly for the treasury and currency text.
- `fishing-rod`, `visitor-bag` and `visitor-torch` are
  [inspection details](../../apps/settlement/lib/main.dart). The torch also
  has a [discovery use](../../apps/settlement/lib/discoveries.dart).
- [Almanac collection](../../apps/settlement/lib/regional_almanac.dart) records
  `sprite:grid`. Searching for “surveyor” in a disposable Town showed the
  Surveyor’s square and loaded `grid.png` in release Chromium.
- [Asset generation](../../apps/settlement/tool/assets.py) includes the Godot
  `hammer` icon. The [Build shelf](../../apps/settlement/lib/build_shelf.dart)
  uses `hammer.png` on the Build button and in the catalogue. Searching the
  Town’s Almanac for “hammer” found nothing. Adding `sprite:hammer` to a
  separate test copy made the entry appear. [Unverified] I could not find
  an ordinary play action that records this key. The distinct `craft-hammer` and
  `work-hammer` are a workshop fitting and an actor pose.

Original art by vurmux, pixel-boy and Hyohnoo. See the repository credits for
source links, licence records and separate font attribution.
