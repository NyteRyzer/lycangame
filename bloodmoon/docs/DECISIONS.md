# Decisions

## Settled by the owner

| Date | Decision |
| --- | --- |
| 2026-12-30 | Build Milestone 1 now with stand-in animations, rather than wait for more assets |
| 2026-12-30 | Third-person camera; PC; Godot 4.5; everything in `bloodmoon/`, separate from the other game in this repository |

## Proposals, not canon

Milestone 1 needed names and words in places the bible leaves open. Each is easy to change.

| Proposal | Where |
| --- | --- |
| Joanna Price, 29, missing since Friday, October 6, 2006, last seen on Hollow Creek Road | `tools/build_props.py`, `missing_person` |
| Two people vanished before her, each on a full moon | The handwriting on the notice; the newspaper box |
| It is now November 2, 2006, three nights before the full moon (a real one, on November 5) | The storeroom calendar, the moon in the sky, the call |
| The call: a number that worked for eleven years is disconnected, then a voice says "We know what scratched you" | `data/dialogue/payphone_breathing.tres` |
| The road to Hollow Creek is closed because the bridge is out | The barricade at the east end |
| Ruby's Diner, Kessler Hardware, Five Star Video, Ashford Savings & Loan, Miller Tire & Auto, Hotel Ashford | `ashford_block.tscn` |
| Ruby closes at dark "until further notice" | The diner door |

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
| `ashford_block.tscn` is edited in Godot. The script that first laid it out was not kept | Two sources for one map drift apart | |
| The Photoreal Sci-Fi sample stays out of the repository | Its licence forbids passing the files on | |

## Still open

From the bible: final title, protagonist, what the Order wants, werewolf rules, what transforming costs, which buttons change form, the endings.
