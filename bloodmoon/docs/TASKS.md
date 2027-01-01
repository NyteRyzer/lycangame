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

- **Frame rate on a real graphics card is unmeasured.** It was built and checked without one. A small virtual Mac drew the first street at about 50 frames a second. If it runs slowly, try Low graphics, which turns off thick fog among other things.
- **A real controller has not been tried.** The buttons are bound and tested in code only.
- **Idle, walk and sprint are stand-ins** made by a script. Replace them with [Universal Animation Library 1](https://quaternius.com/packs/universalanimationlibrary.html) (free).
- **The clothes are stand-ins** grown from the body mesh.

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
- **The Mac and Windows versions have only been run on GitHub's machines**, from the menu into the first street. See `.github/workflows/bloodmoon-mac.yml` and `bloodmoon-windows.yml`.
- Instinct's numbers are a first guess.

## Milestone 3: Combat prototype (done)

- [x] Health, hit reactions, being beaten and getting up again
- [x] A human hostile (the watchman) and an enemy werewolf, who notice, search, circle, strike and give up
- [x] A longer transformation: the body wrenches out of shape a part at a time, clothes tear, fur comes through

## Milestone 4: Investigation case (done)

- [x] The Hollow Creek Murders, with evidence, photographs, a journal, research, a verdict and a last encounter that can end three ways

## Milestone 5: Small open-world slice (done)

- [x] Ashford County, about 640 by 480 m: Hollow Creek, a farm, a radio station, forest, a cave and North Ridge
- [x] A car, day and night, weather, and residents with timetables who run from beasts and tell others

## Milestone 6: Progression and persistence (done)

- [x] Bag, tools, recipes, and twelve skills in three branches
- [x] Infection in three stages, control, humanity, and standing with four groups
- [x] Saving and carrying on, with a spare copy in case a save is damaged

## Milestone 7: Content expansion (done as one compact game)

- [x] Two more cases (Dead Air, The Lodger), the main story and three endings
- [x] Ghost, shapeshifter and Order patrols
- [x] Sound, music, and a car radio that keeps up with the story
- [ ] Owner plays it through

## Version 1.0: the rest of the bible (done)

- [x] Three cases with new creatures: The Night Shift, The Long Sleep, Easy Terms. Each has a way that isn't a fight
- [x] Mill Row, the ice house, the root cellar under the old school, and the Savings & Loan
- [x] Marian Stroud, who runs the Order, and two more endings: leading the pack, and signing it all away
- [x] Guard, grab, slam and howl; shotgun, hatchet, stakes; a blow from behind
- [x] The car's trunk, a room to improve, things to build that last, and twelve papers
- [x] Storms, things on the road at night, and the sheriff's list

### Known gaps

- **Models of people and beasts are stand-ins**, and so are the idle, walk and sprint.
- **Nobody has listened to the sound.** It was made and measured by scripts: levels, tuning and loops. How it feels is for ears to say.
- **Nobody speaks.** Every line is written out; the radio murmurs under its text.
- **Frame rate on a real Mac is unmeasured.** Low graphics is there if it is needed.
- The county is one compact map, not the seamless county of the bible's long-term plan.
