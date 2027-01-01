class_name OnlyOne
extends Node
## Only one game may use a save at a time, and a game in the system tray is easily forgotten. A second start finds the mark of the
## first, calls it forward and closes itself. A mark that nobody answers for is left over from a crash and is ignored.

const PATIENCE := 1.6		# seconds to wait for an answer

static var base := ""
var _t := 0.0


## The folder of the real player, or nothing for tests, which may run side by side.
static func folder() -> String:
	if "--only-one" in OS.get_cmdline_user_args(): return Settings.path.get_base_dir()
	return "user:/" if Game.profile.is_empty() else ""


## True when another game answered.
static func somebody(tree: SceneTree) -> bool:
	base = folder()
	if base.is_empty() or not FileAccess.file_exists(base + "/running"): return false
	var f := FileAccess.open(base + "/call", FileAccess.WRITE)
	if f == null: return false
	f.store_string("open")
	f.close()
	var end := Time.get_ticks_msec() + int(PATIENCE * 1000.0)
	while Time.get_ticks_msec() < end:
		await tree.create_timer(0.05).timeout
		if not FileAccess.file_exists(base + "/call"): return true
	DirAccess.remove_absolute(base + "/call")
	return false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	base = folder()
	set_process(not base.is_empty())
	if base.is_empty(): return
	if FileAccess.file_exists(base + "/call"): DirAccess.remove_absolute(base + "/call")
	var f := FileAccess.open(base + "/running", FileAccess.WRITE)
	if f != null: f.store_string(str(OS.get_process_id()))


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.3: return
	_t = 0.0
	if not FileAccess.file_exists(base + "/call"): return
	DirAccess.remove_absolute(base + "/call")
	if Tray.on and Tray.it != null: Tray.it.leave()
	else: Tray.to_front()


func _exit_tree() -> void:
	if not base.is_empty() and FileAccess.file_exists(base + "/running"): DirAccess.remove_absolute(base + "/running")
