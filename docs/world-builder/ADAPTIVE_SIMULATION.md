# Adaptive simulation detail

The owner authorized reduced simulation detail on 30 November 2026. The first
tranche lowers **routine AI planning cadence**, with a Full-detail fallback.
It does not aggregate people or slow the entire economic simulation.

Adaptive is the default, including when loading older saves without the new
optional field. Each town with at least 150 residents normally processes its
routine planning queue every fifth 50 ms simulation tick (4 Hz). Smaller towns
retain 20 Hz planning. A queue longer than the existing eight-plan budget,
an incident, or queued responder work restores the original cadence. Each pass
still has the original eight-request limit and FIFO/stale-plan handling.
This fallback was necessary: the first implementation failed the existing
500-person road-edit queue-draining test. The bounded fallback passes that test.

Choose **Landscape menu → Simulation detail · Adaptive/Full** to toggle all
currently founded towns. Newly founded towns inherit the capital's setting.
Each town saves its setting; malformed values are rejected. Full mode records
`adaptivePlanning: false`; Adaptive omits the optional default field.

The authoritative schedule derives from the simulation clock, independent of
camera position, viewport size and browser frame rate. Pending requests already
have a saved FIFO queue, so there is no transient unsaved scheduling remainder.
Adaptive replay resumes exactly within its own mode. Its outcomes need not match
Full mode: delayed routine decisions can change trip starts, capacity competition
and subsequent earnings. Income is still earned from actual productive ticks;
the ledger is not estimated or inflated to compensate for delays.

Movement, work, social progress, hazards, visitors, ferries, trade and regional
clocks retain their existing ticks. Both active and background large towns use
the same adaptive rule. This is not a background-town catch-up engine or worker
thread implementation. The smaller pass count does not imply an equal CPU saving.

Cosmetic resident pose updates now consider only outdoor actors inside the
camera rectangle plus a 24-native-pixel margin. Cosmetic time continues to
advance; returning actors receive poses on re-entry. Authoritative positions,
identities, bodies, palettes, terrain and native sprite scale are not modified
by visibility filtering.

`tool/simulation_detail_benchmark.dart` compares Full/Adaptive from identical
synthetic 85/250/500-resident checkpoints, with alternating order and three
repeats of 600 fixed ticks following 1,200 warm-up ticks. Measurements cover
native model CPU time, queue sizes and planning passes, not browser rendering.
Full/Adaptive earnings are retained as separate outcomes rather than required
to match after the authorized behavior change. No private save is an input.

The new tests cover the population threshold, emergency planning, both detail
modes in Survival/Creative at 500 residents, exact mid-cycle save/resume,
resident identities, economic accounting and malformed settings. The existing
road-edit fairness test remains unchanged. Browser visual testing, browser FPS,
multiple large regional towns and long-duration starvation/balance testing are
not verified by these native tests. The prior live-browser measurements remain
historical evidence from the unchanged ff466fc5 release.

## Verification and measurements

All 560 Settlement tests pass, including the unchanged 500-person road-edit
fairness regression. Analysis and formatting pass. The normal Sudo-disabled
release builds at `apps/settlement/build/adaptive-detail`. No private save or
README file was edited, and the frozen previous release remains available.

The final component benchmark measured 500-resident cosmetic updates at
77.26→54.21 microseconds per update (median of three runs, about 30% less).
Its fixed 180×120 native-pixel test view contained 201 of 424 outdoor actors.
This measures CPU spent updating cosmetic slots, not GPU cost or browser FPS.
The test also verifies the complete authoritative save remains identical after
600 cosmetic updates in either mode.

Model results were variable: a separate isolated repeat measured essentially
unchanged 500-resident model time (357.92→359.36 microseconds, +0.4%); the final
component run measured 382.64→359.01 microseconds (−6.2%). At 250 residents the
isolated repeats measured about 7–8% less model time. The under-threshold control
also varied despite identical planning cadence, demonstrating timing noise.
Do not advertise a reliable 500-person model CPU or browser FPS improvement.
The verified reduction is planning passes: 600→304 at 500 residents over 30
simulation seconds, with queue-pressure fallback; 600→196 at 250 residents.

Raw preliminary, isolated-repeat and final component measurements are retained
in `evidence/adaptive-simulation.json`, including regressions. This is a limited
first tranche of reduced AI detail, not a solution for every large-world stall.
