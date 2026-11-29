# Opening landscape and adjoining-land clarity

This follow-up comes after all 93 Round 7 crops and their six final-release browser
workflows. It changes loading/presentation only; terrain generation, the prepared
future-land cache, discovery RNG, prices and purchase/Undo rules remain unchanged.

## One preparation screen

A full-screen patchwork region replaces the plain opening text and covers the
whole preparation stage, including subsequent New World creation. Broad terrain
patches fill in a cosmetic shuffled order using existing 12×12 terrain symbols
from the generated shared atlas. It never reads the active region or reveals
unexplored geography. Before terrain work starts, the illustration fills only a
small introductory portion and makes no percentage claim. During preparation,
the percentage comes directly from the actual generator callback. There is no
minimum display time or artificial completion delay.

Reduced motion removes automatic introductory filling; actual progress still
updates. The layout fits a phone viewport, uses local fonts/assets, provides an
accessible progress indicator, skips introductory drawing in hidden tabs and
stops its timer when preparation starts or the cover finishes. An
optional illustration fetch failure retains terrain colours. A preparation
failure dismisses the browser cover and exposes the existing safe return path;
startup asset failure also releases the cover to show the actual error.

Opening profiling found that the already-suspended game continued drawing behind
the preparation UI. The loading interval now pauses Flame's engine; after
preparation, it resumes through Flame's existing timer reset rather than catching
up elapsed loading time. Progress updates go to the browser cover without
rebuilding an invisible Flutter progress dialog. Simulation suspension, activity
handling and migration/private-save protection remain in place. The no-animation
preparation route avoids displaying a second modal transition through the cover.
Matched CPU opening measurements and verification are recorded below.

## Land requirements

The dialog lists every applicable development/economic requirement together,
with explicit Met/Needed labels: Village recognition, its resident/work/Market
prerequisites while still a Hamlet, connected improved tiles, different
improvement types, and this town's available funds. It explains the four types
and distinguishes upgraded roads from dirt paths. Amount available is shown to
three decimal places, so 39.999 coins does not appear sufficient for a 40-coin
purchase. Already-recognised Village status stays valid when a Market is later
unstaffed, matching the authoritative latched rule.

Unavailable edges, underground towns, undiscovered terrain and unfinished strokes
also appear as explicit blockers when relevant. The existing backend remains the
button's authority. Creative and legacy keep their existing exemptions. The land
dialog already pauses simulation, so this checklist has no polling timer. It
recomputes on opening and parcel selection changes. Meeting requirements enables
the existing manual purchase; it never automatically spends coins.

## Progression recommendation · design only

Use the existing **one choice from three** Seasonal Discoveries for themed
construction bundles, rather than adding a parallel research tree or a science
currency. Current Survival gating covers discovery-linked tools; many home,
road, civic and personalisation styles bypass it. Creative should remain fully
available.

For a future implementation, begin new Survival worlds with Cottage, Dirt Path,
Farm, Workshop, Market and Park. Keep clearing, bridges, repairs, essential
preparedness and management reachable; random choices must not block basic
safety, road access or the three improvement types required for expansion. Offer
later bundles such as Homecraft (home/room styles), Public Places (social/civic
styles), or Roadcraft (road treatments). A chosen bundle exposes its family;
unchosen bundles can return to the eligible pool, as current discoveries do.
Show the unlocked family and its effect before the player chooses.

Version this for new worlds and explicitly retain access in existing saves,
including pending offers and deterministic offer continuation. Do not silently
remove existing construction choices or reroll a durable offer. This requires
pacing and eligibility design, especially the current 32-offer cap. No progression
rules, research points, tool gates or existing-save entitlements change in this
loading/checklist pass.

## Verification

All **513 tests**, clean analysis, formatting, 606 native atlas checks and nine
storage checks pass. All **24 authoritative replay files** are byte-identical.
The final Sudo-disabled release SHA is
`c0d0136bec065334434c4e1193eb2bf0474975bbaadf13a0ad83f9a56cd84ccb`.
Both modes pass actual browser creation/reload checks; authored room saves remain
exact across reload. Fresh Survival correctly stays blocked, Creative land is
free, and a developed Survival purchase charges exactly once, retains identities
and reloads exactly. Desktop/narrow land dialogs and desktop/phone patchworks were
visually inspected. Reduced motion, monotonic progress and loader cleanup pass.

| Profiled opening · CPU CanvasKit, GPU disabled | Before | After | Less time |
|---|---:|---:|---:|
| Survival, same paused room fixture | 60.246 s | 4.376 s | 92.74% |
| Creative, same paused room fixture | 76.598 s | 4.918 s | 93.58% |

These are complete opening measurements with CPU sampling enabled, Chromium
158.0.8127.88 at 1320×940, one sample per mode/version, with matching fixture hashes
and exact paused saves. Shared-host load is retained per sample and changed between
runs; this is not a confidence interval or a hardware-rendered speed claim. Before,
CanvasKit accounts for about 95% of sampled time (57.25/73.09 seconds); after,
its sampled time is 1.37/1.42 seconds. The strategy removes covered drawing and
hidden progress-widget rebuilds, without changing generation or simulation.
Separate unprofiled functional openings record 3.898/4.475 seconds after the change;
they are not a matched measurement of profiler overhead. General gameplay FPS,
memory, normal-WebGL stability and hardware performance remain unverified or
unresolved as described in ROUND_7_PERFORMANCE.md.

The initial release compile rejected external JS function tear-offs despite clean
analysis; closures corrected it, and 18 focused tests, analysis and packaging were
rerun successfully. The first browser reload assertion compared raw Dart numeric
spellings against the existing browser codec's canonical JSON representation.
Decoded values were identical; only the authored test input was canonicalised,
and strict export equality then passed. The save codec was not changed. Failed
attempt logs remain alongside the passing results. See
`evidence/loading-land-complete.json` for hashes, scope, failures and limits.

Raw before/after opening profiles and disposable UI artifacts use
`/var/tmp/roag-loading`. `tool/loading_probe.cjs` records bundle/fixture hashes,
host load, browser/backend, complete opening time and CPU samples while requiring
an exact paused save. `tool/loading_ui_browser.cjs` covers reduced motion, loader
lifecycle, desktop/phone illustration, both new-world modes, authored room reloads,
blocked fresh Survival, free Creative land and a developed Survival purchase.

## Sprite visibility follow-up · 29 November 2026

The loader now uses full 24×24 patches drawn from the game's 12×12 grass, oak,
boulder, water and dirt sprites at integer 2× scale, with terrain colours and
nearest-neighbour rendering. Small faded atlas symbols were replaced; source
masks are prepared once when the shared atlas loads. The visible illustration
footer and its unused CSS were removed, and the canvas label is simply
“Patchwork landscape”. Progress, reduced motion and lifecycle behaviour remain.

Browser checks in a separate incognito preview verified desktop and 390×844
layouts, 200 sprite draws at completion, 12×12 source / 24×24 destination,
full opacity, disabled smoothing, monotonic progress, reduced-motion stability
and finish/restart cleanup. The resize tool initially reported a desktop draw
error; the subsequent DOM metrics and screenshot confirmed the 390×844 layout.
The normal Sudo-disabled release build passes. Its game bundle is byte-identical
to ff466fc5; no simulation/save change or full model-suite rerun was needed.
An initial release invocation used the repository root and failed to find the
script; rerunning from apps/settlement passed. Browser capture artifacts remain
under the T3 browser-artifacts directory; CLI evidence is
/var/tmp/roag-loading-sprites-result.json and roag-loading-sprites-build.log.
The local preview now serves build/site/settlement; frozen Round 8 artifacts stay
unchanged. README files and private saves remain untouched.
