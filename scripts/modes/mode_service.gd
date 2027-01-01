class_name ModeService
extends RefCounted
## Side activities: combat runs (Endless, Boss Rush, Survival, Challenge, Training), and mining.

var game: Node
var state: PlayerState
var trials: TrialService
var run: Dictionary = {}		# active combat run; empty in Main Defense


func _init(g: Node) -> void:
	game = g
	state = g.state
	trials = TrialService.new(g)


func progress(mode: String) -> Dictionary:
	if not state.modes.has(mode):
		state.modes[mode] = {}
	return state.modes[mode]


func unlocked(mode: String) -> bool:
	return state.best_wave_ever + 1 >= int(Content.modes[mode].unlock)


func lock_text(mode: String) -> String:
	return "" if unlocked(mode) else "Reach wave %d in Main Defense" % int(Content.modes[mode].unlock)


func beaten_bosses() -> Array:
	return progress("boss_rush").get("known", [])


# --- combat runs ----------------------------------------------------------------

func begin(mode: String, arg: String = "") -> String:
	if not unlocked(mode):
		return lock_text(mode)
	if game.fighters.deployed().is_empty():
		return "Deploy at least one fighter first."
	run = {"mode": mode, "arg": arg, "step": 0, "time": 0.0, "kills": 0, "rules": {}, "seed": randi(), "over": false, "beaten": []}
	match mode:
		"boss_rush":
			if beaten_bosses().is_empty():
				run = {}
				return "Defeat a boss in Main Defense first."
			run["order"] = Content.bosses.keys().filter(func(b: String) -> bool: return b in beaten_bosses())
		"challenge":
			var c := challenge(arg)
			if state.best_wave_ever + 1 < int(c.wave):
				run = {}
				return "Reach wave %d first." % int(c.wave)
			run.rules = (c.rules as Dictionary).duplicate()
		_:
			if Content.modes[mode].get("trial", false):
				var why := trials.prepare(mode, arg, run)
				if not why.is_empty():
					run = {}
					return why
	progress(mode)["plays"] = int(progress(mode).get("plays", 0)) + 1
	game.enter_mode(mode)
	return ""


func challenge(id: String) -> Dictionary:
	for c: Dictionary in Content.modes.challenge.challenges:
		if c.id == id:
			return c
	return {}


## The next encounter of the current run, or null when the run is complete.
func next_wave(lanes: int) -> WaveDef:
	run.step += 1
	var step: int = run.step
	match run.mode:
		"endless":
			var m: Dictionary = Content.modes.endless
			var d := EncounterDirector.build(step, maxi(1, mini(step + 5, 199)), lanes, run.seed, {} if step % 10 == 0 else {"no_boss": 1})
			var extra := BigNum.powi(float(m.hp_growth) / float(Content.balance.enemy.hp_growth), step).mulf(m.start_scale)
			var anchor := BigNum.powi(1.045, mini(200, state.best_wave_ever)).mul(BigNum.from_log10(Waves.beyond(maxi(1, state.best_wave_ever)) * 0.9))
			d.hp = d.hp.mul(extra).mul(anchor)
			d.dmg = d.dmg.mul(BigNum.powi(1.03, step)).mul(anchor.powf(0.8))
			return d
		"boss_rush":
			if step > run.order.size():
				return null
			var w := maxi(10, Waves.share(state.best_wave_ever, 0.72))
			return EncounterDirector.build(w, w, lanes, run.seed + step, {"boss": run.order[step - 1], "boss_only": 1,
				"enemy_hp": pow(float(Content.modes.boss_rush.hp_step), step - 1) * 0.5})
		"survival":
			var w := maxi(5, Waves.share(state.best_wave_ever, 0.7) + step)
			var mods := {"no_boss": 1}
			for h: Dictionary in hardships():
				for k: String in h.mods:
					if k == "healing":
						game.sim.rules["healing"] = float(h.mods[k])
					elif k == "enemy_armour":
						mods[k] = float(mods.get(k, 0.0)) + float(h.mods[k])
					else:
						mods[k] = float(mods.get(k, 1.0)) * float(h.mods[k])
			return EncounterDirector.build(w, w, lanes, run.seed + step, mods)
		"challenge":
			var c := challenge(run.arg)
			if step > int(c.waves):
				return null
			var w := int(c.wave) + step - 1
			var mods: Dictionary = (c.rules as Dictionary).duplicate()
			mods.erase("double_boss")
			if step == int(c.waves):
				mods["boss"] = Content.realm_for(w).bosses[0]
				if c.rules.has("double_boss"):
					mods["double_boss"] = 1
			else:
				mods["no_boss"] = 1
			return EncounterDirector.build(w, w, lanes, run.seed + step, mods)
	return trials.next_wave(run, lanes) if Content.modes[run.mode].get("trial", false) else null


func wants_choice() -> bool:
	return run.get("mode", "") == "delve" and trials.offer_doors(run)


func take_door(i: int) -> void:
	trials.take_door(run, i)


func hardships() -> Array:
	var m: Dictionary = Content.modes.survival
	return (m.hardships as Array).slice(0, int(float(run.time) / float(m.every)))


## Finishes a run, pays out once and returns the report.
func finish(cleared: bool) -> Dictionary:
	if run.is_empty() or run.over:
		return {}
	run.over = true
	var mode: String = run.mode
	var p := progress(mode)
	var done: int = run.step if cleared else run.step - 1
	var rewards := {}
	var notes: Array[String] = []
	var ms: ModifierSet = game.stats.mods
	match mode:
		"endless":
			var best := int(p.get("best", 0))
			var tokens := 0.0
			for k in range(int(Content.modes.endless.token_every), done + 1, int(Content.modes.endless.token_every)):
				tokens += 1.0 + k / 20.0
			rewards["endless_tokens"] = BigNum.of(floorf(tokens * ms.totalf("endless_tokens")))
			if done > best:
				p["best"] = done
				state.stats["endless_best"] = done
				var manuals := done / 10 - best / 10
				if manuals > 0:
					rewards["training_manuals"] = BigNum.of(manuals)
				notes.append("New record: wave %d" % done)
			run["headline"] = "Held to wave %d" % done
		"boss_rush":
			var n: int = run.beaten.size()
			var now := int(Time.get_unix_time_from_system())
			var full := now - int(p.get("last_full", 0)) >= int(Content.modes.boss_rush.cooldown)
			var share := 1.0 if full else 0.25
			if full and n > 0:
				p["last_full"] = now
			var br := ms.totalf("boss_reward")
			rewards["boss_sigils"] = BigNum.of(ceilf(n * share * br))
			rewards["relic_fragments"] = BigNum.of(ceilf(n * 1.5 * share * br))
			p["best"] = maxi(int(p.get("best", 0)), n)
			run["headline"] = "%d of %d bosses defeated" % [n, run.order.size()]
			if not full:
				notes.append("Reduced rewards: full rewards return 20 minutes after the last full run")
		"survival":
			var t := minf(run.time, Content.modes.survival.limit)
			var marks := floorf(t / 30.0 * (1.0 + t / 600.0) * ms.totalf("survival_reward"))
			rewards["survival_marks"] = BigNum.of(marks)
			rewards["fighter_xp"] = EncounterDirector.xp_unit(maxi(1, state.best_wave_ever)).mulf(t * 0.5).ceilb()
			if cleared:
				rewards["training_manuals"] = BigNum.of(2 + state.best_wave_ever / 60)
			p["best"] = maxf(float(p.get("best", 0.0)), t)
			run["headline"] = "Survived the full ten minutes" if cleared else "Held for " + NumberFormat.clock(t)
		"challenge":
			var c := challenge(run.arg)
			run["headline"] = ("Cleared: " if cleared else "Not cleared: ") + str(c.name)
			if cleared:
				if not p.has("cleared"):
					p["cleared"] = {}
				var first: bool = not p.cleared.has(c.id)
				p.cleared[c.id] = int(p.cleared.get(c.id, 0)) + 1
				rewards["challenge_tokens"] = BigNum.of(ceilf(float(c.tokens) * (1.0 if first else 0.34) * ms.totalf("challenge_reward")))
				if first:
					state.stats["challenges"] = p.cleared.size()
					notes.append("Permanent bonus: " + Content.text_mods(c.bonus))
					game.mark_dirty()
		"training":
			run["headline"] = "Training complete"
		_:
			trials.finish(run, cleared, done, p, rewards, notes)
	for k: String in rewards.keys():
		if (rewards[k] as BigNum).is_zero():
			rewards.erase(k)
		else:
			game.economy.grant(k, rewards[k], mode)
	return {"mode": mode, "headline": run.headline, "rewards": rewards, "notes": notes, "time": run.time, "kills": run.kills,
		"cleared": cleared, "step": done, "fighters": game.damage_table(), "total": game.sim.total_damage}


# --- mining -----------------------------------------------------------------------

func workers_total() -> int:
	var h: int = state.hq.get("mining_workshop", 0)
	return 0 if h == 0 else int(Content.mode_data.mining.workers) + h / 5 + int(game.stats.mods.sum("mining_workers"))


func workers_used() -> int:
	var n := 0
	for k: String in state.mining.workers:
		n += int(state.mining.workers[k])
	return n


func assign(seam: String, delta: int) -> void:
	var cur := int(state.mining.workers.get(seam, 0))
	if delta > 0 and workers_used() >= workers_total():
		return
	state.mining.workers[seam] = maxi(0, cur + delta)


func seam_open(s: Dictionary) -> bool:
	return state.best_wave_ever + 1 >= int(s.wave)


## Units per minute: workers x base rate x output bonuses x engineer bonus.
func seam_rate(s: Dictionary) -> float:
	var eng := 1.0
	for id: String in state.fighters:
		if "engineer" in Content.fighters[id].families:
			eng = 1.15
	return int(state.mining.workers.get(s.id, 0)) * float(s.rate) * game.stats.mods.totalf("mining_output") * game.stats.mods.totalf("material_gain") * eng


func seam_capacity(s: Dictionary) -> float:
	return float(s.rate) * float(Content.mode_data.mining.capacity_minutes) * maxf(1.0, workers_total() * 0.5) * game.stats.mods.totalf("mining_capacity") * game.stats.mods.totalf("mining_output")


func advance(seconds: float) -> void:
	for s: Dictionary in Content.mode_data.seams:
		var rate := seam_rate(s)
		if rate > 0.0:
			var cur := float(state.mining.stored.get(s.id, 0.0))
			var cap := seam_capacity(s)
			if cur < cap:
				state.mining.stored[s.id] = minf(cap, cur + rate * seconds / 60.0)


func mining_ready() -> float:
	var t := 0.0
	for k: String in state.mining.stored:
		t += floorf(state.mining.stored[k])
	return t


func collect_mining() -> Dictionary:
	var out := {}
	for k: String in state.mining.stored.keys():
		var v := floorf(state.mining.stored[k])
		if v >= 1.0:
			state.mining.stored[k] -= v
			out[k] = BigNum.of(v)
			game.economy.grant(k, out[k], "mining")
			state.stats["mined"] = float(state.stats.get("mined", 0.0)) + v
	return out
