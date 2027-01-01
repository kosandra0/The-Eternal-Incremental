extends Node
## Loads every script and scene in the project; a parse error anywhere fails the run.

func _ready() -> void:
	var bad := 0
	var n := 0
	var todo := ["res://scripts", "res://scenes", "res://tests", "res://tools"]
	while todo.size() > 0:
		var d: String = todo.pop_back()
		for s in DirAccess.get_directories_at(d): todo.append(d.path_join(s))
		for f in DirAccess.get_files_at(d):
			if f.get_extension() in ["gd", "tscn"]:
				n += 1
				var r := load(d.path_join(f))
				if r == null or (r is GDScript and not (r as GDScript).can_instantiate()):
					bad += 1
					print("BAD ", d.path_join(f))
	print("loaded %d files, %d bad" % [n, bad])
	get_tree().quit(1 if bad > 0 else 0)
