# Combined Round 8 implementation

Owner scope: all six groups, with atomic local commits. The manifests contain
**94 unique source IDs**: the earlier 88 plus six new neutral inhabitant bodies.
The user referred to two sets of 88/94; the overlap/count mismatch was explained.
Both feature directions are included. round-08.json records the selection and
round-08-plan.json tracks each binding. Existing accepted exports remain unchanged.

## Regional craft commissions · 30/30 implemented

Fourteen fantasy vessels, seven material displays, four pendants and five rings
extend the existing paid room inventory. Each is a full native 12×12 object, owned
by its commissioned room, with one Material and one Ware reserved at the first
real work. Alchemy Workshops, Jewellers, Tailors and Carpenters now fulfil matching
orders through twelve productive seconds. Ordinary specialist production may
supply a missing Ware before an unfunded order; old Carpenter behaviour is retained.
Paid partial work, items and layout-only histories survive disconnection/removal
and reload. Display objects create no income, potion effects or extra mood bonus.

Household proposals use a separate local seeded shuffle based on world, biome,
owner and completed craft count, preferring regional workshop traditions. Merely
viewing proposals changes no state/RNG; duplicate pending requests are rejected.
Completed work records a regional fact. Existing editable rooms plus the three
specialist workshops support ownership/placement. Cached per-workshop pending
references avoid scanning all historical orders on every work decision; supply,
current work and staffing stay live.

Twelve focused craft/furnishing tests pass, including actual work in both modes,
parallel reservations, exact continuations, unavailable access, ownership, native
footprints, deterministic proposals and an unfunded specialist bootstrap. Analysis,
636-crop atlas checks, assets/storage checks and all **36 complete old/Round 7
replay checkpoints** pass unchanged. The source asset generator, resident atlas,
prior frame records and preservation hashes pass. A null-biome compile error,
three test-style lint errors and an over-specific next-batch stock expectation
were corrected. The corrected stock assertion checks full recorded conservation,
including a legitimately reserved next ordinary batch. One command used root paths
from the app directory; its corrected invocation completed asset generation.

The normal Sudo-disabled tranche release is frozen at `build/round8-crafts`.
Browser progress measurements and both-mode UI verification are running serially
via `/var/tmp/roag-round8/crafts-verify.py`; inspect logs/PIDs before retrying.
No release-browser completion claim is made yet. Raw artifacts: `/var/tmp/roag-round8`.

## Remaining work

Layered ruins/remembrance (30), Working Frontiers (28), and the three new
environments/inhabitant pairs (six new bodies) remain pending. New generation,
inhabitant entry/recruitment, access rules and save/version compatibility must be
implemented and tested; binding art alone is not completion. Final full suite,
Survival/Creative release flows, visual checks, matched performance, authoritative
replays and all preservation checks remain required. No README edits, private-save
use, push/deployment or changes to Sudo/local-only hosting.
