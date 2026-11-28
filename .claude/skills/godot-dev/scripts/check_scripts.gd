extends SceneTree
## Compiles every .gd file under res:// (except addons/ and .godot/) with
## autoloads registered, which `--check-only` does not do. Prints CHECKED <n>
## and exits 1 if any script failed to load.


func _process(_delta: float) -> bool:
	var files: Array[String] = []
	_collect("res://", files)
	var bad := 0
	for path in files:
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate() and not _is_abstract(script):
			printerr("CHECK FAILED: ", path)
			bad += 1
	print("CHECKED ", files.size(), " scripts, ", bad, " failed")
	quit(1 if bad > 0 else 0)
	return true


func _is_abstract(script: GDScript) -> bool:
	return script.is_abstract() if script.has_method("is_abstract") else false


func _collect(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		if sub == "addons" or sub.begins_with("."):
			continue
		_collect(dir_path.path_join(sub), out)
	for file in dir.get_files():
		if file.get_extension() == "gd":
			out.append(dir_path.path_join(file))
