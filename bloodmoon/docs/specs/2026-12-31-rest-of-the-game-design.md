# The rest of the game: Milestones 4 to 7

The owner asked for every remaining milestone, then a full playthrough, then the macOS build. This is the design all four are built from. The bible leaves names, rules and endings open, so everything about the story here is a proposal and is listed as one in `DECISIONS.md`.

**Size.** One compact, complete game of about an hour and a half: a beginning, three cases, a main story and three endings. It is not the seamless county of the bible's long-term plan. Models of people and beasts stay stand-ins.

## The story

It is Thursday, November 2, 2006. The hunter came to Ashford after a werewolf, and it scratched them.

| Chapter | What happens | Ends when |
| --- | --- | --- |
| 1. The Hollow Creek Murders | Three people gone, each at a full moon. The sheriff wants a man; the claw marks say otherwise. The trail leads to the Blackwood mill, and the beast there is Joanna Price, scratched in September by the same wolf | The case is closed. The sheriff gives back the hunter's car, and the bridge to the county opens |
| 2. Ashford County | The Order knows. Its people patrol the roads. Wade Tully, who hunts alone, says the Order keeps what it knows about a cure in its station on North Ridge. Two more cases earn the way in | Both cases are closed, or the hunter breaks in early |
| 3. North Ridge | The station's files: a cure exists, and always has. It needs blood from the wolf that did the scratching, given at the full moon. The Order uses the infected as trackers and calls the change irreversible so that nobody asks. The wolf was theirs: Elias Mercer, the hunter's old partner, thought dead for two years | The hunter has the files |
| 4. The full moon | Mercer waits in the flume tunnels under the mill | An ending |

**Endings**, chosen after Mercer is beaten, each with a few lines that depend on Joanna, the town and the other cases:

- **Cured.** Take the blood. Human for good.
- **Both.** Leave it. Live with it, under control. Open only with enough control learned (2 Beast or Hybrid skills, or low exposure).
- **The pack.** Let Mercer up, and go with him.

## Rules for creatures

| Creature | Evidence | Weak to | How it is settled |
| --- | --- | --- | --- |
| Werewolf | Claw marks in fours, torn clothes left behind, full moons, wolfsbane trampled flat | Silver. Wolfsbane turns it human for a while | Kill it, or bring it down with wolfsbane and let it go |
| Ghost | Cold, stopped clocks, a voice on the radio, frost on glass | Iron and salt break it up for a while. Burying what it stays for ends it | Find her, and give her back or burn the letters |
| Shapeshifter | Shed skin, one person in two places, eyes that shine in a photograph | Silver | Photograph the suspects, and name the right one |

## Systems

**Everything the game remembers** is in one place, `Chronicle` (static, no autoload): flags, clues, items, skills, infection, control, humanity, standing, clock, where the hunter is. It turns into a dictionary with a version number, and saving writes that as JSON. A save is written to a second file first and then swapped in, so a crash can't destroy the old one. If the main file is broken, the last good one is used.

**Conditions** are short texts such as `flag:met_sheriff !clue:claw_marks case:hollow_creek=hunt night`. Dialogue choices, objectives, and things that are only sometimes in a map (`OnlyWhen`) all use the same ones.

**Cases** are resources in `data/cases/`: clues, which creatures each clue points to, objectives with conditions, and outcomes. The journal shows them. Once there are enough clues the player picks what they are hunting. A wrong answer is allowed and makes the hunt harder.

**Talk** is written in small text files in `data/talk/`, one per person, with choices, conditions and effects.

**Journal** (J, or the Back button), five pages: Case, Map, Creatures, Bag, Self. Making things and spending skill points happen on the last two.

**Tools.** Camera, revolver, trap, salt, wolfsbane, first aid, suppressant. Hold the right mouse button (LT) to aim the revolver or camera, click to fire. Q (D-pad down) uses the picked tool, R (right stick click) picks the next one. Only human hands can use them.

**Infection, control and humanity are separate.**

- *Infection* has the bible's three stages and moves only with the story.
- *Control* goes from 0 to 100. Being hurt, beast attacks and being seen wear it down; being human, resting and suppressants bring it back. At 0 the beast takes over: a human changes, and a beast cannot change back until control has recovered a little. Infection makes it wear faster.
- *Humanity* moves with choices and with what witnesses see.
- *Standing* is kept for Ashford, Hollow Creek, the Order and the pack.

**Skills**: Hunter, Hybrid and Beast, four each. Points come from cases, lore and discoveries.

**Day and night.** An hour of the game is a minute. Lamps, sky, fog, residents and creatures follow the clock. Rain and fog come and go; rain washes scent out faster, fog shortens sight. Sleeping passes time. The full moon is on November 5, and then every 29 and a half days, so nobody can be too late.

**The car** carries the hunter between places in the county, holds supplies, saves the game and has a radio.

**People** follow a day of places and hours, talk, run from beasts, and tell others.

**Sound** is made by a script (`tools/build_sounds.py`), so it has no licence to worry about: steps, blows, bones, howls, engine, weather, radio, and a small score.

## Maps

| Map | New or not | What is there |
| --- | --- | --- |
| Ashford block | Grows | Sheriff, Ruby's diner and the hotel room open, the car, the bridge road |
| Blackwood yard | Grows | Clues, the hunt for Joanna, the way into the tunnels |
| Ashford County | New, about 640 by 480 m | Hollow Creek: church, store, farm, houses. County road, radio station, forest with a cabin and a cave, North Ridge with the Order's station |
| Rooms | New | Hotel room, diner, farmhouse, radio booth, station |
| Flume tunnels | New | The last fight |

## How it is checked

Each system has tests written before it. Each map has the same checks as the first two: every way in and out works, nothing can be fallen out of, and people and enemies can walk where they need to. A `playthrough` test then plays the story from the first phone call to each ending, through the real maps and the real menus, saving and loading on the way.
