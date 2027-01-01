extends Node
## Compares the two crafts of each structure: from a checkpoint of the robot (--load=FILE), with two plots of every lane given
## to one structure at level 30, which share of all damage does it deal, and how long do three waves of --tough (log10) times
## their usual strength take, without a craft, with the first and with the second? --types=a,b --seeds=N --profile=NAME

const QUIET := ["resource_outpost", "resource_silo"]		# nothing they do can be seen in a fight


func _ready() -> void:
	var file := ""
	var types: Array = Content.structure_data.crafts.keys()
	var seeds := 2
	var tough := 1.0
	var asis := false		# keep what the robot had built
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--load="): file = a.trim_prefix("--load=")
		if a.begins_with("--types="): types = Array(a.trim_prefix("--types=").split(","))
		if a.begins_with("--tough="): tough = float(a.trim_prefix("--tough="))
		if a.begins_with("--share="): Waves.data()["structure_share"] = float(a.trim_prefix("--share="))
		if a.begins_with("--asis"): asis = true
		if a.begins_with("--seeds="): seeds = int(a.trim_prefix("--seeds="))
	Settings.safe_mode = true
	Game.set_process(false)
	var d: Dictionary = FileAccess.open(file, FileAccess.READ).get_var()
	var t0 := Time.get_ticks_msec()
	for type: String in types:
		if type in QUIET: continue
		var row := PackedStringArray()
		for c: String in [""] if asis else ["", Content.structure_data.crafts[type][0].id, Content.structure_data.crafts[type][1].id]:
			var s := PlayerState.from_dict(d.state)
			s.wayside = {}
			for l in 8:
				for p in 2:
					var key := "%d:%d" % [l, p]
					if not asis and s.structures.has(key): s.structures[key] = {"type": type, "level": 30, "craft": c}
			Game._attach(s)
			Game.begin()
			Game.stats.dirty = true
			Game.stats.refresh()
			var b := s.best_wave_ever / 10 * 10
			var own := 0.0
			var secs := 0.0
			var lost := 0
			for w: int in [b - 6, b - 4, b]:
				for n in seeds:
					if not _wins(s, w, tough, n): lost += 1
					secs += Game.sim.wave_time
					var all := BigNum.ZERO
					var mine := BigNum.ZERO
					for f in Game.sim.fighters: all = all.add(f.dealt)
					all = all.add(Game.sim.struct_damage)
					for x in Game.sim.structures: if asis or x.def.id == type: mine = mine.add(x.dealt)
					if all.signum() > 0: own += mine.div(all).to_float()
			row.append("%-9s own %5.1f%% %6.1f s%s" % [c if not c.is_empty() else "none", own / (3 * seeds) * 100.0, secs / (3 * seeds), " LOST %d" % lost if lost > 0 else ""])
		print("CRAFT %-18s %s  (%.0f s)" % [type, " | ".join(row), (Time.get_ticks_msec() - t0) / 1000.0])
	Game.running = false
	get_tree().quit()


func _wins(s: PlayerState, w: int, tough: float, n: int) -> bool:
	var sim: CombatSim = Game.sim
	seed(n * 100 + 7)
	sim.setup(Content.realm_index(w), Game.fighters.lanes_open(), w + n)
	sim.sync_units(s.formation, s.structures)
	var e := EncounterDirector.build(w, w + n, sim.routes.size(), w, Waves.mods(w))
	e.hp = e.hp.mul(BigNum.from_log10(tough))
	e.dmg = e.dmg.mul(BigNum.from_log10(tough))
	if w % 10 == 0: sim._trail = 90
	sim.start_wave(e)
	while sim.phase == CombatSim.Phase.FIGHT and sim.wave_time < 150.0:
		sim.tick()
		sim.events.clear()
	return sim.phase == CombatSim.Phase.CLEARED
