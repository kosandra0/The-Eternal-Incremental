extends Node
## Plays the real game with real mouse events, the way a new player would: looks for enabled buttons on screen and clicks them.
## --profile=NAME (required) --secs=N --speed=N --out=DIR. Prints a timeline and fails on a stuck interface.

var g: GameRoot
var t0 := 0.0
var clicks := 0
var misses := 0
var shots := 0
var out := ""


func _ready() -> void:
	if Game.profile.is_empty():
		print("play needs --profile=NAME")
		get_tree().quit(2)
		return
	var secs := 150.0
	var speed := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--secs="): secs = float(a.trim_prefix("--secs="))
		if a.begins_with("--speed="): speed = float(a.trim_prefix("--speed="))
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	for f: String in DirAccess.get_files_at(Game.saves.root) if DirAccess.dir_exists_absolute(Game.saves.root) else PackedStringArray():
		DirAccess.remove_absolute(Game.saves.root.path_join(f))
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(1600, 900)
	await get_tree().process_frame
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	await wait(1.2)
	say("title: play button %s" % await press("Play"))
	await wait(1.0)
	g = get_tree().current_scene as GameRoot
	if g == null:
		print("FAIL: the game scene did not open")
		get_tree().quit(1)
		return
	Engine.time_scale = speed
	t0 = Time.get_ticks_msec() / 1000.0
	var last_step := -1
	var last_wave := 1
	while now() < secs:
		var s := Game.state
		if s.tutorial != last_step:
			last_step = s.tutorial
			say("lesson %d: %s" % [s.tutorial, Tutorial.card().title])
			await snap("lesson%d" % last_step)
		if s.wave != last_wave:
			last_wave = s.wave
			say("wave %d" % s.wave)
		await act()
		await wait(0.5)
	say("end: wave %d best %d, %d clicks, %d missed, squad %s" % [Game.state.wave, Game.state.best_wave_ever, clicks, misses, Game.fighters.deployed()])
	await snap("end")
	await tour()
	Game.running = false
	get_tree().quit()


## Opens every page of the menu with real clicks: the group on the left, then each tab.
func tour() -> void:
	Engine.time_scale = 1.0
	var bad := PackedStringArray()
	var seen := 0
	for c in g.ui.get_children(): if c is Dialog: c.queue_free()
	for grp: String in Pages.GROUPS:
		if Pages.group_of(g.hud.current) != grp: await press(Pages.GROUPS[grp][0])
		await wait(0.3)
		for id: String in Pages.GROUPS[grp][2]:
			if g.hud.current != id:
				await press(Pages.ALL[id][0])
				await wait(0.3)
			seen += 1
			if g.hud.current != id: bad.append("%s (at %s)" % [id, g.hud.current])
	say("tour: %d pages, %d not reached %s; %d clicks missed in all" % [seen, bad.size(), ", ".join(bad), misses])


func now() -> float: return Time.get_ticks_msec() / 1000.0 - t0
func say(t: String) -> void: print("%6.1f  %s" % [now() if t0 > 0.0 else 0.0, t])
func wait(t: float) -> void:
	for i in 3: await get_tree().process_frame
	await get_tree().create_timer(t, true, false, true).timeout
	for i in 3: await get_tree().process_frame


func act() -> void:
	for c in g.ui.get_children():
		if c is Dialog:
			for t: String in ["Continue", "Collect", "Good", "Back to the outpost"]:
				if await press(t): return
	match Game.state.tutorial if not Game.state.tutorial_done else 99:
		1, 3:
			if g.hud.current != "fighters":
				await led()
			elif not await press("Recruit"):
				await press("Level +1")
		4:
			if g.hud._skills.star[0].disabled == false: await click(g.hud._skills.star[0])
		5:
			if g.hud.current != "upgrades": await led()
			else: await press("Buy")
		6: await press("Auto")
		7:
			if Game.build.plots_open() == 0: await grow()
			elif g.hud.current != "buildings": await led()
			else: await press("Build")
		99, 8: await grow()
	if Game.can_advance() and not Settings.get_value("game.auto_wave"):
		await press("Next wave")


## Does what the hand points at, like somebody who follows it.
func led() -> void:
	var hand: GuideHand = g.hud.guide
	if not hand.running(): await press("Show me")
	elif hand.target is BaseButton: await click(hand.target)
	await wait(0.3)


## Recruits when possible, otherwise levels the weakest deployed fighter the player can see.
func grow() -> void:
	if g.hud.current != "fighters":
		if Pages.group_of(g.hud.current) != "army": await press("Army")
		else: await press("Fighters")
		return
	if await press("Recruit"): return
	var best: Button = null
	var low := 1 << 30
	for b: Button in all(g.hud.panel, "Level +1"):
		var ids := Content.fighter_order.filter(func(i: String) -> bool: return Game.fighters.owned(i))
		var i := all(g.hud.panel, "Level +1", true).find(b)
		if i >= 0 and i < ids.size() and int(Game.fighters.inst(ids[i]).level) < low:
			low = int(Game.fighters.inst(ids[i]).level)
			best = b
	if best != null: await click(best)


func all(n: Node, text: String, disabled_too := false) -> Array:
	var out_list := []
	for b: Button in n.find_children("*", "Button", true, false):
		if b.text == text and b.is_visible_in_tree() and (disabled_too or (not b.disabled and get_viewport().get_visible_rect().encloses(b.get_global_rect()))):
			out_list.append(b)
	return out_list


func find(n: Node, text: String) -> Button:
	if n is Button and n.text == text and n.is_visible_in_tree() and not n.disabled:
		var r: Rect2 = n.get_global_rect()
		if r.size.x > 4 and get_viewport().get_visible_rect().encloses(r):
			return n
	for c in n.get_children():
		var b := find(c, text)
		if b != null: return b
	return null


func press(text: String) -> bool:
	var b := find(get_tree().current_scene, text)
	if b == null: return false
	return await click(b)


func click(b: Button) -> bool:
	var hit := [false]
	var cb := func() -> void: hit[0] = true
	b.pressed.connect(cb)
	var p := b.get_global_transform_with_canvas() * (b.size * 0.5)
	for down: bool in [true, false]:
		var m := InputEventMouseMotion.new()
		m.position = p
		m.global_position = p
		Input.parse_input_event(m)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
	clicks += 1
	if not hit[0]:
		misses += 1
		var over := get_viewport().gui_get_hovered_control()
		print("        missed '%s' at %s, over %s" % [b.text if is_instance_valid(b) else "?", p, over.get_path() if over != null else "nothing"])
		if over != null: print("        its text: ", over.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text), " size ", over.size, " at ", over.global_position)
		await snap("missed%d" % misses)
	elif is_instance_valid(b) and b.pressed.is_connected(cb): b.pressed.disconnect(cb)
	return hit[0]


func snap(n: String) -> void:
	if out.is_empty(): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/play_%s.png" % [out, n])
