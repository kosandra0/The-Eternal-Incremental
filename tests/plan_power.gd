extends Node
## Compares the battle plans: from a checkpoint of the robot (--load=FILE), with everything owned frozen, how much tougher
## (log10 of health and damage) may three ordinary waves and a boss wave be for each plan? --plans=a,b --profile=NAME

func _ready() -> void:
	var file := ""
	var list := PackedStringArray(["none"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--load="): file = a.trim_prefix("--load=")
		if a.begins_with("--plans="): list = a.trim_prefix("--plans=").split(",")
	var quick := "--quick" in OS.get_cmdline_user_args()
	var top := 4.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--top="): top = float(a.trim_prefix("--top="))
	Settings.safe_mode = true
	Game.set_process(false)
	for id in list:
		seed(7)
		var d: Dictionary = FileAccess.open(file, FileAccess.READ).get_var()
		var s := PlayerState.from_dict(d.state)
		s.wayside = {}
		s.plan = "" if id == "none" else id
		if id == "vault":
			s.relics = {"REL-01": 5, "REL-02": 5}
			s.relics_worn = ["REL-01", "REL-02"]
		Game._attach(s)
		Game.begin()
		Game.stats.dirty = true
		Game.stats.refresh()
		# everyone as far trained as the usual squad, so that each plan gets the squad that suits it
		var asis := "--asis" in OS.get_cmdline_user_args()		# keep the squad as it was played
		var lv := Game.fighters.deployed().map(func(i: String) -> int: return int(s.fighters[i].level))
		var ev := Game.fighters.deployed().map(func(i: String) -> int: return int(s.fighters[i].evo))
		lv.sort()
		ev.sort()
		# later fighters start stronger and cost more per level: they keep what they have
		var late := 0
		for f: String in Game.fighters.deployed(): late = maxi(late, int(Content.fighters[f].wave))
		for f: String in s.fighters:
			if int(Content.fighters[f].wave) > late or asis: continue
			s.fighters[f].level = lv[lv.size() / 2]
			s.fighters[f].evo = ev[ev.size() / 2]
		s.currencies["coins"] = BigNum.ZERO
		s.best_wave = 1
		Game.stats.dirty = true
		Game.stats.refresh()
		if not asis: Game.fighters.auto_formation()
		Game.enter_mode("main")
		var sim := Game.sim
		var out := PackedStringArray()
		var t0 := Time.get_ticks_msec()
		var b := s.best_wave_ever / 10 * 10
		for w: int in ([b - 7, b - 4, b - 2, b] if not quick else [b - 4, b]):
			var lo := -2.0
			var hi := top
			for i in (8 if not quick else 6):		# how much tougher (log10) may the wave be?
				var mid := (lo + hi) * 0.5
				if _wins(sim, s, w, mid): lo = mid
				else: hi = mid
			out.append("%+.2f" % lo)
		print("PLAN %-8s ordinary %s  boss %s  squad 10^%.2f  (%.0f s)" % [id, " ".join(out.slice(0, -1)), out[-1], Game.stats.squad_dps().log10f(), (Time.get_ticks_msec() - t0) / 1000.0])
	Game.running = false
	get_tree().quit()


func _wins(sim: CombatSim, s: PlayerState, w: int, tough: float) -> bool:
	sim.setup(Content.realm_index(w), Game.fighters.lanes_open(), w)
	sim.sync_units(s.formation, s.structures)
	var d := EncounterDirector.build(w, w, sim.routes.size(), w, Waves.mods(w))
	d.hp = d.hp.mul(BigNum.from_log10(tough))
	d.dmg = d.dmg.mul(BigNum.from_log10(tough))
	if w % 10 == 0: sim._trail = 90		# what nine waves bring
	sim.start_wave(d)
	while sim.phase == CombatSim.Phase.FIGHT and sim.wave_time < 150.0:
		sim.tick()
		sim.events.clear()
	return sim.phase == CombatSim.Phase.CLEARED
