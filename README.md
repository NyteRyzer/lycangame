# BLOODMOON

**You were trained to kill monsters. Now you are becoming one.**

![The BLOODMOON main menu: a wolf crossing a hill in front of a full moon](bloodmoon/docs/images/menu.jpg)

November 2006. Three people have gone missing from Ashford County since August, each at a full moon. You hunt things like that for a living, and the last one scratched you.

BLOODMOON is a third-person supernatural action RPG for Windows, macOS and Linux. Drive the back roads, work cases, find out what your old employers have been keeping quiet, and decide what to be when the moon comes up.

## Download

**[Get the latest version from the Releases page](https://github.com/NyteRyzer/lycangame/releases)**. It is free, and there is nothing to install.

| Your computer | File to download | To start it |
| --- | --- | --- |
| **Windows** 10 or 11, 64-bit | `BLOODMOON-0.7-Windows.zip` | Unzip it and open `BLOODMOON.exe`. If Windows says it protected your PC, choose **More info**, then **Run anyway** |
| **macOS**, Apple silicon or Intel | `BLOODMOON-0.7-macOS.zip` | Unzip it and open `BLOODMOON`. macOS will refuse the first time. Go to **System Settings > Privacy & Security** and choose **Open Anyway** |
| **Linux**, 64-bit Intel or AMD | `BLOODMOON-0.7-Linux.tar.gz` | Unpack it and run `BLOODMOON.x86_64` |

Windows and macOS warn you because the game is not signed with a paid developer account.

You need a graphics card that supports Vulkan, Direct3D 12 or Metal. That covers most gaming PCs of the last eight years or so and any Mac with Apple silicon. The first time you start a new game, a loading bar can take a minute or two while your graphics card gets ready. If the game runs slowly, switch **Graphics** to low in the menu.

## The change

![The hunter doubles over in the street, his clothes tear, fur comes through, and the hybrid rears up in his place](bloodmoon/docs/images/change.gif)

You have three bodies, and each one plays differently.

| Human | Hybrid | Full wolf |
| --- | --- | --- |
| ![The hunter on a wet street in Ashford at night](bloodmoon/docs/images/ashford.jpg) | ![The hybrid standing in the road by the barricades](bloodmoon/docs/images/hybrid.jpg) | ![The full wolf running past the hardware store](bloodmoon/docs/images/wolf.jpg) |
| Talks, reads, drives, picks up a phone. Carries a flashlight, a camera and a revolver | Climbs what nothing else can, tears through boards, hears through walls | Outruns everything, clears wide gaps, and sees scent trails |

Changing costs you. Being hurt, or being seen as a beast, wears down your control. When it is gone, the beast takes over for a while.

## The cases

- **The Hollow Creek Murders.** Joanna Price left work on a Friday and was last seen on Hollow Creek Road. The sheriff thinks it is a man.
- **Dead Air.** Every night at 9:14 the local radio station loses its signal, and a young woman reads the weather for October 18, 1957.
- **The Lodger.** Nell Pruitt has three men in her house, and she thinks one of them isn't.

Look around, talk to people, photograph what you find, and name what you are hunting. You are allowed to be wrong. The main story runs through all of it, to one of three endings.

| | |
| --- | --- |
| ![The hybrid facing a watchman with an axe at the logging yard](bloodmoon/docs/images/fight.jpg) | ![Driving a forest road in the hunter's car](bloodmoon/docs/images/road.jpg) |
| ![The Pruitts in the farmhouse kitchen](bloodmoon/docs/images/farmhouse.jpg) | ![The full wolf following a red scent trail toward the mill](bloodmoon/docs/images/scent.jpg) |

## What is in it

- A short, complete game: about an hour and a half by our estimate, with three cases, a main story and three endings
- Two towns, a farm, a forest, a logging yard, a cave, and a weather station that has no weather
- A car with a radio, day and night, weather, and people who keep their own hours, run from beasts and tell others
- Twelve skills in three branches, and silver, salt, iron and wolfsbane to prepare with
- Keyboard and mouse or a controller, and saving that looks after itself

## Controls

| | Keyboard and mouse | Controller |
| --- | --- | --- |
| Move, look | W A S D, mouse | Left stick, right stick |
| Sprint, jump or climb, slide | Shift, Space, Ctrl or C (C on a Mac) | LB, A, B |
| Use, attack, sense | E, left mouse button, F | X, RT, Y |
| Human, hybrid, full wolf | 1, 2, 3 | D-pad left, up, right |
| Journal, pause | J, Esc | Back, Start |

If you are lost, press **J**. The first page says what to do next. The full list is in the [game's own README](bloodmoon/README.md#controls).

## Good to know

This is version 0.7, a playtest.

- People and beasts are stand-in models, and nobody speaks out loud. Scripts made all the sound and music.
- A rare fault in the game engine's sound can close the game. It saves by itself as you go, so **Continue** should bring you back close to where you were.
- It has been started on Windows, macOS and Linux test machines, but it has not been tried on many real ones. Controllers have not been tried by hand.

Found a problem? [Open an issue](https://github.com/NyteRyzer/lycangame/issues) and say what you were doing and which computer you have.

## For developers

The project is in [`bloodmoon/`](bloodmoon/), made with [Godot 4.5](https://godotengine.org). Its [README](bloodmoon/README.md) says how to open, test and build it. The models are by [Quaternius](https://quaternius.com) (CC0) or made for the game. See [credits and licences](bloodmoon/CREDITS.md).

This repository also holds **Sunnyvale Showdown**, a 2D browser fighting game. See [its page](SUNNYVALE_SHOWDOWN.md).
