# Milestone 1: Movement prototype (approved 2026-12-30)

## Intent
Prove that walking around Ashford at night feels good before anything else is built. The bible's roadmap (section 12) sets the scope: one test map with third-person movement, camera, sprint, jump, dodge and interaction. The owner wants a game that grows one playable piece at a time.

## Goals
- **Place:** one block of Ashford at night. Wet asphalt, orange sodium streetlights, brick storefronts, fog. An alley with crates and ledges for testing movement.
- **Hunter:** the bearded male base character with stand-in jeans, jacket and boots. No name yet.
- **Movement:** walk, sprint, jump, a slide-style dodge, climbing low ledges. A follow camera that does not clip through walls.
- **Interaction:** a prompt appears near usable things: a door that opens, a payphone, a missing-person notice that hints at Hollow Creek.
- **Controls:** keyboard and mouse, or a controller. All bindings live in the Input Map, so they are easy to change.
- **Room for the werewolf:** speeds, jump and animations are data per form, so hybrid and full wolf slot in at Milestone 2.
- **Notes:** `GAME_BIBLE.md`, `TECHNICAL_ARCHITECTURE.md`, `TASKS.md`, `DECISIONS.md`, plus manual test steps.

## Non-goals
Combat, werewolf forms, driving, saving, sound, NPCs, a second map.

## Anti-goals
- Touching Sunnyvale Showdown, which shares this repository.
- Committing the Photoreal Sci-Fi pack. Its licence forbids redistributing the files and this repository is public.
- Props that read as science fiction.

## Constraints
- Godot 4.5, Forward+ renderer, PC. Everything lives in `bloodmoon/`.
- Asset packs used: Quaternius Downtown City, Universal Base Characters, Universal Animation Library 2, and plain props from Sci-Fi Essentials. All CC0.
- Library 2 has no run and no ordinary walk, so those clips are made here and must be replaceable by Library 1 without touching gameplay code.

## Approaches
1. **Milestone 1 now, stand-in walk and run (chosen).** Playable soonest. The stand-ins look rougher than captured animation.
2. **Wait for Animation Library 1.** Looks right from the start, but blocks on a download.
3. **Start with the werewolf.** More exciting, but the bible warns against building forms before one form works, and there is no werewolf model.

## Left to the builder
Exact tuning values, the building layout, the wording of the notice and the call. All names invented here are proposals, not canon, and are listed in `DECISIONS.md`.
