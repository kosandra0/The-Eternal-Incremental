extends Node
## Headless auto-player used to tune pacing.
## --start=WAVE begins with an estimated state for that wave (see _settle) instead of a new game, to sample the pace far along the road.
## --load=FILE goes on from a checkpoint of an earlier run, --save=FILE writes one at the end and --marks=100,200 one more at each of
## these best waves (FILE.w100). Far stretches should start from such played states: estimated ones are far too strong.
## Options: --minutes=N (real minutes at the given speed) --speed=N --rebirth=WAVE --budget=SECONDS (wall clock) --seed=N --quiet

var speed := 2
var minutes := 60.0
var rebirth_at := 0
var patience := 360.0		# simulated seconds without a new best wave before the bot renews
var budget := 55.0
var quiet := false
var lodge := false
var log_every := 5
var start := 1
var veteran := false
var resets := 8
var buy_speeds := false		# starts at 1x and buys every speed as soon as it can
var _real := 0.0
var _looks := 0
var climb := false
var _climb_t := 0.0
var _usec := [0, 0, 0]		# where the computing time goes: fighting, services, the robot itself
var load_from := ""
var save_to := ""
var marks: Array = []
var plan := "auto"			# --plan=ID, none, or auto: the usual choice of the robot
var guests := true
var relics := true
var fails := false
var expansions := false		# --packs: buys every expansion once its wave is reached and the gems are there, and wins a chapter of a tale every five minutes

var _t := 0.0
var _next_log := 1
var _hold_at := 0
var _defeats_seen := 0
var _bosses := {}
var _clears := 0
var _reb_time := 0.0
var _best_seen := 0
var _best_t := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		match p[0]:
			"speed": speed = int(p[1])
			"minutes": minutes = float(p[1])
			"rebirth": rebirth_at = int(p[1])
			"patience": patience = float(p[1])
			"budget": budget = float(p[1])
			"quiet": quiet = true
			"lodge": lodge = true		# with --load: the Research Lodge stands, to see what its absence costs
			"climb": climb = true
			"plan": plan = p[1]
			"noguests": guests = false
			"norelics": relics = false
			"fails": fails = true
			"packs": expansions = true
			"noskies": Content.sky_data.share = 0
			"buyspeeds":
				buy_speeds = true
				speed = 1
			"veteran": veteran = true
			"resets":
				resets = int(p[1])
				veteran = resets > 1
			"start": start = int(p[1])
			"load": load_from = p[1]
			"save": save_to = p[1]
			"marks": marks = Array(p[1].split(",")).map(func(x: String) -> int: return int(x))
			"calc":
				_calc(p[1].split(","))
				return
			"wave":		# --wave=key=value changes a number of data/waves/bands.json
				Waves.data()[p[1]] = float(p[2])
			"every": log_every = int(p[1])
			"seed": seed(int(p[1]))
			"set":		# --set=enemy.hp_growth=1.16
				var path := p[1].split(".")
				var d: Variant = Content.balance
				for i in path.size() - 1: d = d[path[i]]
				d[path[-1]] = JSON.parse_string(p[2])
	Settings.safe_mode = true
	Settings.values["game.auto_wave"] = true
	if expansions: PackFiles.mount_all()
	Game.set_process(false)
	Game.new_game()
	if not load_from.is_empty(): _resume()
	elif start > 1:
		_settle(start)
		_ledger()
		_parts()
	Events.wave_completed.connect(func(_w: int) -> void: _clears += 1)
	Events.boss_defeated.connect(func(id: String, first: bool) -> void:
		if first: print("   boss %s  at %s  fight %.0fs" % [Content.bosses[id].name, _clock(), Game.sim.wave_time]))
	# boss clear rate by stretch of waves: [won, lost]
	Events.wave_completed.connect(func(w: int) -> void: if w % 10 == 0: _boss_result(w, 0))
	Events.wave_failed.connect(func(w: int) -> void: if w % 10 == 0: _boss_result(w, 1))
	Events.wave_failed.connect(func(w: int) -> void:
		if fails: print("FAIL w%d at %s after %.0fs%s  lanes %s  fallen %d of %d  best up %s" % [w, _clock(), Game.sim.wave_time, " boss" if Waves.is_boss(w) else "", ", ".join(range(Game.fighters.lanes_open()).map(func(l: int) -> String: return "%+.1f" % _lane(l, w))),
			Game.sim.fighters.filter(func(f: SimUnits.Fighter) -> bool: return not f.alive).size(), Game.sim.fighters.size(), NumberFormat.fmt(Game.stats.mods.total("dmg:all"))]))
	var first := Game.state.best_wave_ever
	_next_log = first + log_every
	if load_from.is_empty(): _best_seen = first
	marks = marks.filter(func(x: int) -> bool: return x > first)
	var begun := _t
	var t0 := Time.get_ticks_msec()
	var ticks := 0
	while (_t - begun) / 60.0 / speed < minutes and Time.get_ticks_msec() - t0 < budget * 1000.0:
		var u := Time.get_ticks_usec()
		var n := maxi(40, 20 * speed)		# one look per second of real time, two at 1x: about what a busy person does
		for i in n:
			Game.step_tick()
			ticks += 1
			if i % 5 == 0: Game._drain()
			_t += CombatSim.TICK
			_real += CombatSim.TICK / speed
			Game.sim.events.clear()
		_usec[0] += Time.get_ticks_usec() - u
		u = Time.get_ticks_usec()
		Game.step_realtime(n * CombatSim.TICK / speed)
		_usec[1] += Time.get_ticks_usec() - u
		u = Time.get_ticks_usec()
		Game._autosave = 0.0
		act()
		_usec[2] += Time.get_ticks_usec() - u
		_log()
		while not marks.is_empty() and Game.state.best_wave_ever >= int(marks[0]): _keep("%s.w%d" % [save_to, marks.pop_front()])
	var wall := (Time.get_ticks_msec() - t0) / 1000.0
	if not save_to.is_empty(): _keep(save_to)
	_ledger()
	_parts()
	_squad()
	var table := Game.damage_table()
	print("DAMAGE since the start of this run, log10: ", ", ".join(table.slice(0, 8).map(func(r: Array) -> String: return "%s %.1f" % [Content.fighters[r[0]].name if Content.fighters.has(r[0]) else r[0], (r[1] as BigNum).log10f()])))
	var all := BigNum.ZERO
	for r: Array in table: all = all.add(r[1])
	print("SHARE wave %d structures %.1f%% of all damage; tower upgrades 10^%.1f, best family 10^%.1f" % [Game.state.wave, 100.0 * Game.sim.struct_damage.div(all).to_float() if all.signum() > 0 else 0.0, Game.stats.mods.total("sdmg:archer_tower").log10f(), Game.stats._best_family()])
	print("TOWERS ", ", ".join(Game.sim.structures.map(func(x: SimUnits.Structure) -> String: return "%s L%d %.1f" % [x.def.id, x.level, x.dmg.log10f()])), "; hits against one enemy 10^%.1f" % EncounterDirector.hp_unit(Game.state.wave).log10f())
	print("RENEWAL seeds earned %s (damage x%s), perks %s, synergies %s" % [NumberFormat.fmt(Game.prestige.earned("rebirth")), NumberFormat.fmt(Game.stats.prestige_mult()), Game.state.perks, Game.stats.active_synergies])
	for gain: bool in [true, false]:
		print("COINS %s: %s" % ["from" if gain else "for", ", ".join(Game.tracker.flow("coins", gain).slice(0, 8).map(func(r: Array) -> String:
			return "%s %.1f%%" % [r[0], 100.0 * (r[1] as BigNum).div((Game.economy.shares("coins", gain).reduce(func(a: BigNum, b: Array) -> BigNum: return a.add(b[1]), BigNum.ZERO))).to_float()]))])
	for k: int in _bosses: print("BOSSES waves %d to %d: %d won, %d lost = %.0f%%" % [k * 50 + 1, k * 50 + 50, _bosses[k][0], _bosses[k][1], 100.0 * _bosses[k][0] / (_bosses[k][0] + _bosses[k][1])])
	print("OFFLINE one hour pays %.0f%% of an hour played at 1x speed, for at most %.0f h" % [Game.idle.efficiency() * 100.0, Game.idle.cap_hours()])
	print("TIME fighting %.0f s, services %.0f s, robot %.0f s" % [_usec[0] / 1e6, _usec[1] / 1e6, _usec[2] / 1e6])
	print("END wave %d (best %d) at %s; %d ticks in %.1fs = %.0f ticks/s; rebirths %d" % [Game.state.wave, Game.state.best_wave_ever, _clock(), ticks, wall, ticks / wall, Game.state.rebirths_total])
	if start > 1:
		var h := (_t - begun) / speed / 3600.0
		print("PACE from %d: %d waves in %.2f h at %dx = %.0f waves per hour; ratio %s; defeats %d" % [start, Game.state.best_wave_ever - first, h, speed,
			(Game.state.best_wave_ever - first) / h, NumberFormat.fmt(Game.stats.squad_dps().div(EncounterDirector.hp_unit(Game.state.best_wave_ever))), Game.state.stat_int("defeats")])
	else: summary()
	get_tree().quit()


const CARRY := ["speed", "_t", "_real", "_reb_time", "_best_seen", "_best_t", "_bosses"]


## Checkpoint: the whole player state and the clocks of the robot.
func _keep(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_var({"state": Game.state.to_dict(), "bot": CARRY.map(func(k: String) -> Variant: return get(k))})


func _resume() -> void:
	var d: Dictionary = FileAccess.open(load_from, FileAccess.READ).get_var()
	if lodge: d.state.hq["research_lodge"] = maxi(1, int(d.state.hq.get("research_lodge", 0)))
	Game._attach(PlayerState.from_dict(d.state))
	Game.begin()
	for i in CARRY.size(): set(CARRY[i], d.bot[i])
	if speed > 1: Game.set_speed(speed)
	print("RESUME wave %d, best %d, at %s, %dx, strength %s" % [Game.state.wave, Game.state.best_wave_ever, _clock(), speed, NumberFormat.fmt(Game.stats.squad_dps().div(EncounterDirector.hp_unit(Game.state.best_wave_ever + 1)))])


## Worth it when the pay makes the company at least half as strong again, or when nothing else has helped for long.
func _worth(layer: String) -> bool:
	if _t - _best_t > patience * 5.0: return true
	var b: Dictionary = Content.balance.prestige
	var per := float(b.seed_dmg) * (1.0 + Game.stats.mods.sum("seed_power")) if layer == "rebirth" else float(b.sigil_dmg)
	var had := Game.prestige.earned(layer).mulf(per).add(BigNum.ONE)
	return Game.prestige.payout(layer).mulf(per).gt(had.mulf(0.5))


## An estimate, not a played save: everything a player at this wave would have earned in Coins is granted and spent by the
## same rules the bot always follows. Research that opened before two thirds of the wave is half done; one rebirth at
## this wave is behind the player. Materials come from the same number of waves without side activities.
func _settle(w: int) -> void:
	var s := Game.state
	s.wave = w
	s.best_wave = w - 1
	s.best_wave_ever = w - 1
	s.rebirths_total = 1
	s.tutorial_done = true
	Game.milestones.check(true)
	Game.stats.dirty = true
	var seeds := Game.prestige.payout("rebirth")
	if veteran:		# `resets` rebirths (8 unless given), one ascension and, once open, one transcendence behind the player; shops and mastery as far as waves pay
		seeds = seeds.mulf(float(resets))
		s.flags["cycle_seeds"] = seeds
		s.rebirths = resets
		if w > 160:
			Game.economy.grant("ancient_sigils", Game.prestige.payout("ascension"), "test")
			s.stats["ascensions"] = 1
		if w > 400:
			s.flags["cycle_sigils"] = Game.economy.balance("ancient_sigils").mulf(4.0)
			Game.economy.grant("eternal_essence", Game.prestige.payout("transcendence"), "test")
			s.transcendences = 1
		for c: String in ["contract_seals", "rift_shards", "chronal_marks", "star_charts", "eternal_sigils", "crucible_embers"]: Game.economy.grant(c, BigNum.of(maxf(0.0, w - 100) * 0.05), "test")
	Game.economy.grant("renewal_seeds", seeds, "test")
	for id: String in Content.perks:
		while (veteran or Content.perks[id].layer == "rebirth") and Game.prestige.perk_buy(id): pass
	for h: String in Content.hq_order:
		if Game.build.hq_unlocked(h): s.hq[h] = mini(20, 2 + w / 60)
	for id: String in Content.research:
		if int(Content.research[id].wave) < w * 2 / 3: s.research[id] = ceili(int(Content.research[id].max) * 0.5)
	for x: Dictionary in Content.speeds:
		if int(x.x) > 1 and int(x.x) <= speed: s.speeds.append(int(x.x))
	for c: String in ["timber", "stone", "iron", "arcane_dust", "essence"]: Game.economy.grant(c, BigNum.of((w * w * 0.4 + 200.0 * w) * (1.0 if w <= 250 else 1e9)), "test")		# past wave 250 material upgrades stand at their open ranks
	Game.economy.grant("training_manuals", BigNum.of(w * 0.4 if w <= 250 else 1e6), "test")
	Game.economy.grant("boss_sigils", BigNum.of(w * 0.15), "test")
	# every upgrade branch is open: research done, a formation bonus seen and a fighter with some mastery
	s.stats["research"] = maxi(3, s.research.size() * 3)
	s.stats["best_mastery"] = maxi(5, StatService.mastery_level(w * 1.3 * 0.5))
	s.flags["synergy"] = true
	Game.stats.refresh()
	# Coins of all earlier waves, in units of the last one
	var sum := BigNum.ZERO
	for i in range(maxi(1, w - 4000), w): sum = sum.add(EncounterDirector.coin_unit(i))
	Game.fighters.auto_formation()
	for turn in 6:		# income grows with what it buys, so the purse is topped up in rounds
		Game.stats.refresh()
		Game.economy.grant("coins", sum.mulf(1.0 / 6.0).mul(Game.stats.mods.total("wave_bonus").mulf(float(Content.balance.wave.clear_bonus)).add(BigNum.of(28.0))).mul(Game.stats.mods.total("coin_gain")), "test")
		Game.economy.grant("fighter_xp", EncounterDirector.xp_unit(w).mulf(5.0 * w).mul(Game.stats.mods.total("xp_gain")), "test")
		for i in 400:
			var had := Game.economy.balance("coins")
			_spend()
			if Game.economy.balance("coins").eq(had): break
	for id: String in s.fighters: s.fighters[id]["mastery"] = w * 1.3 * 0.5
	if int(s.hq.get("smithy", 0)) > 0:		# the finds of the last stretch, worn by whoever stands in the field
		for i in 60: Game.items.create(w)
		for id: String in Game.fighters.deployed(): Game.items.quick_equip(id)
	Game.stats.dirty = true
	Game.stats.refresh()
	print("START wave %d: %d fighters, top level %d, ranks %d, ratio %s" % [w, s.fighters.size(), s.fighters.values().map(func(x: Dictionary) -> int: return x.level).max(),
		s.upgrades.values().reduce(func(a: int, b: int) -> int: return a + b, 0), NumberFormat.fmt(Game.stats.squad_dps().div(EncounterDirector.hp_unit(w)))])
	Game.go_to_wave(w)


## Prints the balance of an estimated state at several waves without fighting: orders of magnitude by which the squad's
## damage exceeds one enemy, and its front row and the gate exceed one hit.
func _calc(waves: PackedStringArray) -> void:
	Settings.safe_mode = true
	Game.set_process(false)
	for x: String in waves:
		var w := int(x)
		Game.new_game()
		_settle(w)
		var front := BigNum.ZERO
		for id: String in Game.fighters.deployed():
			if Content.fighters[id].row == "front": front = front.add(Game.stats.fighter(id).hp)
		var d := EncounterDirector.dmg_unit(w)
		_parts()
		print("CALC %6d  enemy 1e%.0f  weakest lane %+.1f  damage %+.1f (median level %d)  front %+.1f  gate %+.1f  coins/wave %+.1f  tiers %d  newest %d" % [w, Waves.hp_log(w), _weakest_lane(w), Game.stats.squad_dps().div(EncounterDirector.hp_unit(w)).log10f(), _median(),
			front.div(d).log10f() if front.signum() > 0 else -99.0, Game.stats.gate_hp().div(d).log10f(), Game.stats.mods.total("coin_gain").log10f(), Waves.tiers(w),
			Game.fighters.deployed().map(func(i: String) -> int: return int(Content.fighters[i].wave)).max()])
	get_tree().quit()


## Orders of magnitude by which the damage of the weakest lane exceeds one enemy. One hero guards only one lane.
func _weakest_lane(w: int) -> float:
	var worst := INF
	for l in Game.fighters.lanes_open(): worst = minf(worst, _lane(l, w))
	return worst


func _lane(l: int, w: int) -> float:
	var t := BigNum.ZERO
	for id: String in Game.fighters.lane_ids(l): t = t.add(Game.stats.fighter(id).theoretical_dps())
	return t.div(EncounterDirector.hp_unit(w)).log10f() if t.signum() > 0 else -99.0


func _median() -> int:
	var l: Array = Game.fighters.deployed().map(func(i: String) -> int: return int(Game.state.fighters[i].level))
	l.sort()
	return l[l.size() / 2]


const KEEP := 0.97		# of the purse kept at each purchase: small steps, so that no kind of growth starves the others


## One round of careful spending with whole batches, used to build the starting state.
func _spend() -> void:
	var g := Game
	var had := g.state.fighters.size()
	var offers: Array = g.fighters.offers()
	offers.sort_custom(func(x: String, y: String) -> bool: return int(Content.fighters[x].wave) > int(Content.fighters[y].wave))
	for id: String in offers.slice(0, 40):
		if g.state.fighters.size() - had > 6: break
		g.fighters.recruit(id)
	g.fighters.auto_formation()
	for id: String in g.fighters.deployed():
		if g.fighters.can_evolve(id): g.fighters.evolve(id)
		var n: int = g.fighters.level_affordable(id, KEEP)
		if n > 0: g.fighters.level_up(id, n)
	for fam: String in Content.families:
		if not g.upgrades.family_unlocked(fam): continue
		for b in range(1, 9):
			if not g.upgrades.exists(fam, b) or not g.upgrades.lock_reason(fam, b).is_empty(): continue
			var n: int = g.upgrades.affordable(fam, b, KEEP)
			if n > 0: g.upgrades.buy(fam, b, n)
	var k: int = g.build.gate_affordable(KEEP)
	if k > 0: g.build.gate_up(k)


func _clock() -> String:
	return NumberFormat.clock(_real)


func _log() -> void:
	if quiet: return
	var s := Game.state
	if climb and _real - _climb_t >= 30.0:		# --climb: a line every half minute of real time, also below the record
		_climb_t = _real
		print("CLIMB %s wave %d%s spare %+.1f stride %d last fight %.0fs gate %.0f%% L%d median L%d coins %s (next level %s) defeats %d" % [_clock(), s.wave, " HOLD" if Game.hold else "", Game.spare_strength(), Game.last_stride, Game.sim.wave_time,
			100.0 * Game.sim.gate_hp.div(Game.sim.gate_max).to_float(), s.fighters.values().map(func(x: Dictionary) -> int: return x.level).max(), _median(), NumberFormat.fmt(Game.economy.balance("coins")),
			NumberFormat.fmt(Game.fighters.level_cost(Game.fighters.deployed()[0], 1).coins), s.stat_int("defeats")])
	if s.best_wave_ever >= _next_log or (s.best_wave == 0 and false):
		_next_log = (s.best_wave_ever / log_every + 1) * log_every
		print("w%3d %8s lane %+.1f coins %-8s dps %-8s ratio %-6s hp %-6s top L%-3d ranks %-4d up x%-6s f %2d/%2d def %3d wave %.0fs" % [s.best_wave_ever, _clock(), _weakest_lane(s.best_wave_ever), NumberFormat.fmt(Game.economy.balance("coins")),
			NumberFormat.fmt(Game.stats.squad_dps()), NumberFormat.fmt(Game.stats.squad_dps().div(EncounterDirector.hp_unit(s.best_wave_ever))),
			NumberFormat.fmt(_squad_hp().div(EncounterDirector.dmg_unit(s.best_wave_ever))),
			s.fighters.values().map(func(x: Dictionary) -> int: return x.level).max(), s.upgrades.values().reduce(func(a: int, b: int) -> int: return a + b, 0), NumberFormat.fmt(Game.stats.mods.total("dmg:all")),
			Game.fighters.deployed().size(), s.fighters.size(), s.stat_int("defeats"), Game.sim.wave_time])
		if start > 1: _parts()


func _squad_hp() -> BigNum:
	var t := BigNum.ZERO
	for f in Game.sim.fighters:
		if f.front: t = t.add(f.max_hp)
	return t


func act() -> void:
	var g := Game
	if Game.hold and _clears >= 4:
		_clears = 0
		Game.request_advance()
	elif not Game.hold:
		_clears = 0
	# commander skills
	if g.boss() != null:
		for k: String in Game.SKILLS:
			g.use_skill(k)
	if g.state.best_wave > _best_seen or g.state.best_wave < _best_seen - 5:
		_best_seen = g.state.best_wave
		_best_t = _t
	var stuck := (_t - _best_t) > patience
	if rebirth_at > 0 and stuck and g.prestige.missing("ascension").is_empty() and _worth("ascension"):
		print(">> ASCENSION at %s  best wave %d  sigils +%s" % [_clock(), g.state.best_wave_ever, NumberFormat.fmt(g.prestige.payout("ascension"))])
		_reb_time = _t
		g.prestige.commit("ascension")
		for id: String in Content.perks:
			while g.prestige.perk_buy(id): pass
		return
	if rebirth_at > 0 and stuck and g.prestige.missing("rebirth").is_empty() and _worth("rebirth"):
		var p: BigNum = g.prestige.payout("rebirth")
		print(">> REBIRTH at %s  wave %d  seeds +%s  (run %s)" % [_clock(), g.state.best_wave, NumberFormat.fmt(p), NumberFormat.clock((_t - _reb_time) / speed)])
		_reb_time = _t
		g.prestige.commit("rebirth")
		for id: String in Content.perks:
			while g.prestige.perk_buy(id): pass
		return
	var changed := false
	for id: String in Content.fighter_order:
		if not g.fighters.owned(id) and g.fighters.recruit_unlocked(id) and g.fighters.recruit(id):
			changed = true
	if changed or _looks % 60 == 0 or g.fighters.deployed().size() < mini(g.fighters.deploy_limit(), g.state.fighters.size()):
		g.fighters.auto_formation()
	var dep: Array = g.fighters.deployed()
	for id: String in dep:
		if g.fighters.can_evolve(id): g.fighters.evolve(id)
		if g.fighters.can_ascend(id): g.fighters.ascend(id)
		if _looks % 10 == 0 and g.state.items.size() > 0: g.items.quick_equip(id)
	# speeds next: like a person, the bot saves for a speed that is less than four minutes of income away
	if buy_speeds:
		for t: Dictionary in Content.speeds:
			var x := int(t.x)
			if g.speeds.owned(x) or not g.speeds.wave_met(x): continue
			if g.speeds.buy(x):
				speed = x
				g.set_speed(x)
				print("   speed %dx at real %s, wave %d, best %d" % [x, NumberFormat.clock(_real), g.state.wave, g.state.best_wave_ever])
			elif (g.speeds.cost(x).coins as BigNum).lt(g.idle.coins_per_second().mulf(240.0)): return
			break
	_chores()
	_coins(dep)


## What a person looks after now and then.
func _chores() -> void:
	_looks += 1
	if _looks % 5 != 0: return
	var g := Game
	g.state.automation.wayside = guests
	if expansions:
		for id: String in Content.packs:
			if g.packs.buy(id): print("   expansion %s at %s, wave %d" % [id, _clock(), g.state.wave])
		if _looks % 300 == 0:
			for id: String in Content.packs_on:
				if g.packs.chapter(id) < 5:
					g.packs.won("%s:%d" % [id, g.packs.chapter(id)])
					break
	if plan == "auto":
		g.plans.choose("gates") if g.plans.known("gates") else g.plans.choose("watch")
		g.plans.choose("stag", true)
	else: g.plans.choose(plan)
	# structures first: they use their own materials
	for lane in g.fighters.lanes_open():
		for plot in g.build.plots_open():
			if g.build.structure_at(lane, plot).is_empty():
				var want: Array = ["archer_tower", "resource_outpost" if lane == 0 else "cannon_tower", "healing_station", "cannon_tower"]
				g.build.build(lane, plot, want[plot % 4])
			else:
				g.build.upgrade(lane, plot, 1)
				var st: Dictionary = g.build.structure_at(lane, plot)
				if st.get("craft", "") == "": g.build.choose_craft(lane, plot, Content.structure_data.crafts[st.type][0].id)
	for id: String in Content.hq_order:
		if g.build.hq_unlocked(id): g.build.hq_upgrade(id)
	if g.research.open():
		for id: String in Content.research:
			if g.research.start(id).is_empty(): break
	if relics: _relics()
	if g.items.can_craft(): g.items.craft()


## Relics a player would reach for when the squad has to grow stronger, best first.
const RELICS := ["REL-12", "REL-04", "REL-13", "REL-19", "REL-14", "REL-05", "REL-17", "REL-24", "REL-23", "REL-10", "REL-20", "REL-18"]


func _relics() -> void:
	var it := Game.items
	var want := RELICS.filter(func(id: String) -> bool: return it.relic_known(id)).slice(0, it.relic_slots())
	for id: String in want: it.relic_upgrade(id)
	for id: String in Game.state.relics_worn.duplicate():
		if not id in want: it.relic_wear(id)
	for id: String in want:
		if Game.state.relics.has(id) and not id in Game.state.relics_worn: it.relic_wear(id)


func _coins(dep: Array) -> void:
	var g := Game
	# first the bargains: every upgrade whose next rank costs less than a fiftieth of the purse, as many ranks as that buys ("Max")
	for fam: String in Content.families if _looks % 3 == 0 else {}:
		if not g.upgrades.family_unlocked(fam): continue
		for b in range(1, 9):
			if not g.upgrades.exists(fam, b) or not g.upgrades.lock_reason(fam, b).is_empty(): continue
			var n: int = g.upgrades.affordable(fam, b, 0.98)
			if n > 0: g.upgrades.buy(fam, b, n)
	# then levels, the cheapest fighter first, and the cheapest of the dearer upgrades
	for i in 8:
		dep.sort_custom(func(a: String, b: String) -> bool: return (g.fighters.level_cost(a, 1).coins as BigNum).lt(g.fighters.level_cost(b, 1).coins))
		if dep.size() > 0:
			var n: int = g.fighters.level_affordable(dep[0], 0.8)
			if n <= 0: n = mini(1, g.fighters.level_affordable(dep[0], 0.3))
			if n <= 0: break
			g.fighters.level_up(dep[0], n)
	# every upgrade within half the purse is priced once per look, the six cheapest are bought
	var offers: Array = []
	for fam: String in Content.families:
		if not g.upgrades.family_unlocked(fam): continue
		var cur: String = Content.families[fam].currency
		var half: BigNum = g.economy.balance(cur).mulf(0.5)
		for b in range(1, 9):
			if not g.upgrades.exists(fam, b) or g.upgrades.rank(fam, b) >= g.upgrades.max_rank(fam, b) or not g.upgrades.lock_reason(fam, b).is_empty(): continue
			var c: BigNum = g.upgrades.cost(fam, b, 1)[cur]
			if c.lte(half): offers.append([c.log10f() if c.signum() > 0 else 0.0, fam, b])
	offers.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for k in 6:
		if offers.is_empty(): break
		var o: Array = offers[0]
		var cur: String = Content.families[o[1]].currency
		if g.upgrades.buy(o[1], o[2], 1) == 0 or g.upgrades.rank(o[1], o[2]) >= g.upgrades.max_rank(o[1], o[2]): offers.pop_front()
		else:
			var c: BigNum = g.upgrades.cost(o[1], o[2], 1)[cur]
			o[0] = c.log10f()
			if c.gt(g.economy.balance(cur).mulf(0.5)): offers.pop_front()
			offers.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	if g.build.gate_affordable(0.6) > 0: g.build.gate_up(1)


## What was bought with which currency, to see which kind of growth carries a stretch of the road.
func _ledger() -> void:
	var by := {}
	for k: String in Game.state.upgrades:
		var fam := k.get_slice(":", 0)
		by[fam] = int(by.get(fam, 0)) + int(Game.state.upgrades[k])
	print("LEDGER ranks: ", ", ".join(by.keys().map(func(f: String) -> String: return "%s(%s) %d" % [f, Content.families[f].currency if Content.families.has(f) else "?", by[f]])))
	print("LEDGER held: ", ", ".join(Content.currency_order.filter(func(c: String) -> bool: return Game.economy.balance(c).signum() > 0).map(func(c: String) -> String: return "%s %s" % [c, NumberFormat.fmt(Game.economy.balance(c))])))
	print("LEDGER gains: materials x%s, coins x%s; structures %s" % [NumberFormat.fmt(Game.stats.mods.total("material_gain")), NumberFormat.fmt(Game.stats.mods.total("coin_gain")), str(Game.state.structures.values().map(func(x: Dictionary) -> String: return "%s %d" % [x.type, x.level])).left(260)])
	for c: String in ["timber", "arcane_dust", "essence"]:
		print("LEDGER %s from: %s" % [c, ", ".join(Game.tracker.flow(c, true).slice(0, 5).map(func(x: Array) -> String: return "%s %s" % [x[0], NumberFormat.fmt(x[1])]))])


## The damage of the strongest fighter as orders of magnitude per factor.
func _parts() -> void:
	var id := ""
	for f: String in Game.fighters.deployed():
		if id.is_empty() or Game.stats.fighter(f).theoretical_dps().gt(Game.stats.fighter(id).theoretical_dps()): id = f
	var d: Dictionary = Content.fighters[id]
	var i: Dictionary = Game.state.fighters[id]
	var b: Dictionary = Content.balance.fighter
	var m := Game.stats.mods
	var fam := 0.0
	fam = Game.stats.family_mult(d).log10f()
	var gear: Dictionary = Game.items.equipped_stats(i)
	var p := {"unlock": StatService.unlock_power(d).log10f(), "level": StatService.level_mult(i.level).log10f(), "evolution": BigNum.powi(b.evolve_mult, i.evo).log10f(), "rank": BigNum.powi(b.ascend_mult, i.rank).log10f(),
		"all": m.total("dmg:all").log10f(), "lane": m.total("lane_dmg").log10f(), "families": fam, "prestige": Game.stats.prestige_mult().log10f(), "power": m.sum("dmg_power"),
		"gear": log((1.0 + float(gear.get("dmg", 0.0))) * (1.0 + float(gear.get("x:dmg", 0.0)))) / log(10.0), "crit": log(1.0 + Game.stats.fighter(id).crit * Game.stats.fighter(id).critdmg) / log(10.0)}
	print("PARTS w%d enemy %.1f damage %.1f %s of wave %d L%d: %s" % [Game.state.best_wave_ever, Waves.hp_log(Game.state.best_wave_ever), Game.stats.squad_dps().log10f(), d.name, d.wave, i.level, ", ".join(p.keys().map(func(k: String) -> String: return "%s %.1f" % [k, p[k]]))])


## One line per deployed fighter: what each brings, to see why one squad outgrows another.
func _squad() -> void:
	for l in Game.fighters.lanes_open():
		for id: String in Game.fighters.lane_ids(l):
			var d: Dictionary = Content.fighters[id]
			print("SQUAD lane %d %-22s wave %3d %s %-9s L%-3d dps %.1f families %.1f %s" % [l + 1, d.name, d.wave, d.row, d.element, Game.state.fighters[id].level, Game.stats.fighter(id).theoretical_dps().log10f(), Game.stats.family_mult(d).log10f(), d.families])


func summary() -> void:
	var s := Game.state
	var out := PackedStringArray()
	for k: String in s.currencies: out.append("%s=%s" % [k, NumberFormat.fmt(s.currencies[k])])
	print("currencies: ", ", ".join(out))
	out.clear()
	for id: String in s.fighters: out.append("%s L%d e%d r%d" % [Content.fighters[id].name, s.fighters[id].level, s.fighters[id].evo, s.fighters[id].rank])
	print("fighters: ", ", ".join(out))
	print("hq: ", s.hq, " research levels: ", s.research.size(), " upgrades ranks: ", s.upgrades.values().reduce(func(a: int, b: int) -> int: return a + b, 0), " gate ", s.gate_level)
	out.clear()
	for r: Array in Game.damage_table(): out.append("%s %s" % [Content.fighters[r[0]].name if Content.fighters.has(r[0]) else r[0], NumberFormat.fmt(r[1])])
	print("damage: ", ", ".join(out))


func _boss_result(w: int, lost: int) -> void:
	var k := (w - 1) / 50
	if not _bosses.has(k): _bosses[k] = [0, 0]
	_bosses[k][lost] += 1
