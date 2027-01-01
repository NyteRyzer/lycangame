# BLOODMOON

An open-world supernatural action RPG set in a backroad American county in 2006. You are a monster hunter, and something has scratched you. You play as a human, a hybrid and a full wolf: solve cases, find out what the Order you worked for has been keeping quiet, and decide what to be.

It is a complete game: six cases, a main story and five endings, two to three hours by our estimate. The people and the beasts are stand-in models, and all the sound and music is made by a script.

![The start of the game: a wet street in Ashford at night, with the moon over the far end](docs/images/ashford.jpg)

![The full wolf following a scent trail toward the mill](docs/images/scent.jpg)

## Open it

1. Install [Godot 4.5](https://godotengine.org/download/archive/4.5-stable/), the standard version.
2. In Godot's project list choose **Import** and pick `bloodmoon/project.godot`.
3. The first opening takes a minute or so while Godot prepares the models. Then press **F5** to play, and choose **New game**. The first time, the game gets your graphics card ready behind a black screen with a bar. That can take a minute or more the first time.

It needs a graphics card that supports Vulkan, Direct3D 12 or Metal, which covers most gaming PCs of the last eight years or so and any Mac with Apple silicon. If it runs slowly, press Esc and switch **Graphics** to low. The same menu shows the frame rate.

## Controls

| | Keyboard and mouse | Controller |
| --- | --- | --- |
| Move | W A S D or arrow keys | Left stick |
| Look | Mouse | Right stick |
| Sprint | Hold Shift | Hold LB |
| Jump, or climb what is in front of you | Space | A |
| Slide | Ctrl or C (C on a Mac) | B |
| Use | E | X |
| Attack | Left mouse button | RT |
| Sense: flashlight, listen or smell | F | Y |
| Choose a form | Hold Tab, point, let go | Hold RB, right stick, let go |
| Human, hybrid, full wolf | 1, 2, 3 | D-pad left, up, right |
| Human: aim. Beast: guard | Hold the right mouse button | Hold LT |
| Human: use the tool at the lower right. Hybrid: slam. Wolf: howl | Q | D-pad down |
| Human: next tool. Beast: grab | R | Right stick click |
| Journal: cases, map, creatures, bag, skills | J | Back |
| Pause, sound, music, graphics | Esc | Start |

At the wheel: the movement keys drive, Ctrl or C (B) is the handbrake, F (Y) switches the radio, E (X) gets out.

To change them: **Project > Project Settings > Input Map**. On-screen prompts follow whatever you set.

## The three forms

| | Human | Hybrid | Full wolf |
| --- | --- | --- | --- |
| Good at | Doors, phones, notices, low gaps | Climbing, tearing through boards | Speed, long leaps |
| Can't | Break boards | Use phones or notices | Use anything that needs hands |
| Sense | Flashlight | Hears through walls | Sees scent trails |
| Attack | Punches, hatchet, revolver, shotgun | Claws, slam, grab and throw | Bite, swipe, pounce, grab and shake |
| Defend | Get out of the way | Guard | Guard |

Changing costs **Instinct**, the three claw marks at the lower right. Staying changed uses it slowly, being human brings it back, and so does landing a blow. When it runs out you turn human again.

**Control** is separate. Being hurt, fighting as a beast and being seen as one wear it down. When it is gone the beast takes over for a while. Rest, staying human and suppressants bring it back.

## How to play it through

- **If you are lost, press J.** The first page says what to do next, and the map page shows where.
- A case needs evidence. Look, talk, and photograph things. With enough of it the journal lets you decide what you are hunting. You are allowed to be wrong.
- Then prepare. Silver for werewolves and shapeshifters, salt and iron for ghosts, hawthorn for vampires, iron for witches, salt for demons, wolfsbane if you would rather not kill. Most things can also be talked to. The bag page is where things are made, and Self is where skills are learned.
- Some things happen only at night. Beds let time pass. The full moon is on Sunday, November 5, and comes round again.
- The game saves by itself: when you arrive somewhere, sleep, get out of the car, learn something from somebody, or leave. In the middle of a fight it does not. **Continue** in the main menu goes back there.
- A blow from behind, unseen, counts four times. Something strong has to be worn down or off balance before you can grab it.
- What you can't carry goes in the trunk of the car. Room 6 at the hotel can be made better at its workbench.
- The sheriff's list hangs outside his office once the first case is closed.
- People run from beasts, and tell others. Turn human before you knock.

## Try this in Blackwood

From the start, go to the barricades behind you and take the trail beside the sign.

| Do this | You should see |
| --- | --- |
| Press 3, then F | You drop to all fours, and a red scent trail leads from the torn jacket into the yard |
| Follow it to the broken bridge. Run at the gap, then jump or click to pounce | You clear it. As a human or a hybrid you fall short, and a ramp to the right brings you back up |
| At the mill, press 2, then F | Rings mark a sound inside, upstairs, through the wall |
| Face the open loft and press Space | The hybrid pulls itself up. Nothing else can |
| Claw the boards across the office door | They splinter and give way. Punches only rattle them |
| Try the phone on the desk, then press 1 and try again | It needs human hands. As a human you hear what Joanna left |
| Change under something low, or with no Instinct | A short message says why not |

## Try this in Ashford

| Do this | You should see |
| --- | --- |
| Start a new game | The hunter on a wet street, the moon at the far end, control hints at the lower left for a few seconds |
| Walk, then hold Shift | A walk, then a run. The view widens a little while running |
| Run across a curb | No bump or snag |
| Turn the camera until a wall is behind you | It moves in closer and does not go through the wall |
| Find the notice board to the right of the diner and press E | The missing-person notice fills the screen. E, Space, Ctrl or Esc puts it back |
| Use the payphone across the street | A short call, one line per press. The hunter holds the handset |
| Go down the alley left of the diner. Face the crates and press Space, twice | Up on the lower crate, then the tall one |
| Farther in, run at the painters' platform and press Ctrl | You slide under it. Press nothing and you stay low until there is room to stand |
| Climb the loading dock at the end, then the crate on its left, then the roof | A view back along the alley |
| Open the door on the right side of the alley. Close it while standing in the way | It opens away from you, and waits instead of pushing you |
| Try to leave past the barricades | You can't, until the first case is closed and the bridge is mended |
| Press Esc | The game pauses. Resume or quit |
| Plug in a controller and press anything | Prompts switch to controller buttons |

## Automatic tests

They play the game without a window and take about ten minutes, because one file plays the whole story from the menu to each ending. On Windows, run this in the `bloodmoon` folder with your own path to Godot:

```bash
Godot_v4.5-stable_win64_console.exe --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd
```

Add `-- test_movement.gd` at the end to run one file.

## Make the downloads

In Godot: **Editor > Manage Export Templates > Download**, then **Project > Export**, pick Windows, Linux or macOS, and **Export Project**. The settings are already in `export_presets.cfg`. Every copy that is passed on needs the licences with it:

```bash
godot --headless --path . -s res://tools/write_licences.gd -- /somewhere/Licences.txt
```

None of them is signed with a developer account, so Windows and macOS warn whoever opens one. The [front page](../README.md#download) says what to do then. The notes for each version are in `docs/releases/`.

## More

- [Game bible](docs/GAME_BIBLE.md)
- [What is done and what is next](docs/TASKS.md)
- [Decisions, and proposals waiting for a yes or no](docs/DECISIONS.md)
- [How the project is put together](docs/TECHNICAL_ARCHITECTURE.md)
- [Credits and licences](CREDITS.md)
