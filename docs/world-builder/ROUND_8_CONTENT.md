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
Both-mode release survey/conservation flows and two Survival macro checks pass against frozen `build/round8-ruins`. The first browser readiness check was covered by an existing saved discovery offer; choosing that offer through its real button makes the flow pass. No private profiles were used.

## Working Frontiers · 28/28 implemented

Native panels, stockades, bars, tower motifs and narrow/wide gates extend ordinary
paid construction and condition/repair/history. Seeded static variants retain
source pixels. The wide gate uses one native pier cell plus its existing ordinary
road cell to the right; open/closed paired halves remain 12×12 each. Boundary
chains may extend through up to 256 connected pieces from a road. No shelter,
elevation or defence bonus is inferred from art.

Explicit gate closure uses the existing navigation graph. It refuses occupied or
planned traveller routes, lost access for existing buildings/actors, arrival lanes,
waterfront approaches and unsupported wet/bridge approaches. Opening stays possible.
Gate records survive removal/Undo/relocation; only a present matching pier closes
its recorded approach. Hazard and gate closures are combined, so weather endings
retain gates. Native sources alone create no new simulation graph or population.

Five focused tests, clean analysis, all 36 byte-identical old replay files, atlas,
assets/storage checks and normal release build pass. Test setup initially omitted
required gate approaches and rebuilt a road starting at its disconnected end;
corrected fixtures exercise full valid construction. A nullable UI expression was
corrected after analysis. One matched Creative macro and both-mode gate release
flows are running against frozen `build/round8-gates`; inspect gates-verify-resume
logs/PID rather than the stale first-attempt exit file.

## Three inhabited environments · 6/6 new bodies implemented

Generation version six is exclusive to Sunlands, Emberlands and Tidal Isles.
Existing preset generation and concrete saves retain their outputs. The new
worlds include a viable four-home founding pocket and a seeded distant local
community using existing village layouts, housing, actual work and bounded growth.
Sunlands farms require water within four cells; Emberlands farms within three,
with real rock-adjacent surface Mineral Works. Cooled terrain has no invented lava,
flight or heat immunity. Tidal Isles has disconnected inhabited islands, varied
small islands/shore fringes, staffed passenger ferries, ocean access and cargo
harbour charting. Ordinary roads, bridges, work, visits and freight do the work.

Sunfolk/Dunefolk, Emberkin/Cinderwings and Tidefolk/Coilfolk retain stable bodies,
individual names, palettes and preferences. Native founding is explicit; decoding
an existing resident never assigns a new species. Welcomed newcomers outside their
homelands require corresponding charters/Creative. The six full source bodies append
**after** every old actor/work-pose atlas slot. Every prior source-frame record,
actor atlas rectangle and old actor atlas pixel row is preserved. New PNG height
is greater; the whole old actor PNG hash is intentionally no longer equal.

A versioned explicit frontier opt-in adds hidden prepared sites 14/15/16; site 13
remains reserved for the offshore harbour. Fresh UI worlds enable the new offer
pool; older saves keep the old pool until opting in on the Region map. Their
existing pending choice/terrain/residents are retained. New destinations use the
existing one-of-three seasonal system. New presets can also be chosen at creation.
The four adjoining parcel biomes and their packed preparation format stay intact.
Base-map native villages use frontier metadata version four; prior versions remain
accepted. No per-sprite simulation engine or independent population graph is added.

**550 full tests pass**, including nineteen environment/source/identity/accounting,
water eligibility, surface mining, actual ferry deliveries and native background
founding checks. App analysis, atlas/assets/storage and all **36 old replay files**
pass unchanged; **28 new complete Round 8 checkpoints** are frozen for the render
optimisation. The full catalogue-exhaustion fixture needed explicit opt-in to
exercise new discoveries; its two/one/zero-choice assertions remain. New-test
compiles/imports and the base-native-village codec/initial casting paths were
corrected before this passing run. Some initial CLI calls used the wrong working
directory; their corrected app-scoped commands pass.

The normal release is frozen at `build/round8-frontiers`. Four matched macro cases
and eight new-environment/ferry browser flows run serially via frontiers-verify.py
(resumed PID in frontiers-verify-resume.pid). Their final acceptance and visual
review remain pending. Do not rely on the stale first-attempt exit file.

## Remaining verification and performance work

All **94/94** unique approved sources have implementation bindings; accepted total
is **718** across eight rounds. Browser/visual validation, final measured render
optimisation, after/before replay and preservation checks, and final documentation
remain required. No README edits, private saves, push/deployment or Sudo changes.
