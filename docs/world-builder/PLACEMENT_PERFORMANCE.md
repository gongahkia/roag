# Release performance from a new town to 1,333 residents

13 December 2026 · [Gameplay audit](PLACEMENT_AUDIT.md) · [Balance and saves](PLACEMENT_BALANCE.md)

**The shelf gives the map seven more columns at the starting zoom.**
The new town stayed at a frame p95 of 16.8 ms or better on the Intel GPU.
With 1,333 residents in 17 towns, the normal-speed clock advanced 0.92 → 0.99
game seconds per real second. At 4× the rate was 3.99 → 4.00 and both builds
had a frame p95 of 33.3 ms. Simulating a fixed 32 seconds without drawing took
387.4 → 282.9 ms in the native test. Both builds produced identical checkpoints.

In four minutes of play at 4×, the large region had five gaps over 100 ms on
the original build and one on the release. The longest fell from 316.7 to
100.1 ms. The median background save across eight 30-second windows rose
from about 50 to 60 ms. At the widest zoom, the median frame rate fell from
56.3 to 51.8 frames per second while the map grew from 922 to 1,280 pixels
wide. The shelf and the original sidebar both kept the region running.

## Test conditions

The baseline was the working tree at `818092c6`, including the pending
simulation and UI changes. The new release adds placement, recovery,
desktop controls, village growth and tree rendering through `b712a9c5`.
Commit `4da00b14` includes the pending files needed to build that release.
I used the same browser probe at `f2b60790` for both sides.
Both used Flutter 3.50.0 release web builds and headless Chromium
159.0.8154.58 on an i7-1355U with Intel Iris Xe graphics at 1,280 × 868.
The same browser window shows more town with the shelf. The map width grew
from 921.6 to 1,280 CSS pixels. For the shelf, the probe cycles the speed
control and opens the town menu to access the same panels. The full comparison
therefore includes the cost of drawing a wider world. Separate simulation
comparisons isolate changes inside the fixed update.
The [run records](evidence/placement-pass.json) include build and fixture
hashes, sample order, methods, processor pressure and separate exploratory data.

I used [the browser workload](../../apps/settlement/tool/connected_load_browser.cjs)
with an empty town and a 1,333-resident region containing 17 towns, 160 extra
parcels and 121 routes. [The earlier measurements](CONNECTED_LOAD_PERFORMANCE.md)
used 54 shipments. The large seed 202 fixture here began with 53. Both sides
of every pair received the same files. The six Intel runs were ordered after, before,
before, after, after, before.

I restarted the comparison twice after finding issues in the browser probe.
On the original release the controls briefly disappeared as a dialog closed.
The probe looked for the new Town menu during that interval and timed out.
During a later export, Flutter replaced the accessibility node between the
visibility check and the mouse click. The probe now waits for the requested
control or menu, then reacquires its bounds if needed before a single click.
I excluded those two series and the interrupted runs. A later software
rendering run stopped partway through and was repeated in full. The final
comparisons used fresh browser contexts and the same script on both releases.

### Frame gaps and simulation speed

Before → after. Each cell reports the median of three runs per build. Each run
measured 4× for 25 s, then recorded a separate 3.5 s CPU profile. It then
measured 2× and 1× for 10 s each and maximum zoom-out at 4× for 6 s.
Frame gaps are intervals between browser animation callbacks. A p95 of 50 ms
means 95% of those intervals took at most 50 ms. Lower is better. The final
column measures change in the saved game clock per real second. A dash means
too few checkpoints fell within the measurement.

| Map and speed | p50 ms | p95 ms | p99 ms | Gaps over 100 ms | Sim s / real s |
| --- | ---: | ---: | ---: | ---: | ---: |
| New · 1× | 16.7 → 16.7 | 16.8 → 16.7 | 16.8 → 16.8 | 0.0 → 0.0 | 1.00 → 0.99 |
| New · 2× | 16.7 → 16.7 | 16.7 → 16.8 | 16.8 → 16.8 | 0.0 → 0.0 | 2.00 → 2.00 |
| New · 4× | 16.7 → 16.7 | 16.8 → 16.7 | 16.8 → 16.8 | 0.0 → 0.0 | 4.00 → 4.00 |
| New · 4× overview | 16.7 → 16.7 | 16.8 → 16.8 | 16.8 → 16.8 | 0.0 → 0.0 | 4.00 → 3.99 |
| 1,333 · 1× | 16.7 → 16.7 | 16.8 → 16.8 | 33.3 → 33.4 | 2.0 → 0.0 | 0.92 → 0.99 |
| 1,333 · 2× | 16.7 → 16.7 | 16.8 → 16.8 | 33.3 → 33.3 | 0.0 → 0.0 | 2.00 → 2.00 |
| 1,333 · 4× | 16.7 → 16.7 | 33.3 → 33.3 | 33.4 → 33.4 | 0.0 → 0.0 | 3.99 → 4.00 |
| 1,333 · 4× overview | 16.7 → 16.7 | 33.2 → 33.4 | 33.4 → 49.9 | 0.0 → 0.0 | 4.01 → 3.98 |

At 4× the large-world frame p95 was 33.3 (33.3–33.3) → 33.3 (33.3–33.3) ms, with the full range
in parentheses. These are observations from a shared machine. Small differences
between runs do not establish a sustained change.

| Interaction | Frame p95 ms | Input queue p95 ms | Through two frames p95 ms | Peak gap ms |
| --- | ---: | ---: | ---: | ---: |
| Pan and zoom | 50.1 → 50.0 | 87.7 → 82.9 | 166.1 → 158.3 | 83.4 → 83.3 |
| Construction | 49.9 → 33.4 | 20.5 → 20.0 | 103.6 → 74.6 | 50.1 → 33.4 |
| Townsfolk | 50.0 → 50.0 | 111.8 → 89.7 | 176.3 → 161.9 | 66.7 → 83.4 |
| Almanac | 50.0 → 50.0 | 85.2 → 70.0 | 175.2 → 118.1 | 83.4 → 83.3 |
| Research tree | 33.4 → 50.0 | 20.6 → 21.0 | 179.2 → 185.3 | 83.4 → 100.0 |
| Region and travel | 133.3 → 116.5 | 49.1 → 46.3 | 295.9 → 290.3 | 149.9 → 133.4 |
| Export | 116.7 → 116.7 | 39.1 → 36.1 | 303.9 → 312.3 | 250.1 → 250.1 |
| Import | 316.7 → 66.7 | 10.0 → 14.2 | 419.4 → 224.1 | 349.9 → 333.4 |

Input queue time runs from the event timestamp to the browser handler. The
next column runs from the same event through two animation callbacks, a proxy
for visible response. The peak is the median of each run's largest gap.
For pan and zoom, see the [timestamp check and repeat trials](#why-repeat-the-camera-gestures)
below. These figures use the revised clock on both builds.

The new town loaded in 1619.8 → 1622.8 ms. Restarting the saved region
took 1739.5 → 1663.0 ms. At 4× the median asynchronous save took
45.8 → 52.2 ms. End-of-phase JavaScript heap use was
165.9 → 153.1 MiB. This fluctuates with garbage collection
and omits graphics memory.

Every large run crossed a seam, put a Park on the intended tile, searched
Townsfolk, scrolled the Almanac, moved around the tech tree, switched to the
offshore harbour, exported and restarted with 17 towns. 15
offscreen towns earned income, 38 shipments progressed
and 37 deliveries finished per run.

Chromium attributed 47.6% → 46.6% of the samples in the new town and
42.8% → 42.9% in the larger region to `createImageBitmap` itself, taking
the median of three separate 3.5 s profiles per build. This measures sampled
main-thread activity including idle samples. It does not time the GPU. The
profile interval is excluded from the frame table.

Both builds use the same [regional clock](../../apps/settlement/lib/region.dart).
Each update accepts at most 50 ms of elapsed time before multiplying by the
requested speed. Slow frames can therefore reduce the speed a player gets.
Every fixed tick advances every town, the mines and freight. The short timing
runs measure the saved clock. The deterministic comparison below uses an
identical number of ticks.

### Why repeat the camera gestures?

The first comparisons raised two questions. Had the new speech slowed down
a busy street, and did the test clock represent a real drag?

In six early runs, 47 of 48 synthetic releases had negative input queue time.
The [browser workload](../../apps/settlement/tool/connected_load_browser.cjs)
sends a 90 ms right drag as one batch so a stall cannot turn it into a long
press. Its original timestamp put button-down at dispatch and button-up
90 ms in the future. It now ends the gesture at dispatch and separately
reports time from the browser handler to the second animation callback.
Both builds use that correction in every release comparison above.

The earlier results are retained under `intermediate` in the run records.
With the timestamp corrected, before the workplace and freight changes,
the median p95 pan frame gap across eight pairs rose from 116.7 to 133.3 ms.
In a separate profile around those crossings, regional updates accounted
for 35.2% and 34.3% of sampled time, including all towns. Speech updates
accounted for 0.3% and 0.6%. The browser spent substantial time handing off
images. The profile also showed repeated route and counter lookups. This
motivated the [isolated tests](#did-the-simulation-itself-get-cheaper) below.
These profiles bracket the gesture script and include profiler overhead.

I repeated the camera segment eight times per final build, alternating which
ran first. Each run imported the same 17 towns, spent 5 s at 1×, switched to
4×, held the widest view for 4 s and returned home for eight rapid pans and
four wheel turns. It had to cross a seam, keep the clock moving and save
all towns. The short lead-in puts the paired samples closer together. A
ninth pair with CPU profiling stays out of the results.

| Measure | Full workload · 3 pairs | Short camera · 8 pairs | Lower in repeat pairs |
| --- | ---: | ---: | ---: |
| 1× frame p95 ms | 16.8 → 16.8 | 33.3 → 16.8 | 5/8 |
| 4× overview p95 ms | 33.2 → 33.4 | 33.3 → 33.4 | 1/8 |
| Pan frame p95 ms | 50.1 → 50.0 | 58.3 → 50.0 | 5/8 |
| Whole pan sequence ms | 1910.0 → 1893.0 | 1974.0 → 1864.0 | 7/8 |
| Input queue p95 ms | 87.7 → 82.9 | 89.2 → 88.8 | 4/8 |
| Input through two frames p50 ms | 95.2 → 78.2 | 89.2 → 75.8 | 7/8 |
| Input through two frames p95 ms | 166.1 → 158.3 | 143.7 → 149.9 | 3/8 |
| Handler through two frames p95 ms | 111.1 → 98.9 | 113.6 → 113.2 | 3/8 |
| CPU pressure at pan start % | 0.0 → 0.0 | 0.0 → 0.0 | 2/8 |

The short runs captured 208 inputs. All 128 button-up
events had nonnegative queue times. The smallest was 17.50 ms.
With 13 inputs per run, the p95 is the largest value. CPU pressure is Linux
PSI `some avg10`, the percentage of recent time when at least one task was
waiting for a CPU.

The full workload took 166.1 → 158.3 ms at p95 from input to two animation
callbacks. With a shorter lead-in, the p95 was 143.7 → 149.9 ms. Seven
of eight shorter sequences finished sooner with the shelf, with median
input response falling from 89.2 to 75.8 ms. The worst input on the shelf
took 313.4 ms. I kept that run in the comparison. Panning across a busy
town boundary can still hitch.

### Four uninterrupted minutes at 4×

I ran the same large region once per build, with the camera still and the
processor profiler off. Each line is the next 30 seconds of that play session.
The two game clocks can reach different dates by the end of a real-time run.

| Elapsed | p95 ms | Gaps over 100 ms | Sim s / real s | JS heap MiB | Median save ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0–30 s | 33.3 → 33.4 | 0 → 0 | 3.99 → 4.00 | 156.5 → 173.6 | 45.0 → 54.0 |
| 30–60 s | 33.4 → 33.3 | 2 → 0 | 3.91 → 3.99 | 99.5 → 167.4 | 50.8 → 55.2 |
| 60–90 s | 33.4 → 33.3 | 2 → 1 | 3.94 → 3.98 | 124.0 → 143.7 | 50.6 → 56.5 |
| 90–120 s | 33.4 → 33.3 | 0 → 0 | 3.96 → 4.00 | 84.6 → 174.2 | 48.9 → 59.5 |
| 120–150 s | 50.0 → 33.3 | 1 → 0 | 3.95 → 4.00 | 106.6 → 86.1 | 56.4 → 60.6 |
| 150–180 s | 33.3 → 33.4 | 0 → 0 | 3.98 → 3.98 | 114.4 → 89.7 | 51.7 → 65.5 |
| 180–210 s | 33.3 → 33.4 | 0 → 0 | 3.98 → 3.97 | 142.4 → 130.4 | 45.3 → 66.2 |
| 210–240 s | 33.3 → 33.3 | 0 → 0 | 3.99 → 4.00 | 139.2 → 81.4 | 45.7 → 62.2 |

The average of the eight window rates was 3.96 → 3.99 simulated seconds per
real second across these windows. The median window advanced 3.97 → 3.99 simulated seconds
per real second. The runs recorded 5 → 1 gaps exceeding
100 ms, with the largest single gap measuring 316.7 → 100.1 ms.
The JS heaps ranged from 84.6 → 81.4 MiB at their smallest sampled
sizes to 156.5 → 174.2 MiB at their largest. Eight heap samples cannot
establish a leak or rule one out.

For the original release the last packed storage write grew from
2,224,075 characters at the first window to
3,063,385 at the last. The revised build went
from 2,225,227 to 3,074,914.
This counts the main browser storage key. It excludes backups and exports.

Both runs then passed the camera, interaction and restart checks. At export,
37 → 37 deliveries had completed,
38 → 38 shipments had advanced and
15 → 15 offscreen towns had earned income.

### Did the simulation itself get cheaper?

The release profile showed repeated workplace lookups and temporary sets of
worker and visitor IDs inside the fixed update. The [simulation](../../apps/settlement/lib/colony.dart)
now remembers each resident's activity at the start of the tick and reuses the
workplace type within the shift. It still checks routes, supplies and actual
attendance each tick. The transient field is absent from saves. The
[arrival tests](../../apps/settlement/test/colony_edges_test.dart) cover work,
the first full tick of a Park visit and reloading at the door.

The following comparison isolates that edit between `2007c2a2` and `79b5efbc`.
Both implementations ran in the same web release harness. For each pair they
alternated which ran first in 16 groups of ten calls to `region.update(.05)` at 4×.
I timed just the updates, without drawing, loading or saving. Each version
advanced 32 simulated seconds per pair. After two warmups I measured 12 pairs.
The continuous run covered 448 simulated seconds including warmup. All 32
checkpoint comparisons matched exactly. The last column is the median change
within each pair, so it can differ from the ratio of the two medians.

| Residents and run | Median elapsed ms | Faster repeats | Median paired change |
| --- | ---: | ---: | ---: |
| 540 · Same save | 245.7 → 233.8 | 10/12 | -5.4% |
| 540 · Continuous | 425.9 → 373.5 | 12/12 | -7.4% |
| 1,333 · Same save | 641.0 → 601.0 | 9/12 | -4.5% |
| 1,333 · Continuous | 1763.8 → 1633.7 | 11/12 | -10.2% |

### Where did the remaining time go?

The next comparison covers `98e7b195` through `862ced75`. It uses the same
interleaved workload, with the source directory order reversed. The
[landscape](../../apps/settlement/lib/model.dart) now reads the cached
approach directly when available. A missing approach is also a valid cache
entry. Closing a road or changing a ferry link still clears those results.
The [settlement](../../apps/settlement/lib/colony.dart) now reuses its count
and output calculations within a shift. It distinguishes workers who have
arrived from the people assigned to a job. The order of the earnings
calculation is unchanged.

| Residents and run | Median elapsed ms | Faster repeats | Median paired change |
| --- | ---: | ---: | ---: |
| 540 · Same save | 380.9 → 348.0 | 11/12 | -7.8% |
| 540 · Continuous | 603.1 → 561.1 | 12/12 | -9.8% |
| 1,333 · Same save | 732.1 → 612.9 | 10/12 | -11.2% |
| 1,333 · Continuous | 2268.3 → 2079.6 | 12/12 | -10.5% |

Again all 32 comparisons produced byte-identical portable checkpoints.
Each pair of builds compares a different set of edits. Their percentage
changes cannot be added.

### Trade when the store is full

The [trade simulation](../../apps/settlement/lib/regional_trade.dart) used
to look for a journey on every due route and check both ends for each
direction and good. One Market can need several local path checks. With
full stores, each candidate ultimately failed for lack of demand. The new
order checks stock, demand, incoming deliveries and purchasing power before
verifying the two venues and looking for a freight path. A failed route
still leaves the seller’s goods and the buyer’s money in place.

The [regression case](../../apps/settlement/test/goal11_trade_test.dart)
reproduced 12 extra local searches in a pair of stocked towns. It compares
the same tick with trade enabled and disabled, then spends stock, saves
during collection and waits for delivery after reload.

I also timed one scan of 121 routes on a copy of the 17-town world after
two seasons. I waited for the capital and at least four other Markets to
open. I compared the two dispatch implementations in a web release test
page. Each had two warmups followed by 12 pairs in alternating order. Only
the check for a shipment was timed, excluding startup, drawing and the
normal interval between scheduled departures. I compared the portable saves
after every pair. All 56 comparisons matched, including warmup.

| Active Markets · 121 routes | Local route searches | Scan time in ms | Faster pairs |
| --- | ---: | ---: | ---: |
| All needs met | 10,350 → 0 | 21.52 → 0.85 | 12/12 |
| Project purchased | 10,336 → 163 | 61.50 → 15.05 | 12/12 |
| Several shortages | 10,226 → 1,310 | 81.20 → 46.85 | 12/12 |
| Cargo underway | 6,012 → 0 | 37.50 → 1.30 | 12/12 |

The first row averages five checks per observation. The other three rows
restore their starting world for each check. The middle two start just after
spending on the Trade Network and after a synthetic shortage of one good in
three out of four towns. In the last row the Network deliveries are already
on their way. Times in the table are medians. A local search is a request to
the navigator, which may itself have a cached answer.

### Why did the world pause when villages grew?

The first set of full browser runs at `d4030657` showed two long frames at
1× in the 17-town region. At game time 271.05 s the villages added 111 homes
in 16 towns in one tick. At 421.05 s they added 56. Profiles showed repeated
scans of the same roads, residents and terrain. The next save had to rebuild
the changed towns’ terrain palettes.

[Village growth](../../apps/settlement/lib/frontier.dart) reserves names in
arrival order from a shared set of current names. It still reconciles each
arrival before the next one. The [landscape](../../apps/settlement/lib/model.dart)
patches only the selected indices in a copy of the lot list. It can reuse
immutable road components when the patch leaves the network unchanged.
Road, bridge, ferry, closure and entrance changes still invalidate the
relevant paths. Ordinary terrain uses an integer key for palette lookup.
The saved format and palette order stay the same.

I put both implementations in one release web test and loaded the same save
just before each growth step at 1×. I warmed the current save, timed one 50 ms
simulation step, then timed the creation of the next compact save. These times
exclude drawing, compression and writing to storage. After two warmup pairs I
measured 12 pairs per event, alternating the order in each pair.

| New homes | Simulation step, median ms | Prepare next save, median ms |
| ---: | ---: | ---: |
| 111 | 292.9 → 70.9 | 165.7 → 38.8 |
| 56 | 177.6 → 42.6 | 172.4 → 45.4 |

Both times fell in all 12 measured pairs at each event. The compact saves
matched byte for byte in all 28 comparisons including warmups. The
[regression tests](../../apps/settlement/test/local_village_test.dart)
compare simultaneous growth with arrivals in sequence.
[Tile tests](../../apps/settlement/test/model_test.dart) check the palette,
negative coordinates, a road closure and the loss of a bridge bank.
Even 71 ms of simulation work can still cause a visible hitch.

### What does the wider view cost?

I tested a second change after the wider map at `6230268a` drew fewer frames
at maximum zoom-out. In a nine-second profile the call that draws individual
trees was on the stack for 923 ms. The [landscape renderer](../../apps/settlement/lib/settlement_game.dart)
now reuses [tree drawings](../../apps/settlement/lib/canopy_rows.dart)
when the overview stays still. A new row or a building ends each drawing so
a person or an animal can still walk behind a tree. Moving the camera,
editing terrain or changing season discards the old drawings. At street level
the renderer still draws each tree, including its movement in the wind.

I compared the two full-width builds in four more pairs, alternating their
order. I let the widest view settle for 1.8 seconds and measured the next
nine seconds at 4×. The median frame rate rose from 38.55 to 45.37 frames
per second. All four runs improved, while frame p95 stayed at 33.4 ms.
In a separate pair of CPU profiles, time attributed to the landscape
renderer fell from 1,624 to 865 ms. The [pixel checks](../../apps/settlement/test/canopy_rows_test.dart)
compare both methods on the same oak, winter oak, palm and spruce artwork,
including a crossing actor, building edges and fractional camera positions.
The [measurements](evidence/placement-pass.json) keep these trials separate
from the full runs above.

### Full model and long queues

The [native model](../../apps/settlement/tool/connected_load_model.dart)
ran both versions with one warmup and four timed
samples per run, in milliseconds. The resulting portable checkpoints were
byte-identical for both worlds. Warm encode excludes storage and compression.

| Residents | Simulate 32 s | Decode | Warm encode | Compact encode |
| --- | ---: | ---: | ---: | ---: |
| 540 | 183.4 → 141.3 | 67.9 → 57.0 | 23.1 → 14.4 | 12.9 → 11.2 |
| 1,333 | 387.4 → 282.9 | 304.4 → 278.1 | 90.2 → 89.6 | 34.5 → 28.6 |

The [long queue](../../apps/settlement/tool/connected_load_queue.dart)
had 237 orders at the start and 221 after one simulated minute and a reload.
Median drag time was 24.0 → 24.0 ms, reservation 21.0 → 24.0 ms,
preview rebuild 20.0 → 20.0 ms and simulation of that minute
11.0 → 10.0 ms.

### Smaller villages and software rendering

I also loaded two local villages with 14 residents and two explored sites in
each game mode. A Town Council discovery held up the original Survival
setup before sampling. I applied the startup migrations, selected Civic
Stewardship and let both modes reach 62 simulated seconds. The two versions
produced the same setup apart from a history message. Both timed builds
read the same earlier copy. A second setup stopped on a survey report, so
I chose **Consider later** for the reports before starting either timer.
I used the same camera and speed sequence with a 13 s
4× interval. Separately, I ran an 8 s 4× interval on SwiftShader with the new
and large fixtures. These shorter comparisons are separate from the Intel
release medians.

#### Two local villages

| Map and speed | p95 ms | Sim s / real s |
| --- | ---: | ---: |
| Survival · 1× | 16.7 → 16.8 | 0.99 → 1.00 |
| Survival · 2× | 16.7 → 16.7 | 2.00 → 2.00 |
| Survival · 4× | 16.8 → 16.7 | 4.00 → 4.00 |
| Survival · 4× overview | 33.3 → 16.7 | 3.98 → 3.99 |
| Creative · 1× | 16.8 → 16.8 | 1.00 → 1.00 |
| Creative · 2× | 16.7 → 16.7 | 2.00 → 2.00 |
| Creative · 4× | 16.8 → 16.8 | 4.00 → 4.00 |
| Creative · 4× overview | 16.8 → 16.7 | 3.99 → 4.01 |

#### Software rendering

| Map and speed | p95 ms | Sim s / real s |
| --- | ---: | ---: |
| New · 1× | 33.3 → 16.7 | 1.00 → 1.00 |
| New · 2× | 16.8 → 16.8 | 2.00 → 2.00 |
| New · 4× | 16.8 → 16.8 | 4.00 → 4.00 |
| New · 4× overview | 16.8 → 16.8 | 4.00 → 4.01 |
| 1,333 · 1× | 33.4 → 33.4 | 1.00 → 1.00 |
| 1,333 · 2× | 33.4 → 33.4 | 2.00 → 2.00 |
| 1,333 · 4× | 50.0 → 50.0 | 3.93 → 3.97 |
| 1,333 · 4× overview | 66.6 → 50.0 | 3.94 → 3.95 |

## Repeating the main comparison

I used the project Flutter SDK and the existing connected-load fixtures. From
the repository root, create a disposable fixture directory and run the probes
against a release. The browser script needs Node, Playwright and Chromium.
Set `CHROMIUM_BIN` if Chromium is outside the default path. Confirm the
renderer in `machine.json` when comparing machines.

```sh
make settlement-build FLUTTER_BIN="$(command -v flutter)"
cd apps/settlement
run="$(mktemp -d)"
export CONNECTED_LOAD_OUT="$run/fixtures"
mkdir -p "$CONNECTED_LOAD_OUT"
flutter test --no-pub tool/connected_load_fixtures.dart
CONNECTED_MODEL_OUT="$run/model" flutter test --no-pub tool/connected_load_model.dart
flutter test --no-pub tool/connected_load_queue.dart
CONNECTED_ACCELERATED=1 CONNECTED_SAMPLE_ALL=1 CONNECTED_CPU_PROFILE=1 \
  CONNECTED_SAMPLE_MS=25000 CONNECTED_REQUIRE_PERSISTENCE=1 \
  node tool/connected_load_browser.cjs build/site/settlement \
  "$CONNECTED_LOAD_OUT" "$run/browser-1" fresh,maximum
```

Keep the same fixture files, use each release directory in turn and give
each run its own output path. Compare the two native checkpoint files for
each region. The project browser script now timestamps the end of each
synthetic drag at dispatch and includes the interval from handler entry.
For the shorter software comparison omit `CONNECTED_ACCELERATED`,
`CONNECTED_CPU_PROFILE` and `CONNECTED_SAMPLE_MS`. The longer sessions,
short camera repeats and interleaved simulation used separate measurement
harnesses. Their methods and samples are in the run records.
