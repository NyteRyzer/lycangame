class_name GameLog
extends RefCounted
## Lines in the game's log that make a problem on someone else's computer possible to follow.
## On a Mac the log is in ~/Library/Application Support/Godot/app_userdata/BLOODMOON/logs.


## The computer and settings in use.
static func machine() -> void:
	print("BLOODMOON %s on %s %s, %s, %s, %s, %s" % [
			ProjectSettings.get_setting("application/config/version"), OS.get_name(), OS.get_version(),
			RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(),
			DisplayServer.window_get_size(), Graphics.label()])


static func note(what: String) -> void:
	print("%s after %.1f s" % [what, Time.get_ticks_msec() / 1000.0])


## Says when something can first be seen. Await it, or not.
static func seen(what: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for i in 2:
		await RenderingServer.frame_post_draw
	print("%s on screen after %.1f s" % [what, Time.get_ticks_msec() / 1000.0])
