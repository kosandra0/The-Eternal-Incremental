extends Node
## Goes through the practice games like a person, by the buttons on the pages: title, every game, every page a test names, and back to
## the real game. --profile=NAME (required) --out=FOLDER for pictures. Needs a window.

var out := ""
var bad := 0


func _ready() -> void:
	if Game.profile.is_empty():
		get_tree().quit(2)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	if name == "Walker":			# the one below
		walk()
		return
	var w := (get_script() as GDScript).new() as Node		# one that outlives the change of scenes
	w.name = "Walker"
	get_tree().root.add_child.call_deferred(w)


func walk() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	PackFiles.mount_all()
	for g: Dictionary in PracticeGames.games():
		for f in DirAccess.get_files_at(PracticeGames.folder(g.id)): DirAccess.remove_absolute(PracticeGames.folder(g.id).path_join(f))
	Game.new_game()				# a real game that must still be there at the end
	Game.state.playtime = 1234.0
	var me := Game.state.save_id
	Game.leave()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	await wait(1.5)
	await press("Practice and tests")
	await snap("title")
	await press("Play")			# the first game on the list
	await wait(2.0)
	check(Game.practice == "first", "the first game opens from the title")
	for g: Dictionary in PracticeGames.games():
		if Game.practice != g.id:
			Events.open_screen.emit("practice", "Test book")
			await wait(0.4)
			await press("Go there: " + g.name)
			await wait(2.0)
		check(Game.practice == g.id, "the test book leads to " + g.name)
		await snap("game_" + g.id)
		for w: int in [1280, 1600]:
			get_window().size = Vector2i(w, w * 9 / 16)
			await wait(1.3)
			var hud: Hud = get_tree().current_scene.hud
			check(hud._top_row.get_combined_minimum_size().x <= hud.size.x - 28.0, "the top bar fits at %d" % w)
		var seen := {}
		for t: Dictionary in PracticeGames.tests():
			if t.game != g.id or str(t.page).is_empty() or seen.has(t.page): continue
			seen[t.page] = true
			Events.open_screen.emit(t.page, null)
			await wait(0.5)
			await snap("%s_%s" % [g.id, t.page])
	Events.open_screen.emit("practice", "Test book")
	await wait(0.5)
	await press("Problem")
	await wait(0.3)
	await snap("book")
	check(PracticeGames.count("problem") == 1, "an answer is written down")
	await press("Back to my game")
	await wait(1.5)
	check(Game.practice.is_empty() and Game.state != null and Game.state.save_id == me and Game.running, "the real game is back")
	await snap("home")
	PracticeGames.clear()
	check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == 0, "nothing is left behind")
	print("WALK finished, %d wrong" % bad)
	get_tree().quit(1 if bad > 0 else 0)


func check(good: bool, what: String) -> void:
	if not good: bad += 1
	print("ok     " if good else "WRONG  ", what, "   [%d objects, %d orphans, %d MB]" % [Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), OS.get_static_memory_usage() / 1048576])


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func snap(name: String) -> void:
	if out.is_empty(): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/walk_%s.png" % [out, name])


## Presses the first button that shows this text.
func press(text: String) -> void:
	for b: Node in get_tree().root.find_children("*", "Button", true, false):
		if (b as Button).text == text and (b as Button).is_visible_in_tree() and not (b as Button).disabled:
			(b as Button).pressed.emit()
			await get_tree().process_frame
			return
	check(false, "there is a button " + text)
