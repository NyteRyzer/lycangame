extends TestCase
## The picture's cost: big screens are not drawn at full size, and low graphics turns off
## the dearest effects, in every map, without losing what each map had.

const YARD := "res://scenes/locations/blackwood_yard.tscn"


func after_each() -> void:
	Graphics.low = false
	InputPrompt.on_mac = false


func test_large_screens_are_drawn_smaller_and_scaled_up() -> void:
	near(Graphics.scale_for(900), 1.0, 0.001, "a small window")
	near(Graphics.scale_for(1080), 1.0, 0.001, "1080p")
	near(Graphics.scale_for(1800), 0.6, 0.001, "a Retina laptop")
	near(Graphics.scale_for(2160), 0.5, 0.001, "4K")
	Graphics.low = true
	near(Graphics.scale_for(1080), 0.667, 0.001, "1080p on low")
	after_each()


func test_low_graphics_from_the_pause_menu() -> void:
	var level := (load(YARD) as PackedScene).instantiate()
	add_child(level)
	await seconds(0.3)
	var hud := level.get_node("Hud") as Hud
	var air := get_viewport().find_world_3d().environment
	check(air.volumetric_fog_enabled and air.ssr_enabled and air.ssao_enabled, "should start with everything on")
	hud.set_paused(true)
	await frames(2)
	var button := hud.get_node("%Graphics") as Button
	check(button.text == "Graphics: high", "button says '%s'" % button.text)
	button.pressed.emit()
	check(button.text == "Graphics: low", "button says '%s'" % button.text)
	check(not (air.volumetric_fog_enabled or air.ssr_enabled or air.ssao_enabled), "should turn the dear effects off")
	check(air.fog_enabled, "should keep the plain fog")
	button.pressed.emit()
	check(air.volumetric_fog_enabled and air.ssr_enabled and air.ssao_enabled, "should turn them back on")
	hud.set_paused(false)
	after_each()


func test_low_graphics_carries_over_to_the_next_map() -> void:
	Graphics.low = true
	add_child((load(YARD) as PackedScene).instantiate())
	await seconds(0.2)
	check(not get_viewport().find_world_3d().environment.volumetric_fog_enabled, "a new map should start on low")
	after_each()


func test_a_mac_is_told_to_slide_with_c() -> void:
	check(InputPrompt.label_for(&"dodge", false) == "Ctrl", "elsewhere it is Ctrl")
	InputPrompt.on_mac = true
	check(InputPrompt.label_for(&"dodge", false) == "C", "on a Mac it is '%s'" % InputPrompt.label_for(&"dodge", false))
	after_each()
