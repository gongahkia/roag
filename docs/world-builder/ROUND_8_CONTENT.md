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
Both-mode release UI checks pass, including actual work, proposal requests, native furnishing edits and exact reloads. The first UI attempt used text locators for semantic buttons; corrected button locators pass. Two matched Creative macro checks complete; local running p95 stays about 83 ms, while regional p95 varies 150→83 ms across samples. Shared-host/software-renderer differences preclude a general gain claim. Raw artifacts: `/var/tmp/roag-round8`.

## Layered ruins and remembrance · 30/30 implemented

Six seeded five-fragment native surveys extend explored ruins. Viewing is pure;
no generator or simulation RNG changes. Conservation is an alternative to existing
restoration: researched/reachable Archive, one Material and one Ware reserved once,
24 productive seconds, then ordinary paid/free Ruin Court construction. Pending
field reports retain priority. Site blockage, insufficient construction funds or
lost access holds work and retains inputs. Completed courts use existing bounded
visits; fragments add no reward. Construction Undo/Redo and the conservation record
remain distinct, so undo does not offer another exploration payout or commission.

Five focused tests and clean app analysis pass; all 36 old full replay checkpoints
match exactly. Native atlas/assets/storage checks and normal release packaging
pass. The first test compile omitted extension imports and used an unsupported
helper argument; corrected. An identity assertion originally disallowed legitimate
local village growth; it now checks every existing resident without prohibiting
newcomers. A root-level analysis included archived standalone evidence imports;
required app analysis passes after correcting new numeric painter types/lints.
Both-mode release survey/conservation flows and two Survival macro checks are
running against frozen `build/round8-ruins`; no completion claim for those yet.

## Remaining work

Working Frontiers (28) and the three new
environments/inhabitant pairs (six new bodies) remain pending. New generation,
inhabitant entry/recruitment, access rules and save/version compatibility must be
implemented and tested; binding art alone is not completion. Final full suite,
Survival/Creative release flows, visual checks, matched performance, authoritative
replays and all preservation checks remain required. No README edits, private-save
use, push/deployment or changes to Sudo/local-only hosting.
