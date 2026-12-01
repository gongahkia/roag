# Standing-slot presentation optimization

The renderer previously rebuilt a lookup, copied the visible group and sorted
all visible residents on every presentation update to assign standing positions.
The final change retains the input identities, visibility/moving state and
stationary cells. Unchanged inputs advance animation time without rebuilding
slots. Moving cells do not affect standing assignments; poses still read live
positions. A refresh removes invalid old slots, then sorts only people who need
new ones. It preserves the original assignment order and six-slot selection.

This is cosmetic caching, with no change to simulation cadence, navigation,
resident identity, economics, construction, source sprites or save schema. The
cache retains one visible input set and is replaced with presentation state when
towns change. It stores identifiers/cells/flags rather than resident objects.

## Measured cost

Native CPU benchmarks alternate control/candidate order over six 4,000-frame
batches, retaining all results. The table is the median of five warmed batches
(first repetition excluded). Half the synthetic actors move; the changing case
also relocates a standing actor every frame. These measure standing assignment
only, not simulation or total browser rendering time. The timed batches also
include the same input-cell mutation work in both variants.

| Residents | Standing inputs | Before µs/update | After µs/update | Reduction |
| ---: | --- | ---: | ---: | ---: |
| 32 | unchanged | 4.91 | 0.22 | 95.5% |
| 32 | changing every frame | 5.45 | 2.77 | 49.1% |
| 628 | unchanged | 143.07 | 5.09 | 96.4% |
| 628 | changing every frame | 146.27 | 54.01 | 63.1% |

In the final maximum-map browser sample at 4×, assignment refreshes are 149 for
535 presentation updates: 72% skip the old rebuild path. The paused sample makes
zero refreshes during 610 updates. The running 54-resident content fixture makes
255 refreshes in 590 updates. These are observed work counts, not FPS gains.

Both maximum-map 4× frame-p95 pairs are unchanged (33.4→33.4 ms in the initial
order, 50.0→50.0 ms reversed). Other samples include regressions, such as paused
content 16.8→33.2 ms p95. Combined presentation timing includes speech and actor
queries and does not show a consistent improvement. Per-window CPU/memory/I/O
pressure is retained. Overall browser FPS, GC and total RAM improvement remain
unverified; no hardware-GPU, low-memory or new visible-T3 acceptance is claimed.

## Preservation and verification

All 597 app tests pass with exit 0, clean analysis and scoped formatting. A
frozen pre-change reference is compared against every pose across 1,200 frames
with 80 residents, activity/movement/visibility changes, input reordering,
arrivals/departures and live position changes. All five pose fields match.
Existing presentation tests cover bounded slots, movement lanes, rest and reduced
motion. Animation time advances even when assignments are reused.

All 27 full legacy maximum-world replay checkpoints are byte-identical.
Survival/Creative release E2Es finish real paid furnishing work, place native
assemblies, exercise Undo/Redo and preserve exact save reloads. Three full legacy
viewport images compare exactly at both zooms and after panning. Wall-time speech
bubbles are suppressed in both image inputs. No private player storage is used.

The first cache-only prototype had a changing-input overhead. Filtering retained
slots before sorting addresses that measured case; its results remain archived.
A working-directory typo was corrected before the final build, and an initial
normal-server HTTP probe ran before its new process was listening; the next
probe verified the installed hash. An initial browser harness constructed the wrong QA URL when given a query, and
its failure screenshot masked the original exception. URL resolution now uses
URL(), and diagnostic capture cannot replace the original error. A stopped
control server was replaced only after its absence was established; comparisons
use the same frozen control bundle. The first CPU trial overlapped a build; the
final native benchmark runs sequentially. Earlier failed/incomplete runs remain
in /var/tmp/roag-presentation-cache and are not promoted to final acceptance.

From apps/settlement, use the pinned Flutter SDK:

```sh
flutter test test/standing_cache_test.dart test/resident_presentation_test.dart
PRESENTATION_PROFILE_OUT=/var/tmp/presentation.json flutter test tool/presentation_profile.dart
flutter test
flutter analyze
```

Release profiling reuses opening_profile_browser.cjs with the frozen control and
candidate URLs, synthetic max/content inputs, paused-start mode and speeds 0/4.
The live logger records standingSlotRefreshes, with null for older binaries that
do not expose it. Numeric results and bundle hashes are retained in
[evidence/standing-slot-cache.json](evidence/standing-slot-cache.json).

Final Sudo-disabled bundle: `544ef77cbb48cc0d6155f17f6bd70e8245a6c0b9df881b919bad1178b4477e57`. Local hosting remains unchanged.

The normal local copy excludes QA/profile inputs and HTTP on port 37612 matches
the final bundle. Private saves and README files remain untouched. No deployment
or push occurred.

Implementation commit: 72cb209d; measurement tools: 215dd2a0.
