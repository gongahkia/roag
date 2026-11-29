# Round 7 implementation

Owner approval: all 93 proposed crops, 29 November 2026. The original proposal is
preserved; `round-07.json` records acceptance and `round-07-plan.json` tracks work.

## Managed soils and waterworks · 30/30

Twenty-two native surface crops vary concrete terrain presentation or explicit
Cultivated Beds. Six trough pieces render actual straight connections; bends and
junctions are rejected at construction. A waterside Cistern consumes one Material
per eight productive seconds to prepare a maintenance charge. Each charge pays
for twenty supported productive seconds. Staff, usable buildings, original water
and connected roads are required. Geometry caches invalidate with landscape or
road closures. Farm/pen goods receive up to 15% support near beds; existing
pollination/habitat support takes priority. No extra water wages are created.

A Wash Place consumes one Ware and eight supported productive seconds per
prepared wash. An actual staffed six-second visit consumes it and shares the
existing care timer. A line serving washing retains an eight-second maintenance
allowance before optional farm support. Prepared washes retain paid supplies if
the source stops; disconnected service cannot serve visitors.

Seventeen waterworks/textile/food tests pass. Eight Round 6 replay checkpoints are
byte-identical. The first Creative visit completed at 186.75 seconds; the initial
175-second fixture bound was too short. A failed command named a nonexistent
`industry_test.dart`; the corrected run uses the real `food_services_test.dart`.
Release browser and final preservation checks remain pending.

## Adaptable rooms and furnishing commissions · 40/40

Seven wall treatments, eight window treatments, seven door/opening treatments and
parquet are commissioned finishes. Seventeen table/furnishing crops form explicit
native assemblies or single-cell furniture. Homes, Inns, Community Halls, Kitchens,
Reading Rooms, Archives and Carpenters support editing. Existing unedited room
layouts and resident art remain unchanged. Weathered masonry is a deliberate
finish choice, rather than a simulated collapse.

Every commission consumes one Material and one Ware when actual Carpenter work
starts, then requires twelve productive seconds. The separate furnishing counter
never advances housing IDs. Completed pieces belong to the commissioned room.
Placement/moves/removal protect native bounds, resident slots and the doorway;
finishes apply to fixed room surfaces. An explicit empty-layout option replaces
default presentation without creating inventory or resale proceeds. No decorative
item mints income or stacks a mood reward.

Optional versioned records preserve paid work, inventory, layouts and bounded
layout-only Undo/Redo. Construction changes never refund commissions; broken roads
hold work. Four model tests cover all forty source crops, partial reservations,
input conservation, both modes, exact reload/continuation, layout histories,
identity preservation and invalid/cross-room placement. The cut/resume test first
forgot that its helper pauses simulation; explicitly resuming resolves that test
setup error. Eight previous replay checkpoints remain byte-identical.

## Caravans and field scholarship · 23/23

Carriage and wagon forms project real overland freight carriers after cargo is
collected. They retain separate native 12×12 vehicle and actor cells, use the
carrier's actual position and disappear when no recorded cargo is being carried.
They create no actors, transport clock or deliveries. Maritime cargo retains its
existing vessel presentation.

Reading Rooms and Archives expose an optional Field Journal. Collection records
future actual deliveries only, one receipt per origin/destination direction,
bounded at 128. A staffed Archive consumes one Ware at the start of twelve
productive seconds to write each report. The journal shows the delivered good,
quantity, journey duration, recorded route legs and shipment identity. Copied or
repeated deliveries give no new report, currency, mood benefit or discovery. No
unseen concrete terrain is revealed. Cancelling/returning cargo gives no receipt.
Paid progress and receipts survive interruption, background-town work and reload.

The globe/telescope, seven book/scroll forms, six banners, four travel containers
and two lights appear as native study displays and in the journal collection.
Fantasy scrolls keep their identity without a combat or spell system. Edited rooms
use their own commissioned layout rather than gaining overlapping study props.
Three targeted tests pass in both modes with actual regional deliveries, native
vehicle poses, zero-sum trade ledgers and exact save continuations. Full release,
visual and performance verification is recorded separately when complete.

## Final release verification

All 93 approved crops are implemented; no approved Round 7 selections remain.
There are 624 accepted selections across all seven rounds, 690 bound source crops
and 606 native ordinary atlas crops. All **510 Flutter tests**, clean analysis,
formatting, deterministic asset checks, native atlas checks and nine storage checks
pass. Twenty-four full authoritative old replay checkpoints and twelve complete
water-geometry benchmark checkpoints match byte for byte. Prior accepted exports,
889 old source frame records, actor atlas and six README hashes are preserved.

All six final-release browser workflows pass: waterworks, furnishing commissions
and actual journey-earned journal reports in both Survival and Creative. Checks
include real production/attendance/delivery, conservation ledgers, invalid/valid
room edits, layout history, paid work held across broken connections, and exact
reloads before/after further simulation. Native room/editor/waterworks/journal
screenshots were inspected. Final release SHA:
`0f77e13c9bb6d2c7e21d6180a4cc11f1325e6aad401bf1dc75621d0013e487ea`;
Sudo is disabled. `evidence/round-07-complete.json` identifies every pass artifact.

These final UI flows use explicit CPU CanvasKit test configuration; four also
disable the GPU compositor. Normal packaged renderer configuration is unchanged.
Five earlier cache-stage default-renderer cases pass, but software-WebGL crashes
also occur in the old control and remain unresolved. The first CPU journey run
with GPU compositing timed out; its saved checkpoint showed real delivery and
reserved report work progressing. Both GPU-disabled journey retries completed.
No model change was made to hide this renderer-dependent slowdown. Missing or
failed normal/trace comparisons remain recorded in ROUND_7_PERFORMANCE.md.
Hardware rendering, Safari/Firefox, touch and sustained human balance/playability
remain unverified. No private save, push, deployment or unrelated unused sprite
implementation was performed. The fresh **unapproved** 88-crop future proposal is
in NEXT_THREE_CONTENT_TRANCHES_ROUND_8.md.
