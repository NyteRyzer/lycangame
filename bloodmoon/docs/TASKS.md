# Tasks

The roadmap is in the [game bible](GAME_BIBLE.md), section 12.

## Milestone 1: Movement prototype (done, waiting for the owner to play it)

- [x] Hunter model with stand-in jeans, jacket and boots
- [x] Walk, sprint, jump, slide, climb
- [x] Follow camera that stays out of walls
- [x] Keyboard, mouse and controller, all rebindable
- [x] Door, payphone, missing-person notice, prompts, pause
- [x] One block of Ashford at night
- [ ] Owner plays it and says how movement feels

### Known gaps

- **Frame rate on a real graphics card is unmeasured.** It was built and checked without one. If it runs slowly, the first things to switch off are volumetric fog and screen-space reflections, both in the `Night` node of `ashford_block.tscn`.
- **A real controller has not been tried.** The buttons are bound and tested in code only.
- **Idle, walk and sprint are stand-ins** made by a script. Replace them with [Universal Animation Library 1](https://quaternius.com/packs/universalanimationlibrary.html) (free).
- **The clothes are stand-ins** grown from the body mesh.
- **There is no sound.** The bible's audio list (section 11) has not been started.
- Only the storeroom can be entered.

## Milestone 2: Three-form prototype (next)

Needed from the owner first:

- [ ] A werewolf model for hybrid and full wolf, or a yes to stand-ins
- [ ] A decision on what transforming costs (bible, section 5)

Then:

- [ ] `hybrid.tres` and `wolf.tres` with their own speed, jump, size and clips
- [ ] Switching forms, with a selector on screen
- [ ] A placeholder attack for each form
- [ ] A sense for each form, starting with the wolf's scent trail
- [ ] A test area built for the wolf's speed: gaps, long runs, high ledges

## Later

Milestones 3 to 7 are in the bible. Nothing in them has been started.
