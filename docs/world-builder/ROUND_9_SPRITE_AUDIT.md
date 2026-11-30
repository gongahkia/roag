# Round 9 sprite review — 30 November 2026

Implementation update: the owner subsequently approved all 72 recommendations.
They are now integrated; see ROUND_9_CONTENT.md and
sprite-selections/round-09-plan.json. The picker was stopped on approval to keep
stale selections from overwriting the accepted list. The selection-stage counts
and proposal language below are retained as historical evidence. The post-pass
audit is 856 bound crops and 6,192 unbound canonical entries; unused entries are
not approved work.

Recommend another focused content selection, beginning with inhabitants and
habitats. Choose a few new body families and a coherent setting before adding
more systems. This document and the picker contain proposals, not an approved
implementation backlog. No gameplay or runtime bindings changed.

## Fresh audit

`python3 -B apps/settlement/tool/audit_unused_sprites.py --inventory` verifies
7,115 occupied canonical records: 784 bound source crops, eight exact-pixel
matches, 50 silhouette matches and 6,273 unbound records. The unbound pool is
4,854 Urizen, 633 Godot icons and 786 input prompts. Blanks/guides/annotations
account for another 4,772 records. Binding counts are source crops, not independent
mechanics, active entities or buildings.

Most Urizen leftovers are actors (3,254), including 2,762 profession-matrix and
222 sparse creature-profession entries. There are only 55 terrain-classified and
two vegetation-classified unbound entries; many are modern roads, metal panels
or ambiguous textures. The remaining count is not evidence for thousands of
appropriate new environments. New environments may reuse existing natural art
but need distinct topology, settlement opportunities and explicit local rules.

Visual review covered 206 canonical crops across early architecture, vines,
remaining neutral body rows, camp/household objects and heraldry. The shortlist
contains **72 native 12×12 crops**, distinct by RGBA and foreground-mask hash,
all unbound and disjoint from accepted Rounds 1–8. All 718 previously accepted
selections are verified bound. Source rectangles, hashes and identity confidence
are in [the proposal](sprite-selections/round-09-proposal.json).

## Recommended selection groups

1. **New inhabitants and living habitats — 24 crops.** Fifteen unused neutral
   bodies, six vine assembly fragments and three winged-creature candidates.
   Pick roughly four to six body families for the first implementation. Damp
   woodland, fen or cavern-edge communities are possible authored settings;
   species names, flight, swimming, immunity and compulsory jobs are not implied
   by pixels. The six vines form assemblies, not six plant species. Creature
   identities remain candidates for owner review. Existing terrain and bounded
   habitat presentation should carry most of the setting.
2. **Wayfarer camps and seasonal gatherings — 24 crops.** Eight tent fragments,
   eleven dining objects, two signposts and three gathering fixtures. Prototype
   complete native tent joins and entrances before procedural use. Camps can
   use existing visitors, connected routes, provisions and dining work, with
   finite discoveries rather than a new continuously ticking population per tent.
3. **Regional landmarks and weathered districts — 24 crops.** Three tower and
   two column assemblies, each with three vertical segments, plus nine masonry
   patterns. Keep assemblies at native scale, preserve walkable approaches and
   reuse existing exploration/restoration/history. These are not 24 independent
   buildings and do not imply defensive or production bonuses.

Prior owner-confirmed mouse, dolphin/fish, elephant, windmill, butterfly and hornet
labels remain intact. Previously implemented crops are excluded from this new
shortlist. Descriptive shapes in the new list are not publisher-confirmed species
or new gameplay commitments. Modern/sci-fi props and heraldic UI fragments were
reviewed but not used to pad a larger recommendation count.

## Picker and preservation

Build with:

```sh
python3 -B apps/settlement/tool/sprite_picker/build.py --round 9 --out /var/tmp/roag-sprite-round9
python3 -B apps/settlement/tool/sprite_picker/serve.py --port 37630 --out /var/tmp/roag-sprite-round9 --selection docs/world-builder/sprite-selections/round-09.json
```

The local picker is at `http://127.0.0.1:37630/`. It opens on 72 recommendations;
All unused retains all 6,273 unbound records plus 1,836 separately marked review
sheet crops. The 58 used-art variants have their own view. Recommendations are
not preselected. Picks save only to the new Round 9 file; exporting also keeps a
portable JSON copy. Prior accepted files are not overwritten.

The existing `test_picker.cjs` is hard-coded to Round 2 IDs/counts and was not
misrepresented as a Round 9 test. A separate temporary browser harness checks
the current round on port 37631 with a disposable test shortlist. T3's test tab
failed an initial card-count check then disappeared; isolated Chromium is the
verification fallback. Raw review sheets, generated picker, screenshots and
verification output remain in `/var/tmp/roag-sprite-round9` and
`/var/tmp/roag-unused-review-*`. No private saves, sprites, README files or Sudo
behavior changed. Runtime tests and game performance benchmarks are not rerun
for proposal/picker-data changes; the implementation phase needs its own matched
benchmarks and authoritative replay checks after selection.

Verification passes: all generated preview source hashes, current asset checks,
72 recommendations/three groups, save/reload/exact Round 9 export, invalid and
cross-origin write preservation, desktop/mobile layout and zero page errors.
The live shortlist was left separate from the test selections.
