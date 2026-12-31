# Milestone 2: Three-form Prototype Implementation Plan

**Goal:** Switch between human, hybrid and full wolf, each with its own movement, attacks and sense, in Ashford and in a new logging yard.

**Architecture:** One `Player`. A form is a `FormConfig` with numbers, clips, attacks, a sense and what its hands can do. New states `change` and `attack` join the existing ones. Things that can be struck carry a `Hittable`, the way usable things carry an `Interactable`.

**Tech stack:** Godot 4.5, typed GDScript, Python for models.

**Spec:** `docs/specs/2026-12-31-milestone-2-three-forms-design.md`

## Global constraints
- Everything stays in `bloodmoon/`. No plugins, no autoloads. No file from the Photoreal Sci-Fi pack.
- Tests drive the hunter through `PlayerIntent`; states never read a device.
- A test exists for every rule the player can feel.

## Review focus
- Changing where the new body does not fit: under the scaffold, against a wall, in a doorway.
- Instinct running out in mid-air, mid-attack, or somewhere too low to stand.
- Pressing change while reading, on the phone, already changing, or paused.
- Every edge of both maps, in all three forms.
- Leaving the map or falling while changed.

## Tasks

### Task 1: Switching
**Files:** `scripts/forms/{form_config,instinct}.gd`, `scripts/player/states/change_state.gd`, `scripts/player/{player,player_intent,player_input}.gd`, `scripts/interaction/{interactable,interactor}.gd`, `scripts/ui/{hud,form_wheel}.gd`, `tests/test_forms.gd`

**Produces:** `Player.request_form(form) -> StringName` (empty when accepted, else why not), `Player.forms`, `Player.instinct`, signal `form_changed(form)`; `Interactable.needs` (`ANYONE`, `HANDS`, `HUMAN`) and `refusal(player) -> String`; intent `form` (index or -1).

- [ ] Tests: each form changes size and speed; costs are paid once; drains, restores, turns back at zero; refused when too tired; steps aside from a wall when changing; refused in a space too small; crawls when turned back somewhere low; ignored while busy; wolf refused at a phone, hybrid allowed at a door.

### Task 2: Models
**Files:** `tools/{beast,build_beasts}.py`, `assets/characters/{hybrid,wolf}/`, `assets/characters/fur.gdshader`, `scripts/forms/fur_coat.gd`, `data/forms/{hybrid,wolf}.tres`, `tests/test_beast_models.gd`

- [ ] Tests: every role has a clip in every form; feet stay on the ground through walk and touch it in a run; heights are 2.1 m and 1.15 m at the shoulder.

### Task 3: Attacks
**Files:** `scripts/combat/{attack_config,hittable,breakable}.gd`, `scripts/player/states/attack_state.gd`, `scenes/world/breakable_*.tscn`, `tests/test_attacks.gd`

- [ ] Tests: a hit lands in front and not behind; once per swing; combo follows a second press; crate breaks after enough blows; boards ignore punches and give way to claws; pounce covers its distance.

### Task 4: Senses
**Files:** `scripts/senses/{flashlight,hearing,scent_vision,noise_source,scent_trail}.gd`, shaders, `tests/test_senses.gd`

- [ ] Tests: each form has its own; turns off when changing; hearing shows only what is in range; scent hidden without the wolf.

### Task 5: Blackwood
**Files:** `scenes/locations/blackwood_yard.tscn`, `scripts/world/{travel,map_exit}.gd`, `tests/test_blackwood_yard.gd`, `tests/test_ashford_block.gd`

- [ ] Tests: there and back, keeping form and Instinct; wolf clears the ravine and hybrid cannot; hybrid climbs to the loft and human and wolf cannot; memo needs human hands; no way out of either map in any form; whole route by scripted play.

### Task 6: Notes and handover
- [ ] README, TASKS, DECISIONS, TECHNICAL_ARCHITECTURE, CREDITS. Fresh clone: import, tests, run. Nothing outside `bloodmoon/`. Push.
