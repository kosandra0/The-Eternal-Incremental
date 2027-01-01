extends "res://tests/play.gd"
## Clicks the formation lane tabs with real mouse events, once with locked lanes and once with open ones.
## --profile=NAME (required) --out=DIR

var fails := 0


func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1


func _ready() -> void:
	if Game.profile.is_empty():
		get_tree().quit(2)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	Settings.set_value("general.tutorial_hints", false)
	for w: int in [6, 80]:
		await open_at(w)
		await run(w)
		Game.running = false
		g.queue_free()
		await wait(0.2)
	print("lanes: %d failed" % fails)
	get_tree().quit(1 if fails > 0 else 0)


func open_at(w: int) -> void:
	(load("res://tests/shot.gd") as GDScript).call("setup", w)
	Game.state.tutorial_done = true
	g = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await wait(0.3)
	get_tree().current_scene = g
	await wait(0.8)
	g.hud.open("formation")
	await wait(0.4)


func tab(l: int) -> Button:
	for b: Button in g.hud.panel.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text.begins_with("Lane %d" % (l + 1)): return b
	return null


func run(w: int) -> void:
	var open := Game.fighters.lanes_open()
	print("wave %d, %d lanes open" % [w, open])
	for l: int in [1, 2, 0]:
		var before: int = g.hud.screen().get("lane")
		var b := tab(l)
		var last: Node = g.hud._toasts.get_child(-1) if g.hud._toasts.get_child_count() > 0 else null
		var heard := await click(b)
		await wait(0.3)
		var now_lane: int = g.hud.screen().get("lane")
		if l < open:
			check(heard and now_lane == l, "lane %d tab selects lane %d (was %d, now %d)" % [l + 1, l + 1, before + 1, now_lane + 1])
		else:
			check(now_lane == before and g.hud._toasts.get_child(-1) != last and str(g.hud._toasts.get_child(-1).get_meta("text")).contains("wave"), "locked lane %d explains itself when clicked" % (l + 1))
			check("wave" in b.text if is_instance_valid(b) else "wave" in tab(l).text, "locked lane %d shows its unlock wave" % (l + 1))
	await snap("lanes_w%d" % w)
