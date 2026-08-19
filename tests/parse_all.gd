extends SceneTree
## Loads every .gd script in the project to catch syntax/parse errors.
## Run: godot --headless --path . -s res://tests/parse_all.gd

func _init() -> void:
	var failed := 0
	var checked := 0
	for path in _collect_gd("res://scripts"):
		checked += 1
		if load(path) == null:
			failed += 1
			push_error("PARSE FAILED: " + path)
	for path in _collect_gd("res://tests"):
		checked += 1
		if load(path) == null:
			failed += 1
			push_error("PARSE FAILED: " + path)
	# Also preload all scenes (catches broken .tscn references).
	var scene_files := _collect_files("res://scenes", ".tscn")
	for path in scene_files:
		if load(path) == null:
			failed += 1
			push_error("SCENE FAILED: " + path)
	if failed > 0:
		print("PARSE_RESULT: %d failed of %d checked" % [failed, checked + scene_files.size()])
		quit(1)
	else:
		print("PARSE_RESULT: OK — %d scripts, %d scenes loaded" % [checked, scene_files.size()])
		quit(0)


func _collect_gd(dir_path: String) -> Array[String]:
	return _collect_files(dir_path, ".gd")


func _collect_files(dir_path: String, suffix: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir_path)
	if d == null:
		return out
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not f.begins_with("."):
			var full := dir_path + "/" + f
			if d.current_is_dir():
				out.append_array(_collect_files(full, suffix))
			elif f.ends_with(suffix):
				out.append(full)
		f = d.get_next()
	return out
