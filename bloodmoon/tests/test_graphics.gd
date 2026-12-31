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
	check(air.volumetric_fog_enabled and air.ssao_enabled, "should start with everything on")
	hud.set_paused(true)
	await frames(2)
	var button := hud.get_node("%Graphics") as Button
	check(button.text == "Graphics: high", "button says '%s'" % button.text)
	button.pressed.emit()
	check(button.text == "Graphics: low", "button says '%s'" % button.text)
	check(not (air.volumetric_fog_enabled or air.ssao_enabled), "should turn the dear effects off")
	check(air.fog_enabled, "should keep the plain fog")
	button.pressed.emit()
	check(air.volumetric_fog_enabled and air.ssao_enabled, "should turn them back on")
	hud.set_paused(false)
	after_each()


func test_low_graphics_carries_over_to_the_next_map() -> void:
	Graphics.low = true
	add_child((load(YARD) as PackedScene).instantiate())
	await seconds(0.2)
	check(not get_viewport().find_world_3d().environment.volumetric_fog_enabled, "a new map should start on low")
	after_each()


## Godot 4.5 turns this fog on for every Mac from macOS 14 up, and closes with a segmentation
## fault where the chip is older than Apple's sixth generation.
func test_no_thick_fog_where_the_chip_cannot_draw_it() -> void:
	check(not Graphics.can_draw_thick_fog("metal", "Apple Paravirtual device (Apple5)"), "should leave it off on an old chip")
	check(not Graphics.can_draw_thick_fog("metal", "Apple A12 (Apple3)"), "and on an older one")
	check(Graphics.can_draw_thick_fog("metal", "Apple M1 (Apple7)"), "should keep it on an M1")
	check(Graphics.can_draw_thick_fog("metal", "Apple M4 Max (Apple9)"), "and on an M4")
	check(Graphics.can_draw_thick_fog("metal", "Apple M7 (Apple11)"), "and on what comes later")
	check(Graphics.can_draw_thick_fog("vulkan", "Some card (Apple5)"), "only Metal has the fault")
	var air := Environment.new()
	air.volumetric_fog_enabled = true
	air.ssao_enabled = true
	Graphics.thick_fog = false
	Graphics.apply_to(air)
	check(not air.volumetric_fog_enabled, "a map's air should do without it")
	check(air.ssao_enabled, "and keep the rest")
	Graphics.thick_fog = true


func test_a_mac_is_told_to_slide_with_c() -> void:
	check(InputPrompt.label_for(&"dodge", false) == "Ctrl", "elsewhere it is Ctrl")
	InputPrompt.on_mac = true
	check(InputPrompt.label_for(&"dodge", false) == "C", "on a Mac it is '%s'" % InputPrompt.label_for(&"dodge", false))
	after_each()
