# ROAG

A calm town builder with no goals, made with Flutter and Flame. It runs in the browser at https://gabrielongzm.com/roag/.

Read [docs/HANDOFF.md](docs/HANDOFF.md) for how to work here and what's next. [docs/DESIGN.md](docs/DESIGN.md) has the rules and art for each milestone. It's long, so read only the sections you need.

## Design rules

- **Players only add and remove blocks.** Everything else emerges from where the blocks sit.
- **Never add** needs, jobs, money, inventories, goals, guides, discovery lists, name pop-ups or hints.
- **Keep the screen uncluttered.** On desktop, prefer a shortcut to a button. Buttons are fine on touch screens.
- Put variety into the world itself: landscapes, seasons, residents, buildings and weather.
- Use Urizen sprites where they work, and code-drawn art only where they don't. Say which visible parts are code-drawn.
- Never copy Townscaper's look, names or content.
- Old towns must still load and look the same. Avoid new save fields.

## Working with the owner

- Discuss each new milestone before building it, with a recommendation and any open questions. Small fixes don't need this.
- You can't hear audio or judge how motion feels, so ask the owner to playtest those. Commit music changes only after they've listened and approved.
- Mute audio in headless browser checks. It plays through the owner's speakers.
- Keep long or memory-heavy checks narrow, and ask before starting one on this laptop.

## Checking a change

1. `make test`
2. `make build`
3. If it's visible, check it in a browser at desktop and phone sizes. Test mouse, trackpad and touch if input changed.
4. If it adds things to draw, profile a large town. Placing blocks must stay smooth.

## Shipping

Merge, push and deploy only when asked. When asked, do all of it without checking in between steps:

1. Merge the branch to `main`, push, and wait for `game.yml` to pass on that commit.
2. Deploy with `gh workflow run pages.yml --ref main`. It fails unless `game.yml` passed on the same commit, so deploy before pushing anything else.
3. Check the live site loads the new version.
4. Record the deploy in `docs/HANDOFF.md`, push that, and delete the merged branch.
5. Suggest what to do next.
