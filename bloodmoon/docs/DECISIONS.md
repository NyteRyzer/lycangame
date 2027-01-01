# Decisions

## Settled by the owner

| Date | Decision |
| --- | --- |
| 2026-12-30 | Build Milestone 1 now with stand-in animations, rather than wait for more assets |
| 2026-12-30 | Third-person camera; PC; Godot 4.5; everything in `bloodmoon/`, separate from the other game in this repository |
| 2026-12-31 | Build Milestone 2 with a stand-in werewolf |
| 2026-12-31 | Make a macOS build for playtesting |
| 2026-12-31 | A main menu, and a better transformation |
| 2026-12-31 | Finish every milestone, then play the whole game for bugs, then make the macOS build |
| 2027-01-01 | Finish the rest of the game: everything in the bible that version 0.7 did not have |

## Proposals, not canon

The prototype needed names, words and rules in places the bible leaves open. Each is easy to change.

| Proposal | Where |
| --- | --- |
| Joanna Price, 29, missing since Friday, October 6, 2006, last seen on Hollow Creek Road | `tools/build_props.py`, `missing_person` |
| Two people vanished before her, each on a full moon | The handwriting on the notice; the newspaper box |
| It is now November 2, 2006, three nights before the full moon (a real one, on November 5) | The storeroom calendar, the moon in the sky, the call |
| The call: a number that worked for eleven years is disconnected, then a voice says "We know what scratched you" | `data/dialogue/payphone_breathing.tres` |
| The road to Hollow Creek is closed because the bridge is out | The barricade at the east end |
| Ruby's Diner, Kessler Hardware, Five Star Video, Ashford Savings & Loan, Miller Tire & Auto, Hotel Ashford | `ashford_block.tscn` |
| Ruby closes at dark "until further notice" | The diner door |
| **Instinct** pays for changing form: 20 for hybrid, 25 for wolf, free to turn back. It drains slowly while changed (about 2 minutes 15 seconds from a fresh hybrid, 1 minute 15 as a wolf), returns while human, and each blow landed gives 6 | `data/forms/*.tres`, `scripts/forms/instinct.gd` |
| Hybrids can open doors but not use phones or read notices. Wolves can do neither | `hands` in `data/forms/*.tres` |
| Joanna went to the Blackwood mill on the night she vanished, and left a memo at 11:52 p.m. saying she is what people should be careful of | `data/dialogue/joanna_memo.tres` |
| Her red jacket is at the trailhead, torn | `blackwood_yard.tscn` |
| Joanna is the beast at the mill, scratched in September. She can be killed, handed to the Order, or brought back with wolfsbane and let go | `data/talk/joanna.txt` |
| The Order has always known that the change can be undone, and uses the infected as trackers | `data/talk/files_done.txt`, the station |
| The cure: blood of the wolf that did the scratching, alive, under a full moon | `data/talk/wade.txt` |
| That wolf is Elias Mercer, the hunter's old partner, thought dead for two years | `data/talk/mercer.txt` |
| Five endings: cured, living with it, going with Mercer, leading the pack in his place, or signing the wolf and one's own name away | `data/endings.txt` |
| Conrad Ash has run the night shift at the ice house since 1911 on cattle blood, and turned Gus Pike out of pity. He can be left to go on | `data/talk/ash.txt` |
| A vampire gets up again unless it is staked with hawthorn, and what it made doesn't outlast it | `data/cases/night_shift.txt` |
| Edith Crane, retired teacher, tied every door in Hollow Creek shut against the wolf, and the sleepers are what it costs | `data/talk/edith.txt` |
| A witch can't be hurt while her bottles hang. Her hexes wear down control more than health | `data/creatures/edith.tres`, `affliction.gd` |
| A demon called Orrin Sallow lends money against names, and wears the manager of the Savings & Loan. Called by its name it has to get out of him | `data/talk/vane.txt` |
| Marian Stroud runs the Order. She hides the cure because in 1987 a rumor of one made sixty people stop coming in, and forty-one others died | `data/papers.txt`, `data/talk/stroud.txt` |
| A blow from behind, unseen, counts four times | `data/forms/` |
| Wade Tully, a hunter who left the Order; Sheriff Dale Haskins; Marcy Bell at WHCR 88.7; Nell, Carl and Tom Pruitt; Leonard Voss; Ada Marsh, who died on October 18, 1957 | `data/talk/` |
| The lodger: a shapeshifter that took Carl Pruitt's place for a month and did the dishes | `data/cases/lodger.txt` |
| Infection moves on when the first case is closed, and again when Wade explains the cure. Each stage has a dream | `data/talk/bed.txt` |
| What each creature is weak to, and that a wrong verdict is allowed | `data/cases/`, `data/creatures/` |
| Homes and shops can only be entered with human hands | `needs` on their doors |
| Everything said on the radio | `data/radio.txt` |
| Blackwood Timber & Mill Co.: "Active logging area. No entry after sunset" | The yard's sign |

## Technical

| Decision | Why | If it turns out wrong |
| --- | --- | --- |
| Speeds, sizes and clips are data per form (`FormConfig`), with one player controller | The bible asks for it, and Milestone 2 needs it | Forms that move very differently can add their own states |
| The hunter collides as a cylinder and steps over curbs in code | A capsule slides off ledges and rides up curbs | Swap the shape in `player.tscn` |
| Walking speed is 2.2 m/s | Faster than that and the stand-in walk's feet slide on the ground | Change `walk_speed` in `human.tres` once there is a better walk |
| Sprint is held, on Shift or LB | Leaves the stick click free, and is easier to hold than clicking the stick | Input Map |
| Interaction finds one best target by distance, facing and line of sight | Two usable things side by side must not fight over the button | Tune `interactor.gd` |
| Doors wait for a body to move instead of pushing | Physics doors trap or launch people | `door.gd` |
| Every wall and fence has tall invisible collision | Jumping and grabbing reaches nearly 3 m, higher than a fence | Lower them as neighbouring areas are built |
| Maps are edited in Godot. The scripts that first laid them out were not kept | Two sources for one map drift apart | |
| What a form can reach decides where it can go. No door checks "is this the wolf" except things that need hands | Rules like that feel like locks | Distances are in `test_blackwood_yard.gd`: change a jump and it says what broke |
| Beasts are sculpted in code with shells of fur | Free of licences, and matches the hunter | Swap the model in the form's file |
| The wolf collides as an upright cylinder like the others, and its model shifts and tilts to stay out of walls | A long body snags on everything | `nose` and `rump` in `wolf.tres` |
| The world is drawn at most 1080 lines high and scaled up | Retina and 4K screens cost far more for little gain | `scripts/ui/graphics.gd` |
| On a Mac the game fills the screen, and prompts name C instead of Ctrl for sliding | Ctrl is part of Mac shortcuts and turns a click into a right click | Project Settings, `input_prompt.gd` |
| Everything the game remembers is in `Chronicle`, and everything that depends on it is a short condition in a text file | One place to save, and the story can be changed without code | |
| Beaten enemies are back when a map is entered again, except the ones the story counts | Keeps the county dangerous, and saves small | `Encounter` conditions |
| Nobody dies of losing. The hunter comes round where they came in | An hour-and-a-half game should not take progress away | `Travel.again` |
| Residents step out of the way when walked into | In small rooms they could shut the hunter in | `resident.gd` |
| Sound and music are made by scripts | No licences to worry about, and the bible warns about them | Put a recording with the same name in `assets/sounds/` |
| No screen-space reflections. Materials are drawn once behind the loading screen | On a Mac, compiling shaders in the middle of play freezes the game | `warm_up.gd` |
| Thick fog only where the graphics card can do it | On cards without image atomics it takes the whole Mac app down | `Graphics.thick_fog` |
| The Photoreal Sci-Fi sample stays out of the repository | Its licence forbids passing the files on | |

## Still open

From the bible: the final title, who the protagonist is, and a yes, no or change on each proposal above.
