# Browser overhead tranche — 30 November 2026

Implemented after inspecting the existing catalogue, label and terrain caches.
Those caches remain in place. No additional simulation-fidelity change was made.

Changes:

- HUD connectivity totals are cached against the immutable landscape identity.
  Editing, brush previews, Undo and town switching invalidate that identity.
  Only one scene is retained, with no growing cache or per-tick map scan.
- Each HUD refresh calculates mean happiness once. Previously the mood label
  and number performed two or three complete resident scans and allocated a
  contributions map for every resident on every scan. Values remain current;
  no time-based mood cache was introduced.
- Actor depth sorting computes each visible resident's depth once, rather than
  recalculating poses inside every comparator and occlusion check. Actor order
  and native sprite size are retained.
- At minimum zoom (2×), sleep “z” overlays and routine positive speech are
  omitted. Problem warnings and selected-resident speech remain available.
  Zooming in restores the detailed overlays. Residents, buildings, damage and
  construction-history indicators are still drawn.
- Save packing iterates object keys directly, avoiding the temporary pair
  arrays created by `Object.entries` for each property. Dictionary format,
  property order, validation, atomic storage write and quota handling remain
  unchanged. Packed saves compare byte-for-byte against the previous code.

## Measurements and limits

Matched native component microbenchmarks use synthetic 85/250/500-resident
settlements, three repeats and alternating control/optimized order. The final
500-resident medians are:

| Component | Control | Optimized | Reduction |
| --- | ---: | ---: | ---: |
| HUD calculation work | 616.38 μs | 193.00 μs | 68.7% |
| Actor depth sorting | 1,072.10 μs | 106.43 μs | 90.1% |

These are isolated CPU costs, not full UI build/layout/paint times or browser
FPS. Actual camera culling may sort fewer residents than the microbenchmark.
All repeats are retained, including the initial runs during other verification.
HUD results and complete authoritative saves are compared exactly. Depth-sort
order is checked against the original comparator.

The Node v26.12.0 isolated storage benchmark uses a valid synthetic 500-person
regional save (601,905 input characters; 387,006 packed). The final medians were
17.47→14.39 ms per save, but an earlier repeat showed only 30.60→29.90 ms.
Timing varied; this does not establish a reliable browser save-latency gain.
The verified changes are removal of temporary pair-array allocations and exact
packed-byte equivalence. This test uses an in-memory storage stub and excludes
Dart snapshot encoding and real browser localStorage I/O.

T3's internal browser twice failed to produce screenshot frames while its
preview panel was not visible. No live foreground browser timing is claimed.
Verification then used isolated headless Chromium with the normal renderer,
no forced CPU override, a 1280×800 viewport, reduced motion and the same paused
500-person nighttime checkpoint on both builds. Survival and Creative each
passed on control and optimized bundles. All four flows exercised close/wide
zoom, unchanged stored world on zoom, and persisted Adaptive→Full selection.
There were no page exceptions. The normal-zoom screenshots are pixel-identical
in both modes. Wide screenshots differ as intended where cosmetic overlays
were omitted. The optimized wide screenshot was visually inspected.

## Verification and local release

All **562 Settlement tests pass**, including native terrain pixel tests,
save/resume, accounting, presentation and new cache/overview checks. Clean
analysis, formatting and all nine storage-codec checks pass. The normal
Sudo-disabled release builds successfully. No README, private save, asset or
hosting policy was changed. No push or deployment occurred.

Control bundle: `5788ae6043ff868bcc4870badfe9b959a40ca855808695ebb31cb0e592f33a10`.
Optimized bundle: `2642dab8df2524ef6ae75490b70319bf6fdb1f1f35acb0061a33125d002afac3`.
The new build is in `build/overhead-cache` and `build/site/settlement`; the prior
adaptive build is retained. The existing local port 37612 serves the optimized
bundle. Reload to use it. The normal-profile preview was reopened at the owner's
request; synthetic benchmark contexts were separate.

Evidence: [evidence/overhead-cache.json](evidence/overhead-cache.json).
Raw screenshots remain under `/var/tmp/roag-overhead-browser`; their pixel
comparison results and hashes are in the evidence. Reproduction tools:
`tool/overhead_benchmark.dart`, `tool/storage_pack_benchmark.cjs` and
`tool/overhead_browser.cjs`. The browser script expects distinct control and
candidate servers on ports 37612 and 37613; port 37612 now serves the candidate,
so restore a separate control server when repeating the comparison.

Full-save serialization, complete Flutter UI timings, GPU/GC attribution and
matched live foreground FPS remain follow-up work. No result here claims that
all large-world stalls are resolved.
