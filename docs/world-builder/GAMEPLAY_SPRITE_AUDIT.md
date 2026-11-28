# Settlement unused sprite audit

At the picker baseline, the local catalogue had **7,036 occupied records unbound by Settlement**
after setting aside exact duplicates and known silhouette matches. Most of the
world-art candidates are Urizen tiles. The count includes variants, fragments,
UI art and assets used by older games. The audit classifies binding coverage
across the catalogue. Visual review focused on 20 candidates for gameplay.
[Canonical catalogue](../../assets/catalog.json.gz), [existing inventory](inventory.json.gz),
[Settlement manifest](../../apps/settlement/assets/manifest.json),
[selected sprites and current gameplay roles](SPRITE_CONTENT_TRANCHES.md).

| Pack | Bound source crops | Exact pixels already bound | Silhouette matches a bound crop | Unbound occupied records |
|---|---:|---:|---:|---:|
| Urizen | 53 | 4 | 2 | 5,617 |
| Godot node icons | 4 | 0 | 16 | 633 |
| Input prompts | 0 | 0 | 0 | 786 |
| Total | 57 | 4 | 18 | 7,036 |

The catalogue has 11,887 records in total. Blanks, guides and annotations account
for the other 4,772. The audit joins the Settlement manifest to the catalogue by
source image and rectangle, verifies the source RGBA hashes and compares every
occupied catalogue record with the world-builder inventory. It counts a reused
crop once across palettes, flips and atlases. Exact matches are raw RGBA matches.
Silhouette matches come from the inventory's stored foreground masks and need
visual judgment before reuse. Unbound entries can still duplicate one another.
Source Code Pro and generated render layers are outside the sprite crop count.
The canonical artwork, credits and current runtime bindings remain intact.

Run from the repository root. Add `--inventory` to get each occupied record's
status, source, rectangle and identification confidence as JSON.

```sh
python3 -B apps/settlement/tool/assets.py --check
python3 -B apps/settlement/tool/audit_unused_sprites.py
python3 -B apps/settlement/tool/audit_unused_sprites.py --inventory > /tmp/roag-unused-sprites.json
```

## Latest coverage · 23 November 2026

Both accepted shortlists are implemented: original 70/70 and Round 2 91/91. A
fresh audit finds 227 distinct bound source crops across 7,115 occupied catalogue
records; 6,850 are unbound, five are exact-pixel variants and 33 are silhouette
matches. The older tables below describe their picker baselines. Unused catalogue
art is not an approved backlog of thousands of game features. The owner's next
priority is browser performance; no third sprite shortlist has been accepted.
[Current content and verification](ROUND_2_CONTENT.md),
[continuation prompt](LOCAL_CODEX_HANDOFF.md).

For a future round, preserve accepted files. The picker server defaults to writing
Round 2; pass a new `--selection` path rather than overwriting that shortlist.

## Round 2 · picker baseline, 22 November 2026

The original 70 saved selections are all bound in the current Settlement
manifest. They cover neighbourhood life and husbandry (13), farms/workshops and
hauling (15), inhabitants/culture/housing (22), working coasts (13), and biome
landmarks/encounters (7). Some sprites are used as inspector or interior props;
they are not extra miniature objects drawn over exterior buildings.
[Archived first shortlist](sprite-selections/round-01.json).

The current source audit finds 136 distinct bound crops, counting actor source
rectangles once across palettes. Of 7,115 occupied canonical records, 6,953 remain
unbound, 5 have identical pixels to bound art, and 21 have matching silhouettes.
The picker separates those 26 used-art variants from its **All unused** view.
It also exposes 1,836 additional review-sheet crops without canonical IDs, marked
separately; those are not included in the 6,953 canonical unused count.

The Round 2 picker recommends 98 distinct unused source crops in the order below.
These are proposed gameplay roles, not new implemented content or claims about
uncertain source identities. Uncertain creatures, figures and structures retain
explicit candidate labels. Preview sprites preserve their pixels and proportions.

1. Village work and services — weaving, carpentry, cooking and gardening tools (15).
2. Homes and shared interiors — furniture, storage and gathering fittings (17).
3. Wildlife and husbandry — ducks, cattle, flock variety and habitat visitors (12).
4. New inhabitants and visitors — eight unused body silhouettes (8).
5. Village exteriors and civic places — more housing and service buildings (12).
6. Ruins and biome discoveries — alternate remains and landmarks (11).
7. Shores and passenger ferries — boat candidate, fittings and shore joins (12).
8. Landscapes and gardens — trees, grass and habitat plants (11).

The temporary page runs only on localhost. New selections are saved separately
in [Round 2](sprite-selections/round-02.json); exports contain source IDs, exact
rectangles, hashes, proposed roles and identity confidence. No selection limit
is enforced. The first shortlist remains unchanged. This round adds no runtime
sprites or gameplay mechanics until the user chooses the next tranche.

From the repository root:

```sh
python3 -B apps/settlement/tool/sprite_picker/build.py
python3 -B apps/settlement/tool/sprite_picker/serve.py --port 37614
```

Open `http://127.0.0.1:37614/`. Rebuild the inventory after changing Settlement
bindings so used art is excluded from the next recommendations. The builder
validates source crop hashes against the catalogue and checks that all 70
original selections are still bound. [Round 2 verification](evidence/sprite-picker-round-02.json).

## Reviewed candidates

The following 20 static crops were viewed enlarged from the original one-bit
sheet. All classified as unbound at the picker baseline. Coordinates are `[x, y, width, height]` in
pixels. The possible roles are ROAG design proposals. The figure names in rows 21
and 26 remain uncertain. All crops use the `urizen-onebit-` ID prefix.
[Original sheet](../../assets/urizen/urizen_onebit_tileset__v2d0.png),
[attribution](../../assets/CREDITS.txt).

| ID suffix | Rectangle | Catalogue subject | Possible role |
|---|---|---|---|
| `r14-c000` | `[1,183,12,12]` | Dog | Resident companion |
| `r14-c006` | `[79,183,12,12]` | Hawk | Upland wildlife |
| `r14-c007` | `[92,183,12,12]` | Crab | Coastal wildlife |
| `r15-c003` | `[40,196,12,12]` | Bee | Pollinator near hives and planting |
| `r16-c010` | `[131,209,12,12]` | Goat | Livestock in a staffed pasture |
| `r16-c009` | `[118,209,12,12]` | Duck | Pond wildlife or husbandry |
| `r16-c000` | `[1,209,12,12]` | Horse | Stable or freight animal |
| `r21-c104` | `[1353,274,12,12]` | Figure, uncertain identity | Candidate body for a new people |
| `r26-c104` | `[1353,339,12,12]` | Figure, uncertain identity | Candidate body for a new people |
| `r17-c104` | `[1353,222,12,12]` | Monk | Specialist visitor |
| `r33-c006` | `[79,430,12,12]` | Double building | Denser housing. Test a one-tile version before a larger footprint. |
| `r25-c028` | `[365,326,12,12]` | Anvil | Smithy prop |
| `r20-c033` | `[430,261,12,12]` | Loom | Weaver's workshop prop |
| `r25-c031` | `[404,326,12,12]` | Well | Well court and meeting place |
| `r36-c006` | `[79,469,12,12]` | Round table | Social meals or games |
| `r40-c020` | `[261,521,12,12]` | Fountain | Gathering plaza |
| `r03-c029` | `[378,40,12,12]` | Bell building | Civic or festival landmark |
| `r40-c015` | `[196,521,12,12]` | Sailing ship | Freight at sea |
| `r40-c017` | `[222,521,12,12]` | Boat | Ferry or short-range transport |
| `r31-c003` | `[40,404,12,12]` | Fishing rod | Fishing workplace or activity prop |

For the next content slice, dog, goat, bee and well give us a pet, a work animal,
a wildlife relationship and a social space on existing terrain. Test visibility
at normal zoom, and choose a layout and anchor before publishing a new building
binding. A pasture needs fence and ground composition. Anvils, looms and tables
need a shared-space or workplace composition. Boats need shoreline joins and
landing rules, with procedural movement or separately verified art for any new
poses. [Gameplay expansion plan](GAMEPLAY_EXPANSION.md).
