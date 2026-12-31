# BLOODMOON

An open-world supernatural action RPG set in a backroad American county in 2006. This is **Milestone 1: the movement prototype**. You walk, sprint, jump, slide and climb around one block of Ashford at night.

![The start of the game: a wet street in Ashford at night, with the moon over the far end](docs/images/ashford.jpg)

## Open it

1. Install [Godot 4.5](https://godotengine.org/download/archive/4.5-stable/), the standard version.
2. In Godot's project list choose **Import** and pick `bloodmoon/project.godot`.
3. The first opening takes a minute or so while Godot prepares the models. Then press **F5** to play.

It needs a graphics card that supports Vulkan or Direct3D 12, which covers most gaming PCs of the last eight years or so.

## Controls

| | Keyboard and mouse | Controller |
| --- | --- | --- |
| Move | W A S D or arrow keys | Left stick |
| Look | Mouse | Right stick |
| Sprint | Hold Shift | Hold LB |
| Jump, or climb what is in front of you | Space | A |
| Slide | Ctrl or C | B |
| Use | E | X |
| Pause | Esc | Start |

To change them: **Project > Project Settings > Input Map**. On-screen prompts follow whatever you set.

## Try this

| Do this | You should see |
| --- | --- |
| Press F5 | The hunter on a wet street, the moon at the far end, control hints at the lower left for a few seconds |
| Walk, then hold Shift | A walk, then a run. The view widens a little while running |
| Run across a curb | No bump or snag |
| Turn the camera until a wall is behind you | It moves in closer and does not go through the wall |
| Find the notice board to the right of the diner and press E | The missing-person notice fills the screen. E, Space, Ctrl or Esc puts it back |
| Use the payphone across the street | A short call, one line per press. The hunter holds the handset |
| Go down the alley left of the diner. Face the crates and press Space, twice | Up on the lower crate, then the tall one |
| Farther in, run at the painters' platform and press Ctrl | You slide under it. Press nothing and you stay low until there is room to stand |
| Climb the loading dock at the end, then the crate on its left, then the roof | A view back along the alley |
| Open the door on the right side of the alley. Close it while standing in the way | It opens away from you, and waits instead of pushing you |
| Try to leave past the barricades | You can't. The street is closed at both ends |
| Press Esc | The game pauses. Resume or quit |
| Plug in a controller and press anything | Prompts switch to controller buttons |

## Automatic tests

They play the game without a window and take about 20 seconds. On Windows, run this in the `bloodmoon` folder with your own path to Godot:

```bash
Godot_v4.5-stable_win64_console.exe --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd
```

Add `-- test_movement.gd` at the end to run one file.

## More

- [Game bible](docs/GAME_BIBLE.md)
- [What is done and what is next](docs/TASKS.md)
- [Decisions, and proposals waiting for a yes or no](docs/DECISIONS.md)
- [How the project is put together](docs/TECHNICAL_ARCHITECTURE.md)
- [Credits and licences](CREDITS.md)
