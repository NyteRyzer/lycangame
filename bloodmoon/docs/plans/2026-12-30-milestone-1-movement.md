# Milestone 1: Movement Prototype Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A playable night block of Ashford where a clothed hunter can walk, sprint, jump, slide, climb and use three objects.

**Architecture:** One `CharacterBody3D` player runs small state objects. All tuning sits in a `FormConfig` resource, so another form is another resource plus a model. Input is polled into a `PlayerIntent`, which lets tests drive the player exactly as a person would. The character is built once by a Python tool into a single GLB; the map is an ordinary `.tscn`.

**Tech Stack:** Godot 4.5 (GDScript, Jolt, Forward+), Python 3 with NumPy and Pillow for asset building.

**Spec:** `bloodmoon/docs/specs/2026-12-30-milestone-1-movement-design.md`

## Global Constraints
- Everything goes in `bloodmoon/`. No file outside it changes.
- Godot 4.5. Statically typed GDScript. No plugins or autoloads.
- Only CC0 packs and OFL fonts are committed. Nothing from the Photoreal Sci-Fi pack.
- No device-specific input in gameplay code: actions only.
- Tests: `godot --headless --path bloodmoon -s res://tests/run_tests.gd`, exit code 0 when all pass.

## Review Focus
1. Curbs are 15 cm high: walking or sprinting off and onto the sidewalk must not snag. (Task 2)
2. A slide that ends under something low: the hunter stays low and can crawl out, never pops through or sticks. (Task 2)
3. Closing a door while standing in it: the door waits instead of trapping or launching the player. (Task 4)
4. Pressing jump, dodge or interact while reading or on the phone: nothing fires, and control always comes back. (Task 4)
5. Leaving the map or falling through it: the player returns to the last safe spot. (Task 2)

---

### Task 1: Project and hunter model
**Files:** Create `project.godot`, `.gitignore`, `tests/run_tests.gd`, `tests/test_case.gd`, `tests/test_hunter_model.gd`, `tools/build_hunter.py`, `tools/gltf_io.py`, `assets/characters/hunter/hunter.glb`

**Interfaces (produces):**
- `hunter.glb`: `Skeleton3D` with the 65 pack bones, meshes for body, hair, shirt, jacket, jeans and boots, and an `AnimationPlayer` with clips `Idle, Walk, Sprint, Jump_Start, Jump_Air, Jump_Land, Slide_Start, Slide_Hold, Slide_Exit, Climb, Phone, Read` (Godot drops the `_Loop` ending on import).
- `TestCase` with `check(condition, message)`, `near(actual, expected, tolerance, message)`, `await frames(n)`; test files are `tests/test_*.gd` with `test_*` methods.

- [ ] Write `test_hunter_model.gd`: all 12 clips exist; held clips loop; feet stay within 4 cm of the ground through `Walk`; `Sprint` has an airborne moment; model is 1.75 to 1.95 m tall.
- [ ] Run it; expect failure because the GLB is missing.
- [ ] Write the tool: retarget Library 2 clips by global rotation difference (rest poses differ), take the walk's legs from `Walk_Carry_Loop` with new arm swing, key the sprint from running joint angles, extrude and smooth body faces into clothes that share the body's skin weights.
- [ ] Run tests; expect pass. Render the poses and look at them. Commit.

### Task 2: Movement
**Files:** Create `scripts/forms/form_config.gd`, `data/forms/human.tres`, `scripts/player/{player,player_intent,player_input,character_animator,ledge_detector}.gd`, `scripts/player/states/{player_state,ground_state,air_state,slide_state,climb_state,busy_state}.gd`, `scenes/player/player.tscn`, `tests/test_movement.gd`

**Interfaces (produces):**
- `FormConfig` fields: `walk_speed 2.2`, `sprint_speed 5.8`, `acceleration`, `deceleration`, `air_control`, `jump_height 1.1`, `slide_speed`, `slide_time`, `slide_cooldown`, `crawl_speed`, `climb_min 0.5`, `climb_max 1.7`, `step_height 0.35`, `stand_height`, `slide_height`, `radius`, `clips: Dictionary[StringName, StringName]` (role to clip).
- `Player`: `form`, `input_source` (object with `poll() -> PlayerIntent`), `view_yaw: float` (set by the camera; look is read every drawn frame, not every physics step), `state_name() -> StringName`, `change_state(name)`, `begin_busy(clip_role)`, `end_busy()`, `horizontal_speed()`, `respawn()`.
- `PlayerIntent`: `move: Vector2` (right, forward), `sprint`, `jump`, `dodge`, `interact`.

- [ ] Write `test_movement.gd`: reaches walk and sprint speed; stops; jump apex within 0.1 m of `jump_height`; jump works 0.1 s after leaving an edge; slide covers 3 to 6 m and cools down; climbs a 1.5 m crate; does not climb a 3 m wall or a ledge with no headroom; crosses a 15 cm curb both ways at both speeds; stays low under a 1.1 m bar and gets out; returns to safe ground after falling.
- [ ] Run; expect failure. Implement. Run; expect pass. Commit.

### Task 3: Camera and controls
**Files:** Create `scripts/player/third_person_camera.gd`, `tests/test_camera.gd`; modify `project.godot` (Input Map), `scenes/player/player.tscn`

**Interfaces (produces):** `ThirdPersonCamera`: `yaw`, `pitch`, `apply_look(Vector2)`, `camera: Camera3D`. Actions: `move_forward/back/left/right`, `look_*`, `sprint`, `jump`, `dodge`, `interact`, `pause`, each with keyboard or mouse and controller bindings.

- [ ] Write `test_camera.gd`: with the player's back to a wall the camera stays on the player's side; pitch is clamped; movement is relative to camera yaw; every action has both a keyboard or mouse event and a controller event.
- [ ] Run; expect failure. Implement. Run; expect pass. Commit.

### Task 4: Interaction and HUD
**Files:** Create `scripts/interaction/{interactable,interactor,door,payphone,notice}.gd`, `scripts/ui/{hud,input_prompt}.gd`, `scenes/ui/hud.tscn`, `scenes/interactables/{door,payphone,notice_board}.tscn`, `data/dialogue/*.tres`, `tests/test_interaction.gd`

**Interfaces (produces):**
- `Interactable` (`Area3D`): `prompt: String`, `interact(player)`, `can_interact(player) -> bool`.
- `Interactor`: `current: Interactable`, signal `current_changed(interactable)`.
- `Hud`: `show_lines(lines)`, `show_document(document)`, `close()`, signal `closed`.

- [ ] Write `test_interaction.gd`: picks the one the player faces; nothing out of range; door opens away and closes; door will not close on the player; payphone locks movement, advances through its lines and gives control back; notice opens and closes; prompt text follows the bound key and the active device.
- [ ] Run; expect failure. Implement. Run; expect pass. Commit.

### Task 5: Ashford block
**Files:** Create `scenes/locations/ashford_block.tscn`, `scenes/world/{streetlight,pine}.tscn`, `assets/environments/**`, `assets/fonts/**`, `assets/materials/**`, `tests/test_ashford_block.gd`, `tools/import_environment.py`

- [ ] Write `test_ashford_block.gd`: loads without errors; player lands on the street; a scripted walk crosses the street, enters the alley, climbs the crates, and goes through the storeroom door; walking at every edge stays in bounds; each of the three interactables can be reached and used.
- [ ] Run; expect failure. Build the map. Run; expect pass.
- [ ] Render the street, alley, storeroom and each interactable; look at every image and fix what looks wrong. Commit.

### Task 6: Notes and handover
**Files:** Create `docs/{GAME_BIBLE,TECHNICAL_ARCHITECTURE,TASKS,DECISIONS}.md`, `README.md`, `CREDITS.md`

- [ ] Write the four documents, how to open the project, the controls and manual test steps.
- [ ] Open the project from a clean clone (no `.godot`), run all tests and the game once, confirm no errors. Confirm `git diff` touches nothing outside `bloodmoon/`. Commit and push.
