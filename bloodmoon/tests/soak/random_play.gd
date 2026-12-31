extends SceneTree
## Plays both maps by pressing everything at random, menus included, and reports anything odd.
## Not part of the test run. By hand, with a seed, a map, seconds of play and a wall-clock limit:
##   godot --path . --fixed-fps 60 -s res://tests/soak/random_play.gd -- 1 ashford_block 240 60
## With SOAK_STORY="case:hollow_creek=closed night" and the like the story has got that far.
## With SOAK_SHOTS=1 it also prints small pictures, for a machine whose files can't be fetched.
func _initialize() -> void: go.call_deferred()
class Src extends RefCounted:
	var move := Vector2.ZERO; var sprint := false; var on := {}
	func poll() -> Object:
		var i = load("res://scripts/player/player_intent.gd").new(); i.move = move; i.sprint = sprint
		for k in on: i.set(k, on[k])
		on = {}; return i
func press(action: StringName, down: bool) -> void:
	var e := InputEventAction.new(); e.action = action; e.pressed = down; Input.parse_input_event(e)
func shot(tag: String) -> void:
	if OS.get_environment("SOAK_SHOTS") == "" or DisplayServer.get_name() == "headless": return
	var image := root.get_texture().get_image(); image.convert(Image.FORMAT_RGB8); image.resize(640, 360, Image.INTERPOLATE_BILINEAR)
	var text := Marshalls.raw_to_base64(image.save_jpg_to_buffer(0.72))
	for i in range(0, text.length(), 3000): print("IMG ", tag, " ", i / 3000, " ", text.substr(i, 3000))
func go() -> void:
	var a := OS.get_cmdline_user_args(); seed(int(a[0]))
	if OS.get_environment("SOAK_LOW") == "1": load("res://scripts/ui/graphics.gd").low = true
	if OS.get_environment("SOAK_STORY"): load("res://scripts/save/effects.gd").apply(OS.get_environment("SOAK_STORY"))
	print("LOADING at ", Time.get_ticks_msec(), " ms"); await process_frame; change_scene_to_file("res://scenes/locations/%s.tscn" % a[1])
	for i in 3: await process_frame
	print("FIRST FRAMES at ", Time.get_ticks_msec(), " ms, ", Engine.get_frames_drawn(), " drawn")
	for i in 30: await physics_frame
	var src := Src.new(); var trail := []; var n := int(a[2]) * 60; var trips := 0; var name := current_scene.name; var forms := {}; var wheel := 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var stop := Time.get_ticks_msec() + int(a[3]) * 1000
	var played := 0; var jumped := -999
	for t in n:
		await physics_frame
		if Time.get_ticks_msec() > stop:
			break
		played = t
		if t % 600 == 0:
			print("AT ", t / 60, " s of play, ", Engine.get_frames_drawn(), " frames drawn, at ", Time.get_ticks_msec(), " ms, ", int(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())), " ms on the GPU")
			shot("%s_%d" % [current_scene.name if current_scene else "none", t / 60])
		if current_scene == null: continue
		var p = current_scene.get_node_or_null("Player"); var hud = current_scene.get_node_or_null("Hud")
		if p == null or not p.is_node_ready(): continue
		if current_scene.name != name: trips += 1; name = current_scene.name; print("TRIP to ", name, " as ", p.form.display_name)
		if p.input_source != src: p.input_source = src
		forms[p.form.display_name] = forms.get(p.form.display_name, 0) + 1
		var pos: Vector3 = p.global_position
		if not pos.is_finite(): print("BAD position ", pos); quit(3); return
		if pos.y < -8 and t - jumped > 240: print("FELL to ", pos, " in ", p.state_name())
		if t % 13 == 0:
			src.move = Vector2.ZERO if randf() < 0.12 else Vector2.from_angle(randf() * TAU); src.sprint = randf() < 0.6
			for k in ["jump", "attack", "dodge", "interact", "sense"]:
				if randf() < 0.28: src.on[k] = true
			if randf() < 0.12: src.on["form"] = randi() % 3
			if randf() < 0.08: p.instinct.amount = randf() * 100
			if randf() < 0.04: p.camera.apply_look(Vector2(randf_range(-2, 2), randf_range(-1, 1)))
			if randf() < 0.05: press(&"form_wheel", true); wheel = 9; hud.wheel().point(Vector2.from_angle(randf() * TAU) * 60)
			if randf() < 0.02: hud.set_paused(not hud.is_paused())
			if randf() < 0.01: hud._switch_graphics()
			if hud.is_open() and randf() < 0.7: press(&"interact", true); press(&"interact", false)
			if randf() < 0.03:
				jumped = t; var ways = current_scene.find_children("*", "Interactable", true, false); var w = ways[randi() % ways.size()]; p.global_position = w.global_position + Vector3(randf_range(-0.6, 0.6), 0.1 - w.global_position.y + snappedf(w.global_position.y - 1.0, 0.01) * 1.0, randf_range(-0.6, 0.6))
		if wheel > 0:
			wheel -= 1
			if wheel == 0: press(&"form_wheel", false)
		if hud.is_paused() and randf() < 0.05: hud.set_paused(false)
	print("DONE seed ", a[0], " played ", played / 60, " s, "," trips ", trips, " forms ", forms, " nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " orphans ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), " mem ", int(OS.get_static_memory_usage() / 1e6)); quit()
