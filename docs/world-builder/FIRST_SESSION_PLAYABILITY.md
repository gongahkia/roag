# First-session playability — 30 November 2026

New Survival worlds now begin with a small construction catalogue and actionable
settlement guidance. The welcome screen pauses the simulation. Existing saves
retain their catalogue access; Creative retains every tool and free construction.
Prices and authoritative simulation rules are unchanged. This is a verified
opening route, not a claim that human pacing or fun is settled.

## Changes

- New player-created regions explicitly opt into construction policy 1. The
  optional integer field persists through saves. Missing fields retain policy 0;
  malformed/unknown versions fail decoding. Programmatic/recorded `WorldDraft`
  callers keep their old default unless they opt in. This boundary matters for
  existing worlds and developer fixtures.
- Survival begins with 14 available tools and 8 rendered construction rows under
  Start here, versus the former 92 rows. Safety, repair, planting and bridging
  remain accessible in collapsed categories. Advanced houses, roads, industry,
  hospitality, habitats and civic buildings follow themed existing discoveries.
  There is no second research tree, extra discovery RNG or deferral option.
  Cards list their currently new construction unlocks before selection.
- Catalogue groups can be collapsed in either mode. Tools appear once, in their
  relevant category. Widget caching includes policy, progression, tool access,
  artwork readiness and group visibility, while ordinary clock/money changes
  reuse the catalogue. Its invalidation key reads selected discoveries directly,
  rather than scanning all 101 tools on each HUD refresh.
- The Settlement guide explains connected homes, actual earned work, a staffed
  Market, Village, improved tiles/types and the quoted land price. Its action
  follows current state. It distinguishes a missing/disconnected/unstaffed Market,
  so staffing delay does not recommend a duplicate. Guidance does not mutate the
  model or grant money. The sidebar prompt ends after the first parcel; the menu
  checklist remains accessible. Adjoining villages share one town, whereas
  regional founding creates another settlement.
- Welcome text explains when a stroke is charged, Escape, Undo, and the opening
  sequence. The game does not advance model time behind this welcome card.
  Narrow founding cameras now show the initial cottage plots at the existing 4×
  zoom; the previous nine-tile minimum centre hid them on small windows. Native
  sprite scale is unchanged.
- Recovery explains cancellation, construction refunds, the 20-coin daily grant
  and the difference between Remove and Undo. No refund/economic rules changed.

## Pacing and preservation

`opening_session_probe.dart` uses charged construction and normal simulation,
without Sudo, free treasury or fabricated residents. Four seeds (`1`, `5`, `202`,
`birch`), two starting environments (Plains/Woodlands) and both modes give 16
cases. All eight Survival routes cost 64 coins, reach first productive work in
3.5–3.7 simulation seconds and Village/first discovery/first parcel at 9.05 seconds
**after instant scripted construction**. The first parcel costs 40 coins and
leaves about 101 coins. Creative can buy immediately without the Survival gate.
These timings exclude human planning and input; they do not measure learnability.
The evidence supports clearer guidance, not a price discount, so prices remain.

The paid growth probe continues the same world to four local village discoveries
on one 104×30 map (24 residents, one town), then founds a second regional town.
The latter receives its real founding allocation and buys four cottages, a Farm,
Market and Park; it has four working/background residents after returning to the
capital. No direct population or money override is used.

All 32 opening snapshots and six growth checkpoints match the control's complete
state after removing **only** the new construction-policy field. Another 27
legacy maximum-map replay checkpoints match the frozen baseline byte-for-byte,
including identities, accounting, RNG and construction history. This tranche does
not change simulation fidelity, resident scheduling or regional tick ordering.

## Browser and checks

- All 582 application tests pass; analysis and scoped Dart formatting are clean.
  The repository-wide formatter still flags one pre-existing indentation in
  `test/overhead_cache_test.dart`, reproduced from `044cf68a`; that unrelated test
  was preserved. The new region decoder formatting was corrected.
- Nine storage-codec checks pass, including prior-save preservation on quota
  failure and exact legacy/backup bytes.
- Real browser input passes at 1280×800 and 800×640: frozen welcome clock, guided
  home/work/Market construction, charged strokes, Undo/Redo, mandatory three-card
  selection with unlock details, real land purchase and exact save/reload. New
  Creative creation exposes all construction and charges nothing. No page errors.
- A disposable recovery flow deliberately spends 197 coins using ordinary paid
  construction, cancels a valid unfinished path, earns real workplace income and
  recovers via the guide's Undo and ordinary Undo. Refunds preserve elapsed time
  and earned income. An imported legacy fixture retains its base catalogue and
  does not acquire the new policy field.
- Screenshots of welcome, checklist, unlock list/cards, land readiness, reload,
  Creative and recovery were inspected. The first narrow browser run exposed the
  camera bug; the rerun passes. Unlock-detail links were darkened for contrast.

An initial default-policy implementation made old programmatic fixture creation
opt into gating, causing 72 existing test failures. The API boundary above resolved
this; existing mechanic tests were not weakened or rewritten. A first recovery
harness incorrectly assumed exactly 200 starting coins after Start building;
the real town grant can advance between Start and Pause. It now checks charged
cost against the actual paused starting balance.

## Performance evidence and limitations

The frozen control is source `044cf68a`, bundle `7706404ace95afed2374a0e22bdeb654f9d81631034b4ca136628c0486150e9a`.
The initial candidate is source `9bae7b09`, bundle
`2785f23a0a6dab839e161e212f61a48fd1bb1abad5992180768ff58d32d8931c`.
The final Sudo-disabled candidate is source `2ef08268`, bundle
`d35e9fb5a5c12b8b996f1d8975654be86d401c28d939dab496f3ffe0fce13b67`;
its catalogue key avoids the per-refresh tool scan. The browser-tested cached
build and final rebuilt release have identical JavaScript hashes.
All use local assets, Flutter 3.50.0 and the normal browser bootstrap.

The user showed the T3 preview displayed. Two earlier focus-qualified samples
nevertheless had large frame delivery gaps: empty welcome at 1× (713×674/DPR 1.5)
and four villages at 1× (1169×730/DPR 1.5). The latter's frame p95 was about 583 ms
while mean measured Flutter total time was about 7.93 ms. These different-sized
samples are not a matched comparison or proof of a game-rendering bottleneck.
T3 continued reporting `visible:false`. Subsequent readiness timed out with
`Preview automation evaluate timed out after 15000ms.` and sampling rejected
`Sampling requires visible, focused ?profile=1 game.` The focus guard was retained;
at initial completion, no valid foreground 4× or matched after result was available.
The subsequent [visible foreground follow-up](FOREGROUND_FIRST_SESSION.md) now
contains 12 qualified comparison samples; earlier failures are retained here.

Matched headless Chromium diagnostics use the same procedural states at 1× and
4×: initial map, four discovered local villages, and two separately founded towns
with actual work in the background town. Each build starts with its own authored
control/policy-1 state, 1280×800/DPR 1, two seconds warmup and ten seconds sampling,
with no owned build/test workload running alongside. Six initial pairs, six final
pairs and two reverse-order two-town pairs record model, background scheduling, render/UI, saves, long tasks, heap and frame
delivery. The full matrices use control-first ordering; the two-town repeat
reverses it. These are single pairs per matrix on a shared host with software
rendering, not a lower-memory laptop acceptance test.
The final build is also sampled against the frozen control. The evidence JSON
retains every component and regression. The initial two-town 1× candidate was
slower in both orders, while the reverse-order 4× pair was close; no blanket
speedup or absence of regression is established. Heap readings cover
JavaScript only, excluding GPU/Wasm/worker/process memory; heap drops are not GC
pause attribution. Exact fixed-tick preservation is checked separately above.

The final matched pairs are below. Frame intervals are diagnostic delivery
measurements under software rendering; values include regressions. Component
times are wall-clock measurements, subject to shared-host preemption.

| State | Speed | Frame p95 ms, control → final | HUD mean ms, control → final | JS heap end MiB, control → final |
| --- | --- | --- | --- | --- |
| Initial 40×30, empty | 1× | 33.3 → 33.3 | 0.188 → 0.188 | 70.3 → 41.5 |
| Initial 40×30, empty | 4× | 33.3 → 33.3 | 0.185 → 0.168 | 67.8 → 57.8 |
| Four villages, one 104×30 town | 1× | 33.3 → 16.8 | 0.190 → 0.205 | 65.5 → 56.3 |
| Four villages, one 104×30 town | 4× | 33.3 → 33.4 | 0.191 → 0.219 | 61.4 → 58.8 |
| Two towns, second doing work | 1× | 33.4 → 16.8 | 0.278 → 0.176 | 63.2 → 76.5 |
| Two towns, second doing work | 4× | 16.8 → 16.8 | 0.174 → 0.141 | 69.0 → 49.3 |

See [the complete evidence](evidence/first-session-playability.json) for active/
background model time, save work, render timings, long tasks, heap observations,
initial/reverse-order runs and all preservation summaries. This is not an
isolated causal benchmark of the one-line cache change; the final comparison
includes the complete playability tranche. Final HUD construction averages
0.141–0.219 ms. At 4×, active model wall time per simulated second is about
6.5% higher for four villages and 7.6% higher for two towns; background model
time is about 4.4% higher in that two-town pair. The two-town 1× JavaScript heap
also increases (63.2→76.5 MiB). No consistent model/heap improvement is claimed.

## Reproduce locally

Use the pinned Flutter/Dart SDK and writable TMPDIR documented in the handoff.
From `apps/settlement`, with that SDK on the command-local PATH:

```sh
flutter analyze
dart format --output=none --set-exit-if-changed lib test tool
flutter test --no-pub --concurrency=2 --reporter expanded
node tool/storage_codec_test.cjs
OPENING_PROBE_OUT=/var/tmp/roag-opening-before flutter test tool/opening_session_probe.dart
OPENING_GUIDED=true OPENING_PROBE_OUT=/var/tmp/roag-opening-after flutter test tool/opening_session_probe.dart
OPENING_SOURCE=/var/tmp/roag-opening-before OPENING_GROWTH_OUT=/var/tmp/roag-opening-growth-before flutter test tool/opening_growth_probe.dart
OPENING_SOURCE=/var/tmp/roag-opening-after OPENING_GROWTH_OUT=/var/tmp/roag-opening-growth-after flutter test tool/opening_growth_probe.dart
EXPANDED_PROFILE_OUT=/var/tmp/roag-expanded-profile MAX_REPLAY_OUT=/var/tmp/roag-opening-legacy-replay MAX_REPLAY_REFERENCE=/var/tmp/roag-max-fix-before flutter test tool/max_map_replay.dart
flutter build web --release --base-href /roag/settlement/ --dart-define=SETTLEMENT_SUDO=false --no-web-resources-cdn --no-wasm-dry-run --output build/opening-final-release
```

The control release is frozen in `build/opening-control` on loopback port 37620;
`build/opening-final-release` is the normal final bundle, also copied to
`build/site/settlement` and verified by HTTP hash on 37612. The byte-identical
`build/opening-cached` comparison is served on 37624. Initial candidate
`build/opening-release` remains on 37623. Verify servers before reuse.
Set `NODE_PATH=/var/tmp/roag-goal09-tools/node_modules` for browser commands:

```sh
SETTLEMENT_URL=http://127.0.0.1:37624/roag/settlement/?profile=1 node tool/opening_session_browser.cjs /var/tmp/roag-opening-browser-release
SETTLEMENT_URL=http://127.0.0.1:37624/roag/settlement/?profile=1 node tool/opening_recovery_browser.cjs /var/tmp/roag-opening-recovery-release /var/tmp/roag-opening-before/202-plains-survival-initial.json
SETTLEMENT_URL=http://127.0.0.1:37624/roag/settlement/?profile=1 node tool/opening_profile_browser.cjs /var/tmp/roag-opening-profile
```

Raw fixtures, screenshots, failed logs and diagnostics remain under
`/var/tmp/roag-opening-*`. Repository evidence contains metrics and synthetic
summary data only, not player saves. README files, sprites, private saves,
Sudo behavior and the local-only hosting decision are preserved. No push or
public deployment. Human first-session feedback and an unthrottled foreground
laptop/low-memory device check remain outstanding.
