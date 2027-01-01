extends Node
## Packs checkpoints of the robot (tests/balance_bot.gd --save, --marks) as practice games: --profile=NAME --from=FOLDER
## Every game of data/practice/practice.json with a file is read from FOLDER/<id>.

func _ready() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="): from = a.trim_prefix("--from=")
	for g: Dictionary in PracticeGames.games():
		if str(g.get("file", "")).is_empty(): continue
		var d: Dictionary = FileAccess.open(from.path_join(g.id), FileAccess.READ).get_var()
		var s := PlayerState.from_dict(d.state)
		s.snapshot = {}
		s.claimed_snapshots = []
		s.festival = {}
		s.auto_log = []
		s.timeline = s.timeline.slice(-120)
		s.tutorial_done = true
		s.wave = s.best_wave + 1
		for c: String in g.get("gift", {}):
			s.currencies[c] = (s.currencies.get(c, BigNum.ZERO) as BigNum).add(BigNum.of(float(g.gift[c])))
		var f := FileAccess.open("res://data/practice/" + g.file, FileAccess.WRITE)
		f.store_string(JSON.stringify({"schema": PlayerState.SCHEMA, "state": s.to_dict()}, "", true, true))
		print("%s: wave %d, best %d, %d fighters, %d bytes" % [g.id, s.wave, s.best_wave_ever, s.fighters.size(), f.get_length()])
	get_tree().quit()
