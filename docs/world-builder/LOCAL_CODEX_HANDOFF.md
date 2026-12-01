# ROAG Settlement · local Codex handoff

Updated 1 December 2026 (Asia/Singapore). This is a continuation prompt and current
orientation, not a replacement for executable repository evidence or AGENTS.md.

## Assignment and immediate priority

Settlement is now in its gameplay phase on `main`. The Sudo console, runtime
profiling hooks, dedicated benchmark scripts and temporary sprite picker are
retired. Gameplay tests, the original asset catalogue and the asset generator
are available. The 6,116 unbound catalogue entries are outside the Settlement
browser package. Historical reproduction commands below refer to the earlier
checkout at `3dddf7c0` or to the build specified in each report. The Settlement
workflow is build-and-test only and remains disabled on GitHub. Hosting is local.

The land-unlock and browser memory follow-up is implemented. Saves encode the
current region once, final expansion shares duplicate history states, prepared
terrain uses half the storage, and the reveal paints its visible area.
Dense autosave submission measured about 16 ms after 31–44 ms before.
Browser PSS after collection stayed within 2.4 MiB in two dense comparisons.
Animated unlock frame p95 fell in all three pairs. General steady frame-rate
parity is unresolved under host contention. All 604 tests, six browser
play-and-reload flows, 27 replay checkpoints and four exact paused visual
comparisons pass. See PARCEL_PERFORMANCE.md and evidence/parcel-performance.json.
The optimized release is available at http://127.0.0.1:41377/roag/settlement/.

Chalk Hollows, Braided River and Heather Moor are playable seeded starts in
Survival and Creative. They reuse native terrain sprites, construction rules
and the existing parcel unlocks. The full 604-test suite, six release-browser
flows, 27 legacy replay checkpoints and three legacy pixel comparisons pass.
See SURFACE_PRESETS.md for reproduction and 74 release-browser samples. Two
628-resident runs used 18–25 MiB more process memory in the terrain build.
Final-parcel results vary with host pressure, so performance parity remains
unresolved. The prior release remains on the usual local port 37612.
The terrain release is running at http://127.0.0.1:42835/roag/settlement/.

Round 11 adds Painted Badlands, Granite Fjord and Honeywood Glades to Survival
and Creative. Ochrefolk, Havenfolk and Honeykin use existing job, venue and
route mechanics. All 15 approved 12×12 crops are bound, bringing the inventory
to 931 source bindings and 6,116 unbound occupied entries. See
LANDSCAPE_COMMUNITIES.md and sprite-selections/round-11.json. The historical
Round 11 audit records the initial Painted Badlands proposal.
The local optimized bundle is in build/landscape-communities-optimized.
Stable camera draws reuse the visible object order. The quiet 628-resident
benchmark matched at 16.8 ms p95 in both orders. The 27 legacy replay
checkpoints are exact. The round report records browser, memory and visual
comparisons.

Adjoining unlike biomes now blend ground and forest-floor colors over a narrow
seeded band. Small patches borrow existing ground textures across the join.
The terrain chunk cache tracks the derived blend when land is revealed or
reloaded. Concrete tiles, routes, and saves use the original biome rules.

Browser-created worlds now use generation version 9. Shared ecological
fields vary starts, adjoining land and later regional sites. River and sea
connections follow new parcels. See ECOLOGICAL_TERRAIN.md for authored
exceptions, version compatibility and local verification.

The follow-up standing-slot optimization is implemented; see
STANDING_SLOT_PERFORMANCE.md and evidence/standing-slot-cache.json. Cosmetic
assignments are reused until relevant visible inputs change; refresh sorts only
people needing new slots. Animation time and live poses still advance. Native
628-resident fixture cost drops 143.07→5.09 µs for stable inputs and 146.27→54.01 µs
for changing standing inputs. Browser maximum-map 4× skips 72% of assignment
refreshes, but overall FPS gain remains unverified: frame timings are mixed and
host pressure varies. No simulation, sprite, identity, accounting or save change.

All 597 app tests, clean analysis, both-mode release flows, 27 exact full replay
checkpoints and three pixel-identical reference views pass. Pose equivalence
against a frozen implementation covers 1,200 changing-input frames. The final
Sudo-disabled build/standing-final bundle is
544ef77cbb48cc0d6155f17f6bd70e8245a6c0b9df881b919bad1178b4477e57.
It is copied without QA/profile fixtures to build/site/settlement; HTTP 37612
matches. Raw evidence is /var/tmp/roag-presentation-cache. The previous Round 10
checkpoint below retains its old bundle hashes and verification limits.

The owner approved all sixty Round 10 recommendations. Integration is complete:
raised timber settlement frontages, webbed ruin studies and waterside workshop
courtyards (twenty crops each), with 43 commissioned furnishing designs using 51
crops and nine native regional overview glyphs. See ROUND_10_CONTENT.md,
evidence/round-10-content.json and sprite-selections/round-10-plan.json. These are
bounded presentation/commission roles in existing environments; no new terrain
preset, resident body, simulation clock, save field or mechanical bonus is added.
Whole native assemblies avoid blocked land and use the existing spatial index
and visible Picture cache. Previous 1,211 frame records and actor-atlas bytes
remain exact. All 850 accepted picks across ten rounds are bound: 916 total source
bindings, 6,131 unbound canonical records, eight exact and sixty silhouette
matches. Remaining art is not approved work. The historical picker is stopped.

The performance pass retains baseline/content-only/selector/cache stages,
reverse-order and same-binary A/A calibration. It covers local villages versus
separately founded towns, maximum 120×110 land, 628 residents, actual last-parcel
purchase, panning, covered rooms, menus, saves, navigation, background work,
sampled allocation, traced GC and Linux process PSS. A/A p95 varies 33.4–49.9 ms;
slower results remain recorded. No universal FPS or zero-regression claim is
supported. Six qualified visible-T3 content-only samples show about 16.7 ms p95
for four villages, a second founded town and generated maximum land. Later dense
sampling lost visibility; the final UI optimization has isolated Chromium checks,
not physical-GPU/low-memory or final-UI foreground acceptance.

Final heavy samples encounter measurable global host contention. The instrumented
628-resident repeat is 333.4→150.0 ms p95 with full-memory PSI 2.50%→1.21% and
full-I/O PSI 2.02%→0.38%, and unequal 14.75→26.05 simulated seconds advanced.
No performance-equivalence acceptance is claimed. These measurements cannot
attribute all stalls to either the game or other processes. Final functional
verification passes 595 tests with exit 0, clean analysis/assets/formatting,
both-mode browser flows, native overview/mobile surveys and exact replay/pixels.
The durable report retains 195 headless sample rows and six qualified T3 rows.

The closed furnishing selector now lays out one label rather than every catalogue
label; all choices remain available. A static room repaint-boundary trial did not
show a repeatable raster benefit and was removed. Existing world Picture caching
remains intact. The selector-only trial did not establish a general steady FPS
gain; measure each retained stage before claiming speedups. Both-mode release
E2Es finish real supplied work, select a new finish through the menu, place assemblies and preserve exact reloads.
Painted Undo/Redo pixels, native regional overviews and desktop/mobile surveys
pass. Twenty-seven complete legacy maximum-map checkpoints and three legacy
viewport images remain exact. Full app and scoped final verification are recorded
in the Round 10 report; private saves and README files remain untouched.

Round 10 implementation commits: bf0e62dc, cf904f0c, 78099839, 93f1bbaa; verification
tools 145fb335. The final
Sudo-disabled bundle is
4f7a70117bd6a12eb5a8e602665e6031b2434dde4474b548eb9ebcc2ec5dcbeb,
frozen in build/round10-release (byte-identical to build/round10-optimized). The
normal build/site/settlement copy excludes QA/profile inputs; loopback HTTP
37612 matches the final hash. The authored isolated preview is on 37645; its final T3 reopen reports no
visible client and remains at startup, so it is not qualified foreground
verification. Exact-bundle Chromium E2Es pass. Current
measurements and their limits are recorded in ROUND_10_CONTENT.md. Raw synthetic
evidence remains
/var/tmp/roag-round10-content. There is no public deployment or push.

The following Round 9 checkpoint is historical.

The owner approved all 72 Round 9 recommendations, and integration is complete.
See ROUND_9_CONTENT.md, evidence/round-09-content.json and the per-crop mapping
sprite-selections/round-09-plan.json. Fifteen regional resident bodies reuse
existing homeland/connected-venue arrival rules; six vines, three habitat fauna,
eight canvas enclosure pieces, sixteen camp objects and twenty-four landmark
pieces have world/survey/furnishing roles. There are 26 new furnishing designs
using actual supplies/work/history. Whole native assemblies avoid blocked land
and do not change pathing, rewards or shelter rules. No new terrain preset.

New player worlds enable journeyVersion 1. Old worlds retain their current
behavior until **Welcome regional communities** is chosen in the landscape
menu; existing identities and terrain are not rerolled. Strict decoding accepts
only optional integer 1. Appended actor indices preserve all old pixels; the
additional actor-atlas RGBA payload is about 1.24 MiB, not process-memory data.
All 790 accepted selections across Rounds 1–9 are bound: 856 total source crops,
6,192 unbound canonical records, eight exact and 59 silhouette matches. The
historical proposal/picker is no longer an open approval step; picker 37630 was
stopped before recording the approved IDs. Unused art is not approved work.

All 590 app tests pass with runner exit 0; analysis, scoped formatting, assets,
nine codec checks and 27 byte-identical complete legacy maximum replay states
pass. Survival/Creative release E2Es cover actual work, native furnishing
placement, surveys, Undo/Redo and exact reload; old-world opt-in preserves 24
resident identity tuples. Mobile survey checks pass at 800×640 and 390×844.
World fixtures are authored coverage inputs, not organic-growth benchmarks.

The new prop layer caches a visible Picture by immutable world and camera bounds.
Three complete reference images match pixel-for-pixel. Stationary cache samples
make zero new prop-grid queries or viewport recordings. Both matched run orders
have equal 33.3 ms frame p95 before/after; paint/raster means are slightly slower,
so there is no established frame-rate or total render-time gain. Earlier
presentation-toggle and legacy maximum-map comparisons are mixed and retained,
including regressions. T3 readiness/screenshot frames failed and its tab became
unavailable; local isolated Chromium was the fallback. There is no new visible-T3,
physical-GPU, low-memory, whole-process-memory or GC-attribution acceptance claim.

Implementation commits: 89e34bb2, 692b5f78, d20a95a1; probes b6a734e6. The final
Sudo-disabled bundle f5ba4fd54b8bd63df53312229650ab8e18277826e089a63834ac473a20b7c515
is in build/round9-cached and copied without QA/profile fixtures to
build/site/settlement; HTTP on loopback 37612 matches. Disposable comparison
servers 37641–37644 were stopped after verification. The older 37624 preview
still serves the pre-Round-9 opening release; use 37612 for current content.
Raw synthetic evidence remains /var/tmp/roag-round9. The earlier final-suite
runner was terminated with exit 143 after reporting all tests passed; the full
rerun exited 0. Other harness failures and the rejected eight-pixel-different
atlas trial are recorded in the report. No README files/private saves were
changed, no public deployment/push occurred, and Sudo/local hosting remain
separate. Prior playability/performance details follow as historical context.

The first-session playability tranche is implemented; see
FIRST_SESSION_PLAYABILITY.md and evidence/first-session-playability.json. New
player-created Survival regions use construction policy 1: 14 available tools,
eight starter rows, collapsible groups and themed construction unlocks through
the existing mandatory discovery cards. Existing saves retain base access;
Creative retains all tools. The welcome screen pauses model time. A contextual
checklist covers work, staffed Markets, Village, land and recovery. Narrow home
camera framing exposes the first cottage plots at the existing native 4× scale.
The catalogue invalidation key uses selected discoveries rather than scanning
all 101 tools on each HUD refresh. Prices and simulation rules remain unchanged.

All 582 app tests, clean analysis, scoped formatting and nine codec checks pass.
Repository-wide formatting still flags one pre-existing indentation in
`test/overhead_cache_test.dart`, reproduced from 044cf68a; that unrelated file is
preserved. Browser Survival/Creative flows pass at 1280×800 and 800×640, including
real paid construction, discovery unlocks, land purchase and exact reload. Paid
budget recovery preserves positive earned income and elapsed time. All 38
complete opening/growth snapshots match control except intentional new policy
metadata; 27 legacy maximum replay checkpoints remain byte-identical.

Scripted pacing covers four seeds, Plains/Woodlands and both modes. The eight
Survival routes cost 64 coins plus 40 for the first parcel and reach Village at
9.05 simulated seconds after instant construction; this excludes human thinking
and input time. Creative can buy immediately. The evidence supports guidance,
not lower prices. Human first-session acceptance remains unmeasured.

The paid growth fixture distinguishes four discovered local villages on one
104×30 town from a second founded town with four actual working residents.
Matched headless 1×/4× samples, including initial and reverse-order repeats,
are retained with regressions. A later visible T3 follow-up now has 12 qualified
foreground comparisons; see FOREGROUND_FIRST_SESSION.md and
evidence/foreground-first-session.json. Same input/speed/viewport, each release's
default 4× camera (narrow framing intentionally differs). T3 reported visible:true
before/after each sample, with no focus/hidden events. Preview runtime is server,
not direct physical laptop/GPU acceptance. Both releases deliver about
60 rAF callbacks/s in these 0–30-resident inputs; the reported slowdown was not
reproduced, and no frame-rate gain is established. This is not a 500+ population,
maximum-region or low-memory-device foreground test. Physical GPU presentation,
GC attribution and whole-process/GPU/worker memory remain unmeasured. Earlier
hidden/failed samples are historical evidence, not a matched comparator.

Implementation commits: 652ad554, 9bae7b09, 2ef08268; verification tools 6f3de604.
Normal Sudo-disabled bundle d35e9fb5a5c12b8b996f1d8975654be86d401c28d939dab496f3ffe0fce13b67
is frozen in build/opening-final-release and copied to build/site/settlement;
HTTP hash on loopback 37612 matches. The browser-tested byte-identical cached
comparison is on 37624. Foreground control/final comparisons used 37625/37626,
then those two temporary servers were stopped. Older 37620/37623 servers stopped.
Verify servers before reuse. Synthetic profiling saves are excluded
from the normal copy. No private saves, README files, sprite assets, Sudo behavior
or local-only hosting policy changed. No push/public deployment. The previous
performance tranche follows for historical context.

The follow-up viewport/worker/founded-town tranche is complete; see
VIEWPORT_WORKER_TOWNS.md and evidence/viewport-worker-towns.json. Direct lazy
patch drawing removes the whole-map raster; shared actor/object grids reduce
repeated visibility scans. Automatic save packing uses a bounded worker queue,
with latest-write ordering, synchronous explicit/blur saves and failure fallback.
Immutable building queries and one consolidated resident-state scan reduce
repeated work in every founded town; exact tick cadence/order is preserved.
Whole-model multi-town CPU gains are **not established**: timings include
regressions. Paired building-query microbenchmarks improve 57.23→1.37 ms per
batch. The 14-view camera route measures 579 ms control, 366 ms initial candidate
and 626 ms final release; no consistent panning CPU gain is claimed. Six-town
storage submission improves 37.2→1.5 ms, but a later main-thread commit still
takes 12.8 ms and total completion increases to 49.5 ms. Worker heap/total process
RAM and GC attribution remain unmeasured.

All 573 app tests, clean analysis/formatting and normal release build pass.
47 complete checkpoints match exactly, including 3/6 separately founded maximum
towns in Survival/Creative (738/896 residents, 682/840 in background); 18 exact
pixel pairs and real-worker race/network-fallback tests pass. This is not heavy
multi-town freight or every regional site fully populated. T3 preview delivered
no animation callbacks and did not finish loading the controlled maximum fixture;
measurements use isolated headless Chromium, not live laptop FPS.

Implementation commits: 40d4dab4, e6d73e84, fbc5a0fd; camera verification 1e94c44b;
reveal-edge guard 434183b0. Final normal-motion purchase and 18 pixel pairs pass.
Bundle 7706404ace95afed2374a0e22bdeb654f9d81631034b4ca136628c0486150e9a is in
build/overhead-next-final and build/site/settlement, with matching HTTP hash on
local port 37612 (PID 348994; verify before use). Frozen control
build/overhead-next-control is on 37616; initial candidate is on 37617; final
comparison is on 37618. Prior builds remain intact.
Synthetic probe fixtures in the comparison build were excluded from the normal
copy. No private saves, README files, assets, Sudo behavior or hosting policy
changed. No push/deployment. The preceding maximum-map tranche follows below.

Maximum-map optimization is complete; see MAX_MAP_OPTIMIZATION.md and
evidence/max-map-optimization.json. Road-node navigation fields retain the
existing 16 MiB field budget; the 628-person 120×110 warm case builds 62 fields
instead of 6,624, with zero evictions and logical field allocations of 1.32 MiB
instead of 1,000.64 MiB per 20 simulated seconds. Terrain JSON is cached per
current colony, with exact complete-state snapshot protection. Native 16×16-tile
patches reuse unchanged terrain; three matched final purchases reduce median
bake time 510→168.5 ms and complete save work 114.7→39.25 ms. The patch cache adds
7.25 MiB of native pixels at maximum size, bounded by 16 MiB; cold results include
a 427→639 ms regression. Smaller-world/native timings are variable and all
repetitions are retained. No universal speedup or faster startup is claimed.

All 570 app tests, clean analysis/formatting and normal Sudo-disabled build pass.
All 27 complete replay checkpoints match the frozen pre-change baseline exactly;
20 procedural snapshots round-trip exactly; 16 headless browser scenarios pass,
including exact final-purchase saves and Survival/Creative screenshots at both
zoom limits. Atlas-pixel tests cover negative/partial chunks, edits, connectivity,
Undo, seasons and remote coastal-water changes. This remains one expanded local
town, not many separately founded maximum towns. T3 reported no visible client
and delivered no animation callbacks; headless timings are diagnostic, not live
laptop FPS. No GC or physical lower-memory laptop verification was completed.

Local atomic implementation commits: b4668f30, 6bf21393, ec7a9a1d. Normal bundle
47f98a7fc362b912bfc61e186800a0f4af187196ad345db648f3ae068f963e24 is frozen in
build/max-map-optimized and copied to build/site/settlement; HTTP hash on loopback
port 37612 matches. Prior builds remain intact; profiling control 21e9d202 is on
37614 and optimized comparison on 37615. Detached normal server PID 202092;
verify ports before use. No private saves, assets, README files, Sudo behavior or
hosting policy changed. No push/deployment. Prior component-only baseline is
recorded in EXPANDED_COMPONENT_PROFILE.md and its evidence file.

The general browser-overhead tranche is complete. See OVERHEAD_CACHE.md and
evidence/overhead-cache.json: immutable-scene HUD topology caching, one mood scan
per HUD refresh, cached per-frame actor depths, lower cosmetic overlay detail
at minimum zoom, and fewer save-packing allocations with exact stored bytes.
All 562 tests, analysis, formatting, nine codec checks and normal release build
pass. Four headless before/after Survival/Creative flows pass at 500 residents;
normal-zoom screenshots are pixel-identical. T3 preview was unavailable for
foreground frame capture, so no live browser FPS gain is claimed. Native final
500-person component medians improved ~69% HUD and ~90% depth sorting; Node save
timings were variable. Runtime 2642dab8df2524ef6ae75490b70319bf6fdb1f1f35acb0061a33125d002afac3
is in build/overhead-cache and build/site/settlement, served on local port 37612.
Earlier builds are retained. The normal-profile game preview was reopened at
the owner's request; all benchmark saves used isolated synthetic inputs.

The owner subsequently authorized lower simulation fidelity. The first tranche
is implemented: Adaptive routine AI planning for towns with 150+ residents,
normally 4 Hz with original-cadence fallback for queue pressure/incidents/safety
work, plus off-camera cosmetic pose culling. Movement/production/accounting keep
their original ticks. Landscape menu toggles Adaptive/Full across founded towns;
the setting persists and new towns inherit the capital. Large Adaptive outcomes
may differ from Full, but each mode resumes deterministically in 500-person
Survival/Creative tests. All 560 tests, analysis, formatting and normal release
build pass. See ADAPTIVE_SIMULATION.md and evidence/adaptive-simulation.json.
Native model CPU gain at 500 was inconsistent (one repeat +0.4%, another −6.2%);
do not claim a browser FPS gain. Cosmetic CPU in the chosen test view fell ~30%.
Current local bundle is 5788ae6043ff868bcc4870badfe9b959a40ca855808695ebb31cb0e592f33a10
in build/adaptive-detail and build/site/settlement; ff466fc5 remains frozen.
The previous preview server had exited; a new loopback server uses port 37612
(exec session 42871). Verify it is alive before use.

Live played-world profiling is complete for this diagnostic pass; no gameplay
optimization was authorized/applied during it. See LIVE_VILLAGE_PROFILE.md and
evidence/live-village-profile.json. T3 internal browser, normal ff466fc5 binary,
Survival, private incognito copy: five→eight populated local villages in ONE
expanded town, 38→56 residents, 72×78→120×78. Confirmed-visible 4× runs can sustain
~60 fps even at eight villages; expansion/season/other intermittent stalls were
recorded. Heavy whole-host swapping and hidden-preview throttling confounded
slower readings; the same paused eight-village world later returned to ~60 fps.
Do not infer resident LOD is necessary from these readings. Current counters do
not isolate complete save encoding, Flutter UI/paint, GPU or GC costs. First
candidate: measure full autosave serialization/consistency work and scene rebuilds;
snapshot()/persist() encode twice. No separately founded background-town scaling
or Creative test was added in this live pass. Original default-profile save was
compared exactly against its paused checkpoint after the isolated progression.
The local-only helper tool/live_profile.js records timings/counts, never raw saves.

Loading-screen visual follow-up is complete: full-opacity game sprite masks
(grass/oak/boulder/water/dirt) fill each patch at native integer 2× scale; the
illustration disclaimer is removed. Desktop/phone, progress, reduced motion and
cleanup browser checks pass; normal packaging passes. The game bundle stays
byte-identical to ff466fc5. Current preview serves build/site/settlement at
http://127.0.0.1:37612/roag/settlement/, PID 3145931 (replaces the earlier preview
PID below). Evidence: /var/tmp/roag-loading-sprites-result.json. See the follow-up
section in LOADING_AND_LAND_UX.md. Frozen Round 8 builds are preserved.


Round 8 is **complete: 94/94 unique approved sources across all six authorised
feature groups**, 718 accepted selections total. Working Frontiers, Regional Craft
Commissions, Layered Ruins and Remembrance, Sunlands/oasis peoples, Emberlands/ash
peoples and Tidal Isles/coastal peoples are implemented through existing real work,
stock, travel, histories and deterministic generation. The manifest scope is the
earlier 88 plus six bodies; the proposal lists overlap, so it is not 176/182 unique
crops. No unselected 82-crop list was invented. round-08-plan.json has zero pending.

**Final normal Sudo-disabled release:** `apps/settlement/build/round8-complete` and
`build/site/settlement`, runtime source 53836065:
`ff466fc5f2fcc9d805249a3dff465a35c8b143aeb8d12d1b58c6f84ce0ab45d7`.
All **553 Settlement tests**, clean analysis/formatting, deterministic assets,
**694 native atlas crops**, **nine storage checks**, source audit, normal packaging,
**36 old plus 28 new byte-identical complete replay checkpoints**, and **14 final
binary browser workflows in Survival/Creative** pass. Final native flows wait for
portrait PNGs and render frames, and check console exceptions. Eight additional
loaded-native visual checks pass on f35; final ready screenshots were reviewed.
An early portrait screenshot preceded readiness; ready header/room images display
correctly. No persistent image error was found.

Preservation checks pass: **986 prior individual PNG files unchanged**, all **982
prior source-frame records unchanged**, every prior actor-atlas pixel row and
rectangle retained, plus six README and seven earlier accepted-export hashes.
Six bodies append after every old actor/work-pose row. Whole atlas PNG hashes
change intentionally. Site 13 remains the offshore harbour; new sites are 14–16.
Existing worlds retain concrete terrain, pending choices and identities; new
frontier offers require explicit opt-in for old saves. New UI worlds opt in.

The measured optimisation retains one nearest-neighbour terrain viewport raster,
with a **32 MiB retained-pixel cap** and original-renderer fallback. A held pointer
pan uses the original renderer throughout; cache builds AND cache hits are zero
in both final macro probes. Ending/cancelling the gesture restores normal policy.
Entering an opaque room releases the derived raster; room cache pixels/world
renders are zero while explicit Resume still advances all founded-town clocks.
Pixels pass source/origin/alpha/fractional-pan/integer zoom-transition/budget checks.
No actor cap, simulation skipping, background-town suspension, reduced sprite
scale or saved-state field was introduced.

Final **30-second matched CPU CanvasKit samples with affinity 0–3** compare 9ae728ca
same-content control against ff466fc5. Mean running frame time: local Survival
65.82→60.92 ms (**−7.5%**), regional Creative 72.72→59.19 ms (**−18.6%**), generated
Sunlands with **96 actual residents** 116.02→81.43 ms (**−29.8%**). Legacy full flows
use lightweight counters; stress has no diagnostics. All fixtures/hashes match.
Pan/construction/room timings remain mixed: local paused-room mean regresses
87.96→117.64 ms and regional pan p95 66.8→83.2 ms. No general room, pan, hardware
GPU, whole-game FPS, memory or human-balance gain is claimed. A separate identical
paused-room checkpoint on f35 stays byte-identical/clock-still and measures
109.09→99.77 ms; whole-flow room stages advance different simulation amounts first.
The cause of their variation remains unverified. Software rendering remains costly.

CPU/heap/GC component traces identify CanvasKit bitmap rasterisation as the main
measured cost, with small model/navigation/layout/background work in these worlds.
These component captures are from the intermediate 6fb viewport build, not a fresh
final heap measurement. Flutter widget-build and Dart snapshot-encoding costs are
not individually isolated. All earlier positive AND negative measurements retain
their actual hashes in evidence/round-08-complete.json. The 6fb candidate rebuilt
13 rasters during a held pan, motivating suppression in f35 and the final complete
original-renderer gesture path. The per-sprite tint cache was rejected and archived
under /var/tmp/roag-round8/rejected-tint*; **do not reapply add-tint-cache.py**.

See [ROUND_8_CONTENT.md](ROUND_8_CONTENT.md),
[ROUND_8_PERFORMANCE.md](ROUND_8_PERFORMANCE.md) and
[evidence/round-08-complete.json](evidence/round-08-complete.json). The audit has
784 bound source crops, eight exact-pixel duplicates, 50 matching silhouettes and
6,273 unbound occupied records. The remaining catalogue is available for selection,
not an approved implementation backlog. Performance, controls/onboarding, economy
and sustained human Survival playtesting should precede another automatic content
pass; other unfinished product intentions below remain design work.

All owned verification browsers/coordinators have stopped. Raw source baselines,
fixtures, complete checkpoints, hashes, metrics, traces, sampled heaps and screenshots
remain in /var/tmp/roag-round8. complete-checks.exit and complete-browser-checks.exit
are zero; earlier failed attempts are documented in the content report. Do not
repeat the full matrix just to discover status. The intentional final local preview
is running at **http://127.0.0.1:37612/roag/settlement/**, PID **3104876**, verified
against the final bundle hash; its log/PID record is final-preview.* in that directory.
No README edits, private-save/profile access, push/deployment or Sudo changes.
Hardware GPU, other browser engines, touch and the private player world are unverified.

Round 7: **93/93 approved sprites implemented**, bringing accepted selections to
624. Local commits: 2b3299d2 approval, 6cba6e1a waterworks (30), f890e0d7 editable
rooms/commissions (40), e4e86cdc caravans/field scholarship (23), c4cb1acc geometry
cache, 69e0b1aa UI/E2E tooling. All **510 tests**, clean analysis, 606 native atlas
checks, nine storage checks and **24 byte-identical authoritative replay files**
pass. Twelve complete geometry benchmark checkpoints also match before/after.
Support-decision microbenchmark median improves 17.1% with beds and 95.5% without;
this is not a whole-game FPS gain. See ROUND_7_CONTENT.md and ROUND_7_PERFORMANCE.md.

**Round 7 content verification is complete, with performance limits recorded.**
All six final-build browser workflows pass in Survival/Creative using explicitly
labelled CPU CanvasKit contexts (per-record compositor configuration). The normal
Sudo-disabled packaged release SHA is
0f77e13c9bb6d2c7e21d6180a4cc11f1325e6aad401bf1dc75621d0013e487ea.
Five cache-stage default-renderer cases also pass, but Chromium software-WebGL
crashes occur in the preserved old control too; cause unverified. No matching
core/kernel OOM record was found. Three matched CPU macro pairs complete; regional
Survival after and the before allocation/GC diagnostic remain unavailable. No
general FPS, memory or throughput gain is established. See ROUND_7_CONTENT.md,
ROUND_7_PERFORMANCE.md and evidence/round-07-complete.json for exact scope and
failures. All content browser jobs are stopped. Raw artifacts remain in
`/var/tmp/roag-round7-implementation`.

The loading/checklist follow-up is **complete**. A full-screen illustrative native
terrain patchwork covers boot and all preparation, with actual percentage progress
and reduced-motion support. Flame's engine is paused behind it, and the hidden
Flutter progress dialog no longer rebuilds. Matched CPU-renderer opening samples
improve 60.246→4.376 s Survival and 76.598→4.918 s Creative. This is an opening gain,
not whole-game FPS evidence. All 513 tests, clean analysis/formatting, 606 native
atlas checks, nine storage checks and 24 byte-identical replay files pass. Both
modes pass creation/reload, responsive illustration, land requirements and
free/paid purchases in isolated CPU CanvasKit browsers. Final normal packaged
release (Sudo false):
c0d0136bec065334434c4e1193eb2bf0474975bbaadf13a0ad83f9a56cd84ccb.
All owned verification jobs/servers are stopped. Raw artifacts: `/var/tmp/roag-loading`.
See LOADING_AND_LAND_UX.md and evidence/loading-land-complete.json, including the
corrected JS tear-off compilation issue and canonical-JSON test fixture issue.
No private saves, README edits, push or deployment. Land requirements use the
existing backend and manual purchase; the paused dialog needs no polling timer.

Progression remains a **design recommendation**, answering the owner's question:
use existing one-of-three discovery offers for themed build bundles; retain
Creative's full catalogue and explicitly grandfather existing saves. No research
currency, skill tree, tool gate or discovery RNG changes were implemented. The
new-world starter/pacing/versioning proposal is in LOADING_AND_LAND_UX.md.

The additional unused-art audit is complete in commit 51e030f3: 6,370 unbound
records, with an **unapproved 88-crop future proposal** (boundaries 28, restoration
30, commissions 30). All 88 RGBA/foreground-mask hashes are distinct and unbound;
189 crops were visually reviewed. See NEXT_THREE_CONTENT_TRANCHES_ROUND_8.md and
round-08-proposal.json. These are not an implementation backlog.

A fresh 29 November terrain/content refinement now visually reviews **316 unique
unbound crops**, including all 55 terrain-classified Urizen entries and the full
88-crop shortlist. The candidate JSON remains unchanged and unapproved. Metadata
shows 3,260/4,951 unused Urizen entries are actors; 34/55 terrain entries are modern
roads. The recommendation is three deeper uses of existing biomes: working
frontiers (28), layered ruins/remembrance (30), and regional craft commissions
(30). Suggested implementation order: crafts, restoration, gates. See the expanded
NEXT_THREE_CONTENT_TRANCHES_ROUND_8.md and evidence/round-08-tranche-review.json.
This refinement changes proposal documents only; the runtime/build remains as above.


**Latest owner steering:** finish the preceding Round 7 work FIRST, then implement
an initial “Opening landscape” loading screen that absorbs the existing Preparing
world stage. Show a coarse patchwork minimap filling in using existing sprites,
with truthful preparation progress; preserve deterministic generation and hidden
future geography. Also make adjoining-land requirements explicit as a point-form
checklist. Clarify manual purchase versus automatic unlock if needed; do not
silently auto-spend funds. The owner asks whether to progressively expose house,
road and customisation types, preferring one upgrade from three rather than a skill
tree. Recommendation already communicated: reuse Survival's existing discovery
choices, keep Creative fully available; inspect/make a design recommendation
before changing progression rules. Loading and land UI are complete as recorded above; progression rules remain unchanged. Relevant files: main.dart onReady/prepareWorld; WorldPreparationDialog;
land_expansion_dialog.dart; LocalDevelopment; discoveries/toolAvailable.



The owner approved **all 93 Round 6 candidates** and requested thorough
implementation, atomic local commits and continuing benchmarks. All **93/93** are
implemented: 25 biome/river crops, 34 mine/logistics crops and 34 textile crops.
There are **531 approved selections** across Rounds 1–6, with none pending.
`round-06.json` records approval; `round-06-plan.json` and `ROUND_6_CONTENT.md`
record scope. Commits 054dc4e4, 246ab013, 37652cc2, 4aa3e7a7 and 1cd5e396 record
approval, the three content tranches and release regression tooling.

All **498 tests**, analysis, formatting, native atlas/storage checks and sixteen
byte-identical old replay checkpoints pass. The four new mine/textile browser
scenarios pass in Survival and Creative, including real delivery/attendance,
exact reloads and interrupted connections. Native room/outdoor screenshots and
the all-known regional map were inspected. Shared preview twice stopped producing
frames; final visual inspection used isolated Chromium. Regional-map checks now
use its actual dialog/site semantics because its painted title/seed are absent
from Flutter's accessibility tree. Normal local release SHA is
`5a1fbad5dd226e133cb9ed42fb0e552a807374209f91ed7bc7b2e78fd287e5fb`, with Sudo disabled.

Final performance evidence is complete in `ROUND_6_PERFORMANCE.md` and
`evidence/round-06-complete.json`, with raw artifacts in `/var/tmp/roag-round6`.
Four paired normal cases alternate before/after order and distinguish local
villages from independently founded towns in both modes. Primary map p95 is
similar; regional Creative rooms regress 66.6→116.7 ms p95. A reverse-order repeat
also has slower after rooms and map. The cause remains unresolved; similar script
totals do not prove a cause. After heap samples are higher in all primary pairs.
No general FPS, memory or throughput improvement is established. Prioritise
measured performance and human playability before optional content expansion.

The first local biome sample overlapped shared-preview navigation; it is excluded
in favour of `biome-clean`. A wrapper ended with signal 143 after all 498 tests
passed; confirmed stopped, then resumed missing analysis/packaging successfully.
All 93 source bindings, previous accepted selections, source frame records, actor
atlas and README hashes pass preservation checks. No unrelated unused art,
README edits, private-save access, push or deployment is authorised. New mine
carts retain fixed routes and wait for their original connection to be restored;
this limitation and hardware/browser/balance verification limits are documented.

The owner has subsequently approved **Round 5: 91 crops** from the three-major-
tranche proposal and requested all three tranches, browser/visual verification,
then a measured performance improvement and a fresh unused-art proposal. This
new instruction supersedes the earlier Round 4 cap and performance-first ordering
below. All **91/91** approved Round 5 crops are implemented: food/hospitality (60),
specialist work (17) and frontier ecology (14). All 482 tests, both-mode content
E2Es, native visual checks, analysis, formatting, assets and storage checks pass.
The static atlas and covered-world render skip retain all 16 complete replay
states. The six-case release matrix records median startup 8.14→5.94 seconds and
238→3 image requests; frame pacing remains variable, with no overall throughput
or memory gain established. See `ROUND_5_CONTENT.md`, `ROUND_5_PERFORMANCE.md` and
their evidence. The packaged local release has Sudo disabled.

There are now **438 approved selections across Rounds 1–5**, with none pending.
The fresh unused audit leaves 6,561 unbound catalogue records. A **93-crop future
proposal** groups wild regions (25), cavern logistics (34) and textiles/household
life (34); see `NEXT_THREE_CONTENT_TRANCHES.md` and
`sprite-selections/round-06-proposal.json`. It is not an approved backlog. Keep
future terrain generation versioned, mine freight accounted for and full-native
garment props separate from identity-stable residents. Owner selection is needed
before further content implementation. Performance, controls, onboarding and
sustained Survival playtesting remain priorities.

Atomic local commits are authorised; no push/deploy, README edits or private-save
testing. Local test artifacts and interrupted/crashed-run logs are retained under
`/var/tmp/roag-round5`. One Chromium crash has no confirmed cause; its unchanged
retry passed. Shared preview twice stopped producing frames, so final visual
inspection used isolated Chromium screenshots.


Round 4 is complete: **40/40 approved sprites integrated**, in three tranches.
Sixteen civic/home furnishings reuse native room projections. One staffed
Windmill has two identity-stable exteriors and produces income/Provisions only
through actual work. One outdoor Festival Garden uses 22 seasonal/decorative
sprites and existing real-attendance gathering rewards. There are no new grain
inventories, NPC populations, animation timers or festival save fields.

All 445 tests, analysis, formatting, assets/storage and Survival/Creative
release-browser checks pass. Four matched before/after authoritative states are
byte-identical, including expanded maps with existing frontier finds/villages.
Old frame records, actor atlas, prior accepted exports and README files remain
unchanged. The Sudo-disabled local release is updated. See [ROUND_4_CONTENT.md](ROUND_4_CONTENT.md)
and [evidence/round-04-complete.json](evidence/round-04-complete.json) for complete
scope, corrected test assertion, interrupted verification jobs and passing reruns.

The owner approved atomic local commits. Commit 68b4c75b contains civic interiors;
commit bd186bdb containing the tested Windmill changes was observed during
verification and preserved; 580989bf records its evidence. The final Festival
Garden commit completes this scope. No push or deployment was performed by this
task. No private saves or README files were changed.

**Next priority: performance and playability**, then controls, onboarding, balance
and sustained playtesting. The owner explicitly capped this pass at these three
tranches. All 347 accepted selections across Rounds 1–4 are integrated. The unused
catalogue is not an approved implementation backlog.

Round 3 accepted content, 23 November: the owner exported 146 selections.
`round-03-export.json` preserves the exact attachment; `round-03.json` contains
its ordered IDs. All source rectangles and pixel hashes match the catalogue.
The owner supplied mouse, dolphin/fish, elephant, hornet, butterfly and windmill
identity corrections, stored in picker overrides. The two windmills were not
selected in Round 3; both are now approved and integrated in Round 4.

Round 3 is complete: **146 of 146 accepted selections integrated; none pending**.
Batches 7–9 complete the final 71: eleven Inn provision displays, six Reading Room
travel-atlas illustrations and 54 static Music Hall theatrical stances. The
illustrations are authored room content, not inventories or new biomes. Stances
require actual stationary visits and preserve body/palette/identity, returning
to ordinary art on departure. Uncertain held props have neutral stage labels;
no combat mechanics or animation order are inferred.

All 435 tests, analysis, formatting, assets/storage and both mode release-browser
checks pass. Both 1,200-tick before/after states are byte-identical; actual Music
Hall visits also pass matched 300-tick continuation. All old frame records and
actor-atlas pixels are retained. The Sudo-disabled local release is updated.
All 161 earlier selected bindings remain integrated. See
[ROUND_3_CONTENT.md](ROUND_3_CONTENT.md) and [evidence/round-03-complete.json](evidence/round-03-complete.json).

The owner authorised atomic local Git commits. A prerequisite commit records
previous completed Settlement work, followed by separate Inn, atlas and stance
commits. No README files or private saves were changed; no push or deployment.
The unused catalogue remains unapproved. Further sprite selection needs a new
owner selection; no accepted Round 3 implementation backlog remains.

The old picker server was cancelled by the T3 restart; do not restart it writing
to the accepted `round-03.json`. Keep any later review shortlist separate.
The picker builder now skips accepted recommendations already integrated and
retains strict rejection of unexpectedly unavailable recommendations. An updated,
source-verified unused review build is under `/var/tmp/roag-sprite-round3-labelled`.

Performance continuation update, 23 November. The first authored small-world
baseline and optimisation tranche are recorded in
[BROWSER_PERFORMANCE.md](BROWSER_PERFORMANCE.md). The release caches the
construction catalogue and expansion labels, with matched two-mode browser
measurements and exact fixed-tick replay outcomes. Use that report and its
evidence before repeating the initial investigation below. Substantial
software-rendering costs remain, and the exact player save is still unverified.

Population benchmark continuation: [GENERATED_WORLD_BENCHMARK.md](GENERATED_WORLD_BENCHMARK.md)
records two normal-release Creative sweeps with 50–600 arrived residents on
generated expanded terrain. The 1,000-resident growth fixture contains 600 arrived
and 400 queued residents; its browser run is partial after pause automation timed
out. It does not establish a mature 1,000-resident capacity.

Further optimisation: [LARGE_WORLD_PERFORMANCE.md](LARGE_WORLD_PERFORMANCE.md)
records bounded navigation caching, cached map bounds and arrival origins. All
391 tests and 38 replay/route JSON comparisons pass. Two matched release runs
improve the growth-case p95 from 500–1,467 ms to 133–167 ms on SwiftShader. A fully
arrived 1,000-resident after-only fixture now passes a 30-second browser sample;
software-rendered frame pacing remains poor. The packaged local release is
updated; no commit or deployment was made.

World preparation: [WORLD_PREPARATION.md](WORLD_PREPARATION.md) records preparation
of all regional founding maps and four-biome adjoining terrain before new-world
play. A responsive progress dialog also rebuilds this derived cache on app load;
cache data stays out of saves. Purchases still apply current edges, village IDs,
prices and history. 396 tests, 51 generation comparisons and 28 prior replay files
pass. Browser checks cover both modes, westward expansion and exact expanded-save
reload. Expansion now saves after its final reconciliation to preserve live NPC
timers. The local packaged release is updated; no deployment or commit.

Continue as the owner's local engineering/design collaborator in
`/home/gongahkia/coding/projects/roag`. Inspect the repository, preserve existing
work, then proceed with the next authorised work below. Do not require the old
chat transcript to understand the task.

The owner reports that the game **really slows the browser down with about two
villages and two explored tiles**. This is a user report, not a profiled diagnosis.
Clarify in the reproduction whether these are discovered local villages on one
expanded map or separately founded regional towns, and whether “tiles” means land
parcels or regional sites. Start with available evidence and useful authored
reproductions rather than blocking all progress on that clarification.

The owner wants optimisation after the selected sprite backlog is complete.
**That condition is now met: the original 70 selections and all 91 Round 2
selections are integrated.** Begin performance reproduction, profiling and measured
fixes next. No new sprite batch or extra gameplay feature needs to precede this.
The unused catalogue is not a commitment to implement every available drawing.

First deliverable: establish a reproducible small-town browser baseline, identify
the dominant measured costs, then implement and verify the smallest coherent
optimisation tranche. Continue through implementation and local verification;
do not stop at a list of speculative optimisations.

## Read this much first

1. Applicable `AGENTS.md`; `apps/settlement/pubspec.yaml` and lockfile; root
   `Makefile`; the relevant release/serve/test scripts.
2. `PROJECT_VISION.md`, `ROADMAP.md`, `ENGINEERING_GUIDE.md` in this directory.
3. `ROUND_2_CONTENT.md` and `evidence/round-02-ferries.json` for the latest scope,
   verification and limitations. Read `FRONTIER_LIFE.md` for local villages and
   `SPRITE_CONTENT_TRANCHES.md` for the original 70 as needed.
4. Relevant source and profiling tools listed below. Older goal reports describe
   historical checkpoints; their counts and performance results are not current
   browser measurements. Inspect narrowly rather than loading every old report.

Start with `git status --short --branch`. The branch at handoff is
`codex/clickable-interiors`. There are many modified and untracked files containing
completed work from earlier sessions; untracked does not mean disposable. Preserve
them. Do not reset, clean, overwrite, stash away or deploy this state as
part of onboarding. The owner authorised the recorded local content commits. This handoff does not authorise unrelated cleanup.

## Product intent and standing constraints

- Active game: Dart/Flutter/Flame under `apps/settlement/`. Root Lua/LÖVE,
  poker/card/dice/Boggle systems are retained history, not the current engine.
- Fantasy settlement-building roguelite: construct, connect and watch autonomous
  inhabitants work, socialise, travel and react. SimCity/RollerCoaster Tycoon-style
  readable consequences, Townscaper-inspired building, and RimWorld-inspired
  contextual events. These references are directions, not claims of equivalent
  implementations. No dungeon-crawling or tactical-puzzle pivot.
- Exactly two player modes: **Survival** and **Creative**. Sudo is a separate,
  disposable developer console, not a third player mode. Normal releases disable it.
- Build outward from a persistent town into adjoining biomes and districts; keep
  the founding hub. Discovered villages can share that expanded map and connect
  by roads. Regional towns and freight also exist. Avoid mandatory micromanagement.
- Preserve honest causality: actual work earns income; actual journeys deliver
  people/freight; services and protection require real attendance/access. Preserve
  identities, accounting, deterministic choices and saved historical outcomes.
- Common native art cell is **12×12**, rendered with nearest-neighbour integer
  zoom. Never shrink actors or props to fit on top of another exterior sprite.
  Actors may use ordinary ground/path foreground layering. People/animals can
  disappear inside a home/venue and reappear later. Props belong in the HUD or
  separate zoomed interiors. Actors and props use separate interior floor cells.
- Preserve bitmap typography (BigBlue), stable house/resident recolouring, night
  sleep indicators, automatic mandatory three-card discovery choices and coin
  celebrations/reveals. No “Choose later” discovery action.
- Existing saves, seeds/concrete terrain, identities, selections and paid/free
  Undo/Redo remain compatible. Construction history must not rewind earned money,
  simulation time, completed discoveries, incidents or delivered freight.
- **Never modify any README.md**, even temporarily. Record initial/final hashes.
  Keep canonical art/catalogue, licences/credits and historical systems intact.
- Public hosting was removed at the owner's request; the combined Pages workflow
  was disabled. Work locally. No republishing or re-enabling deployment without a
  new explicit request. Do not commit without instruction.
- Use disposable authored saves and fresh browser contexts. Never overwrite the
  private player profile or use it for destructive/debug tests. An offered save
  can be copied/exported for reproduction; preserve original bytes.
- Follow repository communication/verification rules; report uncertainty and
  unavailable checks. Do not claim a speed improvement from intuition or tests
  that never render the game. Do not delegate to subagents unless authorised.

## What is implemented

The established game includes road/cottage construction, drag brushes, relocation,
Undo/Redo, persistence/import/export; autonomous residents, peoples, visitors,
jobs, production/income, happiness, social services and civic concerns; seasonal
weather, incidents, staffed protection, damage/repair; seeded terrain and bridges;
regional development, multiple towns, real freight, discovery choices and exotic
biomes (including Tundra, Deep Forest and Caverns).

More recent work includes:

- Survival/Creative simplification with legacy rules preserved and separate Sudo.
- Original 70-sprite tranche: husbandry/pets, farms/workshops/hauling,
  inhabitants/culture/housing, working fishing/harbour freight and biome finds.
- Repeated adjoining land purchases in all four directions, rising costs,
  connected local-improvement gates in Survival, animated reveals/coin effects.
- Seeded ruins/treasure, organically varied discovered local villages (eight
  street families), real homes/services/residents and bounded natural growth.
  Old regional village saves remain supported.
- Live clickable houses, cargo decks and many work/social/civic interiors;
  native furnishings and actual current attendance, click/Escape/Back return.
  These are read-only views, not a separate indoor movement simulation.
- Round 2: **32** craft/furnished-room sprites; **28** wildlife/inhabitant/habitat
  sprites; **19** civic/ruins/discovery sprites; **12** coast/passenger-ferry
  sprites. All four slices complete. Weaver/Carpenter jobs, native house variants,
  keeper habitats, civic services, actual Archive/Palace work, fellowship,
  charters and restorable themed ruins connect the art to existing systems.
- Latest ferry slice: terrain-aware shore joins/waves; 12-coin Ferry Landings
  (free Creative), road aprons and free pairing; real two-person boarding,
  sailing, disembarkation and empty repositioning. Real dockkeeper required.
  Wind/snow and pause hold departures. Clickable native decks show the manifest;
  riders are hidden outdoors. Interrupted journeys can physically return without
  delivery credit. Bridges cannot be constructed/restored beneath a ferry.
  Missing approach roads hold riders until repaired; no teleport rescue.
  Limits: eight local connections and 128 water steps per course. Existing
  freight/fishing remain separate; no ship collision model.

## Sprite completion and evidence

Accepted files must remain unchanged:

- `sprite-selections/round-01.json`: 70/70 bound;
  SHA-256 `e8a12b535ff16ed12149d1ceb5a19418bb88c4a6f464264d920e1a52ed3701a6`.
- `sprite-selections/round-02.json`: 91/91 bound;
  SHA-256 `2cafe8413eceb0028b1d131b01f644d68ca3d898eba9210af9c96b162aedf3e1`.
- `sprite-selections/round-02-plan.json`: all four slices `complete`, with source
  IDs, rectangles and runtime bindings. Verify source IDs against the manifest;
  “bound” alone is not a substitute for each slice's gameplay/visual evidence.

Fresh audit on 23 November: 11,887 catalogue records; 7,115 occupied; 227 distinct
bound crops; 6,850 unbound, five exact-pixel variants and 33 silhouette matches.
Unused entries include UI icons, variants and fragments, not 6,850 promised game
features. If the owner later selects more, use a new shortlist rather than
rewriting accepted selections. The temporary picker defaults to Round 2's file;
pass a new `--selection` when serving a future round.

Latest recorded verification (not automatically rerun by this handoff):
**388** model/widget tests passed; after final cosmetic polish, **27** focused
ferry/interior/coast regressions passed. Analysis, 119-file formatting, deterministic
asset checks (208 ordinary crops and 29 actor bodies × four palettes), catalogue
audit, nine storage codec checks and local Sudo-disabled release build passed.
Both modes passed local Chromium construction and visual/interaction checks at
1320×940 and 800×640, including in-flight reload/return and actual remote work.
Post-polish browser checks skipped unchanged construction checks; their earlier
full two-mode results are retained separately. See the ferry evidence JSON for
hashes, exact scope, corrections and artifact paths.

The evidence artifacts currently live under
`/home/gongahkia/.codex/visualizations/2026/11/22/01a2012f-649d-75f3-a776-b9a2d52f9da7/roag-round2-ferries`.
These are machine-local paths; historical scratch files may disappear.
Safari, Firefox, touch and human natural pacing/balance remain unverified.

## Performance work: reproduce, measure, then optimise

The exact private player report remains unverified. Authored fixtures have now
been profiled in the reports above; continue from their evidence. Treat rendering,
model ticks, navigation, Flutter/HUD rebuilds, save/encode/packing, allocation/GC,
asset loading and background-town work as investigation areas, not established
causes. There is already terrain raster caching, viewport filtering and actor
atlas batching; inspect their behaviour before inventing parallel systems.

1. Build a normal **release** baseline at 1×. Reproduce the owner's small case
   using a copied save if available, otherwise deterministic authored fixtures:
   one starter town; one map with two discovered villages and two bought parcels;
   and two founded regional towns. Record population, world dimensions, actual
   village/town counts, exploration state, weather, speed, viewport, browser,
   graphics backend and fixture hashes. Keep variables matched when comparing.
2. Measure idle, pan/zoom, dragging construction, opening views, autosave, active
   journeys and settlement switching. Compare paused versus 1×, and only then
   higher speeds. Record frame-time distributions (p50/p95/p99), long tasks,
   physical input-to-visible feedback, achieved simulated time/wall time, CPU,
   memory/GC where available, startup/reload and storage costs. Separate model,
   presentation, paint/raster and save costs; internal stopwatch timings do not
   cover all browser work. Check profile instrumentation overhead separately.
3. Reuse/adapt `tool/goal12_performance.cjs`, `goal12_fastforward.cjs`,
   `goal12_replay.dart`, `goal11_performance.dart`, `scaling_browser.cjs`, and
   the local-village/ferry fixture patterns. Inspect scripts before running:
   older default URLs, fixtures, labels and Sudo assumptions can be stale.
   `?profile=1` exposes `window.settlementMetrics`; normal mode is still the
   end-user acceptance target. Sudo is useful only as a separate diagnostic copy.
4. Profile one case at a time without concurrent owned builds/tests/browsers.
   Report shared-host load and software rendering. Capture a pre-change baseline
   and authoritative replay checkpoints before edits; do not lose the comparison
   by overwriting the only pre-change executable/results.
5. Explain the measured bottleneck and strategy, implement the smallest coherent
   fix, and rerun the same cases. Prefer eliminating repeated work, correcting
   cache invalidation, spatial indexing, bounded allocations and UI/save work
   where measurements justify them. Do not cap population, shrink sprites,
   remove features, stop background towns, alter economic outcomes, reduce
   simulation fidelity or change tick semantics to manufacture faster results.
   Major fidelity/architecture tradeoffs require a concrete proposal first.
6. Test exact before/after authoritative outcomes for fixed inputs/ticks, save
   continuation and legacy compatibility. Preserve 50 ms fixed ticks, RNG,
   event/trade accounting, ferry manifests, access/history and construction
   responsiveness. Broaden with required model, release, asset and both-mode
   visual checks appropriate to changed code. State measured gains and remaining
   costs; a 20× button or VM benchmark is not proof of rendered speed.
7. Record reproduction, hardware/browser, commands, before/after metrics, replay
   evidence and limits in a non-README report; update the roadmap. Validate the
   small reported case before focusing exclusively on 500–761-person stress tests.

Useful source owners: `settlement_game.dart`, `build_art.dart` and
`resident_presentation.dart` for rendering/presentation; `main.dart` for HUD and
save cadence; `region.dart` for shared-clock active/background scheduling;
`colony.dart`, `navigation.dart`, `society.dart`, `habitats.dart`, `civic_life.dart`
and `ferries.dart` for model work; `web/platform.js` for storage packing/JS bridge.
All are under `apps/settlement/` (`lib/` unless otherwise indicated).

## Other remaining work, after the performance priority

These are future design/work streams, not permission to implement everything now:

- Human Survival pacing, prices, clarity, meaningful discovery variety and fun.
- Editable furnishings/creating interior items; interior walking; more entry
  targets. Many venue interiors already exist, so audit coverage before claiming
  every building lacks one. Read-only decks/houses are already implemented.
- Richer scale navigation and kingdom/area zoom (the owner's Caves-of-Qud-style
  direction), biome transitions and more procedural terrain depth. A regional
  map exists; a full nested kingdom/local system does not.
- Independent persistent animal populations, deeper relationships, cohort labour
  and inter-town migration. Current habitat fauna are not a complete population
  simulation. More work/play metrics, contextual events and maritime events can
  be proposed after performance is under control.
- Goal 13 consolidation: dependency/usage map, catalogue media-ownership failure,
  reviewed archival/removal proposals, separate CI validation from publication,
  broader browser/touch/accessibility/audio checks and durable documentation.
  Historical classic catalogue tests have a known ownership assertion failure;
  do not weaken it or delete assets to make it pass. Destructive cleanup requires
  a concrete reviewed scope; this task is not blanket deletion authorisation.

## Local tooling and commands

This host is Linux/Bash despite the guide's generic macOS default. Current local
SDK: `/var/tmp/roag-goal09-tools/sdk/flutter/bin/{flutter,dart}` (Flutter 3.50.0 /
Dart 3.14.x); Flame 1.38.2, material_ui 1.11.0. Honour release.sh's pinned SDK checks
and the lockfile; do not upgrade dependencies incidentally.

Use a writable `TMPDIR=/var/tmp/roag-round2-tools-tmp`; `/tmp` has had quota issues.
Playwright is available via `NODE_PATH=/var/tmp/roag-goal09-tools/node_modules` and
Chromium at `/usr/bin/chromium`. Verify these paths rather than assuming permanence.
The existing release was served at `http://127.0.0.1:37612/roag/settlement/`; verify
it is alive. Use the existing server if appropriate, otherwise start a loopback
server with the documented deployment prefix. Do not kill unrelated processes.

From the root:

```sh
TMPDIR=/var/tmp/roag-round2-tools-tmp make settlement-build FLUTTER_BIN=/var/tmp/roag-goal09-tools/sdk/flutter/bin/flutter
SETTLEMENT_PORT=37612 make settlement-serve
python3 -B apps/settlement/tool/assets.py --check
python3 -B apps/settlement/tool/audit_unused_sprites.py
```

From `apps/settlement/`, with that SDK on a command-local PATH or using absolute
executables (do not edit system configuration):

```sh
flutter pub get --enforce-lockfile
flutter analyze
dart format --output=none --set-exit-if-changed lib test tool
flutter test --no-pub --concurrency=2 --reporter expanded
node tool/storage_codec_test.cjs
flutter test --no-pub tool/round2_ferries_fixture.dart
NODE_PATH=/var/tmp/roag-goal09-tools/node_modules node tool/round2_ferries_browser.cjs Survival Creative
```

Set `TMPDIR` on SDK commands as needed. Verify harness dependencies/default output
locations; regenerate disposable fixtures. Browser readiness must include the
loaded game canvas, not just the Flutter shell. All new implementation should
remain reviewable in this existing worktree with concise evidence and a clear
handoff; do not declare it complete until required verification passes.
