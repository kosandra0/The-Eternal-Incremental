extends Node
## Smoke check: every script loads, then a short headless battle runs.


func _ready() -> void:
	var bad := _load_dir("res://scripts") + _load_dir("res://tools") + _load_dir("res://tests")
	print("scripts failing to load: ", bad)
	print("content errors: ", Content.load_errors)
	if "--parse" in OS.get_cmdline_user_args() or bad > 0:
		get_tree().quit(bad)
		return
	Game.new_game()
	Settings.values["game.auto_wave"] = true
	for i in 6000:
		Game.step_tick()
		if i % 10 == 0:
			Game._drain()
	print("wave ", Game.state.wave, " coins ", NumberFormat.fmt(Game.economy.balance("coins")), " t ", Game.sim.time, " kills ", Game.state.stat_int("kills"))
	get_tree().quit()


func _load_dir(path: String) -> int:
	var n := 0
	for f in DirAccess.get_files_at(path):
		if f.ends_with(".gd"):
			var s: GDScript = load(path + "/" + f)
			if s == null or not s.can_instantiate():
				print("  BAD ", path, "/", f)
				n += 1
	for d in DirAccess.get_directories_at(path):
		n += _load_dir(path + "/" + d)
	return n
