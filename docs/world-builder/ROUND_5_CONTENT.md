# Round 5 · food, specialist work and frontier life

The owner approved the 91-crop `three-major-content-tranches.json` proposal on
28 November 2026 and requested complete implementation, end-to-end/visual checks,
a measured optimisation, and atomic local commits. The exact proposal is retained
as `sprite-selections/round-05-export.json`, with ordered IDs in `round-05.json`.
The implementation ledger is `round-05-plan.json`. The nine explicitly deferred
modular tree/swirl drawings are excluded. The unused catalogue remains unapproved.

## Food and hospitality · 60/60

Bakehouse (16 coins), Community Kitchen (14) and Food Stall (10) each employ one
cook. Creative placement is free. These native exteriors reuse existing approved
architecture with distinct tints. Each clickable room has twenty of the approved
food drawings on separate full 12×12 cells, away from actual worker/diner slots.
They are pantry displays, not sixty newly invented resource types.

A cook reserves one actual Provisions unit and prepares one serving after eight
effective productive seconds. Each site holds at most four servings. No input,
no work pay; full buffer, no further input or pay. A present cook and an actual
completed six-second visit consume one serving and grant a shared, non-stacking
75-second meal mood benefit (+4). The room and inspector report authoritative
input/serving/visit counts separately from the decorative displays.

Durable per-building batch records retain consumed/completed/served counts,
stock and partial work through save/reload, movement, removal and Undo/Redo.
Construction history does not refund supplies or rewind outcomes. Old saves omit
unused industry and resident-benefit fields. Strict decoding validates identities,
reservation/progress, bounded stock and accounting. Existing simulation types keep
their original income calculation and tick semantics.

Verification: nine focused model tests cover both modes, genuine work and dining,
competition for the final input, capacity, invalid visit calls, exact continuation,
strict corruption rejection and disconnection/history. The normal release browser
harness builds all three sites, produces their inputs through a real Windmill,
waits for actual preparation/dining and checks exact reload and road-cut freezing
in both modes. All sixty room labels are reachable. Shared Incognito preview
inspection covers live attendance and native prop separation at 1280×800 and
800×640. Native-fixture/browser saves match semantically; their JSON encoders emit
different numeric text, so no cross-runtime byte equality is claimed. Browser-only
paused reloads are byte-identical. An existing external symbol-font fallback was
observed; local-only hosting here means no publication/deployment, not a verified
fully offline browser session.

All 454 regression tests, clean analysis, 13-file formatting, deterministic asset
checks and nine storage-codec checks pass. Four pre/post legacy authoritative
states are byte-identical. Older frame records, the full actor atlas, previous
selection exports and README hashes are unchanged. See `evidence/round-05-food.json`.

Machine-local logs, authored fixtures and screenshots are under
`/var/tmp/roag-round5`. Source-committed evidence records results and release hashes.
No README files or private saves are changed. No push or deployment is authorised.

## Specialist work and care · 17/17

Apothecary (18 coins, one worker, two covered visitor spaces), Alchemy Workshop
(22 coins, one worker) and Jeweller (20 coins, one worker) reuse approved native
architecture. The care room uses all eight full/empty bottle crops: four separate
bottle cells show the actual 0–4 serving stock. The laboratory uses its approved
table and book; the jeweller displays seven separate mineral samples. Samples are
not seven unimplemented resource types. These rooms do not introduce combat,
health points, mana, individual recipes or animated source sequences.

Care reserves one Provisions unit and uses eight effective productive seconds,
then requires a present worker and an arrived six-second visit. One shared +3
comfort benefit lasts 75 seconds. Both crafts reserve one Materials unit and
produce one actual Crafted Ware after twelve effective productive seconds,
holding at the existing town stock cap of 24. Input reservations, output counts
and partial progress survive history and saves. No work/input or full storage
means no additional production pay. This extends the same authoritative batch
ledger as food, with strict per-good input and Wares-output checks.

Twelve specialist tests pass, including a combined five-workplace chain supplied
by a real Windmill/Lumber Camp, final-Material competition, capacity, corrupted
saves, relocation/history and matched foreground/background production. The nine
food regressions also pass. Analysis/format/assets are clean; four old replay
states remain byte-identical. Both modes pass release-browser construction,
seventeen crop/room coverage, live care, crafting, supply conservation, exact
paused reload and road disconnection. Shared Incognito inspection covers real
apothecary workers/visitors, four stock bottles and separate native cells at
1280×800 and 800×640; laboratory and mineral-room screenshots were inspected.

Verification corrections: the first authored browser fixture had forest terrain
without its required oak scenery, so strict terrain decoding correctly refused
it and protected the saved copy. The fixture now carries scenery and an explicit
encode/decode assertion; the harness checks the visible resident count before
building. A later assertion incorrectly required an earlier care timer to remain
active until the final workshop's first output. The harness now records the live
care benefit at arrival, then checks crafting separately. No gameplay change or
weakened save validation was needed. The final complete runs pass; prior failed
logs remain in `/var/tmp/roag-round5`. See `evidence/round-05-specialists.json`.
