# Visible foreground follow-up — 30 November 2026

T3 now reports the game preview visible, and the page is focused. The preview
runtime is `server`; this measures T3’s streamed browser, not direct physical
laptop GPU presentation. All 12 new
comparison samples passed qualification. The tested small-world cases do not
reproduce the previously reported slowdown. Both releases deliver about 60
requestAnimationFrame callbacks per second; no meaningful frame-rate gain is
established by these refresh-limited results.

## Method and scope

- Same procedural opening/growth fixtures, seed, speed and viewport: 713×674,
  DPR 1.5, two-second warmup and ten-second sample. The control is source
  `044cf68a` / bundle `7706404a…`; final is `2ef08268` / `d35e9fb5…`.
- Each pair runs control first, then final, at 1× or 4×. T3 reported
  `visible:true` before and after every sample; the profiler recorded no blur
  or hidden events and positive simulated-time advancement.
- Fixtures are an empty 40×30 world, four discovered villages in one 104×30
  town with 24 residents, and two separately founded towns with 26 active plus
  four working background residents at input. Villages and founded towns are
  distinct cases.
- Each release uses its own default 4× founding camera. The intentional narrow
  camera change exposes different world cells. This is a comparison of default
  product views, not a pixel-identical camera test or isolated cache benchmark.
- No owned builds/tests ran concurrently. No gameplay, simulation, price or save
  code changed in this follow-up. Authored fixtures used separate loopback
  origins on 37625/37626; the original localhost:37624 preview was restored
  without overwriting its storage. The two temporary comparison servers were
  stopped afterward; the current preview server remains available.

## Results

| State | Speed | Frame p95 ms, before → final | Model wall ms / simulated second, before → final |
| --- | --- | --- | --- |
| Initial 40×30, empty | 1× | 16.8 → 16.7 | 1.31 → 1.06 |
| Initial 40×30, empty | 4× | 16.8 → 16.8 | 0.74 → 0.72 |
| Four villages, one 104×30 town | 1× | 16.7 → 16.8 | 4.84 → 5.21 |
| Four villages, one 104×30 town | 4× | 16.8 → 16.8 | 2.81 → 2.53 |
| Two towns; 26 + 4 residents at input | 1× | 16.7 → 16.8 | 7.64 → 8.16 |
| Two towns; 26 + 4 residents at input | 4× | 16.8 → 16.8 | 6.72 → 6.34 |

The small 0.1 ms frame differences are within timer/frame variation. Model wall
time includes active and background model counters divided by simulated time;
its direction is mixed and it is not isolated thread CPU time. All full counters,
save work, UI/render timings, heap observations and visibility qualification are
retained in [the evidence](evidence/foreground-first-session.json). The additional
current-preview sample also qualified; it is outside the paired matrix.

The earlier failed/hidden runs remain recorded in
[the original report](FIRST_SESSION_PLAYABILITY.md). They are not a valid matched
comparator for these foreground results. The visibility/focus prerequisite is
now cleared for this matrix. This does not establish performance at 500+
residents, maximum region area, many fully populated towns or on a low-memory
device. rAF timing is not a physical GPU presentation measurement. GC attribution
and whole-process/GPU/worker memory are still unmeasured.

The existing 582-test, replay and mode-browser results remain in the original
report. Application tests were not rerun for this profiling/documentation-only
follow-up. Evidence validation checks all 12 qualification records and six
input fingerprints. The interactive chart preview has no console messages.
No private saves, README files, sprites, Sudo behavior or hosting policy changed.
No push or public deployment.
