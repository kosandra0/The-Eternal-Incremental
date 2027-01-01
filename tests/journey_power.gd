extends Node
## Tool: how strong the best reserve teams of saved robot games are for every region. --load=<checkpoint>,<checkpoint>


func _ready() -> void:
	Settings.safe_mode = true
	Game.set_process(false)
	var files: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--load="): files = Array(a.trim_prefix("--load=").split(","))
	for file: String in files:
		var d: Dictionary = FileAccess.open(file, FileAccess.READ).get_var()
		var s := PlayerState.from_dict(d.state)
		Game._attach(s)
		Game.stats.refresh()
		var tr := Game.trips
		s.hq["expedition_gate"] = maxi(1, int(s.hq.get("expedition_gate", 0)))
		print("%s wave %d, fighters %d, reserve %d, gate %d, team of %d, mentor level %d" % [file.get_file(), s.best_wave_ever, s.fighters.size(), Game.fighters.reserve().size(), s.hq.expedition_gate, tr.team_size(), tr.mentor_level()])
		for r: Dictionary in Content.mode_data.regions:
			if s.best_wave_ever + 1 < int(r.wave): continue
			var t := tr.best_team(r.id)
			var p := tr.team_power(r.id, t)
			var e := {"region": r.id, "team": t, "power": p, "pace": "steady"}
			var mean := 0.0
			var n := 0
			for x: Dictionary in Content.journey_data.events:
				if x.has("lands") and not r.land in x.lands: continue
				for c: Dictionary in x.choices:
					if float(c.base) >= 1.0: continue
					mean += tr.chance(e, c)
					n += 1
			var share := PackedStringArray()
			var rw := tr.rewards(r.id, p)
			for k: String in rw: share.append("%s %s (have %s)" % [k, NumberFormat.fmt(rw[k]), NumberFormat.fmt(Game.economy.balance(k))])
			print("  %-22s threat %6d  power %4.2f  chance %.2f  find %.2f  %s" % [r.name, int(r.threat), p, mean / maxf(1.0, n), tr.find_chance(r.id), ", ".join(share)])
	get_tree().quit()
