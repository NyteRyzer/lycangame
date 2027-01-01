# Technical architecture

Godot 4.5, Forward+ renderer, Jolt physics, statically typed GDScript, no plugins, no autoloads.

## Where things are

| Folder | What is in it |
| --- | --- |
| `scenes/locations/` | Maps. The game starts in `scenes/ui/main_menu.tscn`, and a new game in `ashford_block.tscn` |
| `scenes/world/` | Props with collision, ready to drag into any map |
| `scenes/interactables/` | Door, payphone, flip phone, notice board |
| `scenes/senses/`, `scenes/effects/` | What each sense adds; the burst of steam and cloth |
| `scenes/player/`, `scenes/ui/` | The hunter; everything drawn on screen |
| `scripts/` | Code, in folders that match the bible's plan |
| `data/` | Forms, creatures, cases, talk, items, skills, places, radio, endings, what each map sounds like. No code needed to change them |
| `assets/materials/` | Shared materials. Change `brick.tres` and every brick wall changes |
| `tools/` | Python scripts that made the models. Only needed to remake them |
| `tests/` | Automatic tests |

## The hunter

```
Player (player.gd)          what every state shares: moving, curbs, standing up, returning after a fall
  Input (player_input.gd)       turns keys and sticks into a PlayerIntent
  Animator                      plays clips by role ("walk"), not by file name
  LedgeDetector                 finds something ahead that can be climbed
  Interactor                    finds the one thing the Use button would use
  CameraRig                     follow camera; owns the direction of view
```

Each physics step the player asks `Input` for an intent and hands it to the current state. The states are in `scripts/player/states/`: `ground`, `air`, `slide`, `climb`, `change`, `attack`, `aim`, `drive`, `guard`, `pound`, `grab`, `stake`, `hurt`, `down` and `busy`. A state never reads the keyboard, so tests can play by supplying their own intents.

`busy` is for anything that takes over the hunter. Call `begin_busy(role, face_toward)`, and later `end_busy()`. The press that ends an activity is ignored for a moment so it can't start another.

### Forms

`FormConfig` (`scripts/forms/form_config.gd`) holds the model, body size, speeds, jump height, climbing range and a table from role to clip name. The three are in `data/forms/`, and `player.tscn` lists them: human, hybrid, wolf.

- `Player.want_form(form)` asks to change, and keeps asking for a moment. This is what the buttons do.
- `Player.request_form(form)` changes now, or says why not: `busy`, `tired` or `cramped`. `FormFit` looks for room and may shift the body up to 0.6 m.
- `Player.apply_form(form)` swaps the body at once with no show, for maps and tests.

`Instinct` holds the amount. Costs and drain are in each form's file.

**To add a form:** duplicate `human.tres`, set its model, numbers and clips, and add it to `forms` in `player.tscn`. A test checks that every role has a clip.

**To replace the stand-in walk:** import a model with the new clips and change the names in `human.tres`. Then set `walk_clip_speed` and `sprint_clip_speed` to how fast each clip covers ground, so feet don't slide.

## Attacks and breakable things

Each form lists its blows as `AttackConfig`: clip, timing, reach, power. A blow finds `Hittable` areas in front of the hunter and emits `struck(blow)` on each. `Breakable` answers by rattling, shedding pieces or bursting. Its `toughness` is the power below which a blow does nothing: 2.0 on the boards, which only claws reach.

## Senses

A `Sense` scene is added to the player with each form. Maps supply what it finds:

- `NoiseSource`: a marker that makes a sound. Set how far it carries and how often.
- `ScentTrail`: draw its curve the way the person walked.

## Going between maps

`MapExit` names the next map and an arrival: a Marker3D in the `arrivals` group there. `Travel` carries the form and Instinct across.

## Usable things

Put an `Interactable` (an Area3D with a shape) in a scene, set its prompt, reach and `needs` (anyone, hands or human hands), and connect `used`. `door.gd` is the shortest example. `Hud.of(node)` finds the screen: `show_lines()` for speech, `show_document()` for a page, then `await hud.closed`.

Conversations are `Conversation` resources in `data/dialogue/`.

Longer talks with choices are text files in `data/talk/`, one per person. `talk.gd` explains how they are written.

## The story

`Chronicle` (`scripts/save/chronicle.gd`) is everything the game remembers: flags, clues, cases, items, skills, infection, control, humanity, standing, the clock, where the hunter and the car are. It is static, so any script can read it, and it turns into one dictionary that `SaveFile` writes as JSON.

Two small languages connect it to the rest. Both are explained at the top of their files:

- `Conditions.met("night clue:tape !case:dead_air=closed")` asks about it. Talk choices, goals, `OnlyWhen` nodes in maps, radio pieces and exits all use it.
- `Effects.apply("clue:tape item:salt+2 humanity+5")` changes it.

`data/cases/*.txt` are the cases: clues, what each points to, goals in order, and what naming each creature leads to. `CaseFile` reads them and the journal shows them. A test checks that everything asked about anywhere can come true somewhere.

## Enemies

`Enemy` is a body, `EnemyMind` decides, `Awareness` sees and hears. `CreatureConfig` files in `data/creatures/` hold everything that differs between them. `Encounter` puts one in a map when a condition holds, never in view.

- **Guard, grab, slam and howl** are the states `guard`, `grab` and `pound`. What a form can do is in its `FormConfig`, under "Close fighting"; what can be taken hold of is `held_below` in the creature's file.
- **A blow has a kind** (`silver`, `iron`, `hex` and so on). A creature's `ended_by` says which kinds it can't get up from.
- **Wards.** While a `Breakable` in the group `wards` is whole, nothing hurts a creature marked `warded`.
- **Ways out of a fight** are on the `Encounter`: `settles`, `drops_when`, `gives_up_after` and `brings`.

## What changes from night to night

- `Roadside` picks what is on the county roads, from the number of the night. `Conditions.met("road:driver")` asks.
- `Weather` can storm, and `Lightning` lights the sky and sends the thunder after it.
- `Bounties` reads `data/bounties.txt` and `Papers` reads `data/papers.txt`.
- `Goods` says how much of a thing can be carried. The rest goes in `Chronicle.trunk`.

## Sound

`Sounds` plays a file from `assets/sounds/` by name and picks among its takes (`step_wood_1`, `step_wood_2`). `Sounds.at()` is a spot in the world, `from()` follows something, `here()` is everywhere.

| | |
| --- | --- |
| `PlayerSounds`, `EnemySounds`, `CarSounds` | Listen to signals and play what fits. Nothing else knows about sound |
| `Soundscape` | Reads `data/soundscapes.txt`: each map's air, echo and ground, and which music fits |
| `Score` | The music, faded from one piece to another across maps |
| `Radio` | Songs, then a piece from `data/radio.txt` whose condition holds |

The buses are World (Effects, Ambience and Screen go into it) and Music. `Volume` keeps the player's choice.

## Collision layers

| Layer | Used by |
| --- | --- |
| 1 World | Ground, walls, props. The camera and the hunter are stopped by it |
| 2 Player | The hunter. Doors look here before they move |
| 3 Interactable | Usable things |
| 4 Hittable | What blows can land on |
| 5 Creature | Enemies and residents |

## The night

The first DirectionalLight3D is the moon: `night_sky.gdshader` draws the disc where that light comes from. `wet_ground.gdshader` makes the puddles; `water` in `asphalt.tres` sets how much of the road they cover. Lamps stop casting shadows beyond 26 m and go out beyond 62 m to save drawing.

## Remaking the models

Python 3 with NumPy and Pillow, and the Quaternius packs unzipped:

| Script | Makes |
| --- | --- |
| `build_hunter.py` | The hunter: clothes, retargeted clips, idle, walk and sprint |
| `build_beasts.py`, `sculpt.py` | The hybrid and the wolf. Also needs scikit-image and fast-simplification |
| `import_environment.py` | City pieces. Add a name to `PIECES` for another one |
| `build_sounds.py`, `score.py` | Every sound, and the music. Also need SciPy and ffmpeg |
| `build_props.py` | Street furniture, the diner's interior, the logging yard, printed pages |

## Tests

`tests/run_tests.gd` runs every `test_*.gd` and fails a test on any engine or script error as well as on a failed check. `test_ashford_block.gd` plays the real map: it walks the route, climbs to the roof, uses everything, and runs at every edge from 18 starting points in each form. `test_blackwood_yard.gd` does the same and proves which form can get where.

`test_playthrough.gd` plays the story through the real maps and menus. `tests/helpers/bot.gd` walks, talks, fights and drives by pressing the same buttons a person does, and never moves the hunter itself.

Now and then a test ends in "signal 11" with no result. Run it again. That is a fault in Godot's sound thread (4.5 and 4.5.2), not in the game: it can read a sound's settings after they were thrown away. It takes a pause of about 10 milliseconds in that thread at exactly the wrong moment. At test speed on a busy machine that happens about once in a hundred runs. At 60 frames a second, 33 minutes with 36 sounds going at once did not bring it on. `run/max_fps` keeps a covered-up window from running at test speed. Look at this again when moving to a newer Godot.

`tests/soak/` is for a machine with a screen: `tour.gd` goes through every map, `random_play.gd` presses everything, `on_a_mac.sh` opens the finished app.
