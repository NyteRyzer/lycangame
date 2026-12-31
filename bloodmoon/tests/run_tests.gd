extends SceneTree
## Runs every tests/test_*.gd file.
## godot --headless --path bloodmoon -s res://tests/run_tests.gd [-- name_filter]


## Any engine or script error during a test fails that test.
class ErrorCounter extends Logger:
	var errors: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			errors.append("%s (%s:%d)" % [rationale if rationale else code, file, line])


var _errors := ErrorCounter.new()


func _initialize() -> void:
	# Tests must not change the settings of whoever runs them.
	Graphics.file = "user://test_settings_%d.cfg" % OS.get_process_id()
	SaveFile.path = "user://test_save_%d.json" % OS.get_process_id()
	OS.add_logger(_errors)
	_run.call_deferred()


func _run() -> void:
	var filter := "" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	var failed := 0
	var passed := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			print("FAIL  %s does not load" % file)
			failed += 1
			continue
		for method: Dictionary in script.get_script_method_list():
			var test_name: String = method.name
			if not test_name.begins_with("test_") or (filter and not (file + test_name).contains(filter)):
				continue
			_errors.errors.clear()
			DirAccess.remove_absolute(Graphics.file)
			SaveFile.remove()
			Chronicle.reset()
			var test: TestCase = script.new()
			root.add_child(test)
			await physics_frame
			await test.call(test_name)
			test.failures.append_array(_errors.errors)
			if test.checks == 0:
				test.failures.append("made no checks")
			if test.failures.is_empty():
				passed += 1
				print("ok    %s %s" % [file, test_name])
			else:
				failed += 1
				print("FAIL  %s %s" % [file, test_name])
				for failure in test.failures:
					print("        - " + failure)
			test.queue_free()
			await process_frame
	DirAccess.remove_absolute(Graphics.file)
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed or not passed else 0)
