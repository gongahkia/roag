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
