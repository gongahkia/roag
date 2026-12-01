# Round 10 sprite review — 30 November 2026

The owner subsequently approved all sixty recommendations, now implemented in
Round 10. See [content and verification](ROUND_10_CONTENT.md) and
[sprite casting](sprite-selections/round-10-plan.json). The review below records
the pool and proposal before integration. Its picker is stopped; it is no longer
an open approval step. Unselected art remains outside the approved scope.

## Verified pool

The fresh audit still finds 7,115 occupied canonical records: 856 source-bound,
eight exact-pixel matches, 59 silhouette matches and 6,192 unbound records. The
unbound pool is 4,773 Urizen crops, 633 Godot icons and 786 input prompts. Another
4,772 catalogue records are blanks, guides or annotations. The 790 accepted picks
across Rounds 1–9 are all bound, with no duplicate accepted IDs.

Urizen leftovers include 3,233 actors, 475 items, 288 fragments, 223 props,
88 structures, 55 terrain tiles and two vegetation tiles. These classifier counts
are not verified species, mechanics or environment counts. Many terrain/structure
leftovers are modern streets, metal panels, high-rises or ambiguous textures.
The remaining neutral-looking silhouettes were not assumed to be new peoples;
some look like effects. This pass does not pad the shortlist with professions,
modern infrastructure, heraldry or uncertain creatures.

Visual contact-sheet review covered 454 unbound canonical crops: early native
architecture, remaining household/work objects, bones, webs, fittings, decoration
and residual neutral-column entries. Sixty recommendations are distinct both by
RGBA and foreground-mask hash, all unbound and disjoint from every accepted
round. Exact source rectangles, hashes and descriptive identity confidence are
in sprite-selections/round-10-proposal.json. No art was generated or repainted.

## Three proposed settings — twenty crops each

1. **Raised timber settlements.** Nine overview facade/roof glyphs, five timber
   doorway/frame tiles, three barred/masonry-like panels and three board tiles.
   Start with dry settlement pads and connected approaches along Wetland water
   or Highland terraces, reusing existing residents and services. Overview glyphs
   may belong on regional maps rather than becoming full field buildings. Native
   joins, entry cells and perspective need prototypes before final casting.
   Twenty fragments do not imply twenty houses or a new construction submenu.
2. **Webbed underground ruins.** Ten skeletal/bone fragments, five web pieces,
   three hatches and two dark ground-pattern candidates. A bounded abandoned
   Cavern passage or ossuary can deepen exploration through finite recovery,
   restoration or conservation work. Skull species, ground materials and actual
   hatch traversal remain proposals. Webs do not prove spiders, danger or a new
   continuously simulated animal population. Surface/underground transitions
   would need explicit save, routing and access rules before implementation.
3. **Waterside workshop courtyards.** Eight chain/rope pieces, three bucket/loop/
   hook shapes, three vessel/fitting shapes, four bench/worktop pieces and two
   round vessels. These can support maintenance and finite salvage work beside
   existing ferry landings or coastal workshops, with existing supplies,
   commissions and histories. Native chain joins need prototypes. No freight,
   bridge, defence or production bonus follows from merely placing the art.

The first group is the recommended starting point for a change of place. The
second and third are supporting exploration and working-environment slices.
There is no claim that sixty leftover crops alone supply three complete biomes.
Existing terrain carries much of the setting, with topology and explicit rules
needed after selection. Prior owner-confirmed species/object labels are retained.

## Picker and checks

The local Round 10 picker is http://127.0.0.1:37630/ and was opened in T3. It starts
with sixty recommendations, not preselected. All unused also exposes the 6,192
unbound canonical entries and 1,836 separately marked review-sheet crops; 67 used
art variants have a separate view. Picks save to the new round-10.json only.
Export retains the normal schema-2 object with source/hash/identity metadata.
No prior accepted list is reused as a writable shortlist.

```sh
python3 -B apps/settlement/tool/audit_unused_sprites.py --inventory
python3 -B apps/settlement/tool/sprite_picker/build.py --round 10 --out /var/tmp/roag-sprite-round10
python3 -B apps/settlement/tool/sprite_picker/serve.py --port 37630 --out /var/tmp/roag-sprite-round10 --selection docs/world-builder/sprite-selections/round-10.json
```

Build verifies every generated preview source hash. Asset checks pass. T3 reports
sixty cards and zero initial selected cards. A separate disposable picker on
37631 passes save/reload, exact selected-ID export, invalid-ID and cross-origin
write preservation, 1280×900 and 390×844 layout checks and no page errors. Its
first harness run incorrectly expected a bare array export; the corrected check
uses the existing schema-2 sprites array. The failed log is retained. No game
behavior changed, so runtime tests, replays and performance benchmarks were not
rerun for this proposal-only change.

Review sheets, browser evidence and temporary harness are in
/var/tmp/roag-round10. Generated picker is /var/tmp/roag-sprite-round10. The
comparison picker is stopped after checks; the user selection picker stays open.
No private save, README, gameplay asset or Sudo/local-hosting behavior changed.
