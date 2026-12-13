# What an extra building changes

13 December 2026 · [Gameplay audit](PLACEMENT_AUDIT.md) · [Trial records](evidence/placement-balance.json)

**A busy street should pay for work that residents actually do.**
A second Farm could keep everyone at the fields. A nearby Park could leave
a stocked Kitchen unused. A specialist could stay at a workshop with nowhere
to store the next delivery while a Market stood empty next door.
This pass keeps the price, wage and grant
tables and changes when residents can take useful work, visit a service, use
a delivery or qualify their street for a new rank.

All trials used disposable worlds. Comparisons use the same starting layouts,
seeds and local development files on both sides. Each section identifies the
change it measures. The [opening comparison](PLACEMENT_AUDIT.md#does-the-extra-farm-pay-for-itself)
starts before automatic shift changes. The service comparison starts after
staffing and speech, before the supply changes. The trials measure specific
scenarios. How often players encounter them remains an open question.

## A reason to watch the next shift

The worker at the Market now raises the awning. A customer carrying a basket
has actually shopped. A loaded barrow shows a completed harvest. A line such
as “Dirt right up to my elbows.” has a particular speaker and occasion.
Someone who missed a meal cannot thank the cook for serving it.

The [line catalogue](../../apps/settlement/lib/ambient_lines.dart) grew from
240 to 508 distinct phrases. Twenty-nine situational groups include first
arrivals, masonry, repairs, moving, wet and snowy journeys, serving customers,
mushroom growing, waterfront work, care, music and reading. A builder can remark
on a corner while working. A messenger carrying freight has different business
from a visiting merchant. The [speaker selection](../../apps/settlement/lib/speech.dart)
rotates through phrases, counts a line only when it fits and gives problems
priority. Ordinary remarks can finish on the walk home. A claim that depends on
an active problem can disappear as soon as that problem clears. The cap stays
at two bubbles and the intended reading time is three seconds.

I compared the game before the speech changes at `44c4fe34` with the final
working game. This table counts every bubble entering the visible list,
including visitors and builders. Each cell gives the earlier and later values.

| Street and duration at 1× | Starts | Different lines | Visible at least 1.5 s |
| --- | ---: | ---: | ---: |
| Four homes · 600 s | 83 → 81 | 41 → 63 | 61 → 77 |
| Compact view · 600 s | 66 → 79 | 33 → 58 | 52 → 73 |
| Two villages · 600 s | 106 → 97 | 30 → 72 | 77 → 93 |
| Regional project · 600 s | 167 → 168 | 54 → 118 | 123 → 164 |
| Six homes · 600 s | 107 → 109 | 54 → 87 | 77 → 104 |
| Construction · 120 s | 15 → 17 | 15 → 17 | 12 → 15 |
| Two Farms without a Market · 300 s | 6 → 17 | 6 → 17 | 6 → 15 |

Across 3,420 seconds, there were 550 → 568 starts. Bubbles lasting at most half
a second fell from 64 to 8. The model was updated in 50 ms increments. These are
timings of visible state. Reading comprehension and enjoyment need playtests.
[Speech checks](../../apps/settlement/test/street_speech_test.dart) cover
unseen previews, stale jobs, a lost road, actual service, shortage lines,
indoor visibility and exhausting a group before repeating it.

## Progress has to happen on the road

Four occupied, connected, usable homes, three coins of productive work and a
Market keeper on site qualify for Village. Town requires Village, eight settled
homes, 120 productive seconds, an appropriate connected public space, and either
a delivery or 20 coins of work. Regional Centre follows Town and requires twelve
settled homes, trained protection, two reliable trade partners and the monument.
The [stage checks](../../apps/settlement/lib/region.dart) and opening guide agree
on the need for people to arrive. Existing ranks remain earned. A standalone
save without ranks still uses its prior conversion rules on import.

| Scenario | Before | After |
| --- | --- | --- |
| Ordinary four-home street | Village at 10.05 s | Village at 10.05 s |
| Long walk to home four | Village at 13.05 s with three arrivals | Village at 19.05 s with four |
| Fourth home cut off until 150 s | Village at 11.05 s | Village at 162.05 s after repair |
| Eight homes, public space, no Market | Skipped Village, Town at 74.05 s | Still Hamlet at 300 s |
| Ordinary eight-home street | Town at 54.05 s | Town at 54.05 s |
| Eighth home cut off until 150 s | Town at 51.05 s | Town at 163.05 s after repair |

These trials started from prepared streets. The longer first-Cottage timings in
the [opening tests](PLACEMENT_AUDIT.md#one-street-three-situations) include actual
construction. [Growth tests](../../apps/settlement/test/settled_growth_test.dart)
exercise interrupted arrivals, invalid homes, the stage sequence and reloads.

## A busy Kitchen needs customers as well as food

A resident considers an open counter before choosing routine leisure. A ready
portion, a server with enough time left in the shift and a plausible walk are
required. The calculation includes people already walking there. Eligibility
is checked again when a visit finishes. A closed counter spends nothing. A meal
and treatment can overlap, but neither renews itself while its own 75-second
benefit is active. A full food counter can still serve. A full store of Crafted
Wares instead frees the producer for another job.

Evening gatherings now use a reachable venue with room to start, account for
occupied seats and skip unavailable residents. The town keeps its opportunity
for a later evening when there is nowhere to meet. These decisions happen
without an assignment screen.

I ran [72 paired trials](../../apps/settlement/tool/service_balance.dart) using
the same prepared Survival street before the balance changes at `6ca59efb` and
after them. Each trial ran four days at 1×. Per weather setting there were
three sizes of Kitchen alone, Kitchen near a Park or Hall, Apothecary near a
Park, and paired counters. Two layouts had farm production and one mixed street
also had a Market. The weather settings were clear summer, rainy spring, clear
autumn and snowy winter. The model checks the stock ledger, servings and a compact
reload. A new town does not start with these buildings, research or test funds.

| Across the 72 towns | Before | After |
| --- | ---: | ---: |
| Towns with no served visit | 11 | 0 |
| Meals | 353 | 830 |
| Treatments | 133 | 350 |
| Customers, distinct within each town | 227 | 331 |
| Services spent on an active benefit of the same kind | 51 | 0 |
| Entries into waiting at a counter | 973 | 6 |
| Median first serving in towns that served anyone | 88 s | 46 s |
| Provisions consumed in batches | 798 | 1,397 |
| Mean four-day work income per town | 30.2 coins | 43.3 coins |
| Mean final town happiness | 56.57 | 61.99 |

**The extra activity costs food.** Nine of the twelve paired-counter streets
had used up their Provisions by day four, compared with two before. With both
services together, distinct customers fell from 54 to 52 even as completed
visits rose. A single empty-store count can include food already on the shelf.

To test recovery I let those twelve streets run for twelve days. They all ran
out. In a reloaded branch I placed one Farm. Over the next six days, the twelve
Farms produced 481 new Provisions and residents received 174 meals and 152
treatments. The branches without a Farm served no one. All twelve restored meal
service, with a first new service in 30–89 seconds. Eleven restored care. In the
remaining summer street, the Apothecary had 30 health and needed 40 to open.
Repeating the same branch with a Farm and a 3.5-coin repair restored care after
35.4 s. Eight meals and seventeen treatments followed over six days. A visible
repair cue would help more here than another food bonus.

Three separate trials started each specialist with 23 of 24 Wares and enough
Materials to fill the last slot. A Market went down at 40 s. At the Tailor,
Jeweller and Alchemist, the worker previously spent 167 of the next 300 seconds
assigned to a full store. That fell to zero. Each Market was staffed by 42 s,
rounded to the nearest second. When space opens again a partial batch retains
its reserved input. See [specialists](../../apps/settlement/test/saturated_craft_test.dart),
[visits](../../apps/settlement/test/service_choices_test.dart) and
[gatherings](../../apps/settlement/test/gathering_seats_test.dart).

To reproduce the service trials from `apps/settlement`, with the project SDK on
the path, set `export SETTLEMENT_BALANCE_OUT="$(mktemp -d)"` and run
`flutter test tool/service_balance.dart`. Read
`$SETTLEMENT_BALANCE_OUT/service-balance.json`. The final records match the corresponding
fields in the [saved comparison](evidence/placement-balance.json).

## Spend imported goods when they can help

The game used to spend imported Provisions every 30 seconds even when their
60-second benefit was still active. A staffed Market now waits for the previous
benefit to expire. Wares can bring forward a visitor opportunity or shorten a
merchant cooldown. A closed arrival or unchanged timer no longer costs a crate.
An earlier opportunity is a chance for a visit. It does not promise a paying
customer.

I gave each four-day test street twelve imported Provisions and twelve Wares.
The comparison measures the change to [regional trade](../../apps/settlement/lib/regional_trade.dart).
The benefit column counts simulated seconds with the food bonus active.

| Layout | Provisions used | Benefit | Wares used | Paid merchants |
| --- | ---: | ---: | ---: | ---: |
| Short street | 12 → 8 | 450 → 480 | 12 → 12 | 12 → 12 |
| Long walk | 11 → 7 | 450 → 420 | 11 → 8 | 7 → 7 |
| Arrival blocked | 12 → 8 | 450 → 480 | 12 → 0 | 0 → 0 |
| Market with a Hall | 8 → 4 | 360 → 240 | 8 → 5 | 5 → 5 |

Less coverage on two streets is a real tradeoff. A clerk away when a benefit
ends leaves a gap. Previously, renewing early could conceal the absence. None
of the final four streets consumed food early. In two further three-town trials
of 1,200 seconds, including one buyer starting at zero, the region completed
17 deliveries each before and after. Both balanced cash against income and
cargo in transit. [Supply checks](../../apps/settlement/test/supply_use_test.dart)
cover blocked arrivals and useful timing changes.

## Interruptions, old worlds and refunds

| Disruption | Reproduction | Result |
| --- | --- | --- |
| A place disappears mid-journey | Remove a Park, Hall or Market while someone is on foot, aboard a ferry or landing. Include undo and queued demolition. | Two overlapping sweeps found 47 invalid saves in 336 samples and 57 in 580. Both reruns found zero. Thirteen original failing copies contained 25 journeys. Only their activity changed, and each replay matched after 60 s. |
| A fair closes after a discovery | Combine a cache, goods already on their way and the return of unsold imports. | A town previously tried to store 35 units in 32 spaces. Space now accounts for incoming cargo and outstanding returns. Two older saves retained all 35 between the store and the fair until room opened. If an older delivery cannot unload, it takes the real return trip. |
| A merchant has earned the town a payment but is waiting for a route | In a town of 150 or more, routine planning can wait for a later tick. Completed service could pass the six-second visit limit. | The service clock now stops at completion. In the 761-person run, 4,627 excessive merchant timer observations fell to zero over 95,400 ticks. These were repeated observations of active visits. |
| A guest rests at an Inn or is stranded for many days | Save on the exact tick rest ends. Separately, cut the only road home, let 24 newer records accumulate, reload and reconnect. | Rest ends at the Inn. The last 24 records reserve space for guests still here. The road repair allows departure without a second payment. |

[Removed places](../../apps/settlement/test/removed_venue_test.dart),
[store capacity](../../apps/settlement/test/supply_capacity_test.dart) and
[departures](../../apps/settlement/test/visitor_departures_test.dart)
include negative tests. For example, an older excessive merchant timer needs
a plausible scheduling delay and a matching visit, role, venue and time.
The final tick at the Inn needs a matching stop and a queued plan. A missing
older receipt needs a full later history and support from the total number of
completed visits. No payment is reconstructed. Five recorded visitor saves
replayed for 20 seconds and reloaded. Four needed one correction each. The
fifth required no field changes.

When automatic repair changes data, the [browser](../../apps/settlement/web/platform.js)
copies the original local string, including its packed representation, before
writing the repaired region. It recognises an identical backup and keeps a
different one in a numbered slot. If that backup fails, the recovered town can
still be exported and automatic writes stay paused. A malformed, unsupported
checkpoint also leaves the original key untouched. These tests used isolated
browser contexts and copies of the files. No player profile was read.

The final browser check covered fifteen sessions. Twelve advanced and reloaded,
including the two older repository towns, the interrupted journeys, the Inn,
the fair and the merchant in a 500-resident capital. Two tests forced backup
quota errors and one supplied an invalid interrupted journey. None of those
three wrote the main key. The [storage tests](../../apps/settlement/tool/storage_codec_test.cjs)
also check repeated backups, packing and quota handling.

## Four years of consequences

I used the [existing long simulation](../../apps/settlement/tool/goal12_simulation.dart)
with authored fixtures in a disposable directory, the developer 20× setting,
0.05 s updates and the scripted policies. Each run covered 14,400 simulated
seconds. I checked accounting every 150 s and the full region every 900 s.
These tests measure continuity. The [browser timings](PLACEMENT_PERFORMANCE.md)
use the player speeds. Population here counts home residents, excluding family
members and visitors.

| Scenario | Towns | Residents | Completed deliveries | Discoveries |
| --- | ---: | ---: | ---: | ---: |
| Prosperous | 3 | 14 | 108 | 9 |
| Community | 2 | 11 | 91 | 9 |
| Exploration | 4 | 17 | 251 | 9 |
| Four biomes with incidents | 4 | 27 | 109 | 17 |
| Large fixed region | 5 | 761 | 9 | 0 |

All five runs passed 96 daily checks and 16 seasonal checkpoints apiece.
Identities and final clocks matched expectations. The four smaller scenarios
ended byte-identically before and after the departure repair. The large fixture,
which leaves its first discovery pending and does no new building, previously
failed to reload at the fifth seasonal checkpoint.

In the fixed region, trading stopped after nine deliveries. I checked all
eighteen route, direction and good combinations. None paired a surplus with a
need. Completing the Trade Network once used four Materials and two Wares.
Material demand returned. A shipment was underway after 120.05 s and two
deliveries had refilled the capital after 333.95 s. Cash balanced and both an
in-transit and a replenished checkpoint loaded.

### Does the larger region keep working?

I ran the [connected workload](../../apps/settlement/tool/connected_load_fixtures.dart)
for four game years at the player’s 4× speed setting on four builds. I
started at `98e7b195` and repeated the run after optimising freight and
workplace lookups (`862ced75`), updating road demolition and worker recovery
(`0fa75f87`) and speeding up village growth and saves (`6230268a`).
Each run used 72,000 updates of 0.05 s.
The 17 towns grew from 1,333 home residents to 1,504 during the first season.
I added no new construction. Each run passed 96 daily cash and escrow checks.
I reloaded the region at the start and after each of 16 seasons, checking
worker identities, queues, clocks and both save formats. All 17 compact
checkpoints were byte-identical between versions.

There were 37 completed deliveries by the first seasonal checkpoint and no
more over the next fifteen. In a separate copy at season two I waited for
the capital and at least four other Markets to open. Across 121 routes, both
directions and all three goods, no sender had a buyer. Buying the Trade
Network once created demand for four Materials. Cargo was moving 5.90
simulated seconds later. Two deliveries restored the stock by 69.05 s.
I saved and reloaded before the shifts, during trading hours, after spending,
in transit and after delivery. All five checkpoints matched across versions.

The [records](evidence/placement-pass.json) include the clocks, balances,
resident counts and save sizes. The largest checkpoint was season four.
Packing it for browser storage reduced 3,951,856 UTF-16 code units to
3,166,628. In a disposable Chromium profile all 17 packed records could be
written to the same slot one at a time and read back. I played the largest
and final checkpoints through another autosave and reload. Each kept the
active town, all 17 towns and its progress. Browser quotas vary. This test
did not attempt to keep a second full-size backup on the same origin.

### What remains uncertain

- Income can accumulate in a developed region left to itself. The scenarios
  spend little once their scripted plans finish. The run does not establish a
  long-term spending curve for a human player. I left base prices and the
  empty-treasury grant alone. A visible use for surplus goods, such as a
  staffed crossing, is a better candidate for a playtest than a recurring tax.
- The seasonal sample uses one street, chosen weather and a small set of walking
  distances. At high demand the two counters compete for the same food. Show
  available portions, missing food and structural damage separately before
  changing yields again.
- A commuter can lose access after deciding to visit. Testing deliberately
  retains the risk of a missed meal and the need to repair roads. A broken
  route is useful feedback only when the player can find the break.
