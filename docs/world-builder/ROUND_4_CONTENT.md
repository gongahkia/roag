# Round 4 · approved three-tranche scope

The owner approved 40 distinct sprites from the proposed review on 28 November
2026, including all 26 earlier reviewed crops. The 12–20 subset was not another
set. Exact reviewed bytes are retained in `round-04-export.json`; the accepted
ordered IDs and implementation ledger are separate. The final split is 16 civic
interior details, two windmill exteriors and 22 garden/festival visuals.

Implement these three tranches, then return to performance and playability.
No further catalogue entries are approved. Native scale, identities, saved
history/accounting, local-only hosting and private saves remain protected.

## Interiors

Sixteen selected details furnish Pyramidal Hall, Domed Pavilion, Fortified Gate and Stone Retreat, four new objects each. Existing furnishings remain. Two seats are reused in all three house layouts. Props occupy separate native floor cells; they add no simulation, income or bonuses.

Targeted model/source tests, analysis and both player-mode release-browser checks
pass. [Evidence](evidence/round-04-interiors.json) records the checks and limits.

## Windmills

One Windmill type has two stable identity-based exteriors. Construction costs 15 coins in Survival and is free in Creative. One miller earns 0.25 coin/second through actual work, which also feeds ordinary Provisions accounting. The entered mill shows its real worker, existing native tools and supplies. Empty/disconnected mills do not produce. No new grain/flour inventories or recipes are claimed.

Targeted model/source tests, analysis and both player-mode release-browser checks
pass. [Evidence](evidence/round-04-windmills.json) records the checks and limits.

## Seasonal Festival Gardens

The final 22 selected sprites furnish a new outdoor Festival Garden. It costs
9 coins in Survival and is free in Creative, with eight visitor spaces and no
jobs or income. Planting and the native exterior vary with the calendar season.
Twelve heraldic panels furnish the court; two decorative light sprites appear
only during an attended active gathering. All objects and people occupy separate
floor cells. Unknown source shapes retain authored descriptive roles.

The garden participates in existing evening gatherings. Invitations require
reachable neighbours and recent actual work/social activity; at least three
physical arrivals start an event. The existing gathering benefit, cooldown and
end rules apply. An empty garden grants no event reward. Road disconnection ends
the event immediately and hides the lights, retaining already earned awards.
No extra NPC population, animation timer, festival save fields or free placement
bonus is introduced. Both modes reach natural events in the verification fixture.

## Final verification and next priority

All **40/40** approved sprites are integrated, with all 307 earlier selections
retained. All 445 tests, static analysis, formatting, assets/storage and both
player-mode release-browser checks pass. Four authoritative before/after states
are byte-identical, including expanded maps with existing finds and villages.
All old frame records, the complete actor atlas, accepted exports and README
files are unchanged. The Sudo-disabled local release is updated.

[Completion evidence](evidence/round-04-complete.json) records the corrected test
assertion, interrupted verification jobs, successful reruns, observed Windmill
commit, commands and limits. No push or deployment was performed by this task.
The three approved content tranches are complete. Return to performance, controls,
onboarding, balance and sustained playtesting before considering more content.
