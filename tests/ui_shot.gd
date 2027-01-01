extends Node
## Walks the real game scene through its screens and saves a picture of each.
## --profile=NAME (required) --wave=N --out=DIR --screens=a,b,c (or name:static=value) --size=WxH --set=key=value

func _ready() -> void:
	if Game.profile.is_empty():
		print("ui_shot needs --profile=NAME so that no real save is touched")
		get_tree().quit(2)
		return
	var wave := 40
	var out := "user://"
	var screens := PackedStringArray(["none"])
	var size := Vector2i(1600, 900)
	var tag := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--wave="): wave = int(a.trim_prefix("--wave="))
		if a.begins_with("--tag="): tag = a.trim_prefix("--tag=")
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--screens="): screens = a.trim_prefix("--screens=").split(",")
		if a.begins_with("--size="): size = Vector2i(int(a.trim_prefix("--size=").split("x")[0]), int(a.get_slice("x", 1)))
		if a.begins_with("--set="):
			var s := a.trim_prefix("--set=").split("=")
			var v: Variant = JSON.parse_string(s[1])
			Settings.set_value(s[0], v if v != null else s[1])
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = size
	ModFiles.scan()
	ModFiles.apply()
	if screens[0] == "menu":
		var mm: Node = load("res://scenes/main_menu.tscn").instantiate()
		get_tree().root.add_child.call_deferred(mm)
		await wait(1.6)
		await snap(out + "/ui_menu.png")
		for q in ["help", "settings"]:
			mm._panel(q)
			await wait(0.9)
			await snap(out + "/ui_menu_%s.png" % q)
		Settings.save_file()
		get_tree().quit()
		return
	if wave <= 1:
		Game.new_game()
	else:
		(load("res://tests/shot.gd") as GDScript).call("setup", wave)
		var s := Game.state
		for c: String in Content.currencies:
			if not c in ["renewal_seeds", "ancient_sigils", "eternal_essence"]: Game.economy.grant(c, BigNum.of(5000.0 * wave), "test")
		for h: String in Content.hq_order:
			if Game.build.hq_unlocked(h): s.hq[h] = 3
		Game.stats.dirty = true
		for i in 14: Game.items.craft("")
		s.tutorial_done = wave > 12
	var g: Node = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child.call_deferred(g)
	await wait(0.3)
	get_tree().current_scene = g
	await wait(2.2)
	for sc in screens:
		var id := sc.get_slice(":", 0)
		var hud: Hud = g.hud
		if id == "none": hud.close()
		elif id.begins_with("crafts-"):		# crafts-12: structures of that level, each with one of its crafts
			var i := 0
			for k: String in Game.state.structures:
				var st: Dictionary = Game.state.structures[k]
				st.level = int(id.get_slice("-", 1))
				st["craft"] = Content.structure_data.crafts[st.type][i % 2].id
				i += 1
			Game.build._changed()
		elif id == "orderset":		# four orders, one of them without a target
			Game.state.orders = [{"when": "boss", "v": 0, "then": "skill", "w": "rally", "on": true, "n": 12}, {"when": "beaten", "v": 3, "then": "back", "w": 10, "on": true, "n": 1},
				{"when": "boss", "v": 0, "then": "formation", "w": 0, "on": true, "n": 0}]
			continue
		elif id == "notes":		# a well-filled bestiary, for pictures of the Journal
			var n := 0
			for k: String in Content.enemies.keys() + Content.bosses.keys():
				n += 1
				Game.state.codex[k] = maxi(1, int(Game.state.codex.get(k, 0)))
				Game.state.notes[k] = [7, 80, 900, 7000, 60000, 700000][n % 6]
			Game.state.best_wave_ever = maxi(Game.state.best_wave_ever, 1100)
			continue
		elif id == "records":		# made-up records of a month, for pictures only
			var an := Game.analytics
			var ds: Array = AnalyticsService.last_days(30)
			for i in 29:
				if i % 6 == 4: continue
				var hours := 0.6 + 1.4 * absf(sin(i * 1.7))
				an.data.days[ds[i]] = AnalyticsService._pack([hours * 3600, hours * 190, hours * 5200, hours * 60, hours * 17, float(i % 4), pow(10.0, 5 + i * 0.6), pow(10.0, 4 + i * 0.5), pow(10.0, 7 + i * 0.8), hours * 80, hours * 40, hours * 900].map(func(x: float) -> BigNum: return BigNum.of(floorf(x))))
			for i in 60:
				an.data.curve.append([i * 60.0, int(130 * pow(i / 60.0, 0.6)) + 1])
				an.data.best_curve.append([i * 90.0, int(190 * pow(i / 60.0, 0.7)) + 1])
			for i in 14: an.fell(120 + i * 3, ["BOS-002", "", "BOS-004", "BOS-002"][i % 4])
			for x: Array in [["combat", 5e6], ["wave bonus", 2e6], ["offline", 8e5], ["achievement", 1e4]]: Game.economy.grant("coins", BigNum.of(x[1]), x[0])
			for x: Array in [["level", 3e6], ["upgrade", 2e6], ["recruit", 1e5]]: Game.economy.spend({"coins": BigNum.of(x[1])}, x[0])
			for i in 3: Game.state.runs.append({"at": Game.state.created_at, "layer": "rebirth", "wave": wave - i * 7 - 1, "time": 5400.0 + i * 900})
			continue
		elif id.begins_with("own-"):		# own-deep+ashen, own-all: these expansions are unlocked
			PackFiles.mount_all()
			for k: String in (Content.packs.keys() if id == "own-all" else Array(id.trim_prefix("own-").split("+"))): Game.state.packs[k] = 1
			Game.state.stats["packs"] = Game.state.packs.size()
			Game.packs.changed()
			continue
		elif id.begins_with("wear-"):		# wear-deep: its theme, buttons, scenery and people; the picture shows the bare battlefield too
			var k := "pack_" + id.trim_prefix("wear-")
			for f: Dictionary in PackFiles.mounted[id.trim_prefix("wear-")].fighters: if not Game.fighters.owned(f.id) and int(f.wave) <= wave: Game.fighters.add_fighter(f.id)
			for q: String in ["general.theme", "general.buttons", "general.scenery", "general.track"]: Settings.set_value(q, k)
			hud = g.hud
			hud.close()
			for i in 50:
				Game.skies.active = ""
				await wait(0.1)
			g.hud.visible = false
			g.numbers.visible = false
			var cam := get_viewport().get_camera_3d().duplicate() as Camera3D		# a little further up the road, where the big pieces stand
			g.field.add_child(cam)
			cam.global_transform = get_viewport().get_camera_3d().global_transform.translated(Vector3(3.5, 0, -5.5))
			cam.make_current()
			await wait(0.3)
			await snap("%s/ui_%s%s_field.png" % [out, tag, id])
			cam.queue_free()
			g.hud.visible = true
			g.numbers.visible = true
			continue
		elif id == "joinevent":
			Game.festivals.join()
			Game.state.bump("waves", 23)
			Game.state.bump("kills", 410)
			Game.state.festival.battles = 1
			continue
		elif id.begins_with("cast-"):		# cast-ENM-021+BOS-013: these walk the road now, one behind the other
			hud.close()
			var k := 0
			for who: String in id.trim_prefix("cast-").split("+"):
				if Content.bosses.has(who): Game.sim._spawn_boss(who, 0, 0)
				else: Game.sim.spawn_enemy(who, k % 3)
				var e: SimUnits.Enemy = Game.sim.enemies.back()
				e.s = Game.sim.routes[e.lane].length * (0.34 + 0.035 * k)
				e.hp = e.hp.mulf(1e6)		# long enough for a picture
				e.max_hp = e.hp
				k += 1
			await wait(1.4)
		elif id.begins_with("plot-"):		# plot-0-1: the page of the structure on lane 1, plot 2
			hud.open("buildings", Vector2i(int(id.get_slice("-", 1)), int(id.get_slice("-", 2))))
		elif id.begins_with("theme-"):
			Settings.set_value("general.theme", id.trim_prefix("theme-"))
			await wait(0.6)
		elif id == "clean":		# real mouse clicks on the two eye buttons
			hud.close()
			await click(g.hud.find_child("HideButton", true, false))
			await wait(0.4)
			print("clean: hud hidden ", not g.hud.visible, ", numbers hidden ", not g.numbers.visible, ", eye shown ", g._eye.visible)
			await snap("%s/ui_%sclean.png" % [out, tag])
			await click(g._eye)
			await wait(0.3)
			print("back: hud shown ", g.hud.visible, ", eye hidden ", not g._eye.visible)
			continue
		elif id.begins_with("wait-"):
			hud.close()
			await wait(float(id.trim_prefix("wait-")))
			continue
		elif id.begins_with("scroll-"): hud.screen().scroll.scroll_vertical = int(id.trim_prefix("scroll-"))
		elif id == "history":		# made-up history, for pictures of the charts only
			var ps := Game.state
			ps.timeline.clear()
			for i in 90: ps.timeline.append([i * 240.0, int(wave * pow(i / 90.0, 0.7)) + 1, i * 0.13 + sin(i * 0.4) * 0.1, i * 0.16, mini(40, 2 + i / 3)])
			for i in 4: ps.runs.append({"at": ps.created_at, "layer": "rebirth", "wave": wave - i * 7 - 1, "time": 5400.0 + i * 900})
			continue
		elif id == "allresearch":		# everything researched once, to see what it unlocks
			for r: String in Content.research: Game.state.research[r] = maxi(1, Game.state.research.get(r, 0))
			Game.stats.dirty = true
			Game.stats.refresh()
			continue
		elif id.begins_with("guest-"):		# somebody waits by the gate, something from earlier still lasts
			Game.state.wayside = {"offer": id.trim_prefix("guest-"), "next": wave + 20, "met": {"tinker": 1, "choir": 2, "bees": 1}, "bonds": [{"id": "choir", "choice": 0, "left": 9}]}
			Game.mark_dirty()
			continue
		elif id == "clickguest":		# click the visitor in the world, as a player would
			hud.close()
			await wait(0.8)
			var spot: Vector2 = get_viewport().get_camera_3d().unproject_position(Vector3(g.field._guest_at.x, 0.9, g.field._guest_at.y))
			for down in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = down
				e.position = spot
				e.global_position = spot
				get_viewport().push_input(e, true)
				await get_tree().process_frame
			await wait(0.5)
			print("visitor clicked, page open: ", hud.screen() != null and hud.screen().get_script().resource_path.ends_with("wayside_screen.gd"))
			continue
		elif id == "tripset":		# three teams: one asks, one is on its way, one is home; some finds in the cabinet
			var ts := Game.state
			ts.hq["expedition_gate"] = 20
			Game.stats.dirty = true
			Game.stats.refresh()
			ts.journeys = {"finds": {"FND-01": 1, "FND-02": 2, "FND-03": 1, "FND-04": 1, "FND-05": 1, "FND-06": 1, "FND-07": 1, "FND-08": 1, "FND-09": 1, "FND-13": 1, "FND-14": 1}, "charts": {"EXP-01": 12, "EXP-04": 5, "EXP-02": 1}, "rest": {}}
			for t: Array in [["EXP-06", "bold", 0.5], ["EXP-04", "careful", 0.3], ["EXP-05", "steady", 1.0]]:
				Game.trips.send(t[0], Game.trips.best_team(t[0]), t[1])
				var tp: Dictionary = ts.expeditions[-1]
				tp.left = float(tp.total) * (1.0 - float(t[2]))
			Game.trips.advance(0.01, false)
			Game.trips.answer(ts.expeditions[0], ts.expeditions[0].events[0], 0)
			for te: Dictionary in ts.expeditions[2].events:
				te.met = true
				Game.trips.answer(ts.expeditions[2], te, 0)
			continue
		elif id.begins_with("trip-"):		# trip-EXP-05: the team page of a region; trip-cabinet; trip-collect
			hud.open("expeditions")
			await wait(0.3)
			var tw := id.trim_prefix("trip-")
			var pg := hud.screen()
			if tw == "collect": pg._collect(Game.state.expeditions.size() - 1)
			elif tw == "cabinet": pg.get_script().view = "Cabinet"
			else:
				pg.region = tw
				pg.team = Game.trips.best_team(tw)
			pg.rebuild()
		elif id == "relicset":		# many relics, two bonds awake
			for r: String in Content.relics: if Game.items.relic_known(r): Game.state.relics[r] = 3
			Game.state.hq["relic_archive"] = 6
			Game.state.relics_worn = ["REL-06", "REL-11", "REL-13"]
			Game.stats.dirty = true
			Game.stats.refresh()
			continue
		elif id.begins_with("sky-"):		# another sky than the wave's own, for pictures only
			Game.skies.active = id.trim_prefix("sky-")
			hud.close()
			await wait(3.0)
			await snap("%s/ui_%s.png" % [out, id])
			continue
		elif id.begins_with("plan-"):
			Game.state.plan = id.trim_prefix("plan-")
			Game.state.plans = {"watch": 72, "door": 12, "stone": 640}
			continue
		elif id == "wearsets":
			for f: String in Game.fighters.deployed():
				for sl: Dictionary in Content.items.slots:
					Game.items.equip(f, Game.items.create(wave, 2 + hash(f + str(sl.id)) % 3, sl.id).get("uid", 0))
				Game.items.quick_equip(f)
				Game.state.fighters[f]["mastery"] = 40.0 * 900
			continue
		elif id.begins_with("show-"):		# show-movebuild, show-movebuild-1: the hand at a step of a guide topic
			hud.guide.stop()
			var st: Array = GuideBook.topic(id.get_slice("-", 1)).steps
			if id.get_slice_count("-") > 2: st = st.slice(int(id.get_slice("-", 2)))
			hud.guide.start("Guide", st)
			await wait(2.6)
		elif id.begins_with("ask-"): hud.open("help", id.trim_prefix("ask-").replace("_", " "))
		elif id == "drawer":
			hud.close()
			hud.toggle_drawer()
		elif id == "speeds":
			hud.close_sheets()
			hud.toggle_speeds()
		elif id == "keep": load("res://scripts/ui/screens/settings_screen.gd").keep_display(get_tree(), "graphics.resolution", "1600x900")
		elif "@" in id: hud.open(id.get_slice("@", 0), id.get_slice("@", 1))
		elif id == "pause": Events.open_screen.emit("menu", null)
		else:
			hud.open(id)
			if ":" in sc:
				var kv := sc.get_slice(":", 1)
				hud.screen().set(kv.get_slice("=", 0), kv.get_slice("=", 1))
				hud.screen().rebuild()
		await wait(0.9)
		await snap("%s/ui_%s%s.png" % [out, tag, sc.replace(":", "_").replace("=", "_").replace("@", "_")])
	print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " fps ", Engine.get_frames_per_second())
	Game.running = false
	get_tree().quit()


func click(c: Control) -> void:
	var at := c.get_global_transform_with_canvas() * (c.size * 0.5)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
		await get_tree().process_frame


func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func snap(p: String) -> void:
	await RenderingServer.frame_post_draw
	print(p.get_file(), " ", get_viewport().get_texture().get_image().save_png(p))
