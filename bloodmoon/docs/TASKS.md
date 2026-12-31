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

## Milestone 2: Three-form prototype (done, waiting for the owner to play it)

- [x] Stand-in hybrid and full wolf, with fur and their own animations
- [x] Switching with a selector or one button per form, paid for with Instinct
- [x] Attacks for each form, and crates and boards to break
- [x] A sense for each form
- [x] The Blackwood logging yard, and the trail between it and Ashford
- [x] Low graphics setting and frame rate in the pause menu; settings for exporting a Mac app
- [ ] Owner plays it and says how each form feels

### Known gaps

- **The werewolves are stand-ins** made by a script. The real ones replace the `model` in `hybrid.tres` and `wolf.tres`.
- **The Mac app has never been run on a Mac.** Its contents were played on Linux.
- **The change is quick and simple:** double over, steam and torn cloth, get up as something else. The bible's full transformation needs real models.
- Nothing fights back, and the hunter can't be hurt.
- Instinct's numbers are a first guess.

## Milestone 3 (next)

See the bible, section 12. Needed from the owner first:

- [ ] A yes, no or change on Instinct and on the story proposals in `DECISIONS.md`
- [ ] Werewolf models, or a yes to going on with stand-ins

## Later

Milestones 3 to 7 are in the bible. Nothing in them has been started.
