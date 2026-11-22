# Sudo / Debug view

Implemented after [Goal 11](GOAL_11.md) was completed, deployed and verified.
Goal 12 extends the same disposable session with discoveries, community diagnostics
and contextual biome incidents. Current release results are recorded in
[GOAL_12.md](GOAL_12.md); the historical verification below describes the original
Sudo follow-up. No README was created or modified.

## Run and open

Sudo requires an explicit local development build. It is absent from the ordinary
release and the public Pages build:

```sh
SETTLEMENT_SUDO=true make settlement FLUTTER_BIN=/absolute/path/to/flutter/bin/flutter
```

Open the printed localhost URL, then **Landscape menu → Sudo / Debug view**.
After building that local variant, serve it again using only Python:

```sh
make settlement-serve
```

The SDK used in this workspace is
`/var/tmp/roag-goal09-tools/sdk/flutter/bin/flutter`; it was not installed into
the user's global PATH. An existing server can keep serving the rebuilt output.

## Controls and isolation

Sudo opens a **disposable deep copy** of the entire current region, initially
paused. The normal region object, all its towns, clocks, RNG, residents and
construction histories stop advancing while the copy is active. Entry checkpoints
the normal region through its existing save protection, then experimental
autosaves are suppressed. No additional player-storage key is introduced.

The fixed sidebar badge and **Exit Sudo** remain visible. The scrollable Sudo
diagnostics section provides:

- Pause and **1×, 2×, 4×, 8×, 12×, 16×, 20×** simulation.
- Exact **0.05s, 1s and 10s steps**, each finishing paused.
- A grid, green arrival-connected roads, red disconnected/closed roads and blue
  queued routes for up to 32 visible actors. It uses actual navigation state.
- Current clock, town count, activity counts, planning backlog/search/cache
  counters and the first 12 residents' positions, activities and work issues.
  Ordinary I inspection and conversations remain available for other residents.
- Free building, +100 test coins, +6 test units of each regional good.
- Test Fire, Wildlife, Flood, Brigands, Caravan and Rain controls.
- Advance one full day through normal ticks, inspect pending discoveries and
  aggregate population/labour/concerns, and trigger eligible cold fronts, loose
  cavern stone, cavern bats or grove-cat visits.

Collapse the diagnostics or use **B** to reach construction. Ordinary building,
landscaping, relocation, Undo/Redo, region navigation and town switching remain
available on the copy. The controls open at the top even if the normal catalogue
was scrolled down. World rendering retains its normal majority of the viewport.

Test incidents use the existing director, target eligibility, real warnings,
travel, response and damage. They explicitly bypass the director's grace timer
on the copy; they do not invent an eligible Farm, water approach or Inn. An
unavailable target or already active incident reports a reason. Rain uses the
existing bounded shower/special-event mechanism and may need the current special
event to finish. Step/fast-forward use the existing fixed-step model and advance
every copied town on the same regional clock.

Test resource grants are labelled as Sudo fixture grants in regional history.
Goods cap at 24; their produced counter includes these explicit fixture grants
so an exported copy remains valid. They are not evidence of earned production.

**Exit Sudo** discards the copy and restores the original region, camera and
normal save status. It resumes the original speed setting; no elapsed Sudo time
is applied to normal play. **Reload** also returns to the normal saved region.
To keep an experiment deliberately, export it through the normal menu; after
exiting, explicitly import that file through the existing replacement warning.
New World and import while inside Sudo replace only the disposable copy.

## Agent controls

After opening Sudo through the UI, browser automation and the developer console
can use `window.settlementDebug`. The API exists only for that active session:

```js
const debug = window.settlementDebug;
debug.snapshot(); // {ok, diagnostics, state}: full authoritative copied region
debug.command({action: 'speed', value: 20});
debug.command({action: 'step', ticks: 20}); // 20 × 0.05s, then paused
debug.command({action: 'freeBuild', value: true});
debug.command({action: 'coins', amount: 100});
debug.command({action: 'goods', good: 'materials', amount: 6});
debug.command({action: 'incident', kind: 'fire'});
debug.command({action: 'rain'});
debug.command({action: 'advanceDay'}); // 150 simulated seconds, then paused
debug.command({action: 'discoveryFixture', choices: [
  'discovery-causeway-v1', 'discovery-preparedness-v1', 'discovery-craft-v1',
]}); // explicit eligible fixture, not a natural RNG offer
debug.command({action: 'chooseDiscovery',
  milestone: debug.snapshot().state.discoveries.pending.milestone,
  id: 'discovery-causeway-v1'});
debug.command({action: 'incident', kind: 'caveBats'});
```

Commands return `{ok, message, diagnostics}` or `{ok: false, error}`. Accepted
speed values are exactly the UI presets. Steps accept 1–200 ticks, coin grants
1–1000 coins and goods grants 1–24 units; goods are `provisions`, `materials`,
`wares`. Incident kinds are `fire`, `wildlife`, `flood`, `raiders`, `caravan`,
`coldSnap`, `caveObstruction`, `caveBats`, `groveCat`.
Unknown/out-of-range commands are rejected. Close a menu/modal before issuing
commands. There is no arbitrary code evaluation or direct state-replacement API.

These call the **same controller as the buttons**, not a separate simulator.
Snapshot/hover/overlay inspection consumes no gameplay RNG or world time.
`settlementPlatform.load()` deliberately still reads the protected normal save;
use `settlementDebug.snapshot().state` to inspect the experimental state. Exit
removes the API, and retained handles from an ended session reject commands and
snapshots rather than controlling a new session.

## Ownership

| File | Responsibility |
|---|---|
| `lib/debug_session.dart` | Deep-copy ownership, bounded commands, pure diagnostics and stale-session rejection |
| `lib/debug_panel.dart` | Existing-style scrollable controls and live readable diagnostics |
| `lib/main.dart` | Explicit entry/exit, normal-save suppression, original camera/region restoration and API lifetime |
| `lib/settlement_game.dart` | Optional visible-cell grid/road overlay and bounded actor-route drawing |
| `lib/rules.dart`, `lib/region.dart`, `lib/colony.dart` | Shared allowed speed presets and valid 20× checkpoint decode; scaling still happens once |
| `lib/browser.dart`, `web/platform.js` | Session-local typed browser bridge; no new storage or service |
| `test/debug_session_test.dart`, `tool/sudo_*.cjs` | Domain isolation/equivalence and real browser/native/scaling verification |

No dependency, asset, renderer, navigation algorithm, normal speed button, paid
service or external account was added. The ordinary 0/1/2/4 controls and 16× menu
remain. Extended speeds are exposed by Sudo; exported experimental checkpoints
using them require this updated local build rather than the older public release.

## Verification and evidence

- **248 Flutter tests pass**, including all 243 Goal 11/regression tests and five
  new tests for deep-copy isolation, exact once-only 20× scaling versus twenty
  ordinary ticks across towns, invalid commands, RNG-neutral inspection, bounded
  fixture grants, consent restoration and stale handles.
- Formatting, app analysis and all six JavaScript storage-codec checks pass.
- **12 actual browser checks** use Playwright mouse/wheel/keyboard/file input plus
  the explicitly enabled agent API. They cover a scrolled catalogue entry, all
  three clocks at 20×, exact steps, overlay inspection, real event start/response,
  construction/Undo/Redo, copy export, New World inside Sudo, exact normal restore,
  stale API handles, reload during 20× and subsequent paid normal construction.
  No page errors or failed assets were observed.
- **Native XTest at real 110% browser zoom** independently opens Sudo, selects 20×,
  pauses, steps one second and exits. All copied town clocks agree and normal
  save bytes remain identical. CDP is only setup/read-only observation here.
- A **500-active +255-background / four-town** browser fixture also selects 20×,
  pauses and performs the exact 10-second step. It advanced 29 simulated seconds
  around a three-second wait, with driver/scheduling overhead included. The
  bounded step's browser round trip was 663 ms. Normal save bytes stayed unchanged.
  This is a controllability/isolation smoke, not a physical latency or achieved
  constant 20× performance benchmark. Existing per-frame delta bounds and hardware
  load can limit achieved wall-clock speed.

The final local bundle SHA256 is
`a0d0693121fb913d0ae8a320435a37a84b4faf609ed2ce0c5d8f10b45df94488`.
The public Goal 11 bundle remains
`54f0e446143df6e969c2343ef01e6858cab23ab0a352f64ceee4d961e7076e73`.

[Actual Sudo motion](evidence/sudo-debug/sudo-20x.mp4),
[diagnostics](evidence/sudo-debug/browser/sudo-diagnostics.png),
[running 20×](evidence/sudo-debug/browser/sudo-20x-running.png),
[real test fire](evidence/sudo-debug/browser/sudo-real-fire-response.png),
[native 110%](evidence/sudo-debug/native/native-sudo-20x-110.png),
[large-world smoke](evidence/sudo-debug/scale/sudo-500.png).

[Browser results](evidence/sudo-debug/browser/results.json),
[native results](evidence/sudo-debug/native/results.json),
[755-resident results](evidence/sudo-debug/scale/results.json),
[tests](evidence/sudo-debug/full-tests.log),
[analysis](evidence/sudo-debug/analyze.log),
[format](evidence/sudo-debug/format.log),
[storage checks](evidence/sudo-debug/storage-codec.log).
The short silent recording consists of actual rendered local release frames,
without retiming or synthetic animation; [cuts](evidence/sudo-debug/recording-cuts.json).

Reproduce from `apps/settlement` with the existing external SDK/Playwright setup:

```sh
flutter test
flutter analyze
node tool/storage_codec_test.cjs
# SETTLEMENT_URL selects the served local release
node tool/sudo_browser.cjs /var/tmp/roag-sudo/browser
# isolated Xvfb DISPLAY and xdotool for real native input
node tool/sudo_native.cjs /var/tmp/roag-sudo/native
# generate the labelled Goal 11 scaling fixture first
dart run tool/goal11_fixture.dart
node tool/sudo_scale.cjs /var/tmp/roag-sudo/scale
```

`SETTLEMENT_NORMAL_EXPORT` selects an unchanged normal region fixture;
`SETTLEMENT_SCALE_FIXTURE` selects the large smoke fixture. No private player
profile was opened. All six README hashes, original Lua source/storage,
source artwork/catalogue files and old PNGs still match Goal 11's initial
preservation manifest. Only the existing six README files exist in the repository.
The existing catalogue media allow-list failure remains documented in Goal 11;
it was not weakened or hidden.

Safari, Firefox and touch ergonomics remain unverified. Debug grants deliberately
change the copy's economy; reset by exiting/reopening. The overlay intentionally
bounds drawn routes and the sidebar's resident list; the snapshot contains full
copied state. Public deployment of Sudo is outside this local follow-up.
