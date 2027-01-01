extends Node
## Owns the player state and services, advances the simulation clock and turns combat results into progress.

const MAX_TICKS := 24			# bound on ticks in one frame
const BUDGET_USEC := 14000		# time one frame may spend on ticks beyond the first two
const BACKLOG := 0.35			# simulated seconds that may wait; the rest of a stall is dropped as time, never as results
const AUTOSAVE := 30.0
const SKILLS := {
	"rally": {"name": "Rally", "cd": 45.0, "text": "Every fighter attacks 60% faster for 8 seconds."},
	"star": {"name": "Falling Star", "cd": 60.0, "text": "Strikes the densest group for 6 seconds of your squad's damage."},
	"mend": {"name": "Mend", "cd": 75.0, "text": "Restores 35% health to the gate and every standing fighter."}}

var state: PlayerState
var saves: SaveService
var practice := ""				# id of the practice game that is open, "" = the real game
var cloud: CloudSaveProvider = CloudSaveProvider.new()
var economy: EconomyService
var stats: StatService
var upgrades: UpgradeService
var fighters: FighterService
var recruits: RecruitService
var items: ItemService
var build: BuildService
var research: ResearchService
var prestige: PrestigeService
var idle: IdleService
var modes: ModeService
var trips: ExpeditionService
var notes: BestiaryService
var automation: AutomationService
var achievements: AchievementService
var speeds: SpeedService
var milestones: MilestoneService
var tracker: StatTracker
var orders: OrderService
var plans: PlanService
var wayside: WaysideService
var skies: SkyService
var analytics: AnalyticsService
var packs: PackService
var festivals: FestivalService
var waiting := false				# a run waits for the player to choose the next room

var sim: CombatSim
var mode := "main"
var speed := 1
var paused := false
var running := false			# a save is loaded and the battlefield is active
var hold := false				# auto-advance stopped after a defeat
var profile := ""
var skill_cd := {"rally": 0.0, "star": 0.0, "mend": 0.0}
var pending_report: Dictionary = {}
var _owed: Dictionary = {}		# the same report until it is paid: every save pays it first, so closing the game loses nothing
var tick_usec := 0.0			# moving average cost of one tick
var ticks_last_frame := 0
var last_stride := 1			# waves the last clear counted for
var reached_speed := 1.0		# speed the computer really sustained during the last second
var _run_ticks := 0
var _run_time := 0.0
var slow_for := 0.0				# seconds since the last new best wave of this run (not saved)
var _slow_best := 0

var _acc := 0.0
var _slow := 0.0
var _autosave := 0.0
var _sync := false
var _gap := 0.0
var _advance := false
var _hold_clears := 0
var _wave_coins: BigNum = BigNum.ZERO
var _wave_xp: BigNum = BigNum.ZERO
var _away := 0.0
var _dirty_stats := false
var _news: Array = []			# fighters that became available since the last message
var _last_boss_report: Dictionary = {}
var updater: Updater
var closing := Callable()		# asked when the window is closed: true = not now
var _closing := false
var _home: SaveService			# the real save while a practice game is open
var _wanted: Array = []			# practice game to open with the next game page: [id, begin anew]


func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--profile="):
			profile = a.trim_prefix("--profile=")
	saves = SaveService.new(profile)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	get_tree().auto_accept_quit = false
	updater = Updater.new()
	add_child(updater)


# --- lifecycle --------------------------------------------------------------------

func new_game() -> void:
	_attach(PlayerState.fresh())
	_first_fighter()
	begin()


func _first_fighter() -> void:
	fighters.add_fighter("FTR-001")
	state.seen_version = ""
	state.formation[0] = PlayerState._empty_lane()
	state.formation[0][1] = "FTR-001"


func load_game() -> bool:
	var s := saves.load_best()
	if s == null:
		return false
	_attach(s)
	var elapsed := 0.0
	if not state.snapshot.is_empty():
		elapsed = float(int(Time.get_unix_time_from_system()) - int(state.snapshot.time))
	pending_report = idle.prepare()
	_owed = pending_report
	if elapsed > 0.0:
		var used := minf(elapsed, idle.cap_hours() * 3600.0)
		var done := research.advance(used)
		modes.advance(used)
		trips.advance(used, false)
		if not pending_report.is_empty():
			pending_report.research = done
			pending_report.expeditions = state.expeditions.filter(func(e: Dictionary) -> bool: return e.left <= 0.0).size()
	begin()
	return true


func _attach(s: PlayerState) -> void:
	_owed = {}
	state = s
	Content.use(s.packs.keys())
	s.sort_out()
	ModFiles.mark(s)
	economy = EconomyService.new(s)
	stats = StatService.new(self)
	upgrades = UpgradeService.new(self)
	items = ItemService.new(self)
	fighters = FighterService.new(self)
	recruits = RecruitService.new(self)
	build = BuildService.new(self)
	research = ResearchService.new(self)
	prestige = PrestigeService.new(self)
	modes = ModeService.new(self)
	trips = ExpeditionService.new(self)
	notes = BestiaryService.new(self)
	automation = AutomationService.new(self)
	achievements = AchievementService.new(self)
	speeds = SpeedService.new(self)
	milestones = MilestoneService.new(self)
	tracker = StatTracker.new(self)
	orders = OrderService.new(self)
	plans = PlanService.new(self)
	wayside = WaysideService.new(self)
	skies = SkyService.new(self)
	festivals = FestivalService.new(self)
	packs = PackService.new(self)
	analytics = AnalyticsService.new(self)
	stats.refresh()
	idle = IdleService.new(self)


func begin() -> void:
	running = true
	paused = false
	milestones.check(true)
	speed = speeds.initial()
	state.lane_sel = clampi(state.lane_sel, 0, fighters.lanes_open() - 1)
	enter_mode("main")


func adopt(s: PlayerState) -> void:
	_attach(s)
	saves.write(state, "restored", true)
	begin()


func leave() -> void:
	if running:
		save_now("menu")
	running = false
	if sim != null:
		sim.dispose()
		sim = null
	_close_practice()


# --- practice games -----------------------------------------------------------------

## Opens a practice game on a fresh game page. The page that is open saves and closes first.
func go_practice(id: String, anew: bool) -> void:
	_wanted = [id, anew]
	get_tree().change_scene_to_file("res://scenes/game.tscn")


## Back to the real game, or to the title when there is none yet.
func go_home() -> void:
	_wanted = ["", false]
	get_tree().change_scene_to_file("res://scenes/game.tscn" if _real().exists() else "res://scenes/main_menu.tscn")


func _real() -> SaveService:
	return saves if practice.is_empty() else _home


## Called by the game page before it builds anything.
func arrive() -> void:
	if _wanted.is_empty(): return
	var w := _wanted
	_wanted = []
	if (w[0] as String).is_empty(): load_game()
	else: open_practice(w[0], w[1])


func open_practice(id: String, anew: bool) -> bool:
	leave()
	var s: PlayerState = null
	_home = saves
	saves = SaveService.new("", PracticeGames.folder(id))
	practice = id
	Settings.hold(PracticeGames.LOOKS)
	if not anew and saves.exists() and load_game(): return true
	s = PracticeGames.stage_state(id)
	if s == null:
		push_error("The practice game cannot be read: " + id)
		new_game()
		return false
	pending_report = {}
	_attach(s)
	if s.fighters.is_empty(): _first_fighter()
	begin()
	return save_now("practice")


func _close_practice() -> void:
	if practice.is_empty(): return
	practice = ""
	saves = _home
	_home = null
	_owed = {}
	pending_report = {}
	state = null
	Settings.release()


func save_now(reason: String) -> bool:
	if state == null:
		return false
	if not _owed.is_empty():		# already collected reports are refused by claim()
		idle.claim(_owed)
		_owed = {}
	analytics.flush()
	if mode == "main" or _away > 0.0:
		idle.take_snapshot()
	return saves.write(state, reason)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE: ModelLib.finish()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not _closing and closing.is_valid() and closing.call(): return		# the page asks first, or the game goes to the tray
		ModelLib.finish()
		if running:
			save_now("exit")
		Settings.save_file()
		get_tree().quit()


## Saves and closes without asking.
func close() -> void:
	_closing = true
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)


# --- conditions -------------------------------------------------------------------

func met(c: Dictionary) -> bool:
	for k: String in c:
		var v: Variant = c[k]
		match k:
			"wave":
				if state.best_wave_ever + 1 < int(v): return false
			"fighter":
				if not state.fighters.has(v): return false
			"structure":
				if build.count(v) < 1: return false
			"structures":
				if build.count() < int(v): return false
			"pack":
				if not packs.open(v): return false
			"hq":
				if state.hq.get(v[0], 0) < int(v[1]): return false
			"lanes":
				if fighters.lanes_open() < int(v): return false
			"mode":
				if not modes.unlocked(v): return false
			"rebirths":
				if state.rebirths_total < int(v): return false
			"ascensions":
				if state.stat_int("ascensions") < int(v): return false
			"transcendences":
				if state.transcendences < int(v): return false
			"deployed":
				if fighters.deployed().size() < int(v): return false
			"synergies":
				if stats.active_synergies.size() < int(v): return false
			"lanes_manned":
				var n := 0
				for l: Array in state.formation:
					if l.any(func(x: String) -> bool: return not x.is_empty()): n += 1
				if n < int(v): return false
			"row", "family", "families", "element", "elements", "faction", "n":
				pass
	var dep := fighters.deployed()
	var need := int(c.get("n", 1))
	if c.has("row"):
		var r: int = {"front": 0, "mid": 1, "back": 2}[c.row]
		var n := 0
		for l: Array in state.formation:
			for i in 3:
				if not (l[r * 3 + i] as String).is_empty(): n += 1
		if n < need: return false
	if c.has("family") and dep.filter(func(i: String) -> bool: return c.family in Content.fighters[i].families).size() < need:
		return false
	if c.has("families"):
		for fam: String in c.families:
			if not dep.any(func(i: String) -> bool: return fam in Content.fighters[i].families): return false
	if c.has("element") and dep.filter(func(i: String) -> bool: return Content.fighters[i].element == c.element).size() < need:
		return false
	if c.has("faction") and dep.filter(func(i: String) -> bool: return Content.fighters[i].faction == c.faction).size() < need:
		return false
	if c.has("elements"):
		var seen := {}
		for i in dep:
			seen[Content.fighters[i].element] = true
		if seen.size() < int(c.elements): return false
	return true


func describe(c: Dictionary) -> String:
	var out := PackedStringArray()
	var n := int(c.get("n", 1))
	for k: String in c:
		var v: Variant = c[k]
		match k:
			"wave": out.append("Reach wave %d" % int(v))
			"pack": out.append("Comes with " + Content.packs[v].name)
			"fighter": out.append("Recruit " + Content.fighters[v].name)
			"structure": out.append("Build a " + Content.structures[v].name)
			"structures": out.append("Build %d structures" % int(v))
			"hq": out.append("%s level %d" % [Content.hq[v[0]].name, int(v[1])])
			"lanes": out.append("Open lane %d" % int(v))
			"mode": out.append("Unlock " + Content.modes[v].name)
			"rebirths": out.append("%d Rebirth%s" % [int(v), "" if int(v) == 1 else "s"])
			"ascensions": out.append("%d Ascension%s" % [int(v), "" if int(v) == 1 else "s"])
			"transcendences": out.append("%d Transcendence%s" % [int(v), "" if int(v) == 1 else "s"])
			"deployed": out.append("Deploy %d fighters" % int(v))
			"synergies": out.append("%d active formation bonuses" % int(v))
			"lanes_manned": out.append("Fighters in %d lanes" % int(v))
			"row": out.append("%d in the %s row" % [n, v])
			"family": out.append("%d %s deployed" % [n, (v as String).replace("_", " ").capitalize()])
			"families": out.append(" and ".join(v.map(func(x: String) -> String: return x.replace("_", " ").capitalize())) + " deployed")
			"element": out.append("%d %s fighters" % [n, v])
			"faction": out.append("%d fighters of %s" % [n, Content.factions[v].name])
			"elements": out.append("%d different elements" % int(v))
	return ", ".join(out)


func discover(id: String) -> void:
	if not state.codex.has(id):
		state.codex[id] = int(Time.get_unix_time_from_system())


func mark_dirty() -> void:
	stats.dirty = true
	_sync = true
	_dirty_stats = true


# --- modes and waves ----------------------------------------------------------------

func lanes_for(m: String) -> int:
	return 1 if m in ["training", "boss_rush", "hunt", "gauntlet"] else fighters.lanes_open()


func enter_mode(m: String) -> void:
	if sim != null:
		sim.dispose()
	mode = m
	waiting = false
	if m == "main":
		modes.run = {}
	stats.mode = m
	plans.turn()
	skies.turn()
	stats.dirty = true
	stats.refresh()
	sim = CombatSim.new(stats)
	sim.lore = notes.bonuses()
	hold = false
	_advance = false
	_gap = 0.0
	_acc = 0.0
	_sync = false
	sim.setup(_realm_of(m), lanes_for(m), randi(), modes.run.get("rules", {}))
	sim.sync_units(state.formation, state.structures)
	sim.gate_max = stats.gate_hp()
	sim.gate_hp = sim.gate_max
	if m == "training":
		sim.start_wave(EncounterDirector.build(maxi(1, state.best_wave_ever), 1, 1, 1, {"no_boss": 1}))
		sim.wave.spawns.clear()
		sim.add_dummies(5, 0.0)
	else:
		_start_next()
	Events.mode_changed.emit(m)
	Events.battlefield_rebuild.emit()


func _realm_of(m: String) -> int:
	if m == "main":
		return Content.realm_index(state.wave)
	return Content.realm_index(maxi(1, state.best_wave_ever))


func _start_next() -> void:
	_wave_coins = BigNum.ZERO
	_wave_xp = BigNum.ZERO
	if mode == "main":
		var other_place := orders.before_wave()
		var realm := Content.realm_index(state.wave)
		var fresh_look: bool = sim.wave != null and Waves.variant(sim.wave.index) != Waves.variant(state.wave)
		if sim.wave != null and (sim.routes.is_empty() or sim.routes.size() != lanes_for("main") or realm != sim.wave.realm or fresh_look):
			sim.setup(realm, lanes_for("main"), randi())
			sim.sync_units(state.formation, state.structures)
			Events.battlefield_rebuild.emit()
			Events.realm_changed.emit(realm)
		var other_plan := plans.turn()
		if skies.turn() or other_plan or other_place:
			stats.refresh()
			sim.sync_units(state.formation, state.structures)
		sim.start_wave(EncounterDirector.build(state.wave, state.wave, sim.routes.size(), state.wave, hurry_mods(state.wave)))
		for sp: Array in sim.wave.spawns:
			discover(sp[1])
		Events.wave_started.emit(state.wave)
		_meet_rule()
		return
	var w := modes.next_wave(sim.routes.size())
	if w == null:
		finish_run(true)
		return
	sim.start_wave(w)
	Events.wave_started.emit(modes.run.step)


## Waves far below the record are familiar ground: the same enemies arrive sooner and walk faster.
func hurry_mods(wave: int) -> Dictionary:
	var w: Dictionary = Content.balance.wave
	var m := Waves.mods(wave)
	if wave < state.best_wave_ever * float(w.hurry_share) and state.best_wave_ever >= wave + 8:
		m["enemy_speed"] = float(m.get("enemy_speed", 1.0)) * float(w.hurry_speed)
		m["window"] = float(m.get("window", 1.0)) * float(w.hurry_window)
	return m


func request_advance() -> void:
	if mode != "main":
		return
	hold = false
	_hold_clears = 0
	if state.best_wave >= state.wave:
		state.wave += 1
		_restart_main()
	else:
		_advance = true


func can_advance() -> bool:
	return mode == "main" and state.best_wave >= state.wave


## Clocks of the run: its length and how long ago this run last went farther than before.
func _count_time(delta: float) -> void:
	state.run_time += delta
	slow_for += delta
	if state.best_wave != _slow_best:
		_slow_best = state.best_wave
		slow_for = 0.0


## The first time a wave rule is met it is explained once.
func _meet_rule() -> void:
	var r := Waves.rule(state.wave)
	if r.is_empty(): return
	var met: Dictionary = state.flags.get_or_add("rules_met", {})
	for x: Dictionary in r.get("pair", [r]):
		if met.has(x.id): continue
		met[x.id] = true
		Events.toast.emit("%s: %s" % [x.name, x.text], "info")


func go_to_wave(w: int) -> void:
	if mode != "main":
		return
	w = clampi(w, 1, state.best_wave + 1)
	if w == state.wave:
		return
	state.wave = w
	_restart_main()


func _restart_main() -> void:
	_drain()
	_gap = 0.0
	_start_next()


func finish_run(cleared: bool) -> void:
	_drain()
	var report := modes.finish(cleared)
	if not report.is_empty():
		Events.run_finished.emit(report)
	save_now("run finished")


func abandon_run() -> void:
	if mode != "main":
		finish_run(false)
		enter_mode("main")


## Selects a speed the player owns. Returns false when it still has to be bought.
func set_speed(s: int) -> bool:
	return speeds.select(s)


func select_lane(l: int) -> bool:
	if l < 0 or l >= fighters.lanes_open():
		return false
	if state.lane_sel != l:
		state.lane_sel = l
		Events.lane_selected.emit(l)
	return true


func effective_speed() -> int:
	var cap: String = Settings.get_value("game.boss_speed_cap")
	if cap != "none" and sim != null and boss() != null:
		return mini(speed, int(cap))
	return speed


func boss() -> SimUnits.Enemy:
	if sim != null:
		for e in sim.enemies:
			if e.boss and e.alive:
				return e
	return null


# --- frame ------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not running or sim == null:
		return
	delta = minf(delta, 0.5)
	state.playtime += delta
	_count_time(delta)
	step_realtime(delta)
	if paused:
		ticks_last_frame = 0
		return
	var sp := effective_speed()
	_acc += delta * sp
	var n := 0
	var t0 := Time.get_ticks_usec()
	while _acc >= CombatSim.TICK and n < MAX_TICKS:
		_acc -= CombatSim.TICK
		step_tick()
		n += 1
		if n >= 2 and Time.get_ticks_usec() - t0 > BUDGET_USEC:
			break
	_acc = minf(_acc, BACKLOG)
	ticks_last_frame = n
	_run_ticks += n
	_run_time += delta
	if _run_time >= 1.0:
		reached_speed = minf(float(sp), _run_ticks * CombatSim.TICK / _run_time)
		_run_ticks = 0
		_run_time = 0.0
	if n > 0:
		tick_usec = lerpf(tick_usec, float(Time.get_ticks_usec() - t0) / n, 0.05)
	_drain()


func interpolation() -> float:
	return clampf(_acc / CombatSim.TICK, 0.0, 1.0)


## One logical step. Tests and the balance runner call this directly.
func step_tick() -> void:
	if waiting:
		return
	if _sync:
		_sync = false
		stats.refresh()
		sim.sync_units(state.formation, state.structures)
	for k: String in skill_cd:
		skill_cd[k] = maxf(0.0, skill_cd[k] - CombatSim.TICK)
	sim.tick()
	if sim.phase == CombatSim.Phase.FIGHT: orders.in_fight()
	if mode != "main" and not modes.run.is_empty() and not modes.run.over and sim.phase == CombatSim.Phase.FIGHT:
		modes.run.time += CombatSim.TICK
		if mode == "survival" and modes.run.time >= float(Content.modes.survival.limit):
			finish_run(true)
			return
		if modes.run.has("limit") and sim.wave_time > float(modes.run.limit):
			finish_run(false)
			return
	match sim.phase:
		CombatSim.Phase.CLEARED:
			if _gap <= 0.0:
				_drain()
				_on_cleared()
				_gap = float(Content.balance.wave.interlude)
			_gap -= CombatSim.TICK
			if _gap <= 0.0 and sim.phase == CombatSim.Phase.CLEARED:
				_next_after_clear()
		CombatSim.Phase.FAILED:
			if _gap <= 0.0:
				_drain()
				_on_failed()
				_gap = 2.2
			_gap -= CombatSim.TICK
			if _gap <= 0.0 and sim != null and mode == "main":
				_start_next()


func _on_cleared() -> void:
	if mode != "main":
		return
	var first := state.wave
	last_stride = 1 if hold else Waves.stride(first, spare_strength(), state.best_wave_ever)
	var last := first + last_stride - 1
	for w in range(first, last + 1):
		state.wave = w
		_credit_wave(w, w == first)
	idle.record_wave(_wave_coins, _wave_xp, sim.wave_time + float(Content.balance.wave.interlude))
	for f in sim.fighters:
		fighters.add_mastery(f.id, (1.0 + (3.0 if sim.wave.bosses.size() > 0 else 0.0)) * last_stride)
	if hold:
		_hold_clears += 1
	_tell_news()
	Events.wave_completed.emit(last)


## Several fighters met in one step make one message, not a queue of them.
func _tell_news() -> void:
	if _news.is_empty(): return
	if _news.size() == 1: Events.unlock_reached.emit("%s can be recruited" % Content.fighters[_news[0]].name, "fighters")
	else: Events.unlock_reached.emit("%d new fighters can be recruited, among them %s" % [_news.size(), Content.fighters[_news[0]].name], "fighters")
	_news.clear()


## Everything one cleared wave gives. Waves passed in a stride also pay what their enemies would have dropped.
func _credit_wave(w: int, fought: bool) -> void:
	state.bump("waves")
	var unit := sim.wave.clear_bonus if fought else EncounterDirector.coin_unit(w).mulf(float(Content.balance.wave.clear_bonus))
	var bonus := _coin_value(unit.mul(stats.mods.total("wave_bonus")))
	var plan := plans.rule()
	if plan.get("type", "") == "whole_gate" and sim.gate_hp.gte(sim.gate_max): bonus = bonus.mulf(float(plan.times))
	if not fought:
		var crowd := EncounterDirector.budget(w)
		bonus = bonus.add(_coin_value(EncounterDirector.coin_unit(w).mulf(crowd)))
		var x := EncounterDirector.xp_unit(w).mulf(crowd).mul(stats.mods.total("xp_gain"))
		economy.grant("fighter_xp", x, "combat")
		_wave_xp = _wave_xp.add(x)
	economy.grant("coins", bonus, "wave bonus")
	_wave_coins = _wave_coins.add(bonus)
	_material_drops(w)
	plans.credit(w)
	skies.credit(w)
	build.gift(w)
	wayside.pass_wave(w, w > state.best_wave)
	if w > state.best_wave:
		state.best_wave = w
		analytics.passed()
	if w > state.best_wave_ever:
		state.best_wave_ever = w
		_first_clear(w)


## Spare strength in log10: how much tougher the enemies could be before the squad would need more than a moment for them.
func spare_strength() -> float:
	if (Waves.band_index(state.wave) == 0 and state.wave >= state.best_wave_ever) or sim.gate_hp.lt(sim.gate_max.mulf(0.98)): return 0.0
	var need := EncounterDirector.hp_unit(state.wave).mulf(EncounterDirector.budget(state.wave) * 0.45)
	var have := stats.squad_dps()
	return have.log10f() - need.log10f() if have.signum() > 0 else 0.0


func _next_after_clear() -> void:
	if mode == "main":
		var auto: bool = Settings.get_value("game.auto_wave")
		if _advance or (auto and not hold):
			state.wave += 1
			_advance = false
		elif hold and auto and state.automation.retry and automation.has("retry") and _hold_clears >= 3:
			hold = false
			state.wave += 1
	elif modes.wants_choice():
		waiting = true
		Events.run_choice.emit(modes.run.doors)
		return
	_start_next()


## Takes a door in a delve. Rooms without a fight lead straight to the next choice.
func choose(i: int) -> void:
	if not waiting:
		return
	modes.take_door(i)
	if modes.wants_choice():
		Events.run_choice.emit(modes.run.doors)
		return
	waiting = false
	_start_next()


func _on_failed() -> void:
	if mode != "main":
		finish_run(false)
		return
	state.bump("defeats")
	analytics.fell(state.wave, sim.wave.bosses[0] if sim.wave != null and not sim.wave.bosses.is_empty() else "")
	orders.on_failed()
	Events.wave_failed.emit(state.wave)
	hold = true
	_hold_clears = 0
	_advance = false
	state.wave = maxi(1, state.wave - 1)


## Bosses bring gear more often; where they stand farther apart, each one brings more.
func gear_chance(w: int) -> float:
	return minf(1.0, 0.035 * Waves.boss_every(w)) if Waves.is_boss(w) else 0.04


func _material_drops(w: int) -> void:
	var m := (1.0 + 0.035 * w) * stats.mods.totalf("material_gain")
	var realm: String = Content.realm_for(w).material
	var got := {"timber": 0.35, "stone": 0.35 if w >= 4 else 0.0, "iron": 0.18 if w >= 12 else 0.0, "arcane_dust": 0.14 if w >= 8 else 0.0}
	got[realm] = float(got.get(realm, 0.0)) + (0.9 if realm in ["timber", "stone", "iron"] else 0.3)
	for k: String in got:
		if got[k] > 0.0:
			economy.grant(k, BigNum.of(got[k] * m), "wave")
	if state.hq.get("smithy", 0) > 0:
		var p := gear_chance(w) * (1.0 + stats.mods.sum("drop_rate"))
		if sim.rng.randf() < p:
			items.create(w)


func _first_clear(w: int) -> void:
	if w == int(Content.structure_data.plot_waves[0]) - 1:
		# Enough for the first Archer Tower on the day the first plot opens.
		economy.grant("timber", BigNum.of(12), "milestone")
	if w % 5 == 0:
		economy.grant("training_manuals", BigNum.of(1 + w / 40), "milestone")
		economy.grant("gems", BigNum.of(2 + w / 25), "milestone")
		economy.grant("arcane_dust", BigNum.of(4 + w / 4), "milestone")
	for l in Content.balance.lanes.unlock_waves.size():
		if int(Content.balance.lanes.unlock_waves[l]) == w + 1:
			_sync = true
			var came := fighters.man_lane(l)
			Events.unlock_reached.emit("Lane %d is open" % (l + 1) + (". %d fighters took their places there" % came if came > 0 else ""), "formation")
	for id: String in Content.fighters_at.get(w + 1, []):
		if not state.fighters.has(id): _news.append(id)
	for id: String in Content.structures:
		if int(Content.structures[id].unlock) == w + 1:
			Events.unlock_reached.emit("New structure: " + Content.structures[id].name, "buildings")
	for id: String in Content.hq:
		if int(Content.hq[id].unlock) == w + 1:
			Events.unlock_reached.emit("New building: " + Content.hq[id].name, "headquarters")
	for id: String in Content.plans:
		if int(Content.plans[id].wave) == w + 1:
			Events.unlock_reached.emit("New battle plan: " + Content.plans[id].name, "plans")
	for id: String in Content.relics:
		if state.hq.get("relic_archive", 0) > 0 and int(Content.relics[id].get("wave", 0)) == w + 1:
			Events.unlock_reached.emit("New relic: " + Content.relics[id].name, "relics")
	if float(w + 1) in Content.relic_data.slot_waves: Events.unlock_reached.emit("Another relic slot is open", "relics")
	for id: String in Content.packs:
		if int(Content.packs[id].wave) == w + 1 and not packs.owned(id): Events.unlock_reached.emit("New expansion: " + Content.packs[id].name, "packs")
	milestones.check()
	for id: String in Content.modes:
		if int(Content.modes[id].unlock) == w + 1:
			Events.unlock_reached.emit("New mode: " + Content.modes[id].name, "modes")
	if float(w + 1) in Content.balance.deploy.waves:
		Events.unlock_reached.emit("A new deployment slot is open", "formation")


func _coin_value(v: BigNum) -> BigNum:
	var c := v.mul(stats.mods.total("coin_gain"))
	var p := stats.mods.sum("coin_power")
	return Waves.powered(c, p)


## Moves everything the simulation produced into progress. Safe to call at any time.
func _drain() -> void:
	if sim == null:
		return
	var main := mode == "main"
	if sim.coins.signum() > 0:
		var c := _coin_value(sim.coins)
		sim.coins = BigNum.ZERO
		if main:
			economy.grant("coins", c, "combat")
			_wave_coins = _wave_coins.add(c)
	if sim.xp.signum() > 0:
		var x := sim.xp.mul(stats.mods.total("xp_gain"))
		sim.xp = BigNum.ZERO
		if main:
			economy.grant("fighter_xp", x, "combat")
			_wave_xp = _wave_xp.add(x)
	if sim.killed.size() > 0:
		var n := 0
		for k: String in sim.killed:
			n += int(sim.killed[k])
		if mode != "training":
			state.bump("kills", n)
			var learned := 0
			for k: String in sim.killed: learned += notes.add(k, int(sim.killed[k]))
			if learned > 0: sim.lore = notes.bonuses()
		if not main:
			modes.run.kills = int(modes.run.get("kills", 0)) + n
		sim.killed.clear()
	if sim.crits > 0:
		state.bump("crits", sim.crits)
		sim.crits = 0
	if sim.elites_killed > 0:
		if main:
			var m: float = sim.elites_killed * stats.mods.totalf("material_gain") * (1.0 + 0.02 * state.wave)
			m *= 1.0 + sim.titled_killed / float(sim.elites_killed)		# titled ones leave materials for two
			economy.grant("essence", BigNum.of(m), "elite")
			economy.grant("arcane_dust", BigNum.of(m * 0.8), "elite")
		state.bump("elites", sim.elites_killed)
		if sim.titled_killed > 0: state.bump("titled", sim.titled_killed)
		sim.titled_killed = 0
		sim.elites_killed = 0
	while sim.bosses_killed.size() > 0:
		_boss_defeated(sim.bosses_killed.pop_front())
	if sim.total_damage.signum() > 0 and mode != "training":
		state.bump_big("damage", sim.total_damage.sub(_seen_damage))
		_seen_damage = sim.total_damage
		state.bump_big("boss_damage", sim.boss_damage.sub(_seen_boss))
		_seen_boss = sim.boss_damage
		if sim.best_hit.gt(state.stat_big("best_hit")):
			state.stats["best_hit"] = sim.best_hit


var _seen_damage: BigNum = BigNum.ZERO:
	get:
		if _seen_sim != sim:
			_seen_sim = sim
			_seen_damage = BigNum.ZERO
			_seen_boss = BigNum.ZERO
		return _seen_damage
var _seen_boss: BigNum = BigNum.ZERO
var _seen_sim: CombatSim = null


func _boss_defeated(id: String) -> void:
	state.bump("bosses")
	discover(id)
	var br := modes.progress("boss_rush")
	var known: Array = br.get("known", [])
	var first := not id in known
	if mode in ["boss_rush", "gauntlet", "hunt"]:
		modes.run.beaten.append(id)
	if mode != "main":
		return
	var b: Dictionary = Content.bosses[id]
	var got := {}
	if first:
		known.append(id)
		br["known"] = known
		for k: String in b.first:
			got[k] = BigNum.of(b.first[k])
	var mult := stats.mods.totalf("boss_reward")
	var again := 1.0 if state.wave > state.best_wave else 0.35
	got["boss_sigils"] = (got.get("boss_sigils", BigNum.ZERO) as BigNum).add(BigNum.of(maxf(0.35, float(b.sigils) * mult * again)))
	for k: String in b.loot:
		var v := float(b.loot[k]) * mult * again * (1.0 + state.wave / 50.0) * (stats.mods.totalf("material_gain") if k != "relic_fragments" else 1.0)
		got[k] = (got.get(k, BigNum.ZERO) as BigNum).add(BigNum.of(v))
	for k: String in got:
		economy.grant(k, got[k], "boss")
	var ids: Array = state.fighters.keys()
	var echo_id: String = ids[sim.rng.randi() % ids.size()]
	var echoes := maxi(1, int((2.0 + state.wave / 25.0) * (1.0 + stats.mods.sum("echo_gain")) * again))
	fighters.add_echoes(echo_id, echoes)
	_last_boss_report = {"boss": id, "first": first, "time": sim.wave_time, "rewards": got, "echo": [echo_id, echoes], "fighters": damage_table(), "total": sim.boss_damage,
		"phases": b.phases.size()}
	Events.boss_defeated.emit(id, first)


func boss_report() -> Dictionary:
	return _last_boss_report


## [[fighter id, damage, healing, kills]] sorted by damage; structures use the id "structures".
func damage_table() -> Array:
	var out := []
	for f in sim.fighters:
		out.append([f.id, f.dealt, f.healed, f.kills])
	if sim.struct_damage.signum() > 0:
		out.append(["structures", sim.struct_damage, BigNum.ZERO, 0])
	out.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as BigNum).gt(b[1]))
	return out


## Real-time systems: research, mining, expeditions, outposts, automation, achievements, autosave.
func step_realtime(delta: float) -> void:
	_slow += delta
	if _slow >= 0.25:
		var dt := _slow
		_slow = 0.0
		if state.research_queue.size() > 0:
			research.advance(dt)
		modes.advance(dt)
		trips.advance(dt)
		var mats := build.outpost_per_minute()
		for k: String in mats:
			economy.grant(k, BigNum.of(mats[k] * dt / 60.0), "outpost")
		if mode != "main":
			_away += dt
			if _away >= 5.0:
				economy.grant("coins", idle.coins_per_second().mulf(_away * idle.efficiency()), "outpost watch")
				_away = 0.0
		automation.process(dt)
		if orders.renew:
			orders.renew = false
			if mode == "main" and prestige.commit("rebirth"): Events.toast.emit("Your standing order began a Rebirth", "unlock")
		tracker.process(dt)
		analytics.process(dt)
		festivals.process(dt)
		achievements.check()
		if _dirty_stats:
			_dirty_stats = false
			Events.modifiers_changed.emit()
	_autosave += delta
	if _autosave >= AUTOSAVE:
		_autosave = 0.0
		save_now("autosave")


# --- commander skills ---------------------------------------------------------------

func use_skill(id: String) -> bool:
	if sim == null or skill_cd[id] > 0.0 or sim.phase != CombatSim.Phase.FIGHT or paused:
		return false
	if modes.run.get("rules", {}).has("silence"):
		return false
	match id:
		"rally":
			sim.commander_rally(0.6, 8.0)
		"star":
			var best: SimUnits.Enemy = null
			var bn := 0
			for e in sim.enemies:
				if e.alive:
					var n := sim.near(e.pos, 4.0, 40).size() + (6 if e.boss else 0)
					if n > bn:
						bn = n
						best = e
			if best == null:
				return false
			sim.commander_star(best.pos, 6.0, 4.0)
		"mend":
			sim.commander_mend(0.35)
	skill_cd[id] = SKILLS[id].cd
	state.bump("skills")
	return true
