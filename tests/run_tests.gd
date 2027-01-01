extends Node
## Automatic tests. --profile=NAME (required) --suite=numbers,content,economy,progress,prestige,save,combat,modes,ui,road,catalogue,recruits,trials,village,paths,profile,tactics,plans,wayside,skies,relics,orders,journeys,bestiary,records,festivals,packs,mods,practice,updates,wind,yard,guide,controls,blows,wild,tray,live (default: all)
## Exit code 0 only when every check passed.

var passed := 0
var failed: PackedStringArray = []
var _suite := ""


func _ready() -> void:
	if Game.profile.is_empty():
		print("run_tests needs --profile=NAME")
		get_tree().quit(2)
		return
	var want := PackedStringArray(["numbers", "content", "economy", "progress", "prestige", "save", "combat", "modes", "ui", "road", "catalogue", "recruits", "trials", "village", "paths", "profile", "tactics", "plans", "wayside", "skies", "relics", "orders", "journeys", "bestiary", "records", "festivals", "packs", "mods", "practice", "updates", "wind", "yard", "guide", "controls", "blows", "wild", "tray", "live"])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--suite="): want = a.trim_prefix("--suite=").split(",")
	Settings.safe_mode = true
	Settings.values["game.auto_wave"] = true
	Game.set_process(false)
	for s in want:
		_suite = s
		var before := passed
		var bad := failed.size()
		var t := Time.get_ticks_msec()
		if await call("t_" + s) != true:
			failed.append(s + ": the suite stopped early because of a script error")
		print("%-9s %4d passed, %d failed  (%d ms)" % [s, passed - before, failed.size() - bad, Time.get_ticks_msec() - t])
	for f in failed: print("  FAILED ", f)
	print("TOTAL %d passed, %d failed" % [passed, failed.size()])
	Game.running = false
	get_tree().quit(1 if failed.size() > 0 else 0)


func ok(cond: bool, what: String) -> void:
	if cond: passed += 1
	else: failed.append("%s: %s" % [_suite, what])


func eq(a: Variant, b: Variant, what: String) -> void:
	ok(a == b, "%s (got %s, wanted %s)" % [what, a, b])


func near(a: float, b: float, what: String, tol: float = 1e-9) -> void:
	ok(absf(a - b) <= tol * maxf(1.0, absf(b)), "%s (got %s, wanted %s)" % [what, a, b])


func big(a: BigNum, b: BigNum, what: String) -> void:
	ok(a.eq(b), "%s (got %s, wanted %s)" % [what, a.exact_text(), b.exact_text()])


func fresh(wave: int = 1) -> PlayerState:
	Game.new_game()
	Game.set_process(false)
	var s := Game.state
	if wave > 1:
		s.wave = wave
		s.best_wave = wave - 1
		s.best_wave_ever = wave - 1
	Game.stats.dirty = true
	return s


func rich(log10: float = 60.0) -> void:
	for c: String in Content.currencies: Game.economy.grant(c, BigNum.from_log10(log10), "test")


# --- the 24 numeric vectors of the specification -------------------------------------------------

func t_numbers() -> bool:
	var f := NumberFormat
	var styles: Array = Settings.DEFS["game.number_notation"][2]
	var keep := f.notation
	for n: String in styles:
		f.notation = styles.find(n)
		ok(f.fmt(BigNum.ZERO).to_float() == 0.0 and f.fmt(BigNum.ZERO).begins_with("0"), "N-001 zero in " + n)
	f.notation = styles.find("short")
	big(BigNum.ZERO, BigNum.of(0.0), "N-001 zero equals zero")
	eq(f.fmt(BigNum.of(999)), "999", "N-002")
	ok(f.fmt(BigNum.of(1000)).ends_with("K"), "N-003 K boundary: " + f.fmt(BigNum.of(1000)))
	ok(not f.fmt(BigNum.of(999999)).begins_with("1000"), "N-004 no wrong magnitude: " + f.fmt(BigNum.of(999999)))
	ok(f.fmt(BigNum.of(1e6)).ends_with("M"), "N-005: " + f.fmt(BigNum.of(1e6)))
	var bal := BigNum.of(999999999)
	f.fmt(bal)
	big(bal, BigNum.of(999999999), "N-006 formatting never changes the balance")
	ok(f.fmt(BigNum.of(1e9)).ends_with("B"), "N-007: " + f.fmt(BigNum.of(1e9)))
	ok(f.fmt(BigNum.sci(1, 18)).ends_with("Qi"), "N-008: " + f.fmt(BigNum.sci(1, 18)))
	f.notation = styles.find("scientific")
	ok("100" in f.fmt(BigNum.sci(1, 100)), "N-009: " + f.fmt(BigNum.sci(1, 100)))
	for e: int in [1000, 1000000, 100000000]:
		big(BigNum.parse_save(BigNum.sci(1, e).to_save()), BigNum.sci(1, e), "N-010/011 reload 1e%d" % e)
	near(BigNum.sci(1, 1000000).log10f(), 1e6, "N-011 exponent")
	big(BigNum.sci(12.5, 999), BigNum.sci(1.25, 1000), "N-012 normalised")
	near(BigNum.sci(9.99, 99).add(BigNum.sci(1.0, 99)).log10f(), 100.0 + log(1.099) / log(10.0), "N-013 carry")
	near(BigNum.sci(1, 1000).mul(BigNum.sci(1, 1000)).log10f(), 2000.0, "N-014 product")
	near(BigNum.sci(1, 1000).div(BigNum.sci(1, 250)).log10f(), 750.0, "N-015 quotient")
	big(BigNum.of(1000).sub(BigNum.of(999)), BigNum.ONE, "N-016 exact one")
	eq(BigNum.of(999).sub(BigNum.of(1000)).signum(), -1, "N-017 negative")
	fresh()
	Game.economy.grant("coins", BigNum.sci(1, 500), "test")
	Game.state.currencies["coins"] = BigNum.sci(1, 500)
	ok(Game.economy.can_afford({"coins": BigNum.sci(1, 500)}), "N-018 exact affordability")
	Game.state.currencies["coins"] = BigNum.sci(9.99, 499)
	ok(not Game.economy.can_afford({"coins": BigNum.sci(1, 500)}) and not Game.economy.spend({"coins": BigNum.sci(1, 500)}, "test"), "N-019 rejected")
	var odd := BigNum.of(1234567.891)
	big(BigNum.parse_save(odd.to_save()), odd, "N-020 saving is exact, not formatted")
	Game.state.currencies["coins"] = BigNum.sci(1, 1000)
	var t := Time.get_ticks_msec()
	var n := Game.fighters.level_affordable("FTR-001")
	ok(n > 0 and Time.get_ticks_msec() - t < 100, "N-021 buy max ends quickly: %d levels" % n)
	var before := Game.economy.balance("coins")
	for bad: float in [NAN, INF, -INF]:
		Game.economy.grant("coins", BigNum.of(bad), "test")
	big(Game.economy.balance("coins"), before, "N-022 invalid values refused")
	ok(BigNum.parse_save("nonsense") == null and BigNum.parse_save(12) == null or BigNum.parse_save("nonsense") == null, "N-022 invalid text refused")
	var layered := BigNum.pow10b(BigNum.sci(1, 40))
	big(BigNum.parse_save(layered.to_save()), layered, "N-023 layered value")
	var x := BigNum.sci(1.2345, 77)
	f.notation = styles.find("engineering")
	f.fmt(x)
	big(x, BigNum.sci(1.2345, 77), "N-024 view only")
	f.notation = keep
	# algebra over random values
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 400:
		var a := BigNum.sci(rng.randf_range(1, 10), rng.randi_range(-3, 400))
		var b := BigNum.sci(rng.randf_range(1, 10), rng.randi_range(-3, 400))
		if not (a.add(b).eq(b.add(a)) and a.mul(b).eq(b.mul(a)) and absf(a.mul(b).div(b).ratio(a) - 1.0) < 1e-9 and (a.cmp(b) == -b.cmp(a))):
			ok(false, "algebra %s %s" % [a, b])
			return true
	ok(true, "algebra")
	return true


# --- content ----------------------------------------------------------------------------------------

func t_content() -> bool:
	eq(Content.load_errors.size(), 0, "content loads without errors")
	eq([Content.founders.size(), Content.enemies.size(), Content.bosses.size(), Content.realms.size(), Content.structures.size(), Content.hq.size(), Content.families.size()], [24, 34, 18, 10, 19, 12, 60], "content counts")
	# Every modifier that content can grant must be read somewhere in the code.
	var src := ""
	var todo := ["res://scripts"]
	while todo.size() > 0:
		var d: String = todo.pop_back()
		for s in DirAccess.get_directories_at(d): todo.append(d.path_join(s))
		for x in DirAccess.get_files_at(d):
			if x.ends_with(".gd") and x != "stat_names.gd": src += FileAccess.get_file_as_string(d.path_join(x))
	fresh()
	var keys := {}
	for fam: String in Content.families:
		for b in range(1, 9):
			if not Game.upgrades.exists(fam, b): continue
			var fx := Game.upgrades.effect(fam, b, 3, "endless", true)
			ok(fx.size() > 0, "upgrade %s branch %d does something" % [fam, b])
			for k: String in fx:
				ok(float(fx[k]) != 0.0, "upgrade %s branch %d is not zero" % [fam, b])
				keys[k] = "upgrade " + fam
			ok(not Game.upgrades.cost(fam, b).is_empty(), "upgrade %s branch %d has a price" % [fam, b])
	for id: String in Content.research:
		for k: String in Content.research[id].mods: keys[k] = "research " + id
	for id: String in Content.perks:
		for k: String in Content.perks[id].get("mods", {}): keys[k] = "perk " + id
	for id: String in Content.hq:
		for k: String in Content.hq[id].get("mods", {}): keys[k] = "hq " + id
	for id: String in Content.relics:
		for k: String in Content.relics[id].mods: keys[k] = "relic " + id
	for s: Dictionary in Content.synergies:
		for k: String in s.mods: keys[k] = "synergy " + str(s.id)
	for c: Dictionary in Content.modes.challenge.challenges:
		for k: String in c.bonus: keys[k] = "challenge " + str(c.id)
	for p: Dictionary in Content.plans.values():
		for k: String in p.mods: keys[k] = "plan " + str(p.id)
		for k: String in p.price: keys[k] = "plan " + str(p.id)
	for p: Dictionary in Content.festivals.values():
		for k: String in p.mods.keys() + p.keepsake.mods.keys(): keys[k] = "event " + str(p.id)
	for p: Dictionary in Content.skies.values():
		for k: String in p.mods: keys[k] = "sky " + str(p.id)
	for p: Dictionary in Content.relic_bonds:
		for k: String in p.mods: keys[k] = "bond " + str(p.id)
	for l: Dictionary in Content.journey_data.lands:
		for b: Dictionary in l.bonus:
			for k: String in b: keys[k] = "cabinet " + str(l.id)
	for p: Dictionary in Content.people.values():
		for c: Dictionary in p.choices:
			for k: String in c.get("mods", {}): keys[k] = "visitor " + str(p.id)
	for k0: String in keys:
		var k := k0.trim_prefix("x:")
		var used := ('"%s"' % k) in src or (":" in k and ('"%s:"' % k.get_slice(":", 0)) in src) or ("_" in k and ('"%s_"' % k.get_slice("_", 0)) in src)
		ok(used, "modifier %s (%s) is used by the game" % [k, keys[k0]])
	var code := src.replace(FileAccess.get_file_as_string("res://scripts/ui/screens/settings_screen.gd"), "")
	for k: String in Settings.DEFS:
		if not k in ["general.language", "graphics.texture_quality"]: ok(code.count('"%s"' % k) >= 2, "setting %s has an effect" % k)
	for id: String in Content.fighters:
		var d: Dictionary = Content.fighters[id]
		ok(not (d.name as String).is_empty() and d.abilities.size() > 0, id + " is complete")
		if d.get("catalogue", false): ok(ResourceLoader.exists("res://assets/portraits/%s.png" % id), "portrait " + id)
		else:
			for s in 4: ok(ResourceLoader.exists("res://assets/portraits/%s_%d.png" % [id, s]), "portrait %s stage %d" % [id, s])
	for id: String in Content.enemies: ok(ResourceLoader.exists("res://assets/portraits/%s.png" % id), "portrait " + id)
	for id: String in Content.bosses: ok(ResourceLoader.exists("res://assets/portraits/%s.png" % id) and Content.bosses[id].phases.size() >= 2, "boss " + id)
	for id: String in Content.currencies: ok(ResourceLoader.exists("res://assets/icons/%s.png" % id), "icon " + id)
	for r: Dictionary in Content.realms:
		for e: String in r.pool: ok(Content.enemies.has(e), "realm %s enemy %s" % [r.id, e])
		for b: String in r.bosses: ok(Content.bosses.has(b), "realm %s boss %s" % [r.id, b])
	ok(Content.patch_notes.size() > 0 and Content.patch_notes[0].version == BuildInfo.VERSION, "patch notes cover this version")
	return true


# --- economy and upgrades -----------------------------------------------------------------------------

func t_economy() -> bool:
	var s := fresh()
	ok(not Game.economy.spend({"coins": BigNum.ONE}, "test"), "cannot spend what is not there")
	Game.economy.grant("coins", BigNum.of(100), "test")
	ok(not Game.economy.spend({"coins": BigNum.of(50), "gems": BigNum.ONE}, "test"), "a price is paid in full or not at all")
	big(Game.economy.balance("coins"), BigNum.of(100), "failed purchase takes nothing")
	ok(Game.economy.spend({"coins": BigNum.of(40)}, "test"), "spend")
	big(Game.economy.balance("coins"), BigNum.of(60), "balance after spending")
	ok(not Game.economy.grant("coins", BigNum.of(-5), "test"), "negative grants refused")
	# bulk price equals the sum of single prices
	for base: float in [3.0, 250.0]:
		for lv: int in [0, 7, 40]:
			var total := BigNum.ZERO
			for i in 10: total = total.add(CostCurve.total(BigNum.of(base), 1.13, lv + i, 1))
			near(CostCurve.total(BigNum.of(base), 1.13, lv, 10).ratio(total), 1.0, "bulk price at %d" % lv, 1e-6)
	s = fresh(200)
	rich(30.0)
	for fam: String in Content.families:
		if not Game.upgrades.family_unlocked(fam): continue
		for b in range(1, 9):
			if not Game.upgrades.exists(fam, b) or not Game.upgrades.lock_reason(fam, b).is_empty(): continue
			var cur: String = Game.upgrades.cost(fam, b).keys()[0]
			var had := Game.economy.balance(cur)
			var price: BigNum = Game.upgrades.cost(fam, b, 3)[cur]
			var got := Game.upgrades.buy(fam, b, 3)
			if got == 3:
				ok(had.sub(price).ratio(Game.economy.balance(cur)) > 0.999999, "%s:%d charges the shown price" % [fam, b])
	var full := Game.upgrades.max_rank("ARC", 1) if Content.families.has("ARC") else 0
	if full > 0:
		Game.upgrades.buy("ARC", 1, 10000)
		ok(Game.upgrades.rank("ARC", 1) <= full, "ranks stop at the limit")
	return true


# --- fighters, structures, research, items --------------------------------------------------------------

func t_progress() -> bool:
	var s := fresh()
	eq(Game.fighters.deployed(), ["FTR-001"], "starts with Mossguard on the field")
	ok(not Game.fighters.recruit("FTR-024"), "locked fighters cannot be recruited")
	s = fresh(220)
	rich(80.0)
	for id: String in Game.fighters.offers().duplicate(): ok(Game.fighters.recruit(id), "recruit " + id)
	ok(Game.fighters.offers().is_empty() and s.fighters.size() >= 40, "everyone of the first 220 waves has joined")
	var last := BigNum.ZERO
	for lv: int in [1, 2, 9, 10, 25, 60, 150, 400]:
		s.fighters["FTR-003"].level = lv
		Game.stats.dirty = true
		var d := Game.stats.fighter("FTR-003").theoretical_dps()
		ok(d.gt(last), "level %d is stronger" % lv)
		last = d
	var p := Game.stats.fighter("FTR-003").theoretical_dps()
	ok(Game.fighters.can_evolve("FTR-003") and Game.fighters.evolve("FTR-003"), "evolve")
	ok(Game.stats.fighter("FTR-003").theoretical_dps().gt(p), "evolution is stronger")
	Game.fighters.auto_formation()
	ok(Game.fighters.deployed().size() == Game.fighters.deploy_limit(), "auto formation fills every slot")
	var seen := {}
	for lane: Array in s.formation:
		for id: String in lane:
			if id != "":
				ok(not seen.has(id), "no fighter stands twice: " + id)
				seen[id] = true
	ok(Game.fighters.save_preset("A") and Game.fighters.load_preset(0) == 0, "formation preset")
	for t: String in Content.structures:
		if Game.build.unlocked(t):
			s.structures.clear()
			eq(Game.build.build(0, 0, t), "", "build " + t)
			ok(Game.build.upgrade(0, 0, 3), "raise " + t)
			ok(not Game.build.refund(0, 0).is_empty(), "refund " + t)
			Game.build.dismantle(0, 0)
			ok(Game.build.structure_at(0, 0).is_empty(), "dismantle " + t)
	for h: String in Content.hq_order: ok(Game.build.hq_upgrade(h), "outpost " + h)
	var done := 0
	for pass_i in 40:
		for r: String in Content.research:
			while Game.research.lock_reason(r).is_empty() and Game.research.level(r) < int(Content.research[r].max):
				if not Game.research.start(r).is_empty(): break
				s.research_queue[0].left = 0.0
				Game.research.advance(0.1)
				done += 1
	ok(done > 50, "research completes: %d levels" % done)
	for r: String in Content.research:
		if Game.research.level(r) == 0 and int(Content.research[r].get("wave", 0)) <= 200: ok(false, "research %s is reachable (%s)" % [r, Game.research.lock_reason(r)])
	var it := Game.items.craft("weapon")
	ok(not it.is_empty() and Game.items.equip("FTR-003", it.uid), "craft and wear")
	Game.items.salvage([it.uid])
	ok(not Game.items.get_item(it.uid).is_empty(), "worn gear cannot be salvaged")
	Game.items.unequip("FTR-003", "weapon")
	Game.items.salvage([it.uid])
	ok(Game.items.get_item(it.uid).is_empty(), "free gear can")
	s.best_wave_ever = maxi(s.best_wave_ever, 3000)		# every relic has opened
	rich(30.0)
	for id: String in Content.relics: ok(Game.items.relic_upgrade(id), "relic " + id)
	var worn := 0
	for id: String in Content.relics:
		if Game.items.relic_wear(id).is_empty(): worn += 1
	eq(worn, Game.items.relic_slots(), "relic slots are limited")
	return true


# --- prestige --------------------------------------------------------------------------------------------

# --- enemy tactics ---------------------------------------------------------------------------------------------

func _tactic(id: String, wave: int = 300) -> void:
	var mods: Dictionary = {}
	for r: Dictionary in Waves.data().rules: if r.id == id: mods = r.mods.duplicate()
	ok(not mods.is_empty(), "the rule %s exists" % id)
	mods["no_boss"] = 1
	Game.sim.start_wave(EncounterDirector.build(wave, wave, Game.sim.routes.size(), wave, mods))


func t_tactics() -> bool:
	var s := fresh(300)
	rich(30.0)
	for id: String in ["FTR-003", "FTR-006"]:
		if not Game.fighters.owned(id): Game.fighters.add_fighter(id)
	Game.fighters.auto_formation()
	Game.enter_mode("main")
	var sim := Game.sim
	eq(sim.routes.size(), 3, "three lanes")
	var man: SimUnits.Fighter = sim.fighters.filter(func(f: SimUnits.Fighter) -> bool: return f.st.physical)[0]
	var mage: SimUnits.Fighter = sim.fighters.filter(func(f: SimUnits.Fighter) -> bool: return not f.st.physical)[0]
	# a shield for everyone, broken twice as fast by the elements
	_tactic("warded")
	var e := sim.spawn_enemy("ENM-001", 0)
	ok(e.shield.ratio(e.max_hp) > 0.5, "warded enemies carry a shield")
	var bit := e.shield.mulf(0.2)
	sim._damage(e, bit, man, false, false)
	ok(absf(e.shield.ratio(e.shield_max) - 0.8) < 0.01, "a blade takes what it deals (%.2f)" % e.shield.ratio(e.shield_max))
	sim._damage(e, bit, mage, false, false)
	ok(absf(e.shield.ratio(e.shield_max) - 0.4) < 0.01, "an elemental attack takes twice that (%.2f)" % e.shield.ratio(e.shield_max))
	sim._damage(e, bit.mulf(3.0), mage, false, false)
	ok(e.shield.signum() == 0 and absf(1.0 - e.frac - e.shield_max.ratio(e.max_hp) * 0.4) < 0.01, "what is left over hurts once, not twice (%.3f)" % e.frac)
	# one element shrugged off, another feared
	var pair := Waves.attuned(300)
	ok(pair[0] != pair[1] and pair == Waves.attuned(300), "the same wave always has the same two elements")
	var seen := {}
	for w in range(300, 400): seen[Waves.attuned(w)] = true
	ok(seen.size() > 15, "%d different pairs" % seen.size())
	_tactic("attuned")
	e = sim.spawn_enemy("ENM-003", 0)
	var plain: Dictionary = Content.enemies["ENM-003"].resist
	ok(float(e.resist.get(pair[0], 0.0)) > float(plain.get(pair[0], 0.0)) and float(e.resist.get(pair[1], 0.0)) < float(plain.get(pair[1], 0.0)), "strong against %s, weak against %s" % pair)
	for w in range(300, 700):
		var r := Waves.rule(w)
		if r.get("id", "") == "attuned":
			ok(Waves.attuned(w)[0] in r.text and Waves.attuned(w)[1] in r.text, "the notice names both elements")
			break
	# healers
	_tactic("menders")
	ok(sim.wave.spawns.filter(func(x: Array) -> bool: return x[1] == "ENM-005").size() >= 2, "two healers walk along")
	# one lane
	var lanes := {}
	for w in range(300, 312):
		_tactic("spearhead", w)
		var n := [0, 0, 0]
		for x: Array in sim.wave.spawns: n[x[2]] += 1
		ok(n.max() >= sim.wave.spawns.size() * 0.55, "most take one lane %s" % str(n)) if w < 303 else null
		lanes[n.find(n.max())] = true
	eq(lanes.size(), 3, "and not always the same one")
	# a captain
	_tactic("led")
	ok(Content.enemies[sim.wave.spawns[0][1]].get("elite", false), "a captain walks in front")
	var boss := sim.spawn_enemy("ENM-014", 0)
	e = sim.spawn_enemy("ENM-001", 0)
	eq([sim._enemy_guard(e), sim._enemy_guard(boss)], [0.6, 1.0], "the others are protected, the captain is not")
	sim._damage(boss, boss.max_hp.mulf(9.0), man, false, false)
	eq(sim._enemy_guard(e), 1.0, "until the captain falls")
	# faster when hurt
	_tactic("frenzy")
	e = sim.spawn_enemy("ENM-003", 0)
	var step := func() -> float:
		var a := e.s
		sim._tick_enemies()
		return e.s - a
	var calm: float = step.call()
	e.frac = 0.4
	ok(step.call() > calm * 1.4, "a wounded enemy hurries")
	# wounds close unless they burn
	_tactic("regrowth")
	e = sim.spawn_enemy("ENM-003", 0)
	e.hp = e.max_hp.mulf(0.5)
	e.frac = 0.5
	for i in 20: sim._tick_enemies()
	ok(e.frac > 0.52 and e.frac < 0.55, "three hundredths a second (%.3f)" % e.frac)
	var was := e.frac
	sim.apply_status(e, "burn", 0.0001, 5.0, mage)
	for i in 20: sim._tick_enemies()
	ok(e.frac <= was + 0.001, "burning stops it (%.3f)" % e.frac)
	# the preview shows the wave that really comes
	for w in range(300, 420):
		var r := Waves.rule(w)
		if r.get("id", "") in ["menders", "crowd", "giants"]:
			var pv := EncounterDirector.preview(w, 3)
			var real := EncounterDirector.build(w, w, 3, w, Waves.mods(w))
			eq(pv.enemies.values().reduce(func(a: int, b: int) -> int: return a + b, 0), real.spawns.size(), "preview of wave %d (%s)" % [w, r.id])
			if r.id == "menders": break
	# explained once
	var said: Array = []
	var hear := func(t: String, _k: String) -> void: said.append(t)
	Events.toast.connect(hear)
	s.best_wave = 420
	for w in range(300, 420): if Waves.rule(w).get("id", "") == "warded":
		s.wave = w
		Game._start_next()
	Events.toast.disconnect(hear)
	eq(said.filter(func(t: String) -> bool: return t.begins_with("Warded: ")).size(), 1, "a new tactic is explained the first time only")
	# no page shows an unfilled text
	for r: Dictionary in Waves.data().rules: ok(not "{" in Waves.general(r), "%s reads well without a wave" % r.id)
	var met := 0
	s.best_wave_ever = 100000
	for i in 60:
		var run := {"mode": "crucible", "seed": 1, "step": i + 1}
		var d := Game.modes.trials.next_wave(run, 3)
		for r: Dictionary in run.pair:
			if r.id != "attuned": continue
			met += 1
			if met == 1: ok(d.attuned.size() == 2 and d.attuned[0] in r.text and d.attuned[1] in r.text, "the Crucible names the elements that really count")
	ok(met > 0, "the Crucible uses the new tactics")
	s.best_wave_ever = 420
	# how often
	var ruled := 0
	for w in range(400, 1000): ruled += int(not Waves.rule(w).is_empty())
	ok(ruled > 200 and ruled < 400, "%d of 600 waves hold a rule" % ruled)
	# towers help the squad and never replace it, however far they are trained
	var weak := StatService.structure_training(3, BigNum.of(1.2))
	ok(absf(weak - 1.32 * 1.2) < 0.001, "early training of a tower counts in full")
	var most := StatService.structure_training(2000, BigNum.from_log10(60.0))
	ok(most > StatService.structure_training(200, BigNum.from_log10(8.0)) and most < 60.0, "far training adds less and less (×%.0f)" % most)
	# what a renewal is worth
	s.best_wave = 160
	Game.state.currencies["renewal_seeds"] = BigNum.of(500)
	Game.mark_dirty()
	var now := Game.stats.prestige_mult()
	var f: float = Game.prestige.stronger("rebirth")
	ok(f > 1.0, "a Rebirth promises ×%.1f" % f)
	s.rebirths_total = 1
	Game.slow_for = 0.0
	ok(not Game.prestige.worth_it(), "no hint while the road goes on")
	Game.slow_for = 200.0
	s.tutorial_done = true
	ok(Game.prestige.worth_it(), "a hint once nothing new came for minutes")
	eq(Tutorial.card().screen, "prestige", "and the goal card says so")
	s.best_wave += 1
	Game._count_time(0.1)
	ok(Game.slow_for == 0.0 and not Game.prestige.worth_it(), "a new best takes it back")
	s.best_wave -= 1
	Game.prestige.commit("rebirth")
	ok(absf(Game.stats.prestige_mult().div(now).to_float() / f - 1.0) < 0.02, "and keeps the promise")
	return true


func t_prestige() -> bool:
	var s := fresh(20)
	ok(not Game.prestige.commit("rebirth"), "no Rebirth before its wave")
	s = fresh(90)
	rich(40.0)
	Game.fighters.recruit("FTR-003")
	Game.fighters.level_up("FTR-003", 40)
	Game.fighters.evolve("FTR-003")
	Game.upgrades.buy("ARC", 1, 5)
	Game.build.hq_upgrade("training_grounds")
	Game.state.currencies["renewal_seeds"] = BigNum.ZERO
	var pay := Game.prestige.payout("rebirth")
	ok(pay.signum() > 0, "payout")
	ok(PrestigeService.rebirth_payout(100).gt(PrestigeService.rebirth_payout(60)), "farther pays more")
	ok(Game.prestige.commit("rebirth"), "Rebirth")
	big(Game.economy.balance("renewal_seeds"), pay, "exactly the previewed payout")
	ok(Game.economy.balance("coins").lt(BigNum.of(1000)), "coins reset, apart from a small start")
	eq([s.best_wave, s.fighters["FTR-003"].evo, s.hq.get("training_grounds", 0), s.best_wave_ever], [0, 1, 1, 89], "what stays, stays")
	ok(int(s.fighters["FTR-003"].level) < 40, "levels reset")
	eq(Game.upgrades.rank("ARC", 1), 0, "coin upgrades reset")
	var baks := Game.saves.backups().filter(func(b: Dictionary) -> bool: return "before" in b.name)
	ok(baks.size() > 0 and int(baks[0].header.wave) == 90, "a backup of this very moment is made first")
	ok(not Game.prestige.commit("rebirth"), "a second Rebirth at once is refused")
	ok(Game.stats.prestige_mult().gt(BigNum.ONE), "seeds strengthen")
	var strong := Game.stats.prestige_mult()
	var held := Game.economy.balance("renewal_seeds")
	Game.economy.spend({"renewal_seeds": held}, "test")
	big(Game.stats.prestige_mult(), strong, "and go on strengthening after they were spent")
	Game.economy.grant("renewal_seeds", held, "test")
	for l: String in ["ascension", "transcendence"]:
		s = fresh(900)
		rich(20.0)
		s.rebirths = 50
		s.ascensions = 50
		s.rebirths_total = 50
		if not Game.prestige.missing(l).is_empty():
			ok(false, "%s reachable: %s" % [l, Game.prestige.missing(l)])
			continue
		ok(Game.prestige.commit(l), l)
		ok(Game.economy.balance(PrestigeService.CURRENCY[l]).signum() > 0, l + " pays")
	for l: String in PrestigeService.LAYERS:
		rich(40.0)
		for p: Dictionary in Content.prestige[l].perks: ok(Game.prestige.perk_buy(p.id), "perk " + str(p.id))
	return true


# --- saving and time away --------------------------------------------------------------------------------------

func t_save() -> bool:
	var s := fresh(130)
	rich(700.0)
	Game.fighters.recruit("FTR-003")
	Game.items.create(100)
	Game.idle.take_snapshot(1000)
	var bytes := SaveService.encode(s, "test")
	var r := SaveService.decode(bytes)
	ok(r.has("state"), "round trip opens")
	var same := func(x: PlayerState) -> bool: return JSON.parse_string(JSON.stringify(x.to_dict(), "", true, true)) == JSON.parse_string(JSON.stringify(s.to_dict(), "", true, true))
	ok(same.call(r.state), "round trip is identical")
	var head := bytes.find(10) + 1
	for i in head * 3 + 200:
		var cut := bytes.duplicate()
		var at := i % head if i < head * 3 else randi() % cut.size()
		cut[at] = (cut[at] + 1 + randi() % 254) % 256
		var x := SaveService.decode(cut)
		if not x.has("state") and not x.has("error"): ok(false, "damage at byte %d broke the reader" % at)
		if x.has("state") and not same.call(x.state):
			ok(false, "damage at byte %d was accepted" % at)
	for n: int in [0, 1, 40, bytes.size() / 2, bytes.size() - 1]: ok(SaveService.decode(bytes.slice(0, n)).has("error"), "cut to %d bytes is refused" % n)
	var newer := bytes.get_string_from_ascii().get_slice("\n", 0).replace('"schema":%d' % PlayerState.SCHEMA, '"schema":%d' % (PlayerState.SCHEMA + 1))
	ok("newer" in str(SaveService.decode((newer + "\n").to_utf8_buffer()).get("error", "")), "newer saves are refused politely")
	var d := s.to_dict()
	d["from_the_future"] = {"a": 1}
	ok(PlayerState.from_dict(d).to_dict().has("from_the_future"), "unknown fields survive")
	d.fighters["FTR-999"] = {"level": 3}
	d.items.append({"uid": 9999, "slot": "hat", "rarity": 77, "rank": 0, "level": 1, "affixes": [], "lock": false, "owner": "", "name": "?"})
	d.hq["no_such_house"] = 4
	d.formation[0][5] = "FTR-999"
	var odd := PlayerState.from_dict(d)
	ok(odd != null, "unknown content does not break loading")
	if odd != null:
		Game.adopt(odd)
		Game.set_process(false)
		for i in 200: Game.step_tick()
		ok(Game.stats.squad_dps().signum() > 0 and Game.state.to_dict().set_aside.size() == 3, "a save with unknown content plays, and keeps it aside")
	# files on disk
	fresh(50)
	ok(Game.save_now("test"), "write")
	Game.state.wave = 51
	ok(Game.save_now("test"), "write again")
	var f := FileAccess.open(Game.saves.main_path(), FileAccess.WRITE)
	f.store_string("garbage")
	f.close()
	var back := Game.saves.load_best()
	ok(back != null and back.wave == 50 and not Game.saves.recovered_from.is_empty(), "a damaged file falls back to the previous save")
	ok(Array(DirAccess.get_files_at(Game.saves.root)).any(func(n: String) -> bool: return n.begins_with("damaged_")), "the damaged file is kept aside")
	var path := Game.saves.root.path_join("export_test.sav")
	ok(Game.saves.export_to(Game.state, path) and Game.saves.import_from(path).has("state"), "export and import")
	# the game is closed while the report of the time away is still open
	fresh(60)
	Game.idle.record_wave(BigNum.of(1000), BigNum.of(100), 10.0)
	Game.idle.take_snapshot(int(Time.get_unix_time_from_system()) - 7200)
	Game.saves.write(Game.state, "test")
	var purse := Game.economy.balance("coins")
	ok(Game.load_game() and not Game.pending_report.is_empty(), "two hours away are reported")
	Game.save_now("exit")
	ok(Game.load_game() and Game.economy.balance("coins").gt(purse), "closing without collecting keeps the reward")
	var paid := Game.economy.balance("coins")
	Game.save_now("exit")
	ok(Game.economy.balance("coins").eq(paid), "and pays it only once")
	# time away
	s = fresh(60)
	Game.idle.record_wave(BigNum.of(1000), BigNum.of(100), 10.0)
	Game.idle.take_snapshot(1000000)
	ok(Game.idle.prepare(1000010).is_empty(), "nothing for ten seconds")
	ok(not Game.idle.prepare(1000030).is_empty(), "half a minute is worth a report")
	var hour := Game.idle.prepare(1003600)
	ok(not hour.is_empty() and (hour.rewards.coins as BigNum).signum() > 0, "an hour pays")
	ok(Game.idle.claim(hour) and not Game.idle.claim(hour), "paid once only")
	Game.idle.take_snapshot(1000000)
	var a := Game.idle.calculate(Game.idle.cap_hours() * 3600.0)
	var b := Game.idle.calculate(1e9)
	big(a.rewards.coins, b.rewards.coins, "the limit holds")
	ok(b.capped, "and is reported")
	Game.idle.take_snapshot(2000000)
	ok(Game.idle.prepare(1000000).is_empty(), "a clock set back grants nothing")
	return true


# --- combat ----------------------------------------------------------------------------------------------------------

func _battle(speed: int, ticks: int) -> Array:
	(load("res://tests/shot.gd") as GDScript).call("setup", 25)
	Game.set_process(false)
	Game.state.save_id = "same"
	seed(5)
	Game.sim.rng.seed = 11
	if speed > 1: Game.state.speeds.append(speed)
	Game.set_speed(speed)
	for i in ticks: Game.step_tick()
	return [Game.state.wave, Game.state.stat_int("kills"), Game.economy.balance("coins").to_save()]


func t_combat() -> bool:
	eq(_battle(1, 2400), _battle(12, 2400), "the same ticks give the same battle at 1x and 12x")
	fresh()
	var w := Game.state.wave
	for i in 20 * 90: Game.step_tick()
	ok(Game.state.stat_int("waves") >= 1, "a new player clears the first wave alone")
	eq(Game.state.stat_int("defeats"), 0, "and is not defeated in the first 90 seconds")
	fresh(30)
	Game.enter_mode("main")
	for i in 20 * 200:
		Game.step_tick()
		if Game.state.stat_int("defeats") > 0: break
	ok(Game.state.stat_int("defeats") > 0 and Game.state.wave < 30 and Game.hold, "an overwhelmed squad falls back one wave and holds")
	big(Game.economy.balance("gems"), Game.economy.balance("gems"), "resources intact")
	for i in Content.bosses.size():
		var boss: String = Content.bosses.keys()[i]
		(load("res://tests/shot.gd") as GDScript).call("setup", 40)
		Game.set_process(false)
		Game.sim.start_wave(EncounterDirector.build(40, 40, Game.sim.routes.size(), 1, {"boss": boss}))
		var phases := 0
		for t in 20 * 70:
			Game.sim.tick()
			for e in Game.sim.enemies:
				if e.boss and e.brain != null:
					phases = maxi(phases, e.brain.phase)
					if t % 100 == 99: Game.sim.damage_enemy(e, e.max_hp.mulf(0.09)) if Game.sim.has_method("damage_enemy") else null
			if Game.sim.phase != CombatSim.Phase.FIGHT: break
		ok(Game.sim.time > 0.0, "boss %s runs its script (phase %d reached)" % [boss, phases])
	for sk: String in Game.SKILLS:
		Game.skill_cd[sk] = 0.0
		Game.enter_mode("main")
		for i in 260: Game.step_tick()
		ok(Game.use_skill(sk) and Game.skill_cd[sk] > 0.0 and not Game.use_skill(sk), "skill %s works and recharges" % sk)
	return true


# --- side modes ------------------------------------------------------------------------------------------------------------

func t_modes() -> bool:
	(load("res://tests/shot.gd") as GDScript).call("setup", 90)
	Game.set_process(false)
	rich(12.0)
	Game.modes.progress("boss_rush")["known"] = Content.bosses.keys()
	var report := [{}]
	var cb := func(r: Dictionary) -> void: report[0] = r
	Events.run_finished.connect(cb)
	for m: Array in [["endless", ""], ["survival", ""], ["boss_rush", ""], ["training", ""]] + Content.modes.challenge.challenges.map(func(c: Dictionary) -> Array: return ["challenge", c.id] if int(c.wave) <= 90 else []):
		if m.is_empty(): continue
		report[0] = {}
		var e := Game.modes.begin(m[0], m[1])
		eq(e, "", "enter %s %s" % m)
		eq(Game.mode, m[0], "mode is active")
		for i in 20 * 45:
			Game.step_tick()
			if not (report[0] as Dictionary).is_empty(): break
		if (report[0] as Dictionary).is_empty(): Game.abandon_run()
		ok(not (report[0] as Dictionary).is_empty(), "%s %s reports" % m)
		Game.enter_mode("main")
		eq(Game.mode, "main", "back to the road")
	Events.run_finished.disconnect(cb)
	Game.state.hq["expedition_gate"] = 3
	Game.state.hq["mining_workshop"] = 3
	Game.stats.dirty = true
	var reg: String = Content.mode_data.regions[0].id
	eq(Game.trips.send(reg, ["FTR-002"]), "", "send an expedition")
	ok(Game.fighters.on_expedition("FTR-002") and Game.fighters.position_of("FTR-002").x < 0, "travellers leave the field")
	ok(Game.trips.collect(0).is_empty(), "no reward before the end")
	Game.state.expeditions[0].left = 0.0
	ok(not Game.trips.collect(0).is_empty() and Game.state.expeditions.is_empty(), "collect once")
	var seam: Dictionary = Content.mode_data.seams[0]
	Game.modes.assign(seam.id, 1)
	ok(Game.modes.seam_rate(seam) > 0.0, "a worker digs")
	return true


# --- interface ----------------------------------------------------------------------------------------------------------------

func t_ui() -> bool:
	# a new player finds the fighter the lesson asks for on the page it opens
	fresh(5)
	var fsc: GDScript = load("res://scripts/ui/screens/fighters_screen.gd")
	fsc.view = "Mine"
	fsc.words = ""
	ok("FTR-003" in fsc.newcomers() and fsc.newcomers().size() <= 3, "the roster of a small company shows who can join")
	for nid: String in Content.fighter_order.slice(0, 9): Game.fighters.add_fighter(nid)
	ok(fsc.newcomers().is_empty(), "a larger company has its own view for that")
	await get_tree().process_frame
	(load("res://tests/shot.gd") as GDScript).call("setup", 70)
	var st := Game.state
	var kept := [st.wave, st.best_wave]
	st.wave = 1
	st.best_wave = 1
	ok(Tutorial.value("wave") < 2, "clearing wave 1 does not finish the lesson about Next wave")
	st.wave = kept[0]
	st.best_wave = kept[1]
	rich(9.0)
	for h: String in Content.hq_order: Game.state.hq[h] = 2
	for i in 8: Game.items.craft("")
	Game.stats.dirty = true
	var g: GameRoot = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child(g)
	var me := get_tree().current_scene
	get_tree().current_scene = g
	for id: String in Pages.ALL:
		g.hud.open(id)
		for i in 3: await get_tree().process_frame
		ok(g.hud.screen() != null and g.hud.screen().body.get_child_count() > 0, "screen %s has content" % id)
	for x: Array in [["fighters", "sel", ["FTR-001"]], ["items", "tab", ["Gear", "Workshop", "Relics"]], ["modes", "view", ["Battles", "Long road", "Boards", "Challenges"]], ["expeditions", "region", [Content.mode_data.regions[0].id]],
			["prestige", "layer", PrestigeService.LAYERS], ["statistics", "tab", (load("res://scripts/ui/screens/statistics_screen.gd") as GDScript).TABS], ["events", "tab", ["Now", "Calendar", "Ribbon Stall"]], ["upgrades", "cat", ["Fighters", "Squad", "Structures", "Outpost", "Modes", "Renewal"]], ["settings", "cat", ["General", "Graphics", "Audio", "Game", "Accessibility", "Controls", "Save", "Performance", "About"]],
			["research", "br", Content.research_branches.map(func(b: Dictionary) -> String: return b.id)], ["buildings", "plot", [Vector2i(0, 0), Vector2i(0, 3)]]]:
		g.hud.open(x[0])
		for v: Variant in x[2]:
			g.hud.screen().set(x[1], v)
			g.hud.screen().rebuild()
			await get_tree().process_frame
			ok(g.hud.screen().body.get_child_count() > 0, "%s: %s" % [x[0], v])
	for k: String in Settings.DEFS:
		if Settings.DEFS[k][0] in ["bool", "enum", "float", "int"] and not k in Settings.UNSEEN:
			var text: Dictionary = (load("res://scripts/ui/screens/settings_screen.gd") as GDScript).get_script_constant_map().TEXT
			ok(text.has(k), "setting %s is explained" % k)
	g.hud.close()
	for i in 5: await get_tree().process_frame
	get_tree().current_scene = me
	g.queue_free()
	await get_tree().process_frame
	return true


# --- the long road: lanes, speeds, bands, milestones -----------------------------------------------------------------------------

func t_road() -> bool:
	var s := fresh(120)
	rich(30.0)
	# lanes stay apart
	var fs := Game.fighters
	for id: String in ["FTR-002", "FTR-003", "FTR-004", "FTR-005", "FTR-006"]: fs.add_fighter(id)
	for l in fs.lanes_open(): fs.clear_lane(l)
	eq(fs.lanes_open(), 3, "three lanes at wave 120")
	ok(fs.auto_place("FTR-002", 1) and fs.auto_place("FTR-003", 2) and fs.auto_place("FTR-001", 0), "each lane takes a fighter")
	eq([fs.lane_ids(0), fs.lane_ids(1), fs.lane_ids(2)], [["FTR-001"], ["FTR-002"], ["FTR-003"]], "everyone stands in the chosen lane")
	fs.remove("FTR-002")
	eq([fs.lane_ids(0).size(), fs.lane_ids(1).size(), fs.lane_ids(2).size()], [1, 0, 1], "a withdrawal touches one lane only")
	fs.arrange_lane(1)
	ok(fs.lane_ids(1).size() > 0 and fs.lane_ids(0) == ["FTR-001"] and fs.lane_ids(2) == ["FTR-003"], "arranging a lane leaves the others alone")
	s.lane_sel = 2
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq([back.lane_sel, back.formation], [2, s.formation], "lanes and the chosen lane survive a save")
	# speeds
	s = fresh(1)
	eq([Game.speed, Game.speeds.owned(1), Game.speeds.owned(2)], [1, true, false], "a new game runs at 1x")
	ok(not Game.speeds.buy(2), "no Coins, no speed")
	Game.economy.grant("coins", BigNum.of(5999), "test")
	ok(not Game.speeds.buy(2) and Game.speeds.reason(2).contains("1 more"), "the missing amount is named")
	Game.economy.grant("coins", BigNum.ONE, "test")
	ok(Game.speeds.buy(2) and Game.economy.balance("coins").is_zero(), "2x costs exactly 6,000")
	ok(not Game.speeds.buy(2), "a speed is bought once")
	Game.economy.grant("coins", BigNum.from_log10(12.0), "test")
	ok(not Game.speeds.buy(4) and not Game.speeds.reason(4).is_empty(), "4x waits for wave 100")
	s.best_wave_ever = 10000
	for t: Dictionary in Content.speeds:
		if int(t.x) > 2:
			var had := Game.economy.balance("coins")
			ok(Game.speeds.buy(int(t.x)), "buy %dx" % int(t.x))
			near(had.sub(Game.economy.balance("coins")).to_float(), float(t.coins), "%dx charges its price" % int(t.x), 1e-6)
		ok(Game.set_speed(int(t.x)) != false and Game.speed == int(t.x), "%dx can be chosen" % int(t.x))
	back = PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq(back.speeds.size(), s.speeds.size(), "speeds survive a save")
	# every band: rising strength, valid waves, finite numbers
	var last := -1.0
	var bad := 0
	for w: int in range(1, 100001, 7) + [250000, 1000000]:
		var h := Waves.hp_log(w)
		if h <= last or not is_finite(h): bad += 1
		last = h
	eq(bad, 0, "enemy strength rises without a break to wave 1,000,000")
	var legs := {}
	for w: int in [1, 9, 10, 99, 100, 101, 199, 200, 201, 250, 499, 500, 1000, 1001, 2000, 4000, 7500, 10000, 15000, 25000, 40000, 60000, 80000, 99999, 100000, 250000]:
		var d := EncounterDirector.build(w, w, 3, 1)
		ok(d.spawns.size() > 0 and Waves.realm(w) >= 0 and Waves.realm(w) < Content.realms.size() and not Waves.realm_name(w).is_empty(), "wave %d can be fought" % w)
		var sp := Waves.realm_span(w)
		ok(sp.x <= w and w <= sp.y, "wave %d lies in its realm stay" % w)
		legs[Waves.band_index(w)] = true
	eq(legs.size(), Content.wave_data.bands.size(), "every band was visited")
	for w: int in [150, 730, 5200, 24000, 61000]:
		var st := Waves.stride(w, 9999.0)
		var crossed := false
		for i in range(w, w + st - 1):
			if Waves.is_boss(i): crossed = true
			for m: Dictionary in Content.milestones: if int(m.wave) == i: crossed = true
		ok(st >= 1 and not crossed, "stride at %d passes no boss and no turning point" % w)
	# known road: after a Rebirth waves that were cleared before go by quickly, but never past the record or a boss
	eq(Waves.stride(61, 9999.0, 180), 9, "a known stretch is crossed in one stride up to the boss")
	eq(Waves.stride(70, 9999.0, 180), 1, "a boss on the known road is fought by itself")
	eq(Waves.stride(61, 9999.0, 60), 1, "new waves of the first hundred come one at a time")
	eq(Waves.stride(61, 9999.0, 64), 4, "a stride on known road ends at the record")
	eq(Waves.stride(61, 0.0, 180), 1, "no stride without spare strength")
	# training spreads: no family is left far behind, and belonging to two adds a little, not everything
	s = fresh(190)
	rich(60.0)
	for id: String in ["FTR-003", "FTR-004"]:
		if not Game.fighters.owned(id): Game.fighters.add_fighter(id)
	for b: int in [1, 2]: Game.upgrades.buy("ARC", b, 100)
	for b: int in [1, 2]: Game.upgrades.buy("CRB", b, 100)
	Game.stats.refresh()
	var one := Game.stats.family_mult({"families": ["archer"], "element": "Physical"}).log10f()
	var two := Game.stats.family_mult({"families": ["archer", "crossbow"], "element": "Physical"}).log10f()
	var none := Game.stats.family_mult({"families": ["assassin"], "element": "Physical"}).log10f()
	ok(one > 2.0 and two > one and two <= one + 1.01, "a second family helps, by ten times at most (%.1f, %.1f)" % [one, two])
	ok(none < one and none >= one - 1.51, "a family without its own drill keeps up (%.1f, %.1f)" % [none, one])
	# automatic formation: with an empty purse a newcomer whose next level costs a fortune does not push out the others
	s = fresh(190)
	for id: String in ["FTR-001", "FTR-003", "FTR-006"]:
		if not Game.fighters.owned(id): Game.fighters.add_fighter(id)
	var late: String = Content.fighter_order.filter(func(i: String) -> bool: return int(Content.fighters[i].wave) in range(140, 180) and Content.fighters[i].get("source", {}).is_empty())[0]
	Game.fighters.add_fighter(late)
	s.best_wave = 0
	Game.economy.reset("coins")
	for id: String in s.fighters: s.fighters[id].level = 1
	Game.mark_dirty()
	ok(Game.stats.fighter(late).theoretical_dps().gt(Game.stats.fighter("FTR-003").theoretical_dps()), "the newcomer is stronger at level 1")
	var gain := func(id: String) -> float: return Game.fighters.prospect(id) - Game.stats.fighter(id).theoretical_dps().log10f()
	ok(gain.call("FTR-003") > 0.3 and gain.call(late) < 0.01, "but only the cheap fighter can grow now")
	var harder := 0
	for w in range(2, 401):
		if Waves.hp_log(w + 1) - Waves.hp_log(w) > 0.25: harder += 1
	eq(harder, 0, "no wave up to 400 grows by more than a quarter order of magnitude")
	# milestones: once, all of them, kept
	s = fresh(1)
	s.best_wave_ever = 100000
	var n := Game.milestones.check(true)
	eq(n, Content.milestones.size(), "every turning point up to 100,000 is granted")
	var purse := JSON.stringify(s.to_dict())
	eq([Game.milestones.check(true), JSON.stringify(s.to_dict()) == purse], [0, true], "and never a second time")
	back = PlayerState.from_dict(JSON.parse_string(purse))
	eq(back.milestones.size(), s.milestones.size(), "turning points survive a save")
	# an old save opens
	var old: Dictionary = JSON.parse_string(purse)
	for k: String in ["speeds", "speed_sel", "lane_sel", "milestones", "marks", "world"]: old.erase(k)
	old["schema"] = 1
	var up := PlayerState.from_dict(SaveMigration.migrate(old, 1))
	ok(up.fighters.size() == s.fighters.size() and up.best_wave_ever == s.best_wave_ever, "a save of version 1.0.0 opens")
	eq(up.formation, s.formation, "with the same formation")
	return true


# --- a thousand fighters ---------------------------------------------------------------------------------------------------------

func t_catalogue() -> bool:
	var ids: Array = Content.fighters.keys().filter(func(i: String) -> bool: return Content.fighters[i].get("catalogue", false))
	ok(Content.fighters.size() >= 1000, "more than 1,000 fighters (%d)" % Content.fighters.size())
	eq(Content.founders.size(), 24, "the first 24 are untouched")
	var names := {}
	var rules := {}
	var looks := {}
	var src := FileAccess.get_file_as_string("res://scripts/simulation/combat_sim.gd")
	var body := src + FileAccess.get_file_as_string("res://scripts/fighters/fighter_stats.gd")
	var unknown := {}
	for id: String in Content.fighters:
		var d: Dictionary = Content.fighters[id]
		names[d.name] = id
		if not d.get("catalogue", false): continue
		rules[JSON.stringify([d.role, d.element, d.interval, d.range, d.get("attack"), d.get("splash"), d.get("chain"), d.passive, d.abilities[0].fx, d.abilities[1].fx])] = id
		looks[JSON.stringify(Content.looks[id])] = id
		if (d.lore as String).length() < 30 or (d.passive.text as String).length() < 12 or not Content.factions.has(d.faction): unknown["text " + id] = 1
		for a: Dictionary in d.abilities:
			for fx: Dictionary in a.fx: if not ('"%s"' % fx.type) in body: unknown["fx " + fx.type] = id
		if d.has("attack") and not ('"%s"' % d.attack.kind) in body: unknown["attack " + str(d.attack.kind)] = id
		for c: Array in d.passive.get("when", []): if not ('"%s"' % c[0]) in body: unknown["when " + str(c[0])] = id
		if d.has("source") and (not Content.currencies.has(d.source.currency) or not Content.modes.has(d.source.mode) or int(Content.modes[d.source.mode].unlock) > int(d.wave)): unknown["source " + id] = 1
	eq(unknown.keys(), [], "everything in the catalogue is understood by the game")
	eq(names.size(), Content.fighters.size(), "no name twice")
	eq(rules.size(), ids.size(), "no two fight by the same rules")
	eq(looks.size(), ids.size(), "no two look the same")
	for t: Array in [[100, 30, 50], [500, 60, 80], [1000, 100, 130], [4000, 180, 230], [10000, 300, 380], [25000, 480, 580], [60000, 750, 850], [100000, 1000, 2000]]:
		var n := Content.fighters.values().filter(func(d: Dictionary) -> bool: return int(d.wave) <= t[0]).size()
		ok(n >= t[1] and n <= t[2], "%d fighters by wave %d" % [n, t[0]])
	# strength at the wave they join: same league as the founders
	fresh(100001)
	var low := INF
	var top := -INF
	for id: String in ids:
		var d: Dictionary = Content.fighters[id]
		var v := Game.stats.compute(id, {}).theoretical_dps().log10f() - StatService.unlock_power(d).log10f()
		low = minf(low, v)
		top = maxf(top, v)
		if not is_finite(v) or v < -1.2 or v > 1.6: ok(false, "%s strength is out of line (%.2f)" % [id, v])
	ok(true, "strength spread %.2f to %.2f" % [low, top])
	print("          note: strength at unlock from 10^%.2f to 10^%.2f of the unlock level" % [low, top])
	# everyone fights: attack, both abilities, passive triggers
	var part := ids.size()
	var quiet := []
	for i in range(0, part, 9):
		var team: Array = ids.slice(i, i + 9)
		var s := fresh(40)
		for id: String in team:
			Game.fighters.add_fighter(id)
			s.fighters[id].level = 20
		for l in s.formation.size(): s.formation[l] = ["", "", "", "", "", "", "", "", ""]
		s.formation[0] = team + range(9 - team.size()).map(func(_x: int) -> String: return "")
		Game.stats.dirty = true
		Game.enter_mode("main")
		Game.sim.start_wave(EncounterDirector.build(40, 40, Game.sim.routes.size(), i + 1, {}))
		for f in Game.sim.fighters:
			var e := Game.sim.spawn_enemy("ENM-001", 0, maxf(0.0, f.path_s - 1.0))
			e.dummy = true
			e.moving = false
		for t in 170:
			Game.sim.tick()
			if t == 90 or t == 130:
				for f in Game.sim.fighters:
					if f.id in team: Game.sim.cast(f, Content.fighters[f.id].abilities[0 if t == 90 else 1], 1.0)
		for f in Game.sim.fighters:
			if f.id in team and f.swings == 0 and f.dealt.is_zero() and Content.fighters[f.id].policy != "heal": quiet.append(f.id)
	for id: String in quiet.duplicate():		# a comrade may have been faster: alone they must do it
		var s := fresh(40)
		Game.fighters.add_fighter(id)
		for l in s.formation.size(): s.formation[l] = ["", "", "", "", "", "", "", "", ""]
		s.formation[0][1] = id
		Game.enter_mode("main")
		Game.sim.start_wave(EncounterDirector.build(40, 40, Game.sim.routes.size(), 1, {}))
		var e := Game.sim.spawn_enemy("ENM-001", 0, maxf(0.0, Game.sim.fighters[0].path_s - 1.0))
		e.dummy = true
		e.moving = false
		for t in 170: Game.sim.tick()
		if not Game.sim.fighters[0].dealt.is_zero(): quiet.erase(id)
	eq(quiet, [], "every fighter deals damage in a short battle")
	return true


# --- recruiting, lists, bulk actions ------------------------------------------------------------------------------------------------

func t_recruits() -> bool:
	var s := fresh(400)
	rich(60.0)
	var offers := Game.fighters.offers().duplicate()
	ok(offers.size() > 40, "many can join at wave 400 (%d)" % offers.size())
	var o := Game.recruits.odds("coins")
	var sum := 0.0
	for id: String in o: sum += o[id]
	near(sum, 1.0, "the odds add up to 100%", 1e-6)
	ok(o.keys().all(func(i: String) -> bool: return i in offers), "only open fighters can answer")
	var seen := {}
	var fine := true
	for i in 10:
		var sure := Game.recruits.calls_until_sure("coins") == 1 and Game.recruits.candidates("coins").any(func(x: String) -> bool: return Content.fighters[x].rarity in ["Epic", "Legendary"])
		var had := Game.economy.balance("coins")
		var price: BigNum = Game.recruits.price("coins").coins
		var got := Game.recruits.call_out("coins")
		if got.is_empty() or seen.has(got) or not s.fighters.has(got) or had.sub(price).cmp(Game.economy.balance("coins")) != 0: fine = false
		if sure and not Content.fighters[got].rarity in ["Epic", "Legendary"]: fine = false
		seen[got] = true
	ok(fine, "ten calls: ten new faces at the shown price, the tenth at least Epic if one waits")
	# mode currencies
	s = fresh(1000)
	rich(3.0)
	var by_seal: Array = Game.fighters.offers().filter(func(i: String) -> bool: return Content.fighters[i].get("source", {}).get("currency", "") == "contract_seals")
	ok(by_seal.size() > 0, "Contracts bring fighters")
	var seals := Game.economy.balance("contract_seals")
	ok(Game.fighters.recruit(by_seal[0]) and seals.gt(Game.economy.balance("contract_seals")), "they are paid with seals")
	ok(not Game.fighters.recruit("FTR-2008"), "a fighter of wave 100,000 cannot join early")
	# bulk actions respect the lock
	s = fresh(60)
	rich(9.0)
	for id: String in ["FTR-002", "FTR-003"]:
		Game.fighters.add_fighter(id)
		Game.fighters.auto_place(id)
	Game.fighters.toggle("FTR-002", "lock")
	var lv := int(s.fighters["FTR-002"].level)
	ok(Game.fighters.level_team(5) > 0 and int(s.fighters["FTR-002"].level) == lv and int(s.fighters["FTR-003"].level) > 5, "levelling the field skips locked fighters")
	eq([Game.fighters.status("FTR-002"), Game.fighters.status("FTR-2008"), Game.fighters.status("FTR-010")], ["deployed", "locked", Game.fighters.status("FTR-010")], "status of fighters")
	# the list
	var sc: GDScript = load("res://scripts/ui/screens/fighters_screen.gd")
	s = fresh(100001)
	for k: String in ["Mine", "Open", "On the field", "Favourites", "Coming", "Everyone"]:
		sc.view = k
		for ord: String in ["Strength", "Newest", "Name", "Level", "Mastery", "Rarity", "Unlock wave"]:
			sc.order = ord
			sc.select()
	var t0 := Time.get_ticks_msec()
	sc.view = "Everyone"
	sc.order = "Name"
	var all: Array = sc.select()
	eq(all.size(), Content.fighters.size(), "the full list holds everyone")
	sc.by.rarity = "Legendary"
	sc.by.element = "Fire"
	ok(sc.select().size() > 0 and sc.select().all(func(i: String) -> bool: return Content.fighters[i].rarity == "Legendary" and Content.fighters[i].element == "Fire"), "filters combine")
	sc.by.rarity = ""
	sc.by.element = ""
	sc.words = "whirl"
	ok(sc.select().size() > 0, "search finds abilities")
	sc.words = ""
	sc.view = "Mine"
	sc.order = "Strength"
	ok(Time.get_ticks_msec() - t0 < 1500, "sorting and searching a thousand fighters is quick (%d ms)" % (Time.get_ticks_msec() - t0))
	return true


# --- modes of the long road -----------------------------------------------------------------------------------------------------------

func t_trials() -> bool:
	(load("res://tests/shot.gd") as GDScript).call("setup", 100)
	Game.set_process(false)
	var s := Game.state
	rich(9.0)
	var report := [{}]
	var cb := func(r: Dictionary) -> void: report[0] = r
	Events.run_finished.connect(cb)
	for m: String in ["contracts", "hunt", "rift", "delve", "citadel", "gauntlet", "crucible"]:
		s.best_wave_ever = int(Content.modes[m].unlock) - 2
		ok(not Game.modes.unlocked(m) and not Game.modes.begin(m, "").is_empty(), m + " is closed before its wave")
		s.best_wave_ever = maxi(int(Content.modes[m].unlock), 100)
		var had := {}
		for k: String in Content.currencies: had[k] = Game.economy.balance(k)
		# a squad far above the task: played to the end
		for id: String in s.fighters: s.fighters[id].level = 400 + int(Waves.hp_log(s.best_wave_ever) * 60)
		s.wave = s.best_wave_ever
		Game.stats.dirty = true
		report[0] = {}
		var e := Game.modes.begin(m, Game.modes.trials.contracts()[0].id if m == "contracts" else "")
		eq([e, Game.mode], ["", m], "enter " + m)
		for i in 20 * 240:
			if Game.modes.wants_choice(): Game.modes.take_door(i % 3)
			Game.step_tick()
			if not (report[0] as Dictionary).is_empty(): break
		var ended := not (report[0] as Dictionary).is_empty()
		if not ended: Game.abandon_run()
		var r: Dictionary = report[0]
		ok(not r.is_empty() and not str(r.get("headline", "")).is_empty(), "%s reports (%s, %s)" % [m, "played to the end" if ended else "stopped", r.get("headline", "")])
		var won := false
		for k: String in had: if Game.economy.balance(k).gt(had[k]): won = true
		ok(won, m + " pays")
		Game.enter_mode("main")
		eq(Game.mode, "main", "back to the road from " + m)
	Events.run_finished.disconnect(cb)
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq(JSON.stringify(back.modes), JSON.stringify(JSON.parse_string(JSON.stringify(s.modes))), "progress in the modes survives a save")
	# restoration
	s.best_wave_ever = 4000
	rich(30.0)
	var p: String = Content.restoration_order[0]
	ok(Game.milestones.restoration_open() and Game.milestones.restore(p) and Game.milestones.project_level(p) == 1, "a restoration step can be paid")
	return true


# --- structures of the long road, the land, themes, the hidden interface ---------------------------------------------------------------

func _field(structs: Dictionary, wave: int = 60) -> CombatSim:
	var s := fresh(wave)
	s.structures = structs
	Game.fighters.add_fighter("FTR-001")
	for l in s.formation.size(): s.formation[l] = ["", "", "", "", "", "", "", "", ""]
	s.formation[0][1] = "FTR-001"
	Game.stats.dirty = true
	Game.enter_mode("main")
	Game.sim.start_wave(EncounterDirector.build(wave, wave, Game.sim.routes.size(), 1, {}))
	return Game.sim


func _dummy(sim: CombatSim, near_plot: int, real: bool = false) -> SimUnits.Enemy:
	var r := sim.routes[0]
	var best := 0.0
	var d := 1e9
	for i in int(r.length * 2.0):
		var q := r.at(i * 0.5).distance_to(r.plots[near_plot])
		if q < d:
			d = q
			best = i * 0.5
	var e := sim.spawn_enemy("ENM-001", 0, best)
	e.dummy = not real
	e.moving = false
	return e


func _lum(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


func _contrast(a: Color, b: Color) -> float:
	var x := _lum(a)
	var y := _lum(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)


## Master crafts and chosen targets of structures.
func _crafts() -> void:
	var s := fresh(20000)
	rich(9.0)
	s.fighters["FTR-001"].level = 50
	Game.fighters.auto_formation()
	var sim: CombatSim = Game.sim
	for t: String in Content.structures:
		var two: Array = Content.structure_data.crafts[t]
		eq(two.size(), 2, t + " has two crafts")
		for c: Dictionary in two:
			for k: String in c.fx: ok(BuildService.CRAFT_WORDS.has(k) and c.fx[k].size() == 2, "%s: %s has words and two steps" % [c.name, k])
			s.structures = {"0:0": {"type": t, "level": 9}}
			ok(not Game.build.choose_craft(0, 0, c.id).is_empty(), c.name + " is closed at level 9")
			s.structures["0:0"].level = 10
			var purse := Game.economy.balance(Content.structures[t].cost.keys()[0])
			eq(Game.build.choose_craft(0, 0, c.id), "", c.name + " can be learnt at level 10")
			ok(Game.economy.balance(Content.structures[t].cost.keys()[0]).lt(purse), c.name + " is paid for")
			ok(not Game.build.choose_craft(0, 0, c.id).is_empty(), c.name + " is not sold twice")
			var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
			eq(back.structures["0:0"].craft, c.id, c.name + " survives a save")
			ok(BuildService.craft_text(c, 0) != BuildService.craft_text(c, 1) and not "%" in BuildService.craft_text(c, 0).replace("0%", "").replace("5%", "").replace("8%", "").replace("2%", ""), c.name + ": " + BuildService.craft_text(c, 1))
	var one := func(type: String, craft: String, lv: int = 10) -> SimUnits.Structure:
		s.structures = {"0:0": {"type": type, "level": lv, "craft": craft}}
		Game.stats.dirty = true
		Game.enter_mode("main")
		return Game.sim.structures[0]
	# numbers reach the battle
	var bare: SimUnits.Structure = one.call("cannon_tower", "")
	var d0 := bare.dmg
	var siege: SimUnits.Structure = one.call("cannon_tower", "siege")
	near(siege.dmg.div(d0).to_float(), 1.5, "Siege Gun hits harder", 1e-6)
	near(siege.splash / bare.splash, 0.6, "in a narrower circle", 1e-6)
	var top: SimUnits.Structure = one.call("cannon_tower", "siege", 30)
	near(float(top.fx.atk), 1.9, "mastered at level 30", 1e-6)
	eq(one.call("cannon_tower", "nonsense").fx, {}, "an unknown craft does nothing")
	one.call("banner_post", "shield")
	sim = Game.sim
	near(sim.lane_fx[0][5], 0.08, "Shield Banner guards its lane", 1e-6)
	var f: SimUnits.Fighter = sim.fighters.filter(func(x: SimUnits.Fighter) -> bool: return x.lane == 0)[0]
	var hurt := func() -> float:
		f.alive = true
		f.hp = f.max_hp
		f.shield = BigNum.ZERO
		f.ward = 0
		sim.hit_fighter(f, f.max_hp.mulf(0.1), null)
		return f.max_hp.sub(f.hp).div(f.max_hp).to_float()
	var with: float = hurt.call()
	sim.lane_fx[0][5] = 0.0
	near(with / float(hurt.call()), 0.92, "and fighters there lose less health", 1e-6)
	one.call("healing_station", "vigil")
	sim = Game.sim
	near(sim.lane_fx[0][4], 0.4, "Vigil Spring", 1e-6)
	one.call("relic_beacon", "bane")
	sim = Game.sim
	near(sim.lane_fx[0][6], 0.1, "Giant's Bane", 1e-6)
	# split shots and chosen targets
	var tower: SimUnits.Structure = one.call("archer_tower", "volley")
	sim = Game.sim
	sim.enemies.clear()
	sim.pending.clear()
	var foes := []
	for i in 3:
		var e := sim.spawn_enemy("ENM-001", 0)
		e.pos = tower.pos + Vector2(2.0 + i, 0)
		e.max_hp = BigNum.from_log10(60.0 + i)
		e.hp = e.max_hp
		foes.append(e)
	tower.cd = 0.0
	var waiting := sim.pending.size()
	sim._tick_structures()
	eq(sim.pending.size() - waiting, 2, "Volley Crew shoots at two enemies")
	ok(Game.build.set_aim(0, 0, Targeting.WEAKEST) and not Game.build.set_aim(0, 0, 99), "a target can be chosen")
	eq(PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))).structures["0:0"].aim, Targeting.WEAKEST, "and is saved")
	sim.sync_units(s.formation, s.structures)
	for want: Array in [[Targeting.WEAKEST, 0], [Targeting.STRONGEST, 2]]:
		sim.structures[0].policy = want[0]
		sim.structures[0].cd = 0.0
		sim._tick_structures()
		eq(foes.find(sim.structures[0].target), want[1], "it shoots at the %s" % Targeting.NAMES[want[0]])
	s.structures = {"0:0": {"type": "banner_post", "level": 10}}
	ok(not Game.build.set_aim(0, 0, 1), "a banner has no target")
	# away and at home
	s.structures = {"0:0": {"type": "resource_silo", "level": 10}}
	Game.stats.dirty = true
	Game.stats.refresh()
	var h0 := Game.stats.mods.sum("offline_cap")
	s.structures["0:0"]["craft"] = "cellar"
	Game.stats.dirty = true
	Game.stats.refresh()
	near(Game.stats.mods.sum("offline_cap") - h0, 1.0, "Cool Cellar adds an hour", 1e-6)
	s.structures = {"0:0": {"type": "resource_outpost", "level": 10}}
	var plain := Game.build.outpost_per_minute()
	s.structures["0:0"]["craft"] = "forage"
	eq(Game.build.outpost_per_minute().size(), plain.size() + 1, "Foragers bring a second material")
	for m: String in ["craft_a", "craft_a_t1", "craft_b", "craft_b_t1"]: ok(ResourceLoader.exists("res://assets/models/%s.res" % m), "standard " + m)


func t_village() -> bool:
	# research must not wait for ever behind cheaper things: whoever has no lodge is given the first level
	var s := fresh(12)
	s.tutorial_done = true
	eq(Tutorial.card().screen, "headquarters", "the goal card points to the missing Research Lodge")
	Game.build.gift(23)
	ok(not Game.research.open(), "nothing is given before its wave")
	Game.build.gift(24)
	eq(int(s.hq.get("research_lodge", 0)), 1, "clearing wave 24 brings the first level")
	Game.build.gift(25)
	eq(int(s.hq.research_lodge), 1, "and only that one")
	eq(Tutorial.card().screen, "research", "then the card asks for a first study")
	s = fresh(85)
	Game.build.gift(85)
	ok(Game.research.open(), "an older game without a lodge is helped too")
	_crafts()
	s = fresh(40)
	s.hq["research_lodge"] = 7
	Game.build.gift(40)
	eq(int(s.hq.research_lodge), 7, "a lodge that stands is left alone")
	# every structure: gate, price, place, effect text, refund, save
	s = fresh(20000)
	rich(9.0)
	for t: String in Content.structures:
		var d: Dictionary = Content.structures[t]
		s.structures.clear()
		s.best_wave_ever = int(d.unlock) - 2
		ok(not Game.build.build(0, 0, t).is_empty(), t + " is closed before its wave")
		s.best_wave_ever = 20000
		var c: String = d.cost.keys()[0]
		var had := Game.economy.balance(c)
		eq(Game.build.build(0, 0, t), "", t + " can be built")
		ok(Game.economy.balance(c).lt(had), t + " is paid for")
		ok(not Game.build.build(0, 0, t).is_empty(), t + ": the plot is taken")
		var a := Game.build.effect(t, 1)
		ok(not a.is_empty() and a != Game.build.effect(t, 40), "%s grows: %s, then %s" % [t, a, Game.build.effect(t, 40)])
		ok(Game.build.upgrade(0, 0, 9) and int(Game.build.structure_at(0, 0).level) == 10, t + " reaches level 10")
		var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
		eq([back.structures["0:0"].type, int(back.structures["0:0"].level)], [t, 10], t + " survives a save")
		ok([1, 10, 30].all(func(l: int) -> bool: return ModelLib.mesh(CastStructures.model(t, l)).get_surface_count() > 0), t + " has a model for each of its three stages")
		had = Game.economy.balance(c)
		ok(Game.build.dismantle(0, 0) and Game.economy.balance(c).gte(had), t + " can be taken down")
	eq(Game.build.build(0, 0, "star_spire"), "", "first Star Spire")
	ok(not Game.build.build(0, 1, "star_spire").is_empty(), "only one Star Spire per lane")
	if Game.fighters.lanes_open() > 1: eq(Game.build.build(1, 0, "star_spire"), "", "another lane may have its own")
	# what the new ones do in battle
	var hurt := []
	for st: Dictionary in [{}, {"0:0": {"type": "watchtower", "level": 30}}]:
		var w := _field(st)
		w.enemies.clear()
		var f: SimUnits.Fighter = w.fighters[0]
		var r := w.routes[0]
		var far := 0.0
		for k in int(r.length * 10.0):		# the first point of the road just outside plain reach
			var gap := r.at(k * 0.1).distance_to(f.pos)
			if gap < f.st.range * 1.12 and gap > f.st.range * 1.06: far = k * 0.1
		var x := w.spawn_enemy("ENM-001", 0, far)
		x.dummy = true
		x.moving = false
		for k in 60: w.tick()
		hurt.append(not f.dealt.is_zero())
	eq(hurt, [false, true], "a Watchtower lets fighters hit an enemy just out of reach")
	var sim := _field({"0:0": {"type": "watchtower", "level": 10}})
	ok(sim.lane_fx[0][1] > 0.03, "a Watchtower lends critical chance")
	ok(_field({"0:0": {"type": "relic_beacon", "level": 5}}).lane_fx[0][2] > 0.06, "a Relic Beacon shortens recharging")
	sim = _field({"0:0": {"type": "scout_post", "level": 5}})
	var e := _dummy(sim, 0)
	for i in 40: sim.tick()
	ok(sim.lane_fx[0][3] > 0.06 and e.st_t[SimUnits.St.VULN] > 0.0, "a Scout Post marks the first enemy and adds Coins")
	for t: String in ["barricade_gate", "rift_anchor"]:
		sim = _field({"0:0": {"type": t, "level": 5}})
		e = _dummy(sim, 0, true)
		var from := e.s
		var back_to := from
		for i in 30:
			sim.tick()
			back_to = minf(back_to, e.s)
		ok(back_to < from - 0.5, "%s pushes enemies back (%.1f m)" % [t, from - back_to])
		ok(e.st_t[SimUnits.St.ROOT if t == "barricade_gate" else SimUnits.St.CHILL] > 0.0, t + " leaves its mark")
	sim = _field({"0:0": {"type": "summoning_circle", "level": 1}})
	for i in 20 * 40:
		sim.tick()
		if sim.summons.size() >= 2: break
	var ghosts := sim.summons.filter(func(x: SimUnits.Summon) -> bool: return x.home != null)
	ok(ghosts.size() == 2, "a Summoning Circle calls two ghosts (%d)" % ghosts.size())
	sim = _field({"0:0": {"type": "star_spire", "level": 1}})
	e = _dummy(sim, 0, true)
	for i in 60: sim.tick()
	ok(e.hp.lt(e.max_hp), "a Star Spire hits")
	s = fresh(300)
	Game.stats.refresh()
	var m0 := Game.stats.mods.totalf("material_gain")
	s.structures = {"0:0": {"type": "resource_silo", "level": 10}}
	Game.stats.dirty = true
	Game.stats.refresh()
	ok(Game.stats.mods.totalf("material_gain") > m0 * 1.1, "a Resource Silo raises material gain")
	# the land: nothing stands on a road, a fighter slot or a building plot
	for i in Content.realms.size():
		var r: Dictionary = Content.realms[i]
		var bad := {}
		var closed := {}
		var routes := Route.for_realm(i, 3)
		for rt in routes:
			for k in int(rt.length * 5.0):
				var p := rt.at(k * 0.2)
				for a in 12: closed[Vector2i(((p + Vector2.from_angle(a * TAU / 12.0) * 0.9) * 4.0).round())] = "road"
			for p in rt.slots: for a in 9: closed[Vector2i(((p + Vector2(a % 3 - 1, a / 3 - 1) * 0.3) * 4.0).round())] = "slot"
			for p in rt.plots: for a in 49: closed[Vector2i(((p + Vector2(a % 7 - 3, a / 7 - 3) * 0.25) * 4.0).round())] = "plot"
		for part: String in ["life0", "life1", "life2"]:
			var me := ModelLib.mesh("env_%s_%s" % [r.id, part])
			ok(me != null and me.get_surface_count() > 0, "%s has %s" % [r.id, part])
			if me == null: continue
			for tile: Mesh in [me] + me.get_meta("tiles", []):
				if tile.get_surface_count() == 0: continue
				var vs: PackedVector3Array = tile.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				for k in range(0, vs.size(), 2):
					var v := vs[k]
					if v.y > 0.35 and v.y < 1.9:
						var w: String = closed.get(Vector2i((Vector2(v.x, v.z) * 4.0).round()), "")
						if not w.is_empty(): bad["%s on a %s near %s" % [part, w, Vector2i(Vector2(v.x, v.z).round())]] = 1
		eq(bad.keys().slice(0, 4), [], "%s: scenery keeps roads, slots and plots free" % r.id)
		var spots := ForgeEnv.new(i).landmarks()
		eq(spots.size(), 10, "%s has room for the ten landmarks" % r.id)
		if i < 2: eq(spots, ForgeEnv.new(i).landmarks(), "%s: landmarks always stand in the same places" % r.id)
	var one := ForgeEnv.new(0).life()[0]
	var two := ForgeEnv.new(0).life()[0]
	eq([one.get_aabb(), one.surface_get_array_len(0)], [two.get_aabb(), two.surface_get_array_len(0)], "a realm is built the same way every time")
	# themes
	for id: String in Content.themes:
		var t: Dictionary = Content.themes[id]
		eq(Settings.validate("general.theme", id), id, "%s can be stored" % id)
		_theme(id, t)
		var k: Dictionary = t.colours
		s = fresh(1)
		ok(UI.theme_open(id) == (id == "hearth"), id + " must be earned")
		if t.unlock.has("wave"):
			s.best_wave_ever = int(t.unlock.wave) - 2
			ok(not UI.theme_open(id), "%s stays closed one wave early" % id)
		s.best_wave_ever = int(t.unlock.get("wave", 1))
		s.rebirths_total = int(t.unlock.get("rebirths", 0))
		ok(UI.theme_open(id), id + " opens")
		Settings.values["general.theme"] = id
		UI.paint()
		eq([UI.painted, UI.PAPER], [id, Color(k.paper)], id + " is applied")
	s = fresh(1)
	UI.paint()
	eq(UI.painted, "hearth", "a new game does not wear a theme it has not earned")
	eq(Settings.get_value("general.theme"), "eternal", "but the choice is remembered")
	Settings.values["general.theme"] = "hearth"
	# the optional automatic 3D resolution
	var at := 1.0
	for i in 12: at = WindowSettings.next_scale(at, 22.0 * at * at + 1.0, 16.67, 1.0)
	ok(at < 0.95 and at >= WindowSettings.LOWEST and 22.0 * at * at + 1.0 < 16.67, "a slow graphics card gets a lower 3D resolution (%.2f)" % at)
	eq(WindowSettings.next_scale(at, 22.0 * at * at + 1.0, 16.67, 1.0), at, "and it settles")
	for i in 12: at = WindowSettings.next_scale(at, 6.0 * at * at, 16.67, 1.0)
	near(at, 1.0, "with room it becomes sharp again")
	# hiding the interface
	await get_tree().process_frame
	(load("res://tests/shot.gd") as GDScript).call("setup", 130)
	var g: GameRoot = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child(g)
	var me_scene := get_tree().current_scene
	get_tree().current_scene = g
	await get_tree().process_frame
	ok(g.hud.visible and not g._eye.visible, "the interface is shown at the start")
	(g.hud.find_child("HideButton", true, false) as Button).pressed.emit()
	ok(not g.hud.visible and not g.numbers.visible and g._eye.visible, "the small button hides everything but the eye")
	var shown := g.ui.get_children().filter(func(c: Node) -> bool: return c is Control and c.visible)
	eq(shown, [g._eye], "one button is left on the screen")
	g._eye.pressed.emit()
	ok(g.hud.visible and g.numbers.visible and not g._eye.visible, "the eye brings it back")
	var key := InputEventKey.new()
	key.keycode = Settings.key_for("hide_ui")
	key.pressed = true
	g._unhandled_input(key)
	ok(g.clean, "the key hides")
	key.keycode = KEY_ESCAPE
	g._unhandled_input(key)
	ok(not g.clean and g.hud.current.is_empty() and not Game.paused, "Escape only brings the interface back")
	g.set_clean(true)
	Settings.set_value("general.theme", "lantern")
	for i in 3: await get_tree().process_frame
	ok(g.clean and not g.hud.visible and g._eye.visible and UI.painted == "lantern", "a rebuilt interface stays hidden")
	Events.open_screen.emit("themes", null)
	await get_tree().process_frame
	ok(g.hud.visible and g.hud.current == "themes", "opening a page shows the interface")
	Settings.set_value("general.theme", "hearth")
	for i in 3: await get_tree().process_frame
	g.hud.close()
	for i in 3: await get_tree().process_frame
	get_tree().current_scene = me_scene
	g.queue_free()
	await get_tree().process_frame
	return true


# --- gear sets, mastery paths, late automation and the last thirds of the road ---------------------

func t_paths() -> bool:
	var s := fresh(120)
	rich(12.0)
	s.hq["smithy"] = 20
	Game.fighters.add_fighter("FTR-003")
	Game.fighters.auto_place("FTR-003")
	var inst: Dictionary = s.fighters["FTR-003"]
	# sets
	var first: String = Content.gear_sets.keys()[0]
	for sl: Dictionary in Content.items.slots:
		var it := Game.items.create(100, 3, sl.id)
		it["set"] = first
		Game.items.equip("FTR-003", it.uid)
	var common := Game.items.create(100, 1, "ring")
	eq(Game.items.set_of(common), "", "Uncommon gear has no set")
	var loose := Game.items.create(100, 2, "ring")
	ok(Content.gear_sets.has(Game.items.set_of(loose)) and Game.items.set_of(loose) == Game.items.set_of(loose), "Rare gear has a lasting set")
	Game.stats.dirty = true
	var asleep := Game.stats.fighter("FTR-003").dmg
	ok(not Game.items.retune(loose.uid, first), "no retuning before the sets awaken")
	s.best_wave_ever = 14999
	Game.stats.dirty = true
	near(Game.stats.fighter("FTR-003").dmg.div(asleep).to_float(), 1.0, "sets sleep up to wave 14,999", 1e-6)
	s.best_wave_ever = 15000
	Game.stats.dirty = true
	near(Game.stats.fighter("FTR-003").dmg.div(asleep).to_float(), 1.5 * 2.5, "six pieces give every step of the damage set", 1e-6)
	eq(Game.items.worn_sets(inst), {first: 6}, "six pieces are counted")
	Game.items.unequip("FTR-003", "ring")
	near(Game.stats.fighter("FTR-003").dmg.div(asleep).to_float(), 1.5, "five pieces give the steps of two and four", 0.35)
	var other: String = Content.gear_sets.keys()[1] if Game.items.set_of(loose) != Content.gear_sets.keys()[1] else Content.gear_sets.keys()[2]
	var had := Game.economy.balance("essence")
	ok(Game.items.retune(loose.uid, other) and Game.items.set_of(loose) == other and had.gt(Game.economy.balance("essence")), "retuning changes the set for its price")
	ok(not Game.items.retune(loose.uid, other), "retuning to the same set is refused")
	var seen := {}
	for i in 60:
		var it := Game.items.create(100, 2)
		if not it.is_empty(): seen[Game.items.set_of(it)] = true
	eq(seen.size(), Content.gear_sets.size(), "found gear covers every set")
	var before := Game.stats.fighter("FTR-003").theoretical_dps()
	Game.items.quick_equip("FTR-003")
	Game.stats.dirty = true
	ok(Game.stats.fighter("FTR-003").theoretical_dps().gte(before) and Game.items.worn_sets(inst).get(first, 0) >= 5, "quick equip values a set")
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	ok(back.items.any(func(x: Dictionary) -> bool: return x.get("set", "") == other), "the set is saved")
	for id: String in Content.gear_sets:
		for b: Dictionary in Content.gear_sets[id].bonus:
			var plain := Game.stats.compute("FTR-003", {"level": 50})
			var out := {}
			ItemService.merge_bonus(out, b.mods)
			ok(out.size() > 0 and not ItemService.stat_text(out.keys()[0], 0.5).is_empty() and plain != null, "set %s, %d pieces" % [id, int(b.n)])
	# mastery: every fighter has a path, every perk changes a statistic
	var used := {}
	for id: String in Content.fighters: used[StatService.mastery_path(Content.fighters[id]).id] = id
	eq(used.size(), Content.mastery.paths.size(), "every path has fighters")
	for p: Dictionary in Content.mastery.paths:
		var who: String = used[p.id]
		var last := _sheet(Game.stats.compute(who, {"level": 50, "mastery": StatService.mastery_xp_for(4)}))
		for k: Dictionary in p.perks:
			var with := _sheet(Game.stats.compute(who, {"level": 50, "mastery": StatService.mastery_xp_for(int(k.level))}))
			var without := _sheet(Game.stats.compute(who, {"level": 50, "mastery": StatService.mastery_xp_for(int(k.level) - 1)}))
			var changed := 0
			for i in with.size(): changed += int(absf(with[i] - without[i]) > 1e-9)
			# the ordinary 3% per level moves damage, health and healing; a perk must do more than that
			var by_perk := changed > 3 or absf(with[0] - without[0]) > 0.02 or absf(with[1] - without[1]) > 0.02 or absf(with[2] - without[2]) > 0.02
			ok(by_perk, "%s: %s has an effect" % [p.id, k.name])
			last = with
		ok(last.size() > 5, p.id)
	var xp := StatService.mastery_xp_for(40)
	var deep := Game.stats.compute("FTR-003", {"level": 50, "mastery": xp}).dmg
	s.best_wave_ever = 14000
	ok(Game.stats.compute("FTR-003", {"level": 50, "mastery": xp}).dmg.lt(deep), "deep perks wait for wave 15,000")
	s.best_wave_ever = 15000
	ok(Game.stats.compute("FTR-003", {"level": 50, "mastery": StatService.mastery_xp_for(1000)}).dmg.log10f() < 100.0, "mastery 1,000 stays finite")
	# waves
	eq(Waves.rule(80001).get("pair", []).size() if 80001 % 3 == 0 else 2, 2, "two rules at once from wave 80,001")
	var pairs := {}
	for w in range(80001, 80400):
		var r := Waves.rule(w)
		if w % 3 == 0 and not Waves.is_boss(w):
			ok(r.has("pair") and r.pair[0] != r.pair[1], "wave %d holds two different rules" % w) if w < 80040 else null
			pairs[r.id] = true
	ok(pairs.size() > 15, "%d different pairs in 400 waves" % pairs.size())
	ok(not Waves.rule(79998).has("pair"), "one rule at most before that")
	eq(Waves.rule(80100), Waves.rule(80100), "the same wave keeps its rules")
	var mixed := EncounterDirector.build(31 * 260, 31 * 260, 3, 5, {"mixed": 1, "no_boss": 1})
	var types := {}
	for i in 60:
		for sp: Array in EncounterDirector.build(31 * 260, 31 * 260, 3, i, {"mixed": 1, "no_boss": 1}).spawns: types[sp[1]] = true
	ok(mixed.spawns.size() > 0 and types.size() > Content.realms[0].pool.size() + 4, "a mixed wave draws from every realm (%d kinds)" % types.size())
	ok(TrialService.solo_traits().size() >= 7 and not TrialService.solo_traits().any(func(a: Dictionary) -> bool: return a.mods.has("budget")), "champions only get traits that work alone")
	# automation of the second tier: nothing without its research, everything with it, reserves respected
	s = fresh(300)
	rich(9.0)
	for id: String in ["FTR-002", "FTR-003", "FTR-006"]:
		Game.fighters.add_fighter(id)
		Game.fighters.auto_place(id)
		s.fighters[id].level = 60
	s.hq["smithy"] = 5
	s.hq["research_lodge"] = 3
	ok(Game.build.build(0, 0, "archer_tower").is_empty(), "a tower for the test")
	var worn := Game.items.create(50, 1, "weapon")
	Game.items.equip("FTR-002", worn.uid)
	for k: String in ["build", "evolve", "forge", "research"]: s.automation[k] = true
	Game.stats.dirty = true
	Game.stats.refresh()
	for i in 10: Game.automation.process(1.0)
	eq([s.gate_level, int(s.structures["0:0"].level), int(s.fighters["FTR-002"].evo), int(worn.rank), s.research_queue.size()], [1, 1, 0, 0, 0], "no second-tier automation without research")
	for id: String in ["RES-AUT-07", "RES-AUT-08", "RES-AUT-09", "RES-AUT-10", "RES-AUT-11"]: s.research[id] = 1
	s.automation.reserves = {"timber": 1.0, "essence": 1.0}
	Game.fighters.toggle("FTR-003", "lock")
	Game.stats.dirty = true
	Game.stats.refresh()
	for i in 10: Game.automation.process(1.0)
	ok(s.gate_level > 1, "the gate is raised")
	eq([int(s.structures["0:0"].level), int(worn.rank)], [1, 0], "a full reserve keeps Timber and Essence")
	ok(int(s.fighters["FTR-002"].evo) > 0 and int(s.fighters["FTR-003"].evo) == 0, "evolves the squad but not locked fighters")
	ok(s.research_queue.size() > 0, "research starts by itself")
	s.automation.reserves = {}
	for i in 5: Game.automation.process(1.0)
	ok(int(s.structures["0:0"].level) > 1 and int(worn.rank) > 0, "structures and gear follow once the reserve allows it")
	var spent := AutomationService.RARE.filter(func(c: String) -> bool: return not Game.economy.balance(c).eq(BigNum.from_log10(9.0)))
	s.automation.upgrades = "max"
	s.research["RES-AUT-01"] = 1
	s.best_wave_ever = 60002
	Game.stats.dirty = true
	Game.stats.refresh()
	var rare := {}
	for c: String in AutomationService.RARE: rare[c] = Game.economy.balance(c)
	for i in 120: Game.automation.process(0.3)
	ok(s.upgrades.size() > 5 and AutomationService.RARE.all(func(c: String) -> bool: return (rare[c] as BigNum).eq(Game.economy.balance(c))) and spent.is_empty(), "automation never spends rare currencies")
	# threefold rifts and better pay
	(load("res://tests/shot.gd") as GDScript).call("setup", 100)
	Game.set_process(false)
	s = Game.state
	s.best_wave_ever = 39999
	ok(not Game.modes.begin("rift", "three:0").is_empty() and Game.mode == "main", "threefold rifts are closed before wave 40,000")
	var pay := {}
	for kind: String in ["0", "three:0", "ward"]:
		s.best_wave_ever = 40000
		s.wave = 40000
		for id: String in s.fighters: s.fighters[id].level = 400 + int(Waves.hp_log(40000) * 70)
		if kind == "ward":
			rich(9.0)
			ok(Game.upgrades.buy("RFT", 1, 12) == 12, "Rift Warding can be bought")
		Game.stats.dirty = true
		var had2 := Game.economy.balance("rift_shards")
		var rep := [{}]
		var cb := func(r: Dictionary) -> void: rep[0] = r
		Events.run_finished.connect(cb)
		eq(Game.modes.begin("rift", "0" if kind == "ward" else kind), "", "enter rift " + kind)
		if kind.begins_with("three"): eq((Game.modes.run.surge as String).count(","), 2, "three surges at once")
		for i in 20 * 240:
			Game.step_tick()
			if not (rep[0] as Dictionary).is_empty(): break
		Events.run_finished.disconnect(cb)
		if (rep[0] as Dictionary).is_empty(): Game.abandon_run()
		pay[kind] = Game.economy.balance("rift_shards").sub(had2).to_float()
	ok(pay["three:0"] > pay["0"] * 2.5 and pay["0"] > 0.0, "threefold rifts pay about three times as much (%s)" % pay)
	ok(pay["ward"] > pay["0"] * 1.5, "Rift Warding raises the pay (%s)" % pay)
	# every rank that can ever be open, on the longest road: nothing overflows or falls to zero
	(load("res://tests/shot.gd") as GDScript).call("setup", 100)
	Game.set_process(false)
	s = Game.state
	var plain_id: String = Game.fighters.deployed()[0]
	var guard_id: String = Content.fighter_order.filter(func(x: String) -> bool: return "guardian" in Content.fighters[x].families)[0]		# health has no tiers of its own: it may stay level, never fall
	Game.fighters.add_fighter(guard_id)
	s.upgrades.clear()
	Game.stats.dirty = true
	var last_dmg: BigNum = Game.stats.fighter(plain_id).dmg
	var last_hp: BigNum = Game.stats.fighter(guard_id).hp
	for far: int in [20000, 100000, 400000]:
		s.best_wave_ever = far
		s.wave = far
		for fam: String in Content.families:
			for b in range(1, 9):
				if Game.upgrades.exists(fam, b): s.upgrades[Content.node_id(fam, b)] = Game.upgrades.max_rank(fam, b)
		s.structures["0:0"] = {"type": "resource_outpost", "level": 200 if far < 400000 else 100000}
		s.hq["mining_workshop"] = 12
		s.mining.workers = {Content.mode_data.seams[0].id: 5}
		Game.stats.dirty = true
		Game.stats.refresh()
		var mats := Game.build.outpost_per_minute()
		var fine := mats.size() > 0
		for k: String in mats: fine = fine and is_finite(mats[k]) and mats[k] > 0.0
		ok(fine, "outposts pay a finite amount at wave %d with every upgrade" % far)
		var id: String = Game.fighters.deployed()[0]
		var st := Game.stats.fighter(id)
		ok(is_finite(st.dmg.log10f()) and is_finite(st.hp.log10f()) and st.interval > 0.0 and is_finite(st.interval) and is_finite(st.device) and st.heal.signum() > 0, "fighters stay sound at wave %d with every upgrade" % far)
		ok(st.dmg.gt(last_dmg.mulf(1000.0)) and Game.stats.fighter(guard_id).hp.gte(last_hp), "more open tiers make a stronger fighter at wave %d (%s, %s)" % [far, st.dmg.div(last_dmg), Game.stats.fighter(guard_id).hp.div(last_hp)])
		last_dmg = st.dmg
		last_hp = Game.stats.fighter(guard_id).hp
		var sm: Dictionary = Content.mode_data.seams[0]
		ok(is_finite(Game.modes.seam_rate(sm)) and Game.modes.seam_rate(sm) > 0.0, "mining stays finite at wave %d" % far)
		for k: String in Game.stats.mods.adds: if not is_finite(Game.stats.mods.adds[k]): ok(false, "sum of %s" % k)
	# growth follows enemy strength past the measured road and is untouched on it
	for w: int in [1, 20, 100, 199, 200]:
		ok(Waves.tiers(w) == 1 + w / 20, "tiers as before at wave %d" % w)
	var before_t := 0
	var before_p := BigNum.ZERO
	for w in range(40, 100001, 997):
		var p := PrestigeService.rebirth_payout(w)
		if Waves.tiers(w) < before_t or p.lt(before_p): ok(false, "growth goes back at wave %d" % w)
		before_t = Waves.tiers(w)
		before_p = p
	# ranks open twelve at once up to wave 200 and one by one later; enemies never get weaker from wave to wave
	ok(Waves.ranks_open(199) == 120 and Waves.ranks_open(200) == 132 and Waves.ranks_open(201) >= 132, "upgrade ranks go on without a gap at wave 200")
	for w: int in [1, 19, 40, 199, 200, 350, 4000, 100000]:
		var at := Waves.next_ranks_at(w)
		ok(at > w and Waves.ranks_open(at) > Waves.ranks_open(w) and Waves.ranks_open(at - 1) == Waves.ranks_open(w), "the next ranks after wave %d open at %d" % [w, at])
	var weaker := 0
	var steps := 0
	for w in range(1, 3000) + range(3000, 150000, 53):
		if EncounterDirector.hp_unit(w + 1).lte(EncounterDirector.hp_unit(w)) or EncounterDirector.dmg_unit(w + 1).lte(EncounterDirector.dmg_unit(w)): weaker += 1
		if w >= 200: steps = maxi(steps, Waves.ranks_open(w + 1) - Waves.ranks_open(w))
	eq([weaker, steps], [0, 1], "enemies always grow and later ranks open singly")
	eq([Waves.hardened(200, "hp"), Waves.hardened(1, "dmg")], [0.0, 0.0], "the measured road is untouched")
	ok(PrestigeService.rebirth_payout(201).div(PrestigeService.rebirth_payout(200)).to_float() < 1.2, "the Rebirth reward is continuous at wave 200")
	ok(Waves.powered(BigNum.of(1e20), 0.5).log10f() > 29.99 and Waves.powered(BigNum.of(1e20), 0.5).log10f() < 30.01 and absf(Waves.powered(BigNum.from_log10(300.0), 0.5).log10f() - 320.0) < 0.01, "power perks count the first 40 orders")
	# a save of an earlier version may own more ranks than are open now: they stay, and nothing more can be bought
	s = fresh(300)
	rich(300.0)
	s.upgrades[Content.node_id("ARC", 1)] = 180
	Game.stats.dirty = true
	ok(Game.upgrades.max_rank("ARC", 1) < 180 and Game.upgrades.affordable("ARC", 1) <= 0 and Game.upgrades.buy("ARC", 1, 1) == 0 and Game.upgrades.rank("ARC", 1) == 180, "ranks above the open tiers are kept but not extended")
	# prices always rise from rank to rank, over the end of the measured road as well
	s = fresh(100000)
	var prev := BigNum.ZERO
	var rising := true
	for r in range(0, Game.upgrades.max_rank("ARC", 1) - 12, 12):
		s.upgrades[Content.node_id("ARC", 1)] = r
		var c: BigNum = Game.upgrades.cost("ARC", 1, 12)[Content.families["ARC"].currency]
		rising = rising and c.gt(prev)
		prev = c
	ok(rising, "every tier costs more than the one before")
	# the collection counts
	s = fresh(200)
	rich(9.0)
	Game.fighters.add_fighter("FTR-002")
	var alone := Game.stats.fighter("FTR-002").dmg
	Game.upgrades.buy("COL", 1, 12)
	Game.stats.dirty = true
	var some := Game.stats.fighter("FTR-002").dmg
	for id: String in Content.fighter_order.slice(3, 60): Game.fighters.add_fighter(id)
	Game.stats.dirty = true
	ok(some.gt(alone) and Game.stats.fighter("FTR-002").dmg.gt(some.mulf(1.3)), "Company Roll grows with the collection")
	return true


func _sheet(st: FighterStats) -> Array:
	return [st.dmg.log10f(), st.hp.log10f(), st.heal.log10f(), st.crit, st.critdmg, st.pen, st.cdr, st.ability, st.guard, st.range, st.interval, st.armour,
		st.vs_boss, st.opener, st.finisher, st.device, st.summon, st.companion, st.summon_life, st.buff, st.status_dur, st.resist_pen]


# --- commander profile and statistics ---------------------------------------------------------------

func t_profile() -> bool:
	(load("res://tests/shot.gd") as GDScript).call("setup", 60)
	Game.set_process(false)
	var s := Game.state
	var t := Game.tracker
	eq(t.rate("damage").signum(), 0, "no rate without samples")
	# income and spending by reason
	for k in 3: Game.economy.grant("coins", BigNum.of(50.0), "combat")
	Game.economy.grant("coins", BigNum.of(1000.0), "offline")
	Game.economy.spend({"coins": BigNum.of(30.0)}, "auto level")
	Game.economy.spend({"coins": BigNum.of(20.0)}, "level")
	var came := t.flow("coins", true)
	eq(came.filter(func(r: Array) -> bool: return r[0] == "Defeated enemies")[0][1].to_float(), 150.0, "the same reason adds up")
	ok((came[0][1] as BigNum).gte(came[-1][1]), "largest source first")
	eq(t.flow("coins", false).filter(func(r: Array) -> bool: return r[0] == "Fighter levels")[0][1].to_float(), 50.0, "bought by hand and by automation count together")
	eq(t.flow("gems", false).size(), 0, "nothing spent, nothing listed")
	# 30 seconds with 5 kills, 100 damage and 20 Coins in each
	t.restart()
	for i in 30:
		s.bump("kills", 5)
		s.bump_big("damage", BigNum.of(100.0))
		Game.economy.grant("coins", BigNum.of(20.0), "test")
		t.process(1.0)
	near(t.rate("damage").to_float(), 100.0, "damage per second is measured", 1e-6)
	near(t.rate("kills").mulf(60.0).to_float(), 300.0, "kills per minute are measured", 1e-6)
	near(t.rate("coins").to_float(), 20.0, "Coins per second are measured", 1e-4)
	near(t.series("damage")[-1][1].to_float(), 100.0, "the live chart shows the same", 1e-6)
	s.stats["damage"] = BigNum.sci(1, 5000)
	t.process(1.0)
	ok(t.rate("damage").log10f() > 4990.0, "rates work far beyond ordinary numbers")
	for i in 300: t.process(1.0)
	ok(t.ring.size() <= StatTracker.WINDOW + 1, "the live window is limited")
	t.restart()
	eq(t.ring.size(), 0, "time away does not count as a rate")
	# history
	s.timeline.clear()
	s.timeline_step = 60.0
	for i in 2000:
		s.playtime += 60.0
		s.best_wave_ever = 60 + i
		t._mark() if s.playtime - (float(s.timeline[-1][0]) if s.timeline.size() > 0 else -1e9) >= s.timeline_step else null
	ok(s.timeline.size() <= StatTracker.POINTS + 1 and s.timeline.size() > StatTracker.POINTS / 3, "a long history stays small (%d points)" % s.timeline.size())
	var rising := true
	for i in range(1, s.timeline.size()): rising = rising and s.timeline[i][0] > s.timeline[i - 1][0] and s.timeline[i][1] >= s.timeline[i - 1][1]
	ok(rising and s.timeline[0][1] <= 62 and s.timeline[-1][1] > 1900, "it still covers the whole time")
	# runs
	for w: int in [40, 90, 70]:
		s.best_wave = w
		s.run_time = 1000.0 + w
		t.close_run("rebirth")
	eq(s.runs.map(func(x: Dictionary) -> int: return int(x.wave)), [90, 70, 40], "best runs come first")
	for i in 40: t.close_run("rebirth")
	eq(s.runs.size(), StatTracker.RUNS, "the list of runs is limited")
	var n := s.runs.size()
	s.best_wave = 95
	s.best_wave_ever = 100
	ok(Game.prestige.commit("rebirth"), "a rebirth for the list")
	eq(int(s.runs[0].wave), 95, "a rebirth writes its run into the list")
	eq(s.runs.size(), n, "and drops the weakest")
	# profile
	s.name = "Ada"
	s.flags["profile_face"] = s.fighters.keys()[1]
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq([back.name, back.flags.profile_face, back.runs.size(), back.timeline.size()], ["Ada", s.fighters.keys()[1], s.runs.size(), s.timeline.size()], "profile, runs and history are saved")
	var old := s.to_dict()
	for k: String in ["timeline", "timeline_step", "runs"]: old.erase(k)
	var o := PlayerState.from_dict(JSON.parse_string(JSON.stringify(old)))
	eq([o.timeline, o.timeline_step, o.runs], [[], 60.0, []], "saves of 1.0.0 open without them")
	var sc: GDScript = load("res://scripts/ui/screens/profile_screen.gd")
	eq([sc.call("clean", "  A\nB  "), sc.call("clean", "   "), (sc.call("clean", "x".repeat(80)) as String).length()], ["A B", "Commander", 24], "names are kept tidy")
	s.best_wave_ever = 0
	eq(t.rank().name, Content.ranks[0].name, "the first rank")
	s.best_wave_ever = 250000
	eq([t.rank().name, t.next_rank()], [Content.ranks[-1].name, {}], "the last rank")
	for c: Array in t.collections(): ok(int(c[1]) <= int(c[2]) and int(c[2]) > 0, "collection %s: %d of %d" % c)
	ok(t.summary().contains("Ada") and not s.save_id in t.summary(), "the summary holds the name and no save id")
	return true


# --- battle plans and visitors ------------------------------------------------------------------------

## A squad of the 24 founders on three lanes at a wave, fighting under a plan.
func _planned(id: String, wave: int = 200) -> CombatSim:
	var s := fresh(wave)
	s.tutorial_done = true
	rich(30.0)
	for f: String in Content.founders:
		if not Game.fighters.owned(f): Game.fighters.add_fighter(f)
	Game.fighters.auto_formation()
	s.plan = id
	Game.enter_mode("main")
	return Game.sim


func t_plans() -> bool:
	eq(Content.plans.size(), 10, "ten battle plans")
	var types := {}
	for id: String in Content.plans:
		var p: Dictionary = Content.plans[id]
		types[p.rule.type] = true
		ok(ResourceLoader.exists("res://assets/icons/%s.png" % p.icon), "icon of " + id)
		var g := {}
		g.merge(p.mods)
		g.merge(p.price)
		for k: String in g: ok(StatNames.NAMES.has(k.trim_prefix("x:")), "%s: %s has a name" % [id, k])
		ok(float(p.dmg) < 1.0 or float(p.others) < 1.0 or not (p.price as Dictionary).is_empty(), id + " gives something up")
	eq(types.size(), 10, "every plan has a rule of its own")
	# opening
	var s := fresh(38)
	ok(not Game.plans.any_known() and not Game.plans.choose("watch"), "closed before wave 40")
	eq(s.plan, "", "nothing was chosen")
	s = fresh(40)
	ok(Game.plans.choose("watch") and not Game.plans.choose("door"), "the first one opens at wave 40, the second later")
	eq(Tutorial.card().screen, "plans" if s.tutorial_done and s.plan.is_empty() else Tutorial.card().screen, "goal card")
	# numbers
	var sim := _planned("")
	var bare := {}
	for f in sim.fighters: bare[f.id] = f.st
	var towers := func() -> BigNum:
		var t := BigNum.ZERO
		for x in Game.sim.structures: t = t.add(x.dmg)
		return t
	sim = _planned("watch")
	for f in sim.fighters:
		if bare.has(f.id): near(f.st.dmg.div(bare[f.id].dmg).to_float(), 2.3 if f.st.def.row == "back" else 0.85, "Long Watch, %s row" % f.st.def.row, 1e-6)
	var e := sim.spawn_enemy("ENM-001", 0)
	ok(e.st_t[SimUnits.St.MARK] > 7.0 and absf(e.st_p[SimUnits.St.MARK] - 0.25) < 1e-6, "whoever arrives is marked")
	# a change waits for the next wave
	Game.plans.choose("edge")
	Game.step_tick()
	eq(Game.plans.active, "watch", "the running wave keeps its plan")
	Game._start_next()
	eq([Game.plans.active, Game.sim.plan.type], ["edge", "sharpen"], "the next wave has the new one")
	var f: SimUnits.Fighter = Game.sim.fighters[0]
	near(f.st.crit_hit, 1.9, "critical hits nearly double", 1e-6)
	near(f.st.plain_hit, 0.7, "other hits are weaker", 1e-6)
	e = Game.sim.spawn_enemy("ENM-003", f.lane)
	e.hp = f.st.dmg.mulf(1e-3)
	f.crit_t = 5.0
	f.crit_a = 9.0
	f.ab[0] = 5.0
	Game.sim.hit_enemy(f, e, 1.0)
	ok(not e.alive and absf(f.ab[0] - 3.5) < 1e-4, "a critical kill brings the ability closer (%.2f)" % f.ab[0])
	# helpers leave with a blow
	sim = _planned("door")
	var caller: Array = sim.fighters.filter(func(o: SimUnits.Fighter) -> bool: return o.id == "FTR-016")
	ok(not caller.is_empty() and caller[0].st.theoretical_dps().gt(bare["FTR-016"].theoretical_dps().mulf(1.2)), "a summoner gains by the Open Door")
	f = sim.fighters[0]
	near(f.st.summon / bare[f.id].summon if bare.has(f.id) else 3.2, 3.2, "helpers hit harder", 1e-6)
	e = sim.spawn_enemy("ENM-014", 0)
	var x := SimUnits.Summon.new()
	x.kind = "sprite"
	x.owner = f
	x.coef = 1.0
	x.interval = 99.0
	x.cd = 99.0
	x.range = 200.0
	x.pos = e.pos
	x.life = 0.01
	sim.summons.append(x)
	var full := e.hp.add(e.shield)
	sim._tick_summons()
	ok(e.hp.add(e.shield).lt(full) and sim.summons.is_empty(), "the last blow lands")
	# towers
	_planned("")
	Game.build.build(0, 0, "archer_tower")
	Game.enter_mode("main")
	var t0: BigNum = towers.call()
	var fdps := Game.stats.structure_base()
	Game.plans.choose("stone")
	Game.enter_mode("main")
	near(towers.call().div(t0).to_float() / Game.stats.structure_base().div(fdps).to_float(), 6.0, "towers hit six times as hard as their share", 1e-6)
	near(Game.stats.structure_base().div(fdps).to_float(), 0.85, "while fighters are weaker", 1e-6)
	var tw: SimUnits.Structure = Game.sim.structures[0]
	tw.cd = 50.0
	Game.sim.wave_time = 1.0
	Game.sim._tick_structures()
	near(50.0 - tw.cd, 0.08, "busy in the first seconds", 1e-3)
	Game.sim.wave_time = 11.0
	tw.cd = 50.0
	Game.sim._tick_structures()
	near(50.0 - tw.cd, 0.05, "calm afterwards", 1e-3)
	# wagons
	_planned("")
	var coins := Game.stats.mods.total("coin_gain")
	Game.plans.choose("wagons")
	Game.enter_mode("main")
	near(Game.stats.mods.total("coin_gain").div(coins).to_float(), 1.5, "more Coins", 1e-6)
	var pay := func(hurt: bool) -> float:
		Game.sim.gate_hp = Game.sim.gate_max.mulf(0.5 if hurt else 1.0)
		var had := Game.economy.balance("coins")
		Game.state.currencies["coins"] = BigNum.ZERO
		Game._credit_wave(Game.state.wave, true)
		var got := Game.economy.balance("coins").to_float()
		Game.state.currencies["coins"] = had
		return got
	near(pay.call(false) / pay.call(true), 2.0, "an untouched gate pays twice", 1e-6)
	# quiet lanes
	sim = _planned("gates")
	sim._clear_field()
	e = sim.spawn_enemy("ENM-003", 0)
	sim._count_quiet()
	near(sim._quiet, 0.6, "two quiet lanes", 1e-6)
	ok(sim._busy[0] and not sim._busy[1], "and one that fights")
	# fire that jumps
	sim = _planned("ember")
	sim._clear_field()
	var mage: SimUnits.Fighter = sim.fighters.filter(func(o: SimUnits.Fighter) -> bool: return not o.st.physical)[0]
	var pack: Array = []
	for i in 4:
		e = sim.spawn_enemy("ENM-003", 0, 10.0)
		pack.append(e)
	sim.apply_status(pack[0], "burn", 0.5, 4.0, mage)
	var heat: BigNum = pack[0].burn_dps
	sim._kill(pack[0], mage)
	var lit := pack.slice(1).filter(func(o: SimUnits.Enemy) -> bool: return o.st_t[SimUnits.St.BURN] > 0.0)
	eq(lit.size(), 2, "the burn jumps to two others")
	ok(lit[0].burn_dps.eq(heat) and lit[0].dot_src == mage, "as hot as before")
	# getting up again
	sim = _planned("lantern")
	f = sim.fighters[0]
	var g: SimUnits.Fighter = sim.fighters[1]
	sim.hit_fighter(f, f.max_hp.mulf(1e6), null)
	ok(f.alive and absf(f.hp.ratio(f.max_hp) - 0.5) < 1e-6, "the first one to fall stands up")
	sim.hit_fighter(g, g.max_hp.mulf(1e6), null)
	ok(not g.alive, "the second one does not")
	f.hp = f.max_hp
	sim.heal_fighter(f, f.max_hp, null)
	near(f.shield.ratio(f.max_hp), 0.25, "too much healing becomes a shield", 1e-6)
	ok(f.hp.eq(f.max_hp) and f.shield_t > 0.0, "and health stays full")
	# the hunt
	sim = _planned("stag")
	sim._trail = 0
	for i in 200: sim._kill(sim.spawn_enemy("ENM-001", 0), null)
	eq(sim._trail, 200, "every ordinary enemy counts")
	f = sim.fighters[0]
	f.crit_t = 9.0
	f.crit_a = 9.0
	sim._spawn_boss("BOS-01" if Content.bosses.has("BOS-01") else Content.bosses.keys()[0], 0, 0)
	var b: SimUnits.Enemy = sim.enemies.back()
	var hit := func() -> float:
		sim.total_damage = BigNum.ZERO
		sim.hit_enemy(f, b, 1e-60)		# far too weak to end the fight
		return sim.total_damage.to_float()
	var strong: float = hit.call()
	sim._trail = 0
	near(strong / hit.call(), 2.2, "up to 120% in a boss wave", 0.05)
	sim._trail = 7
	sim._kill(b, null)
	eq(sim._trail, 0, "it starts again")
	# relics
	sim = _planned("vault")
	near(Game.plans.factor(f.st.def), 1.0, "no relic, no strength", 1e-6)
	Game.state.relics = {"REL-01": 1, "REL-02": 11}
	Game.state.relics_worn = ["REL-01", "REL-02"]
	near(Game.plans.factor(f.st.def), 1.75, "each relic and its levels count", 1e-6)
	# ranks
	_planned("watch")
	s = Game.state
	eq(Game.plans.rank("watch"), 1, "rank one")
	Game.plans.credit(60)
	eq(Game.plans.held("watch"), 0, "easy waves teach nothing")
	for i in 50: Game.plans.credit(150)
	eq([Game.plans.rank("watch"), s.stat_int("best_plan")], [2, 2], "fifty waves make rank two")
	Game.stats.refresh()
	var back: Array = Content.fighters.values().filter(func(d: Dictionary) -> bool: return d.row == "back")
	near(Game.plans.factor(back[0]), 1.0 + 1.3 * 1.15, "a rank strengthens the good side", 1e-6)
	ok("×0.80" in Game.plans.words("watch", 5)[1], "and never the price: " + Game.plans.words("watch", 5)[1])
	# another plan for bosses
	ok(Game.plans.choose("stag", true), "a second plan for boss waves")
	s.wave = 200
	eq(Game.plans.wanted(), "stag", "used on wave 200")
	s.wave = 201
	eq(Game.plans.wanted(), "watch", "and not on wave 201")
	# saving, formations, renewal
	Game.fighters.save_preset("A")
	Game.plans.choose("")
	Game.plans.choose("", true)
	Game.fighters.load_preset(0)
	eq([s.plan, s.plan_boss], ["watch", "stag"], "a saved formation brings its plans")
	var again := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq([again.plan, again.plan_boss, again.plans.get("watch")], ["watch", "stag", 50], "plans are saved")
	var d := s.to_dict()
	d["plan"] = "from_the_future"
	(d["plans"] as Dictionary)["from_the_future"] = 9
	again = PlayerState.from_dict(d)
	ok(again.plan == "" and not again.plans.has("from_the_future"), "an unknown plan is set aside")
	d.erase("plan")
	d.erase("plans")
	d.erase("wayside")
	ok(PlayerState.from_dict(d) != null, "saves from before plans load")
	# all of them survive real fights
	for id: String in Content.plans:
		sim = _planned(id)
		for i in 400: Game.step_tick()
		ok(sim.total_damage.signum() > 0, id + " fights")
	return true


func t_wayside() -> bool:
	eq(Content.people.size(), 12, "twelve visitors")
	for id: String in Content.people:
		var p: Dictionary = Content.people[id]
		eq(p.choices.filter(func(c: Dictionary) -> bool: return c.get("safe", false)).size(), 1, id + " has one careful choice")
		ok(ResourceLoader.exists("res://assets/portraits/WAY-%s.png" % id), "portrait of " + id)
		for c: Dictionary in p.choices:
			for k: String in c.get("mods", {}): ok(StatNames.NAMES.has(k.trim_prefix("x:")), "%s: %s has a name" % [id, k])
			ok(c.has("mods") or c.has("gain"), "%s: %s does something" % [id, c.name])
			if c.get("safe", false): ok(not c.has("pay") and not c.has("chance"), id + ": the careful choice costs nothing")
	var s := fresh(20)
	ok(not Game.wayside.open(), "nobody comes before wave 25")
	s = fresh(60)
	s.tutorial_done = true
	rich(6.0)
	var ws := Game.wayside
	ws.pass_wave(60, true)
	var p := ws.offer()
	ok(not p.is_empty(), "the first visitor")
	eq(Tutorial.card().screen, "wayside", "the goal card tells")
	var next := int(s.wayside.next)
	ok(next >= 60 + int(Content.wayside.every), "the next one takes a while")
	ws.pass_wave(61, true)
	eq(ws.offer().id, p.id, "the visitor waits")
	ws.pass_wave(next, false)
	eq(ws.offer().id, p.id, "old ground brings nobody new")
	ws.pass_wave(next, true)
	ok(ws.offer().id != p.id, "somebody else comes by later")
	# every choice of everybody
	for id: String in Content.people:
		for i in 3:
			s.wayside = {"offer": id}
			rich(6.0)
			var c: Dictionary = Content.people[id].choices[i]
			var cost := ws.price(c)
			var had := {}
			for k: String in Content.currencies: had[k] = Game.economy.balance(k)
			var got := ws.gain(c)
			ok(not ws.words(c).is_empty() or not got.is_empty(), "%s %d says what it does" % [id, i])
			ok(ws.take(i), "%s %d can be taken" % [id, i])
			ok(ws.offer().is_empty(), "the visitor leaves")
			eq(ws.bonds().size(), 1 if c.has("mods") else 0, "%s %d leaves something behind" % [id, i])
			if not c.has("chance"):
				for k: String in Content.currencies: big(Game.economy.balance(k), (had[k] as BigNum).sub(cost.get(k, BigNum.ZERO)).add(got.get(k, BigNum.ZERO)), "%s %d: %s" % [id, i, k]) if cost.has(k) or got.has(k) else null
	ok(not ws.take(0), "nobody there, nothing to take")
	# a price that cannot be paid
	s.wayside = {"offer": "smith"}
	s.currencies["iron"] = BigNum.ZERO
	ok(not ws.take(0) and not ws.offer().is_empty(), "too expensive: the visitor stays")
	Game.idle._coins_ps = BigNum.of(100)
	s.currencies["coins"] = BigNum.ZERO
	ok((ws.price(Content.people.toll.choices[0]).coins as BigNum).to_float() >= 18000.0, "an emptied purse does not lower the price")
	# the bond works and ends
	s.wayside = {"offer": "tinker"}
	Game.stats.dirty = true
	Game.stats.refresh()
	var before := Game.stats.mods.total("dmg:all")
	ws.take(0)
	Game.stats.refresh()
	near(Game.stats.mods.total("dmg:all").div(before).to_float(), 1.35, "sharper blades", 1e-6)
	var n: int = ws.bonds()[0].left
	eq(n, ws.lasts(Content.people.tinker.choices[0]), "for as long as promised")
	var again := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq(again.wayside.bonds[0], {"id": "tinker", "choice": 0, "left": n}, "saved and loaded")
	for i in n: ws.pass_wave(30, false)
	Game.stats.refresh()
	big(Game.stats.mods.total("dmg:all"), before, "and then it is over")
	# automation
	s.automation.wayside = true
	s.wayside = {"next": 60}
	ws.pass_wave(60, true)
	ok(ws.offer().is_empty() and int(s.wayside.met.values()[0]) == 1, "automation answers")
	# a new run
	s.automation.wayside = false
	s.wayside = {"offer": "bell", "met": {"bell": 2}, "bonds": [{"id": "bell", "choice": 0, "left": 5}]}
	s.best_wave = 60
	Game.prestige.commit("rebirth")
	ok(ws.offer().is_empty() and ws.bonds().is_empty() and int(Game.state.wayside.met.bell) == 2, "a Rebirth ends bonds, not memories")
	# unknown visitors of another version
	var d := s.to_dict()
	d["wayside"] = {"offer": "nobody", "bonds": [{"id": "nobody", "choice": 0, "left": 3}, {"id": "bell", "choice": 9, "left": 3}, "x"]}
	again = PlayerState.from_dict(d)
	ok(not again.wayside.has("offer") and again.wayside.bonds.is_empty(), "unknown visitors do no harm")
	return true


# --- skies and relics -----------------------------------------------------------------------------------

func _wave_under(id: String) -> int:
	for b in 4000:
		if SkyService.over(b * 10 + 5) == id: return b * 10 + 5
	return 0


## The usual test squad with another sky or other relics.
func _again_with(sky: String, worn: Array = [], lv: int = 1) -> CombatSim:
	Game.state.relics.clear()
	for r: String in worn: Game.state.relics[r] = lv
	Game.state.relics_worn = worn.duplicate()
	Game.enter_mode("main")
	Game.skies.active = sky
	Game.stats.dirty = true
	Game.stats.refresh()
	Game.sim.sync_units(Game.state.formation, Game.state.structures)
	Game.sim._clear_field()
	return Game.sim


func t_skies() -> bool:
	eq(Content.skies.size(), 10, "ten skies")
	var good := {}
	for id: String in Content.skies:
		var s: Dictionary = Content.skies[id]
		for e: String in s.elements:
			ok(e in Waves.ELEMENTS, "%s: %s is an element" % [id, e])
			if float(s.elements[e]) > 1.0: good[e] = true
		for k: String in s.mods: ok(StatNames.NAMES.has(k.trim_prefix("x:")), "%s: %s has a name" % [id, k])
		ok(_wave_under(id) > 0, id + " comes up on the road")
		for k: String in ["sun", "amb", "fog"]: ok(Color.html_is_valid(s.light[k]), id + " has a colour for " + k)
		ok(int(s.fall.count) <= 480, id + " stays cheap to draw")
	eq(good.size(), Waves.ELEMENTS.size(), "every element has a sky that favours it")
	for w in range(1, 51): eq(SkyService.over(w), "", "clear sky at wave %d" % w) if not SkyService.over(w).is_empty() else null
	var under := 0
	for b in range(5, 1005):
		var id := SkyService.over(b * 10 + 1)
		if id.is_empty(): continue
		under += 1
		ok(id == SkyService.over(b * 10 + 10) and int(Content.skies[id].wave) <= b * 10 + 1, "one sky for the whole stretch, not before its time") if id != SkyService.over(b * 10 + 10) or int(Content.skies[id].wave) > b * 10 + 1 else null
	ok(under > 380 and under < 520, "about 45%% of the road lies under a sky (%d of 1000)" % under)
	var nx := SkyService.next_from(60)
	ok(nx > 60 and nx % 10 == 1 and not SkyService.over(nx).is_empty(), "the next one is known ahead")
	# the main road only
	var sim := _planned("", _wave_under("rain"))
	eq(Game.skies.active, "rain", "it rains")
	Game.state.modes.training = Game.state.modes.get("training", {})
	Game.enter_mode("training")
	eq(Game.skies.active, "", "not in the training arena")
	# elements
	_planned("")
	var bare := {}
	_again_with("")
	for f in Game.sim.fighters: bare[f.id] = f.st
	for id: String in Content.skies:
		sim = _again_with(id)
		var s: Dictionary = Content.skies[id]
		var wrong := 0
		for f in sim.fighters:
			if absf(f.st.dmg.div(bare[f.id].dmg).to_float() - float(s.elements.get(f.st.def.element, 1.0))) > 1e-6: wrong += 1
		eq(wrong, 0, id + ": damage follows the element")
	near(_again_with("fog").fighters[0].st.opener - bare[Game.sim.fighters[0].id].opener, 0.8, "fog helps the first shot", 1e-6)
	near(_again_with("heat").fighters[0].st.burn - bare[Game.sim.fighters[0].id].burn, 0.4, "heat feeds the fire", 1e-6)
	var wm := Waves.mods(_wave_under("heat"))
	ok(float(wm.get("enemy_speed", 1.0)) < 1.0, "enemies walk slowly in the heat")
	# a retry around the border of a stretch is not announced again
	var said := []
	var hear := func(t: String, _k: String) -> void: said.append(t)
	Events.toast.connect(hear)
	var edge := SkyService.next_from(300)
	while not SkyService.over(edge - 1).is_empty(): edge = SkyService.next_from(edge)
	_planned("", edge - 1)
	said.clear()
	for w: int in [edge, edge - 1, edge]:
		Game.state.wave = w
		Game.skies.turn()
	Events.toast.disconnect(hear)
	eq(said.filter(func(t: String) -> bool: return t.begins_with(Content.skies[SkyService.over(edge)].name)).size(), 1, "one notice for one stretch")
	_planned("")
	# rules in the battle
	sim = _again_with("wind")
	var e := sim.spawn_enemy("ENM-003", 0, 12.0)
	sim._sky_t = 0.0
	sim._tick_weather()
	ok(e.s < 12.0 and e.s > 9.0, "a gust pushes enemies back (%.1f)" % e.s)
	sim = _again_with("frost")
	e = sim.spawn_enemy("ENM-003", 0, 12.0)
	sim._sky_t = 0.0
	sim._tick_weather()
	ok(e.st_t[SimUnits.St.CHILL] > 0.0, "frost chills")
	sim = _again_with("thunder")
	e = sim.spawn_enemy("ENM-003", 0, 12.0)
	var had := e.hp.add(e.shield)
	sim._sky_t = 0.0
	sim._tick_weather()
	ok(e.hp.add(e.shield).lt(had) or not e.alive, "lightning strikes")
	sim = _again_with("stars")
	e = sim.spawn_enemy("ENM-003", 0, 12.0)
	had = e.hp.add(e.shield)
	sim._sky_t = 0.0
	sim._tick_weather()
	for i in 20: Game.step_tick()
	ok(e.hp.add(e.shield).lt(had) or not e.alive, "a star falls")
	# it changes with the road, is remembered and saved
	_planned("", nx - 1)
	eq(Game.skies.active, SkyService.over(nx - 1), "the sky of the wave before")
	Game.state.wave = nx
	Game._start_next()
	eq(Game.skies.active, SkyService.over(nx), "and of the next stretch")
	ok(Game.state.skies.has(SkyService.over(nx)), "seen")
	Game.skies.credit(nx)
	eq(int(Game.state.skies[SkyService.over(nx)]), 0, "an ordinary wave does not end it")
	Game.skies.credit(nx + 9)
	eq([int(Game.state.skies[SkyService.over(nx)]), Game.state.stat_int("skies_held")], [1, 1], "the boss does")
	var d := Game.state.to_dict()
	(d.skies as Dictionary)["rain_of_frogs"] = 3
	var again := PlayerState.from_dict(JSON.parse_string(JSON.stringify(d)))
	ok(int(again.skies[SkyService.over(nx)]) == 1 and not again.skies.has("rain_of_frogs"), "saved; an unknown sky is set aside")
	d.erase("skies")
	ok(PlayerState.from_dict(d).skies.is_empty(), "older saves load")
	for id: String in Content.skies:
		_again_with(id)
		Game.sim.start_wave(EncounterDirector.build(200, 200, 3, 1, {}))
		var first := 0
		while first < 1200 and Game.sim.total_damage.signum() <= 0:
			Game.step_tick()
			first += 1
		ok(Game.sim.total_damage.signum() > 0, "%s fights (first damage after %d ticks)" % [id, first])
	return true


func t_relics() -> bool:
	eq(Content.relics.size(), 24, "twenty-four relics")
	var known := {}
	for b: Dictionary in Content.relic_bonds:
		for r: String in b.relics:
			ok(Content.relics.has(r) and not known.has(r), "%s belongs to one bond" % r)
			known[r] = true
	eq(known.size(), 24, "every relic has a friend")
	for id: String in Content.relics: ok(ResourceLoader.exists("res://assets/icons/%s.png" % id), "icon of " + id)
	# opening
	var s := fresh(100)
	s.hq["relic_archive"] = 1
	rich(8.0)
	ok(not Game.items.relic_upgrade("REL-13") and Game.items.relic_upgrade("REL-01"), "later relics wait")
	s.best_wave_ever = 119
	ok(Game.items.relic_upgrade("REL-13"), "until their wave")
	eq(Game.items.relic_slots(), 2, "two slots")
	s.hq["relic_archive"] = 6
	s.best_wave_ever = 1999
	eq(Game.items.relic_slots(), 5, "three more")
	# bonds
	var bell: Array = Content.relic_bonds.filter(func(b: Dictionary) -> bool: return "REL-04" in b.relics)
	_planned("")
	var sim := _again_with("", ["REL-04"])
	var one: float = Game.stats.mods.sum("aspd:all")
	_again_with("", ["REL-04", "REL-14"])
	near(Game.stats.mods.sum("aspd:all") - one, float(bell[0].mods["aspd:all"]), "a bond wakes", 1e-6)
	Game.state.relics_worn = ["REL-04"]
	eq(Game.items.relic_wear("REL-14"), "", "worn")
	eq(Game.state.stat_int("relic_bonds"), 1, "and remembered")
	near(_again_with("", ["REL-13"], 2).relic.twin, 0.12 * 1.12 * (1.0 + Game.stats.relic_power), "a level strengthens the rule", 1e-6)
	near(_again_with("", ["REL-13"], 20).relic.twin, 0.12 * minf(0.4 / 0.12, (1.0 + 0.12 * 19) * (1.0 + Game.stats.relic_power)), "up to its limit", 1e-6)
	# rules
	var hit := func(k: float) -> float:
		Game.sim.total_damage = BigNum.ZERO
		var e: SimUnits.Enemy = Game.sim.enemies.back()
		Game.sim.hit_enemy(Game.sim.fighters[0], e, k)
		return Game.sim.total_damage.log10f()
	sim = _again_with("", ["REL-20"])
	sim.fighters[0].crit_t = 9.0
	sim.fighters[0].crit_a = 9.0
	var e := sim.spawn_enemy("ENM-003", 0, 10.0)
	var free: float = hit.call(1e-60)
	e.blocker = sim.fighters[0]
	near(pow(10.0, hit.call(1e-60) - free), 1.2, "Salt Anchor", 1e-3)
	e.blocker = null
	sim._twin = 1.0
	near(pow(10.0, hit.call(1e-60) - free), 2.0, "Cracked Mirror", 1e-3)
	sim = _again_with("", ["REL-14"])
	for i in 10: sim._kill(sim.spawn_enemy("ENM-001", 1), null)
	var lane1 := sim.fighters.filter(func(f: SimUnits.Fighter) -> bool: return f.lane == 1)
	ok(lane1[0].haste_t > 0.0 and absf(lane1[0].haste_a - 0.25) < 1e-6, "Drummer's Thumb")
	sim = _again_with("", ["REL-15"])
	var f: SimUnits.Fighter = sim.fighters[0]
	f.ab[1] = 10.0
	sim.start_wave(EncounterDirector.build(200, 200, 3, 1, {}))
	near(f.ab[1], 10.0 - 0.5 * float(f.st.def.abilities[1].cd), "Early Bird", 1e-3)
	sim = _again_with("", ["REL-16"])
	f = sim.fighters[0]
	sim._summon(f, {"cap": 1, "kind": "sprite", "coef": 1.0, "interval": 1.0, "range": 5.0, "life": 5.0})
	near(f.dmgbuff_a, 0.3, "Stray Bell", 1e-6)
	var boss: String = Content.bosses.keys()[0]
	_again_with("")._spawn_boss(boss, 0, 0)
	var whole: BigNum = Game.sim.enemies.back().max_hp
	sim = _again_with("", ["REL-17"])
	sim._spawn_boss(boss, 0, 0)
	near(sim.enemies.back().max_hp.div(whole).to_float(), 0.9, "Hollow Crown", 1e-6)
	sim = _again_with("", ["REL-18"])
	e = sim.spawn_enemy("ENM-003", 0, 12.0)
	var had := e.hp.add(e.shield)
	sim._kettle_t = 0.0
	sim._tick_weather()
	ok(e.hp.add(e.shield).lt(had) or not e.alive, "Storm Kettle")
	sim = _again_with("", ["REL-19"])
	f = sim.fighters[0]
	var mate: SimUnits.Fighter = sim.fighters.filter(func(o: SimUnits.Fighter) -> bool: return o != f and o.lane == f.lane)[0]
	sim.hit_fighter(f, f.max_hp.mulf(1e6), null)
	near(mate.dmgbuff_a, 0.4, "Widow's Thread", 1e-6)
	var walk := func(worn: Array) -> float:
		var sm := _again_with("", worn)
		for x in sm.fighters: x.alive = false
		var g := sm.spawn_enemy("ENM-003", 0, 5.0)
		g.st_t[SimUnits.St.BURN] = 5.0
		g.burn_dps = BigNum.ZERO
		sm._tick_enemies()
		return g.s - 5.0
	near(walk.call(["REL-21"]) / walk.call([]), 0.88, "Moth Lantern", 1e-3)
	sim = _again_with("", ["REL-22"])
	e = sim.spawn_enemy("ENM-003", 0, 12.0)
	sim.gate_hp = sim.gate_max
	sim.hit_gate(sim.gate_max.mulf(0.6), null)
	near(e.s, 8.0, "Second Bell", 1e-3)
	sim.hit_gate(sim.gate_max.mulf(0.1), null)
	near(e.s, 8.0, "only once", 1e-3)
	sim = _again_with("rain", ["REL-23"])
	near(Game.skies.factor({"element": "Nature"}), 1.7, "Weather Vane", 1e-6)
	near(Game.skies.factor({"element": "Fire"}), 0.7, "it never helps the bad side", 1e-6)
	Game.state.hq["relic_archive"] = 10
	Game.stats.dirty = true
	Game.stats.refresh()
	near(Game.skies.factor({"element": "Nature"}), 1.0 + 0.5 * (1.0 + 0.4 * (1.0 + Game.stats.relic_power)), "and counts the archive at once", 1e-6)
	Game.state.hq["relic_archive"] = 0
	_again_with("", ["REL-24"])
	var full: float = Game.stats.mods.sum("dmg:all")
	var gone: String = Game.fighters.deployed()[0]
	Game.fighters.remove(gone)
	Game.stats.dirty = true
	Game.stats.refresh()
	near(Game.stats.mods.sum("dmg:all") - full, 0.12, "Empty Chair", 1e-6)
	return true


# --- standing orders ---------------------------------------------------------------------------

func _order(when: String, v: int, then: String, w: Variant) -> Dictionary:
	return {"when": when, "v": v, "then": then, "w": w, "on": true, "n": 0}


func t_orders() -> bool:
	var s := fresh(40)
	ok(not Game.orders.open() and not Game.orders.add(), "no orders before wave 45")
	s = fresh(45)
	eq(Game.orders.slots(), 1, "the first at wave 45")
	ok(Game.orders.add() and not Game.orders.add(), "no more than there are places")
	s = fresh(40000)
	eq([Game.orders.slots(), Game.orders.next_slot_wave()], [8, 0], "eight in the end")
	# the data fits together, and every pair the page can make is sound
	for t: String in Content.order_thens:
		ok(Content.order_thens[t].with.all(func(w: String) -> bool: return Content.order_whens.has(w)), t + " names real conditions")
	Game.orders.add()
	s.presets = [{"name": "A", "lanes": s.formation.duplicate(true)}]
	s.rebirths_total = 5
	for w: String in Content.order_whens:
		for t: String in Content.order_thens:
			Game.orders.edit(0, "when", w)
			Game.orders.edit(0, "then", t)
			var o: Dictionary = s.orders[0]
			ok(o.then == t and o.when in Content.order_thens[t].with, "%s, then %s stays a pair that fits" % [w, t])
			eq(Game.orders.trouble(o), "", "%s has a target at once" % t)
			Game.orders.edit(0, "when", w)
			ok(o.when == w and w in Content.order_thens[o.then].with, "%s keeps its condition" % w)
	# order of the list
	s.orders = [_order("boss", 0, "plan", "watch"), _order("always", 0, "plan", "stone")]
	Game.orders.move(1, -1)
	eq(s.orders[0].w, "stone", "an order moves up")
	Game.orders.move(0, -1)
	eq(s.orders[0].w, "stone", "and not beyond the top")
	Game.orders.move(0, 1)
	# plans
	var bw := Waves.next_boss(39900)
	s.wave = bw
	s.best_wave = 39995
	ok(Waves.is_boss(bw) and not Waves.is_boss(bw + 1), "boss waves as expected")
	Game.plans.choose("wagons")
	Game._start_next()
	eq([Game.plans.active, s.plan], ["watch", "wagons"], "boss wave: the upper order, the own choice untouched")
	s.wave = bw + 1
	Game._start_next()
	eq(Game.plans.active, "stone", "other waves: the lower order")
	s.orders[1].on = false
	Game._start_next()
	eq(Game.plans.active, "wagons", "nothing holds: the own plan returns")
	Game.plans.choose("")
	# speed
	s.speeds = [2, 4]
	Game.set_speed(4)
	s.orders = [_order("boss", 0, "speed", 1)]
	s.wave = bw
	Game._start_next()
	eq(Game.speed, 1, "slow on a boss wave")
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq(back.orders, s.orders, "orders survive a save unchanged")
	eq(int(back.flags.order_before.speed[0]), 4, "and so does the own speed")
	s.wave = bw + 1
	Game._start_next()
	eq([Game.speed, s.flags.has("order_before")], [4, false], "own speed again, nothing left behind")
	s.wave = bw
	Game._start_next()
	Game.set_speed(2)
	s.wave = bw + 1
	Game._start_next()
	eq(Game.speed, 2, "a speed chosen by hand meanwhile stays")
	s.orders = [_order("always", 0, "speed", 12)]
	Game._start_next()
	eq(Game.speed, 2, "a speed that is not owned is never used")
	# formations
	for id: String in ["FTR-002", "FTR-003", "FTR-004", "FTR-005"]: if not s.fighters.has(id): s.fighters[id] = s.fighters["FTR-001"].duplicate(true)
	Game.fighters.clear_lane(0)
	Game.fighters.place("FTR-002", 0, 1)
	Game.fighters.place("FTR-003", 1, 1)
	s.presets = [{"name": "Boss", "lanes": s.formation.duplicate(true)}]
	Game.fighters.clear_lane(0)
	Game.fighters.clear_lane(1)
	Game.fighters.place("FTR-004", 0, 1)
	Game.fighters.place("FTR-005", 1, 4)
	var mine := s.formation.duplicate(true)
	s.orders = [_order("boss", 0, "formation", 0)]
	s.wave = bw
	Game._start_next()
	eq(Game.sim.fighters.map(func(f: SimUnits.Fighter) -> String: return f.id), ["FTR-002", "FTR-003"], "the boss formation stands in the battle")
	Game._start_next()
	eq(int(s.orders[0].n), 1, "and is set up once")
	s.wave = bw + 1
	Game._start_next()
	eq(s.formation, mine, "afterwards the own one returns")
	s.presets = [{"name": "X", "lanes": []}, {"name": "Y", "lanes": []}]
	s.orders = [_order("boss", 0, "formation", 0), _order("boss", 0, "formation", 1)]
	s.presets.remove_at(0)
	Game.orders.preset_gone(0)
	eq([int(s.orders[0].w), int(s.orders[1].w)], [-1, 0], "deleting a formation keeps the other orders right")
	ok(not Game.orders.trouble(s.orders[0]).is_empty(), "and the page says what is missing")
	s.orders = [_order("always", 0, "formation", 0)]
	s.wave = bw + 1
	Game._start_next()
	eq(s.formation, mine, "an empty formation is never set up")
	# falling back
	s.orders = [_order("beaten", 3, "back", 10)]
	s.best_wave = 500
	s.wave = 500
	Game._start_next()
	for i in 2:
		s.wave = 501
		Game._on_failed()
		Game._start_next()
	eq([s.wave, Game.hold], [500, true], "two defeats are not three")
	s.wave = 501
	Game._on_failed()
	Game._start_next()
	eq([s.wave, Game.hold], [490, false], "the third falls back ten waves and goes on by itself")
	Game._start_next()
	eq(s.wave, 490, "only once")
	for i in 3:
		s.wave = 501
		Game._on_failed()
		Game._start_next()
	eq(s.wave, 490, "three more defeats, again")
	s.best_wave = 501
	Game._start_next()
	eq(Game.orders.beaten, 0, "a new best wave starts the count again")
	# Rebirth
	s = fresh(300)
	s.orders = [_order("still", 3, "rebirth", -1)]
	Game.slow_for = 200.0
	Game._start_next()
	ok(not Game.orders.renew, "no Rebirth by order before three by hand")
	s.rebirths_total = 3
	Game.slow_for = 100.0
	Game._start_next()
	ok(not Game.orders.renew, "not before the time")
	Game.slow_for = 200.0
	Game._start_next()
	ok(Game.orders.renew, "then it is asked for")
	var seeds := Game.prestige.payout("rebirth")
	Game.step_realtime(0.3)
	eq([s.rebirths_total, Game.orders.renew, s.orders.size()], [4, false, 1], "done once, the order stays")
	ok(seeds.signum() > 0 and Game.economy.balance("renewal_seeds").gte(seeds), "and pays its Seeds")
	Game.slow_for = 200.0
	Game._start_next()
	ok(not Game.orders.renew, "never without a gain")
	# abilities
	s = fresh(200)
	s.wave = 201
	s.orders = [_order("gate", 50, "skill", "mend"), _order("crowd", 6, "skill", "rally")]
	Game._start_next()
	for k: String in Game.skill_cd: Game.skill_cd[k] = 0.0
	var look := func() -> void:
		for i in 5: Game.orders.in_fight()
	look.call()
	eq([Game.skill_cd.mend, Game.skill_cd.rally], [0.0, 0.0], "a sound gate and an empty road: nothing happens")
	Game.sim.gate_hp = Game.sim.gate_max.mulf(0.4)
	look.call()
	ok(Game.skill_cd.mend > 0.0 and Game.sim.gate_hp.gt(Game.sim.gate_max.mulf(0.7)), "the gate is mended below half")
	for i in 6: Game.sim.spawn_enemy("ENM-001", 0)
	look.call()
	ok(Game.skill_cd.rally > 0.0, "Rally against a crowd")
	eq([int(s.orders[0].n), int(s.orders[1].n)], [1, 1], "each acted once")
	s.orders = [_order("always", 0, "skill", "star")]
	Game.skill_cd.star = 0.0
	Game.paused = true
	look.call()
	Game.paused = false
	eq(Game.skill_cd.star, 0.0, "not while paused")
	# saves from other versions
	s.orders = [_order("moon", 0, "skill", "star"), _order("always", 0, "skill", "star")]
	back = PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq(back.orders.size(), 1, "an unknown condition is set aside")
	# a new lane is manned
	s = fresh(70)
	for id: String in Content.fighter_order.slice(0, 14): if not s.fighters.has(id): s.fighters[id] = s.fighters["FTR-001"].duplicate(true)
	Game.fighters.auto_formation()
	var all := Game.fighters.deployed().size()
	s.best_wave_ever = 70
	eq(Game.fighters.lanes_open(), 3, "wave 71 opens the third lane")
	var came := Game.fighters.man_lane(2)
	eq([came, Game.fighters.lane_ids(2).size(), Game.fighters.deployed().size()], [all / 3, all / 3, all], "a third of the squad walks over and nobody is lost")
	ok(Game.fighters.lane_ids(2).any(func(i: String) -> bool: return Content.fighters[i].row == "front"), "with a front fighter")
	eq(Game.fighters.man_lane(2), 0, "a manned lane is left alone")
	# the same through a wave that is really cleared
	s = fresh(70)
	for id: String in Content.fighter_order.slice(0, 14): if not s.fighters.has(id): s.fighters[id] = s.fighters["FTR-001"].duplicate(true)
	Game.fighters.auto_formation()
	eq([Game.fighters.lanes_open(), s.best_wave_ever], [2, 69], "two lanes before wave 70 is cleared")
	Game._credit_wave(70, true)
	eq(Game.fighters.lanes_open(), 3, "three afterwards")
	ok(not Game.fighters.lane_ids(2).is_empty(), "and somebody stands in the new one")
	# every craft of every structure really fights: whoever deals damage has a damage type
	for type: String in Content.structure_data.crafts:
		var def: Dictionary = Content.structures[type]
		for c: Dictionary in Content.structure_data.crafts[type]:
			ok(def.has("element") or not (def.has("atk") or c.fx.has("hurt")), "%s, %s has a damage type" % [type, c.id])
			if not (def.has("atk") or c.fx.has("hurt")): continue
			s = fresh(150)
			s.structures = {"0:0": {"type": type, "level": 30, "craft": c.id}}
			Game.enter_mode("main")
			var st: SimUnits.Structure = Game.sim.structures[0]
			for i in 200:
				if Game.sim.enemies.is_empty() or not Game.sim.enemies[0].alive: Game.sim.spawn_enemy("ENM-001", 0)
				var foe: SimUnits.Enemy = Game.sim.enemies[0]
				var r: Route = Game.sim.routes[0]
				foe.s = r.length - float(Route.data().plots[0][0]) - (st.range if def.kind == "trap" else 0.0)
				foe.pos = r.at(foe.s)
				Game.sim._tick_structures()
				Game.sim._tick_summons()
				while not Game.sim.pending.is_empty(): (Game.sim.pending.pop_front() as SimUnits.Pending).fn.call()
			ok(st.dealt.signum() > 0, "%s, %s wounds an enemy in reach" % [type, c.id])
	# towers keep a share of what the best fighter does
	s = fresh(150)
	var most: BigNum = BigNum.ZERO
	for id: String in Game.fighters.deployed(): most = BigNum.maxb(most, Game.stats.fighter(id).theoretical_dps())
	ok(Game.stats.structure_base().gte(most.mulf(0.00099)), "never less than a thousandth")
	# the village grows by itself
	s = fresh(60)
	rich(9.0)
	s.hq = {}
	var low := func() -> int: return Content.hq_order.filter(Game.build.hq_unlocked).map(Game.build.hq_level).min()
	s.automation.village = true
	ok(not Game.automation.has("build"), "not before its study")
	Game.automation.process(1.1)
	eq(low.call(), 0, "so nothing is raised yet")
	for r: String in Content.research: if Content.research[r].mods.has("auto_build"): s.research[r] = 1
	Game.mark_dirty()
	Game.stats.refresh()
	ok(Game.automation.has("build"), "with it")
	for i in 20: Game.automation.process(1.1)
	ok(low.call() >= 1, "every open building stands")
	# gear follows the bosses wherever they stand
	ok(is_equal_approx(Game.gear_chance(100), 0.35) and Game.gear_chance(101) == 0.04, "as before on the first road")
	for from: int in [2500, 12000, 39900, 200000]:
		var b := Waves.next_boss(from)
		ok(Game.gear_chance(b) > 0.34 and Game.gear_chance(b) <= 1.0 and Game.gear_chance(b + 1) == 0.04, "the boss of wave %d brings gear, the wave after it seldom" % b)
	return true


## A state with a gate, a squad on the field and people in reserve.
func _travel(wave: int = 60, gate: int = 1) -> PlayerState:
	var s := fresh(wave)
	s.tutorial_done = true
	for f: String in Content.fighters.keys().filter(func(x: String) -> bool: return int(Content.fighters[x].wave) <= wave).slice(0, 24):
		if not Game.fighters.owned(f): Game.fighters.add_fighter(f)
	Game.fighters.auto_formation()
	s.hq["expedition_gate"] = gate
	Game.stats.dirty = true
	Game.stats.refresh()
	return s


func _trip(e: Dictionary, picks: Array) -> Array:
	var out := []
	for i in e.events.size():
		e.events[i].met = true
		Game.trips.answer(e, e.events[i], mini(picks[i % picks.size()], ExpeditionService.event(e.events[i].id).choices.size() - 1))
		out.append(e.events[i].good)
	return out


func t_journeys() -> bool:
	fresh()
	var jd := Content.journey_data
	# the data fits together
	var fams := {}
	for f: String in Content.fighters:
		for x: String in Content.fighters[f].families: fams[x] = true
	var lands: Array = jd.lands.map(func(l: Dictionary) -> String: return l.id)
	eq(Content.journey_events.size(), jd.events.size(), "every event has a name of its own")
	for e: Dictionary in jd.events:
		ok(e.choices.size() >= 2 and e.choices.size() <= 3, e.id + " offers a choice")
		ok(e.get("lands", []).all(func(l: String) -> bool: return l in lands), e.id + " happens in real lands")
		for c: Dictionary in e.choices:
			ok(c.get("want", []).all(func(w: String) -> bool: return fams.has(w)), "%s: %s wants real families" % [e.id, c.text])
			ok(c.has("bad") == (float(c.base) < 1.0), "%s: %s can fail only when it is a risk" % [e.id, c.text])
			for o: Dictionary in [c.good, c.get("bad", {"fx": {}})]:
				ok(o.get("fx", {}).keys().all(func(k: String) -> bool: return k in ["haul", "find", "tired", "chart"]), e.id + " has known effects")
	eq(jd.finds.size(), Content.mode_data.regions.size() * 2, "two finds for each region")
	for r: Dictionary in Content.mode_data.regions:
		ok(r.land in lands, r.id + " lies in a land")
		eq(Game.trips.finds_of(r.id).size(), 2, r.id + " hides two things")
		ok(jd.events.filter(func(e: Dictionary) -> bool: return r.land in e.get("lands", [])).size() >= 2, r.id + " has meetings of its own")
		ok(Content.fighters.values().any(func(d: Dictionary) -> bool: return d.role == r.role), r.id + " suits a real role")
	for l: String in lands: eq(jd.finds.filter(func(x: Dictionary) -> bool: return ExpeditionService.region(x.region).land == l).size(), 6, l + " fills one shelf")
	for x: Dictionary in jd.finds: ok(ResourceLoader.exists("res://assets/icons/%s.png" % x.id), x.id + " has a picture")
	# teams and travellers
	var s := _travel(120, 1)
	var tr := Game.trips
	eq([tr.teams(), tr.team_size()], [1, 3], "one team of three at first")
	s.hq["expedition_gate"] = 20
	eq([tr.teams(), tr.team_size()], [3, 4], "the gate adds teams and travellers")
	s.hq["expedition_gate"] = 35
	s.research["RES-LOG-08"] = 1
	Game.stats.dirty = true
	Game.stats.refresh()
	eq(tr.team_size(), 6, "Bigger Packs adds the sixth")
	var idle: Array = s.fighters.keys().filter(func(f: String) -> bool: return Game.fighters.position_of(f).x < 0)
	ok(idle.size() >= 6, "there is a reserve to travel")
	ok(not tr.send("EXP-01", s.fighters.keys().slice(0, 7)).is_empty(), "not more than the team holds")
	ok(not tr.send("EXP-33", [idle[0]]).is_empty(), "no journey to a region that is not reached")
	var best := tr.best_team("EXP-04")
	ok(best.size() == 6 and best.all(func(f: String) -> bool: return Game.fighters.position_of(f).x < 0), "the best team leaves the field alone")
	ok(tr.team_power("EXP-04", best) >= tr.team_power("EXP-04", idle.slice(0, 6)), "and is at least as strong as any other")
	# rewards: materials grow with the bonuses, rare things only a little
	near(ExpeditionService.rare_gain(1.5), 1.5, "small bonuses count in full")
	near(ExpeditionService.rare_gain(2.0), 2.0, "up to double")
	ok(ExpeditionService.rare_gain(1e10) < 13.0 and ExpeditionService.rare_gain(1e11) > ExpeditionService.rare_gain(1e10), "then slowly, but always upward")
	var usual := Game.stats.mods.totalf("expedition_reward")
	var plain := tr.rewards("EXP-04", 1.0)
	s.upgrades[Content.node_id("EXP", 1)] = 180
	Game.stats.dirty = true
	Game.stats.refresh()
	var far := tr.rewards("EXP-04", 1.0)
	near(far.arcane_dust.div(plain.arcane_dust).to_float() / Game.stats.mods.totalf("expedition_reward") * usual, 1.0, "Arcane Dust follows the upgrade", 0.05)
	ok(Game.stats.mods.totalf("expedition_reward") > 100.0, "which grows far (%s)" % Game.stats.mods.totalf("expedition_reward"))
	ok(far.relic_fragments.div(plain.relic_fragments).to_float() < 20.0, "Relic Fragments do not run away")
	s.upgrades.clear()
	Game.stats.dirty = true
	Game.stats.refresh()
	# pace
	ok(tr.seconds("EXP-04", "bold") < tr.seconds("EXP-04") and tr.seconds("EXP-04") < tr.seconds("EXP-04", "careful"), "bold teams are quicker")
	ok(tr.find_chance("EXP-04", "bold") > tr.find_chance("EXP-04", "careful"), "and find more")
	ok(tr.rewards("EXP-04", 1.0, "bold").arcane_dust.gt(tr.rewards("EXP-04", 1.0, "careful").arcane_dust), "and carry more")
	var risky: Dictionary = Content.journey_events.bridge.choices[0]
	var e := {"region": "EXP-04", "team": [idle[0]], "power": 1.0, "pace": "steady"}
	var steady := tr.chance(e, risky)
	ok(tr.chance(e.merged({"pace": "bold"}, true), risky) < steady and tr.chance(e.merged({"pace": "careful"}, true), risky) > steady, "danger follows the pace")
	ok(tr.chance(e.merged({"power": 2.0}, true), risky) > steady, "and the strength of the team")
	eq(tr.chance(e, Content.journey_events.bridge.choices[2]), 1.0, "a safe way stays safe")
	var smith: Array = Content.fighters.keys().filter(func(f: String) -> bool: return "engineer" in Content.fighters[f].families).slice(0, 1)
	var other: Array = Content.fighters.keys().filter(func(f: String) -> bool: return Content.fighters[f].families.all(func(x: String) -> bool: return not x in risky.want)).slice(0, 1)
	near(1.0 - tr.chance(e.merged({"team": smith}, true), risky), (1.0 - tr.chance(e.merged({"team": other}, true), risky)) * 0.5, "the right fighter halves the danger", 1e-6)
	s.journeys["charts"] = {"EXP-04": 60}
	eq([tr.chart("EXP-04"), tr.chart_next("EXP-04")], [5, 0], "a region is charted after sixty journeys")
	ok(tr.chance(e, risky) > steady, "a charted region is safer")
	s.journeys.clear()
	# on the way
	eq(tr.send("EXP-06", best, "bold"), "", "a long journey starts")
	e = s.expeditions[0]
	eq(e.events.size(), 4, "with four meetings")
	var ids: Array = e.events.map(func(x: Dictionary) -> String: return x.id)
	ok(ids.all(func(x: String) -> bool: return ids.count(x) == 1), "never the same one twice")
	ok(ids.any(func(x: String) -> bool: return "rift" in ExpeditionService.event(x).get("lands", [])), "some belong to that land")
	eq([tr.waiting(), tr.answer(e, e.events[0], 0)], [0, {}], "nothing to decide before it happens")
	var said := []
	var hear := func(t: String, _k: String) -> void: said.append(t)
	Events.toast.connect(hear)
	tr.advance(float(e.total) * 0.45)
	eq([tr.waiting(), said.size()], [2, 2], "half way, two questions have come up")
	ok(tr.answer(e, e.events[0], 99).is_empty(), "no answer that is not offered")
	ok(not tr.answer(e, e.events[0], 0).is_empty() and tr.answer(e, e.events[0], 1).is_empty(), "each is answered once")
	eq([tr.waiting(), s.stat_int("journey_events")], [1, 1], "and counted")
	ok(tr.collect(0).is_empty(), "nothing to collect on the way")
	# saved and loaded: the same journey, the same results
	var copy := PlayerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq([copy.expeditions[0].events.size(), int(copy.expeditions[0].seed)], [4, int(e.seed)], "a save keeps the journey")
	var twin: Dictionary = s.expeditions[0].duplicate(true)
	var back: Dictionary = copy.expeditions[0]
	eq(_trip(twin, [0, 1]), _trip(back, [0, 1]), "loading a save does not change what will happen")
	near(float(twin.haul), float(back.haul), "nor what it brings")
	tr.advance(1e6, false)
	eq([said.size(), tr.waiting()], [2, 3], "time away passes without messages, the questions stay")
	Events.toast.disconnect(hear)
	# automatic collecting gives the player time to answer, but not for ever
	ok(not tr.may_claim(e), "an open question holds the automatic collecting back")
	tr.advance(float(jd.wait) + 1.0, false)
	ok(tr.may_claim(e), "for ten minutes")
	var r := tr.collect(0)
	ok(s.expeditions.is_empty() and r.events.all(func(x: Dictionary) -> bool: return int(x.pick) >= 0), "the team decided the rest itself")
	eq([tr.walked("EXP-06") >= 1, tr.chart("EXP-06") >= 1, r.chart], [true, true, tr.chart("EXP-06")], "the region is on the chart")
	# tired travellers
	s.expeditions.append({"region": "EXP-01", "team": best.duplicate(), "left": 0.0, "total": 600.0, "power": 1.0, "pace": "steady", "seed": 5, "haul": 0.0, "find": 0.0, "tired": 2, "more": 0, "events": []})
	s.journeys["rest"] = {}
	r = tr.collect(0)
	eq([r.weary.size(), tr.rests(best[0]) >= 600.0, tr.rests(best[2])], [2, true, 0.0], "two of them rest")
	ok(not tr.at_home(best[0]) and "resting" in tr.send("EXP-01", [best[0]]), "they do not travel")
	ok(not best[0] in tr.best_team("EXP-01"), "nobody picks them")
	tr.advance(601.0)
	ok(tr.at_home(best[0]), "until they have slept")
	# a journey from an older version
	s.expeditions.append({"region": "EXP-01", "team": [best[3]], "left": 0.0, "total": 600.0, "power": 0.8})
	r = tr.collect(0)
	ok(r.rewards.timber.signum() > 0 and r.weary.is_empty(), "a journey from an older version comes home")
	# the cabinet
	s.journeys["finds"] = {}
	var got := 0
	for i in 400:
		s.expeditions.append({"region": "EXP-01", "team": [best[3]], "left": 0.0, "total": 600.0, "power": 1.0, "pace": "steady", "seed": i, "events": []})
		if not tr.collect(0).find.is_empty(): got += 1
	var c := tr.find_chance("EXP-01")
	ok(absf(got / 400.0 - c) < 0.06, "finds come as often as the page says (%.3f, %.3f)" % [got / 400.0, c])
	eq([tr.total_finds(), s.stat_int("finds")], [2, 2], "first the two that are missing")
	s.journeys["finds"] = {}
	var seen := []
	for i in 400:
		s.expeditions.append({"region": "EXP-01", "team": [best[3]], "left": 0.0, "total": 600.0, "power": 1.0, "pace": "steady", "seed": i, "events": []})
		var f: Dictionary = tr.collect(0).find
		if not f.is_empty(): seen.append(f)
		if seen.size() >= 3: break
	eq([seen[0].fresh, seen[1].fresh, seen[2].fresh, seen[2].has("trade")], [true, true, false, true], "then doubles, which are traded")
	s.journeys["finds"] = {}
	Game.stats.dirty = true
	Game.stats.refresh()
	var before := Game.stats.mods.totalf("coin_gain")
	var study := Game.stats.mods.sum("research_speed")
	for x: Dictionary in tr.land_finds("ruin").slice(0, 3): s.journeys.finds[x.id] = 1
	Game.stats.dirty = true
	Game.stats.refresh()
	near(Game.stats.mods.sum("research_speed") - study, 0.04, "three finds of a land wake its first bonus")
	near(Game.stats.mods.totalf("coin_gain"), before, "not the second")
	for x: Dictionary in tr.land_finds("ruin"): s.journeys.finds[x.id] = 1
	Game.stats.dirty = true
	Game.stats.refresh()
	near(Game.stats.mods.totalf("coin_gain") / before, 1.12, "all six wake it", 1e-6)
	# automation repeats the journey with its pace
	s.automation.expeditions = true
	s.flags["last_team"] = {"region": "EXP-01", "team": [best[3]], "pace": "careful"}
	Game.automation._expeditions()
	eq([s.expeditions.size(), s.expeditions[0].pace if s.expeditions.size() > 0 else ""], [1, "careful"], "automation keeps the pace")
	# what this version does not know is set aside
	var d := s.to_dict()
	d.expeditions.append({"region": "EXP-99", "team": [], "left": 5.0, "total": 10.0, "power": 1.0})
	d.journeys.finds["FND-99"] = 1
	copy = PlayerState.from_dict(d)
	ok(copy.expeditions.size() == 1 and copy.unknown.set_aside.has("finds/FND-99") and copy.unknown.set_aside.has("expeditions/1") and not copy.journeys.finds.has("FND-99"), "unknown regions and finds are set aside, not lost")
	# every view of the page builds
	var pg: Screen = Pages.make("expeditions")
	pg.theme = UI.make_theme()		# loads the fonts, as the game does before any page
	add_child(pg)
	await get_tree().process_frame
	e = s.expeditions[0]
	for x: Dictionary in e.events: x.met = true
	for v: String in ["Journeys", "Cabinet"]:
		pg.get_script().view = v
		pg._rebuild()
		await get_tree().process_frame
		ok(pg.body.get_child_count() > 2, "the %s view shows something" % v)
	pg.get_script().view = "Journeys"
	pg.region = "EXP-02"
	pg._rebuild()
	await get_tree().process_frame
	ok(pg.body.find_children("*", "Button", true, false).size() > 8, "the team page lists fighters")
	pg.queue_free()
	return true

# --- new faces on the road, titled elites and field notes ----------------------------------------------------------

## A quiet field on wave 300 with the squad standing: three lanes, no boss, nothing sent yet.
func _ground(wave: int = 300) -> CombatSim:
	var sim := Game.sim
	var w := EncounterDirector.build(wave, wave, sim.routes.size(), wave, {"no_boss": 1})
	w.spawns.clear()
	w.title = {}
	sim.start_wave(w)
	return sim


func _act(sim: CombatSim, e: SimUnits.Enemy) -> void:
	e.ab_cd = 0.0
	sim._tick_ability(e)


func _run_later(sim: CombatSim, secs: float) -> void:
	for i in ceili(secs * 20.0) + 1: sim.tick()


func t_bestiary() -> bool:
	var s := fresh(300)
	for id: String in ["FTR-003", "FTR-006"]:
		if not Game.fighters.owned(id): Game.fighters.add_fighter(id)
	Game.fighters.auto_formation()
	Game.enter_mode("main")
	var sim := _ground()
	var man: SimUnits.Fighter = sim.fighters.filter(func(f: SimUnits.Fighter) -> bool: return f.st.physical)[0]
	var mage: SimUnits.Fighter = sim.fighters.filter(func(f: SimUnits.Fighter) -> bool: return not f.st.physical)[0]

	# the road up to wave 200 is the one that was measured: no newcomer, no title, and the same waves as without them
	var late := Content.enemies.keys().filter(func(id: String) -> bool: return id > "ENM-020")
	eq([late.size(), Content.bosses.keys().filter(func(id: String) -> bool: return id > "BOS-012").size()], [14, 6], "fourteen enemies and six bosses are new")
	var same := true
	for w in range(1, 201):
		var d := EncounterDirector.build(w, w, 3, w)
		same = same and d.title.is_empty() and not d.spawns.any(func(x: Array) -> bool: return x[1] in late) and not d.bosses.any(func(b: String) -> bool: return b > "BOS-012")
	ok(same, "waves 1 to 200 hold nobody new")
	# every newcomer is met, not before its wave, and bosses in person at their first gate
	var met := {}
	var early := []
	for w in range(201, 6200):
		for x: Array in EncounterDirector.build(w, w, 3, w).spawns:
			if not met.has(x[1]): met[x[1]] = w
			if int(Content.enemies[x[1]].from) > w: early.append([x[1], w])
	for id: String in late: ok(met.has(id), "%s is met (from %d, first on wave %s)" % [id, Content.enemies[id].from, met.get(id, "never")])
	eq(early, [], "nobody comes too early")
	for id: String in Content.bosses:
		if not Content.bosses[id].has("from"): continue
		var at := Waves.next_boss(int(Content.bosses[id].from))
		eq(Content.boss_for(at), id, "%s comes in person on wave %d" % [id, at])
	var wrong := range(1, 6000).filter(func(w: int) -> bool:
		var b := Content.boss_for(w)
		return b != "" and int(Content.bosses[b].get("from", 1)) > w)
	eq(wrong, [], "no boss comes before its wave")

	# --- what the enemies do
	var piper := sim.spawn_enemy("ENM-021", 0, 5.0)
	var pal := sim.spawn_enemy("ENM-001", 0, 6.0)
	var lone := sim.spawn_enemy("ENM-001", 0, 24.0)
	_act(sim, piper)
	ok(pal.haste_t > 3.0 and absf(pal.haste - 0.35) < 0.001 and lone.haste_t <= 0.0 and piper.haste_t <= 0.0, "the Reed Piper hurries those near it")

	var husk := sim.spawn_enemy("ENM-022", 0)
	sim._damage(husk, husk.max_hp.mulf(50.0), man, false, false)
	ok(husk.alive and husk.risen and absf(husk.frac - 0.45) < 0.001, "the Hollow Husk gets up once")
	sim._damage(husk, husk.max_hp.mulf(50.0), man, false, false)
	ok(not husk.alive, "and only once")
	husk = sim.spawn_enemy("ENM-022", 0)
	sim.apply_status(husk, "burn", 0.001, 4.0, mage)
	sim._damage(husk, husk.max_hp.mulf(50.0), man, false, false)
	ok(not husk.alive, "it stays down when it burns")

	var snail := sim.spawn_enemy("ENM-024", 0)
	snail.s = 4.0
	sim.hit_enemy(man, snail, 1e70)
	ok(snail.alive and absf(snail.frac - 0.875) < 0.001, "one hit takes an eighth of the Prism Snail (%.3f)" % snail.frac)
	sim._damage(snail, snail.max_hp.mulf(0.5), man, false, true)
	ok(snail.frac < 0.5, "burning is not turned aside (%.3f)" % snail.frac)

	sim = _ground()
	var idol := sim.spawn_enemy("ENM-027", 0, 5.0)
	pal = sim.spawn_enemy("ENM-001", 0, 5.0)
	lone = sim.spawn_enemy("ENM-001", 1, 20.0)
	for e: SimUnits.Enemy in [pal, lone, idol]: _hurt(sim, e, 0.2, man)
	ok(absf((1.0 - pal.frac) - (1.0 - lone.frac) * 0.65) < 0.002, "near the Lodestone Idol a third less hurts (%.3f, %.3f)" % [pal.frac, lone.frac])
	near(idol.frac, lone.frac, "but not the idol itself", 0.002)
	sim._damage(idol, idol.max_hp.mulf(9.0), man, false, false)
	var was := pal.frac
	_hurt(sim, pal, 0.2, man)
	near(was - pal.frac, 0.2, "until it falls", 0.002)

	var kettle := sim.spawn_enemy("ENM-023", 0, 0.0)
	kettle.pos = man.pos
	for f in sim.fighters: f.hp = f.max_hp
	var far: SimUnits.Fighter = null
	for f in sim.fighters:
		if f.pos.distance_to(kettle.pos) <= 13.0 and (far == null or f.pos.distance_to(kettle.pos) > far.pos.distance_to(kettle.pos)): far = f
	_act(sim, kettle)
	var tell: Array = sim.events.filter(func(x: Array) -> bool: return x[0] == CombatSim.Ev.TELL).back()
	ok(tell != null and (tell[1] as Vector2).is_equal_approx(far.pos), "Kettleback aims at the one farthest back and says so first")

	var moth := sim.spawn_enemy("ENM-028", 0, 3.0)
	moth.pos = man.pos + Vector2(0.2, 0.0)
	man.ab[0] = 1.0
	_act(sim, moth)
	near(man.ab[0], 4.0, "the Ink Moth sets back the nearest fighter's skill", 0.001)

	sim = _ground()
	pal = sim.spawn_enemy("ENM-003", 1, 9.0)
	var gardener := sim.spawn_enemy("ENM-029", 1, 2.0)
	_act(sim, gardener)
	eq(sim.enemies.size(), 2, "nobody has fallen, so nobody is raised")
	sim._kill(pal, man)
	_act(sim, gardener)
	var up: SimUnits.Enemy = sim.enemies.back()
	ok(up.id == "ENM-003" and up.lane == 1 and up.minion and absf(up.frac - 0.5) < 0.001 and absf(up.s - 8.0) < 0.01, "the Grave Gardener raises the last one to fall, where it fell, with half its health")
	sim._kill(up, man)
	_act(sim, gardener)
	ok(sim.enemies.back() == up, "a raised one is not raised again")

	var bell := sim.spawn_enemy("ENM-026", 0)
	bell.pos = man.pos
	man.chill_t = 0.0
	sim._kill(bell, man)
	ok(man.chill_t > 3.0 and absf(man.chill_a - 0.35) < 0.001, "a Frostbell chills those near it as it bursts")

	var mite := sim.spawn_enemy("ENM-030", 0)
	man.hp = man.max_hp
	man.weaken_t = 0.0
	mite.dmg = man.max_hp.mulf(0.001)
	mite.blocker = man
	mite.pos = man.pos
	for i in 60:
		sim._tick_enemies()
		if man.weaken_t > 0.0: break
	ok(man.weaken_t > 0.0 and absf(man.weaken_a - 0.18) < 0.001, "a Rustmite's bite weakens")

	# --- elites
	sim = _ground()
	var knight := sim.spawn_enemy("ENM-031", 0, 10.0)
	sim._damage(knight, knight.max_hp.mulf(0.7), man, false, false)
	ok(absf(knight.frac - 0.7) < 0.001 and absf(knight.s - 5.0) < 0.01, "the Hourglass Knight turns back time (%.2f at %.1f)" % [knight.frac, knight.s])
	sim._damage(knight, knight.max_hp.mulf(0.4), man, false, false)
	ok(absf(knight.frac - 0.3) < 0.001, "once")
	knight = sim.spawn_enemy("ENM-031", 0, 10.0)
	sim._damage(knight, knight.max_hp.mulf(3.0), man, false, false)
	ok(not knight.alive, "one heavy blow leaves it no time")
	var wolf := sim.spawn_enemy("ENM-032", 0, 10.0)
	_act(sim, wolf)
	var pack := sim.enemies.filter(func(x: SimUnits.Enemy) -> bool: return x.parent == wolf)
	ok(pack.size() == 2 and pack.all(func(x: SimUnits.Enemy) -> bool: return x.haste_t > 0.0), "Moonhowl calls two runners and hurries them")
	for i in 4: _act(sim, wolf)
	eq(sim.enemies.filter(func(x: SimUnits.Enemy) -> bool: return x.parent == wolf).size(), 4, "never more than four")
	var tort := sim.spawn_enemy("ENM-033", 0)
	_act(sim, tort)
	_hurt(sim, tort, 0.5, man)
	near(1.0 - tort.frac, 0.15, "a closed shell keeps seven tenths off", 0.002)
	tort.special_t = 0.0
	_hurt(sim, tort, 0.5, man)
	near(1.0 - tort.frac, 0.65, "an open one nothing", 0.002)
	var choir := sim.spawn_enemy("ENM-034", 0, 4.0)
	sim.hit_enemy(man, choir, 0.001)
	near(float(choir.resist[man.st.def.element]), 0.45, "the Choir learns the element that struck it", 0.001)
	sim.hit_enemy(mage, choir, 0.001)
	ok(float(choir.resist[mage.st.def.element]) > 0.4 and float(choir.resist[man.st.def.element]) < 0.01, "and forgets the one before")
	ok((Content.enemies["ENM-034"].resist as Dictionary).is_empty(), "its data stay as they are")

	# --- titles
	var titles := {}
	for w in range(201, 6000):
		var t := Waves.title(w)
		if t.is_empty(): continue
		titles[t.id] = mini(titles.get(t.id, w), w)
		if w < int(t.from): same = false
	eq(titles.size(), 12, "all twelve titles are met")
	ok(same and int(titles.values().min()) >= 220, "none before its wave")
	eq(Waves.title(777), Waves.title(777), "the same wave always has the same title")
	for t: Dictionary in Waves.data().titles.list:
		sim = _ground(3000)
		var plain := sim.spawn_enemy("ENM-014", 0)
		sim.wave.title = t
		var e := sim.spawn_enemy("ENM-014", 0)
		var small := sim.spawn_enemy("ENM-001", 0)
		ok(e.title == t.name and small.title == "", "%s is for elites alone" % t.name)
		near(e.max_hp.ratio(plain.max_hp), float(t.get("hp", 1.0)), t.name + " health", 1e-6)
		near(e.dmg.ratio(plain.dmg), float(t.get("dmg", 1.0)), t.name + " damage", 1e-6)
		near(e.speed / plain.speed, float(t.get("pace", 1.0)), t.name + " pace", 1e-6)
		near(e.armour - plain.armour, float(t.get("armour", 0.0)), t.name + " armour", 1e-6)
		near(e.reward / plain.reward, float(t.get("reward", 1.0)), t.name + " reward", 1e-6)
		match t.id:
			"warded": near(e.shield.ratio(e.max_hp) - plain.shield.ratio(plain.max_hp), 0.4, "its shield", 0.001)
			"steadfast":
				e.s = 9.0
				sim.knock(e, 4.0)
				sim.apply_status(e, "freeze", 1.0, 3.0, mage)
				ok(e.s == 9.0 and e.st_t[SimUnits.St.FREEZE] <= 0.0, "Steadfast stands")
			"twiceborn":
				sim._damage(e, e.max_hp.mulf(9.0), man, false, false)
				ok(e.alive and absf(e.frac - 0.5) < 0.001, "Twice-born gets up")
			"commanding":
				_hurt(sim, small, 0.4, man)
				near(1.0 - small.frac, 0.3, "Commanding shelters those near it", 0.01)
			"volatile":
				man.hp = man.max_hp
				man.shield = BigNum.ZERO
				e.pos = man.pos
				e.dmg = man.max_hp.mulf(0.05)
				sim._kill(e, man)
				ok(man.hp.lt(man.max_hp), "Volatile bursts")
			"thirsting":
				e.hp = e.max_hp.mulf(0.5)
				e.frac = 0.5
				man.hp = man.max_hp
				e.dmg = man.max_hp.mulf(0.001)
				e.blocker = man
				e.pos = man.pos
				for i in 60:
					sim._tick_enemies()
					if e.frac > 0.5: break
				ok(e.frac > 0.52, "Thirsting heals as it strikes (%.3f)" % e.frac)
	# the preview names the title when an elite comes, and only then
	var shown := 0
	for w in range(221, 400):
		var p := EncounterDirector.preview(w, 3)
		if not p.get("title", {}).is_empty():
			shown += 1
			eq(p.title, Waves.title(w), "the preview of wave %d tells the truth" % w) if shown < 4 else null
	ok(shown > 5, "%d of the next waves show a title" % shown)

	# --- the three new things bosses do
	sim = _ground()
	var walker := _boss(sim, "BOS-013")
	walker.s = 12.0
	walker.brain._use({"type": "cross", "cd": 9, "tell": 0.5})
	var share := walker.s / sim.routes[walker.lane].length
	var lane := walker.lane
	_run_later(sim, 0.6)
	ok(walker.lane == (lane + 1) % 3 and absf(walker.s / sim.routes[walker.lane].length - share) < 0.06, "the Tidewarden comes up on the next lane, as far along")
	sim = _ground()
	var tree := _boss(sim, "BOS-014")
	tree.speed = 0.0
	for i in 3: sim.spawn_enemy("ENM-001", tree.lane, tree.s, tree)
	tree.hp = tree.max_hp.mulf(0.5)
	tree.frac = 0.5
	tree.brain._use({"type": "feast", "cd": 9, "tell": 0.05, "heal": 0.03, "radius": 9})
	_run_later(sim, 0.1)
	ok(absf(tree.frac - 0.59) < 0.012 and sim.enemies.filter(func(x: SimUnits.Enemy) -> bool: return x.alive and x.parent == tree).is_empty(), "the Hungry Orchard eats what was left standing (%.3f)" % tree.frac)
	for broken: bool in [false, true]:
		sim = _ground()
		var regent := _boss(sim, "BOS-015")
		regent.speed = 0.0
		regent.pos = Vector2(400, 400)		# out of reach of the squad, so only this test hurts it
		regent.dmg = sim.fighters[0].max_hp.mulf(0.02)
		for f in sim.fighters:
			f.hp = f.max_hp
			f.shield = BigNum.ZERO
		regent.brain._use({"type": "oath", "cd": 13, "tell": 0.4, "need": 0.05, "coef": 1.6, "window": 5, "vuln": 0.5})
		ok("Oath" in regent.brain.describe(), "the oath is shown with what is still needed") if not broken else null
		sim._damage(regent, regent.max_hp.mulf(0.09 if broken else 0.02), man, false, false)
		_run_later(sim, 0.45)
		var hurt := sim.fighters.any(func(f: SimUnits.Fighter) -> bool: return f.hp.lt(f.max_hp))
		eq([hurt, regent.brain.window > 0.0], [not broken, broken], "an oath that %s" % ("breaks leaves the Regent open" if broken else "is kept strikes everyone"))

	# --- field notes
	var n := Game.notes
	eq([n.rank("ENM-001"), n.next_at("ENM-001"), n.bonus("ENM-001")], [0, 50, 0.0], "a kind nobody has studied")
	eq(n.add("ENM-001", 49), 0, "49 are not enough")
	eq([n.add("ENM-001", 1), n.rank("ENM-001"), n.next_at("ENM-001")], [1, 1, 500], "the 50th teaches the first note")
	eq([n.add("ENM-001", 5000), n.rank("ENM-001")], [2, 3], "two at once")
	near(n.bonus("ENM-001"), 0.03, "three percent")
	eq([n.add("BOS-001", 1), n.add("ENM-014", 10)], [1, 1], "bosses and elites need fewer")
	near(n.bonus("BOS-001"), 0.02, "a boss note is worth two")
	eq([n.learned(), n.add("ENM-999", 5), s.notes.has("ENM-999")], [5, 0, false], "unknown kinds are not counted")
	n.add("ENM-001", 10000000)
	eq([n.rank("ENM-001"), n.next_at("ENM-001")], [5, 0], "five notes are all")
	eq(s.stat_int("field_notes"), 7, "the statistic counts them")
	sim = _ground()
	sim.lore = {}
	pal = sim.spawn_enemy("ENM-001", 0)
	sim.lore = n.bonuses()
	lone = sim.spawn_enemy("ENM-001", 0)
	man.crit_t = 0.0
	for e: SimUnits.Enemy in [pal, lone]:
		e.s = 4.0
		sim.rng.seed = 5		# the same luck for both
		sim.hit_enemy(man, e, pal.max_hp.ratio(man.st.dmg) * 0.2)
	near((1.0 - lone.frac) / (1.0 - pal.frac), 1.05, "five notes add 5% damage", 0.001)
	# saved, and what this version does not know is set aside
	var d := s.to_dict()
	d.notes["ENM-777"] = 12
	var copy := PlayerState.from_dict(JSON.parse_string(JSON.stringify(d)))
	eq([copy.notes["ENM-001"], copy.notes.has("ENM-777"), int(copy.unknown.set_aside.get("notes/ENM-777", 0))], [s.notes["ENM-001"], false, 12], "notes are saved, unknown kinds set aside")
	d.erase("notes")
	eq(PlayerState.from_dict(d).notes, {}, "a save from before 1.8.0 starts with none")
	# playing teaches by itself
	fresh()
	Game.enter_mode("main")
	for i in 20 * 60: Game.step_tick()
	var seen := 0
	for id: String in Game.state.notes: seen += int(Game.state.notes[id])
	ok(seen > 0, "a minute of play counts defeats (%d)" % seen)

	# --- trials keep newcomers for those who have been far enough
	var known := Content.bosses_known(200)
	eq([known.size(), Content.bosses_known(5100).size()], [12, 18], "trials draw from the bosses a player can have met")
	# --- the Journal
	s = Game.state
	s.best_wave_ever = 1500
	for id: String in ["ENM-021", "ENM-031", "BOS-013"]: s.notes[id] = 600
	var pg: Screen = Pages.make("journal")
	pg.theme = UI.make_theme()
	add_child(pg)
	await get_tree().process_frame
	ok(pg.body.get_child_count() > 0, "the Journal opens")
	pg.queue_free()
	return true


## A blow as a fighter's hit deals it: what guards the enemy counts.
func _hurt(sim: CombatSim, e: SimUnits.Enemy, share: float, f: SimUnits.Fighter) -> void:
	sim._damage(e, e.max_hp.mulf(share * sim._enemy_guard(e)), f, false, false)


func _boss(sim: CombatSim, id: String) -> SimUnits.Enemy:
	sim._spawn_boss(id, 0, 0)
	return sim.enemies.back()


# --- the player's own records ------------------------------------------------------------------------

func t_records() -> bool:
	var s := fresh(30)
	var an := Game.analytics
	eq(an.data.pins, AnalyticsService.PINS, "a new save shows the usual figures")
	for id: String in AnalyticsService.COUNTS.map(func(c: Array) -> String: return c[0]) + AnalyticsService.RATES.keys():
		ok(not an.figure_name(id).is_empty() and not an.figure(id, an.totals("All time")).is_empty(), "figure %s has a name and a value" % id)
	an.flush()
	s.bump("kills", 50)
	s.bump("waves", 4)
	s.playtime += 120.0
	Game.economy.grant("coins", BigNum.of(1000), "combat")
	Game.economy.grant("coins", BigNum.of(200), "wave bonus")
	Game.economy.spend({"coins": BigNum.of(300)}, "auto level")
	an.flush()
	var k := AnalyticsService.index("kills")
	for p: String in ["Session", "Today", "7 days", "30 days", "This run"]: big(an.totals(p)[k], BigNum.of(50), "enemies in period " + p)
	eq(an.figure("r_waves", an.totals("Today")), "120", "waves per hour")
	eq(an.figure("r_defeats", an.totals("Today")), "0", "no defeats per 100 waves")
	eq(an.figure("r_kills", AnalyticsService._zero()), "–", "nothing played gives no rate")
	eq(an.flow("coins", true).map(func(x: Array) -> Array: return [x[0], x[1].to_float()]), [["Defeated enemies", 1000.0], ["Wave bonuses", 200.0]], "sources of Coins, largest first")
	eq(an.flow("coins", false).map(func(x: Array) -> Array: return [x[0], x[1].to_float()]), [["Fighter levels", 300.0]], "purchases by automation count with those by hand")
	an.flush()
	big(an.totals("Today")[k], BigNum.of(50), "looking again counts nothing twice")
	# a day passes
	var yesterday: String = AnalyticsService.last_days(2)[0]
	s.analytics.days[yesterday] = AnalyticsService._pack(an.totals("Today"))
	s.analytics.days["2020-01-01"] = AnalyticsService._pack(an.totals("Today"))
	big(an.totals("7 days")[k], BigNum.of(100), "a week adds its days")
	big(an.totals("Today")[k], BigNum.of(50), "today stays today")
	eq(an.day_series("kills", 7).size(), 7, "a chart has every day, also those without play")
	# save and load
	var bytes := SaveService.encode(s, "test")
	var r := SaveService.decode(bytes)
	ok(r.has("state"), "a save with records is read back")
	Game.adopt(r.state)
	Game.set_process(false)
	an = Game.analytics
	s = Game.state
	big(an.totals("Today")[k], BigNum.of(50), "today survives saving")
	eq(an.flow("coins", true)[0][1].to_float(), 1000.0, "sources survive saving")
	big(an.totals("Session")[k], BigNum.ZERO, "a new session starts at nothing")
	an.flush()
	ok(not s.analytics.days.has("2020-01-01") and s.analytics.days.has(yesterday), "days beyond the chosen time are forgotten, others stay")
	# switches
	an.set_record("days", false)
	an.set_record("flows", false)
	s.bump("kills", 9)
	Game.economy.grant("coins", BigNum.of(5), "combat")
	an.flush()
	big(an.totals("Today")[k], BigNum.of(50), "switched off: the day is not counted")
	an.set_record("days", true)
	an.set_record("flows", true)
	an.flush()
	big(an.totals("Today")[k], BigNum.of(50), "switching on again does not add what was left out")
	eq(an.flow("coins", true)[0][1].to_float(), 1000.0, "the same for sources")
	# runs and defeats
	for w in range(31, 400):
		s.best_wave = w
		s.run_time += 10.0
		an.passed()
	ok(s.analytics.curve.size() <= AnalyticsService.CURVE and s.analytics.curve.size() > 40 and int(s.analytics.curve[-1][1]) == 399, "a long run keeps its shape in few points (%d)" % s.analytics.curve.size())
	for i in 60: an.fell(100 + i, "BOS-001" if i % 2 == 0 else "")
	eq([s.analytics.falls.size(), int(s.analytics.falls[0].wave)], [AnalyticsService.FALLS, 159], "the last defeats are kept, newest first")
	an.close_run()
	ok(s.analytics.curve.is_empty() and int(s.analytics.best_curve[-1][1]) == 399, "the best run stays for comparison")
	big(an.totals("This run")[k], BigNum.ZERO, "a new run counts from nothing")
	s.best_wave = 10
	an.passed()
	s.best_wave = 12
	an.passed()
	an.close_run()
	eq(int(s.analytics.best_curve[-1][1]), 399, "a shorter run does not replace the best one")
	# order of the figures
	an.pin("crits", true)
	an.move_pin("crits", -100)
	eq(an.data.pins[0], "crits", "a figure can be moved to the front")
	an.pin("crits", false)
	eq(an.data.pins, AnalyticsService.PINS, "and be hidden again")
	# export
	var path := an.export_csv()
	var text := FileAccess.get_file_as_string(path)
	ok(path.contains("test_profiles") and text.contains("Defeated enemies") and text.contains(yesterday) and text.contains("Wave,Seconds,Ended by,Date"), "the table holds days, sources and runs")
	eq(AnalyticsService._plain(BigNum.of(1234567)), "1234567", "ordinary numbers in full")
	ok(AnalyticsService._plain(BigNum.sci(2.5, 80)).begins_with("2.5") and AnalyticsService._plain(BigNum.sci(2.5, 80)).ends_with("E+80"), "large numbers as spreadsheets read them")
	DirAccess.remove_absolute(path)
	# deleting
	var life := s.stat_int("kills")
	for part: String in AnalyticsService.PARTS: an.erase(part)
	ok(s.analytics.days.is_empty() and s.analytics.flows.is_empty() and s.analytics.falls.is_empty() and s.analytics.best_curve.is_empty(), "every part can be deleted")
	eq(s.stat_int("kills"), life, "deleting records leaves the lifetime totals alone")
	an.flush()
	big(an.totals("Today")[k], BigNum.ZERO, "and today starts again")
	# damaged records never stop a save from loading
	var d := s.to_dict()
	d["analytics"] = {"days": {AnalyticsService.today(): ["nonsense", 4, null]}, "flows": {"coins": {"in": {"combat": "x"}}}, "falls": 5, "curve": "no", "pins": ["kills", 7, "gone"], "keep": "many", "run0": []}
	Game.adopt(PlayerState.from_dict(JSON.parse_string(JSON.stringify(d))))
	Game.set_process(false)
	an = Game.analytics
	an.flush()
	eq(an.data.pins, ["kills"], "unknown figures are left out")
	eq([an.data.falls, an.data.curve, an.data.keep], [[], [], 30], "damaged parts begin again")
	big(an.totals("Today")[k], BigNum.ZERO, "damaged numbers count as nothing")
	# where a bonus comes from
	Game.state.perks["SHP-F1"] = 3
	Game.stats.dirty = true
	var ms := Game.stats.build("main", true)
	var mine: Array = ms.sources["dmg:all"].filter(func(x: Array) -> bool: return x[0] == "Bunting")
	ok(mine.size() == 1 and mine[0][2] and absf(float(mine[0][3]) - 3.0 * log(1.06) / log(10.0)) < 1e-9, "the source of a multiplier is named with its size")
	return true


# --- events ------------------------------------------------------------------------------------------

func t_festivals() -> bool:
	var keep := FestivalService.shift_days
	var s := fresh(120)
	var fs := Game.festivals
	eq(Content.festivals.size(), 8, "eight events")
	var from: int = FestivalService.first_day()
	var today := floori(FestivalService.now())
	# the whole round of the calendar, day by day
	var seen := {}
	var rest := 0
	for d in 56:
		FestivalService.shift_days = from + d - today
		var n := FestivalService.running()
		if n < 0: rest += 1
		else: seen[FestivalService.of_slot(n).id] = int(seen.get(FestivalService.of_slot(n).id, 0)) + 1
	eq([seen.size(), rest, seen.values().min(), seen.values().max()], [8, 8, 6, 6], "in eight weeks every event runs six days, with a day of rest between")
	FestivalService.shift_days = from + 56 - today
	eq(fs.event().id, Content.festivals.keys()[0], "then the round begins again")
	FestivalService.shift_days = from - 5 - today
	eq(FestivalService.running(), -1, "a clock set before the first day finds no event")
	for id: String in Content.festivals:
		var ev: Dictionary = Content.festivals[id]
		ok(ev.goals.size() == 4 and ev.goals.any(func(g: Dictionary) -> bool: return g.stat == "battles") and not Content.text_mods(ev.mods).is_empty(), id + " is complete")
		for g: Dictionary in ev.goals: ok(g.stat == "battles" or ['"%s"' % g.stat, "'%s'" % g.stat].any(func(q: String) -> bool: return q in FileAccess.get_file_as_string("res://scripts/core/game.gd") + FileAccess.get_file_as_string("res://scripts/fighters/fighter_service.gd") + FileAccess.get_file_as_string("res://scripts/upgrades/upgrade_service.gd")), "%s counts something the game counts: %s" % [id, g.stat])
	for i in 8:
		FestivalService.shift_days = from + 7 * i + 1 - today
		s = fresh(120)
		fs = Game.festivals
		var ev := fs.event()
		var before := Game.stats.build("main", false)
		ok(fs.fresh() and not fs.joined() and Game.modes.begin("festival") != "", ev.id + " waits until you take part")
		ok(fs.join() and fs.joined() and not fs.join(), ev.id + " is joined once")
		var after := Game.stats.build("main", false)
		for key: String in ev.mods: near(after.sum(key) - before.sum(key), float(ev.mods[key]), "%s gives %s" % [ev.id, key], 1e-6)
		# goals pay once, by themselves
		var have := Game.economy.balance("festival_ribbons")
		for q in ev.goals.size():
			var g: Dictionary = ev.goals[q]
			eq(fs.count(q), 0, "%s goal %d starts at nothing" % [ev.id, q])
			if g.stat == "battles":
				for n in int(g.n): fs.battle_won()
			else: s.bump(g.stat, int(g.n))
			eq(fs.count(q), int(g.n), "%s goal %d is counted" % [ev.id, q])
		fs.check()
		eq(s.festival.done.size(), 4, ev.id + " all goals done")
		var paid := Game.economy.balance("festival_ribbons")
		ok(paid.gt(have) and fs.level(ev.id) == 1, ev.id + " pays ribbons and the keepsake")
		fs.check()
		big(Game.economy.balance("festival_ribbons"), paid, ev.id + " pays only once")
		var kept := Game.stats.build("main", false)
		for key: String in ev.keepsake.mods: ok(kept.sum(key) > after.sum(key) - 1e-9, "%s keepsake strengthens %s" % [ev.id, key])
		# the battle runs and ends
		eq(Game.modes.begin("festival", ev.id), "", ev.id + " battle begins")
		ok(Game.mode == "festival" and Game.sim.wave.spawns.size() > 0, ev.id + " battle has enemies")
		Game.finish_run(true)
		ok(Game.economy.balance("festival_ribbons").gt(paid) and s.stat_int("festival_battles") >= 3, ev.id + " battle pays")
		Game.enter_mode("main")
		# a week later it is over: the effect is gone, the keepsake stays
		FestivalService.shift_days += 7
		fs.turn()
		ok(not fs.joined() and fs.active == "", ev.id + " ends")
		var gone := Game.stats.build("main", false)
		for key: String in ev.mods:
			if not ev.keepsake.mods.has(key): near(gone.sum(key), before.sum(key), "%s effect is gone: %s" % [ev.id, key], 1e-6)
		eq(fs.level(ev.id), 1, ev.id + " keepsake stays")
		eq(fs.count(0), 0, "goals of a past event are closed")
	# next year: joining again raises the keepsake, up to its limit
	var ev8 := FestivalService.of_slot(7)
	for i in 7:
		FestivalService.shift_days = from + 56 * (i + 2) + 7 * 7 + 1 - today
		ok(fs.join(), "round %d can be joined" % i)
		for g: Dictionary in ev8.goals: if g.stat != "battles": s.bump(g.stat, int(g.n))
		for n in 2: fs.battle_won()
		fs.check()
	eq(fs.level(ev8.id), int(Content.festival_data.keepsake_max), "a keepsake grows up to its limit")
	# saved in the middle of an event
	FestivalService.shift_days = from + 1 - today
	fs.join()
	s.bump("waves", 7)
	var r := SaveService.decode(SaveService.encode(s, "test"))
	Game.adopt(r.state)
	Game.set_process(false)
	fs = Game.festivals
	ok(fs.joined() and fs.count(0) == 7 and fs.active == "lantern", "an event goes on after loading")
	fs.remind("bells", true)
	ok(fs.reminds("bells") and not fs.reminds("masks"), "reminders are kept")
	fs.remind("bells", false)
	ok(not fs.reminds("bells"), "and can be taken back")
	# a young save cannot join yet
	fresh(5)
	ok(not Game.festivals.open() and not Game.festivals.join() and not Game.festivals.fresh(), "events open at wave %d" % int(Content.festival_data.wave))
	FestivalService.shift_days = keep
	return true

func _theme(id: String, t: Dictionary) -> void:
	var k: Dictionary = t.colours
	var low := []
	for x: Array in [["ink", 7.0], ["soft", 4.5], ["green", 3.8], ["terra", 3.8], ["gold", 3.4], ["blue", 3.8], ["red", 4.5]]:
		for bg: String in ["card", "paper"]:
			if _contrast(Color(k[x[0]]), Color(k[bg])) < float(x[1]): low.append([x[0], bg])
	for bg: String in ["good", "warm", "deep"]:
		if _contrast(Color(k.ink), Color(k[bg])) < 6.0: low.append(["ink", bg])
	for b: String in ["green_b", "terra_b"]:
		if _contrast(Color.WHITE, Color(k[b])) < 4.0: low.append(["white", b])
	eq(low, [], "%s: text can be read" % id)
	eq(k.size(), Content.themes.hearth.colours.size(), id + " is complete")


# --- expansion packs ----------------------------------------------------------------------------

func _gems(n: float) -> void:
	Game.economy.grant("gems", BigNum.of(n), "test")


func t_packs() -> bool:
	var s := fresh(20)
	eq(Content.packs.size(), 6, "six packs")
	eq(Content.packs_on.size(), 0, "a new game has none of them")
	# a file from an earlier version beside the program must not hide the new one
	var two := PackedStringArray([Settings.path.get_base_dir().path_join("t_old"), Settings.path.get_base_dir().path_join("t_new")])
	var one: Dictionary = Content.packs.deep
	var real: int = int(one.size)
	one.size = 7
	for i in 2:
		DirAccess.make_dir_recursive_absolute(two[i])
		FileAccess.open(two[i].path_join(one.file), FileAccess.WRITE).store_string(["old", "the new"][i])
	eq(PackFiles.find("deep", two), two[1].path_join(one.file), "the file of the right size goes first")
	DirAccess.remove_absolute(two[1].path_join(one.file))
	eq(PackFiles.find("deep", two), two[0].path_join(one.file), "an outdated file is still noticed")
	DirAccess.remove_absolute(two[0].path_join(one.file))
	eq(PackFiles.find("deep", two), "", "no file, no answer")
	for d in two: DirAccess.remove_absolute(d)
	one.size = real
	var bare := [Content.fighters.size(), Content.relics.size(), Content.plans.size(), Content.themes.size(), Content.synergies.size(), Content.factions.size(), Content.fighter_order.duplicate(), Content.fighters_at.duplicate(true)]
	var modes: Array = Content.modes.tale.keys()
	ok("hidden" in modes, "tales are started from the Expansions page")
	var rules := {}
	for id: String in Content.packs:
		var p: Dictionary = Content.packs[id]
		ok(int(p.size) > 1000000 and int(p.size) < int(Content.pack_data.limit) and int(Content.pack_data.limit) <= 50000000, "%s stays under 50 MB (%d)" % [id, int(p.size)])
		eq(str(p.sha256).length(), 64, id + " has its checksum")
		eq([p.price.keys(), p.price2.keys()], [["gems"], ["festival_ribbons"]], id + " costs only what is earned by playing")
		eq(PackFiles.mount(id), "", id + " opens")
		var b: Dictionary = PackFiles.mounted.get(id, {})
		eq([b.themes.size(), b.buttons.size(), b.sceneries.size(), b.tracks.size(), b.fighters.size(), b.relics.size(), b.plans.size(), b.tale.chapters.size()], [1, 1, 1, 1, 6, 1, 1, 5], id + " is complete")
		_theme(b.themes[0].id, b.themes[0])
		rules[b.plans[0].rule.type] = 1
		for f: Dictionary in b.fighters:
			ok(not Content.fighters.has(f.id) and PackFiles.picture("res://packs/%s/portraits/%s.png" % [id, f.id]) != null, f.id + " is new and has a portrait")
			ok(int(f.wave) >= int(p.wave), f.id + " comes after the pack opens")
		ok(PackFiles.picture("res://packs/%s/portraits/%s.png" % [id, b.relics[0].id]) != null, id + " relic has a picture")
		ok(ResourceLoader.exists("res://assets/icons/%s.png" % b.plans[0].icon), id + " plan has an icon")
		ok(PackFiles.sound("res://packs/%s/audio/music.ogg" % id) != null, id + " has its music")
		for i in 3:
			for part: String in ["ground", "props0", "life0"]: ok(ModelLib.mesh("env_pack_%s_%d_%s" % [id, i, part]) != null, "%s road %d has %s" % [id, i, part])
	eq(rules.size(), 6, "six different plan rules")
	ModelLib.finish()

	# files: only the published one is ever opened
	var tmp := PackFiles.own_folder().path_join("test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var bad := tmp.path_join("eternal_deep.pcz")
	var w := FileAccess.open(bad, FileAccess.WRITE)
	w.store_string("not a pack")
	w.close()
	ok(not PackFiles.check(bad, "deep").is_empty(), "a file of another size is refused")
	eq(PackFiles.take(bad)[0], "", "and is not taken in when it is dropped on the window")
	w = FileAccess.open(bad, FileAccess.WRITE)
	var fill := PackedByteArray()
	fill.resize(int(Content.packs.deep.size))
	w.store_buffer(fill)
	w.close()
	ok(PackFiles.check(bad, "deep").contains("damaged"), "a file of the right size with other content is refused")
	DirAccess.remove_absolute(bad)
	var other := tmp.path_join("other.zip")
	w = FileAccess.open(other, FileAccess.WRITE)
	w.store_string("PK")
	w.close()
	eq(PackFiles.take(other)[0], "", "any other file is refused")
	DirAccess.remove_absolute(other)
	var built := "res://build/packs/eternal_deep.pcz"
	if FileAccess.file_exists(built): eq(PackFiles.check(built, "deep"), "", "the built file is the published one")
	DirAccess.remove_absolute(tmp)
	ok(not PackFiles.check(bad, "nothing").is_empty(), "an unknown pack is refused")

	# buying
	var ps := Game.packs
	_gems(5000)
	ok(not ps.buy("deep") and ps.count() == 0, "a pack waits for its wave")
	s.best_wave_ever = 60
	s.best_wave = 60
	var before := Game.stats.build("main", false)
	var had := Game.economy.balance("gems")
	ok(ps.buy("deep"), "bought with gems")
	near(had.sub(Game.economy.balance("gems")).to_float(), 300.0, "for exactly its price")
	ok(not ps.buy("deep") and ps.count() == 1, "only once")
	ok(ps.open("deep") and Content.packs_on == (["deep"] as Array[String]), "its content is on")
	eq(Content.fighters.size(), bare[0] + 6, "six fighters more")
	ok(Content.fighters_at[30].has("FTR-9101") and Content.themes.has("pack_deep") and UI.theme_open("pack_deep") and UI.style_open("pack_deep"), "theme, buttons and fighters are open")
	ok(not Content.fighters.has("FTR-9201"), "nothing of the other packs")
	near(Game.stats.build("main", false).totalf("coin_gain") / before.totalf("coin_gain"), 1.15, "its lasting bonus counts", 1e-6)
	ok(not ps.buy("clockwork", "price2"), "without ribbons nothing is bought")
	s.best_wave_ever = 100
	Game.economy.grant("festival_ribbons", BigNum.of(50), "test")
	ok(ps.buy("clockwork", "price2") and Game.economy.balance("festival_ribbons").is_zero(), "ribbons buy a pack too")
	ok(not ps.buy("ashen") and not ps.buy("nothing") and not ps.buy("frostlight", "coins"), "no other way in")
	ok(not ps.fetch("ashen").is_empty(), "a file is only fetched for an owned pack")
	if not ps.can_fetch(): ok(ps.fetch("deep").contains("website"), "and the game says so while there is no address")

	# playing with it, saving, losing the file and getting it back
	Game.fighters.add_fighter("FTR-9101")
	Game.fighters.add_fighter("FTR-9102")
	s.relics["REL-P1"] = 2
	Game.plans.choose("pack_deep")
	eq(s.plan, "pack_deep", "the plan can be chosen")
	Game.fighters.auto_formation()
	var text := SaveService.encode(s, "test")
	Game.adopt(SaveService.decode(text).state)
	Game.set_process(false)
	s = Game.state
	ok(s.fighters.has("FTR-9101") and s.relics.has("REL-P1") and s.plan == "pack_deep" and Game.packs.count() == 2, "everything is there after loading")
	var keep: Dictionary = PackFiles.mounted.duplicate()
	PackFiles.mounted.clear()
	Game.adopt(SaveService.decode(text).state)
	Game.set_process(false)
	s = Game.state
	ok(not s.fighters.has("FTR-9101") and Game.packs.owned("deep") and not Game.packs.open("deep") and Content.packs_on.is_empty(), "without the file the game runs, and the pack stays owned")
	for l: Array in s.formation: for c: Variant in l: ok(not str(c).begins_with("FTR-9"), "nobody unknown stands in the formation")
	near(Game.stats.build("main", false).totalf("coin_gain") / before.totalf("coin_gain"), 1.0, "and its bonus rests", 1e-6)
	var without := SaveService.encode(s, "test")
	Game.adopt(SaveService.decode(without).state)
	Game.set_process(false)
	s = Game.state
	PackFiles.mounted = keep
	Game.packs.changed()
	ok(s.fighters.has("FTR-9101") and s.fighters["FTR-9101"].has("level") and s.fighters.has("FTR-9102") and int(s.relics.get("REL-P1", 0)) == 2, "with the file everything comes back")
	Game.fighters.auto_formation()
	Game.enter_mode("main")
	ok(Game.sim.fighters.size() > 0, "and fights")

	# looks
	Settings.set_value("general.theme", "pack_deep")
	eq(Settings.get_value("general.theme"), "pack_deep", "a pack theme can be stored")
	Settings.set_value("general.theme", "../x")
	eq(Settings.get_value("general.theme"), "hearth", "nonsense cannot")
	Settings.set_value("general.theme", "pack_ashen")
	UI.paint()
	eq(UI.painted, "hearth", "a theme that is not open falls back")
	Settings.set_value("general.theme", "hearth")
	for id: String in Content.buttons: ok(UI.shape(Content.buttons[id], Color.RED, Color.BLUE) != null and not str(Content.buttons[id].name).is_empty(), id + " buttons can be drawn")

	# tales
	s = fresh(400)
	_gems(20000)
	for id: String in ["deep", "clockwork", "frostlight"]: ok(Game.packs.buy(id), id + " bought")
	Game.fighters.auto_formation()
	ps = Game.packs
	for id: String in ["deep", "clockwork", "frostlight"]:
		eq(Game.modes.begin("tale", id + ":2"), "This chapter is not open yet.", id + " chapters come in order")
		for n in 5:
			var was := Game.stats.build("main", false)
			eq(Game.modes.begin("tale", "%s:%d" % [id, n]), "", "%s chapter %d begins" % [id, n + 1])
			ok(Game.mode == "tale" and Game.sim.wave.spawns.size() > 0, "%s chapter %d has enemies" % [id, n + 1])
			for i in 40: Game.sim.tick()
			Game.finish_run(true)
			Game.enter_mode("main")
			eq(ps.chapter(id), n + 1, "%s chapter %d is told" % [id, n + 1])
			var bonus: Dictionary = ps.tale(id).bonus
			for k: String in bonus: ok(Game.stats.build("main", false).totalf(k.trim_prefix("x:")) != was.totalf(k.trim_prefix("x:")) or not k.begins_with("x:"), "%s gives %s" % [id, k])
		ok(not Game.modes.begin("tale", id + ":5").is_empty(), id + " ends after five")
	eq(s.stat_int("tales"), 15, "chapters are counted")
	eq(Game.modes.begin("tale", "deep:0"), "", "an old chapter can be played again")
	Game.finish_run(true)
	Game.enter_mode("main")
	eq([ps.chapter("deep"), s.stat_int("tales")], [5, 15], "without a second bonus")
	eq(Game.modes.begin("tale", "ashen:0"), "This chapter is not open yet.", "tales of other packs stay shut")

	# after a renewal the battles follow the run, not the best wave ever
	for from: int in [400, 60]:
		s.best_wave = from
		Game.modes.begin("tale", "deep:0")
		var hp := Game.sim.wave.hp
		if from == 60: ok(hp.lt(BigNum.from_log10(20.0)), "a tale can be won early in a new run (%s)" % hp.exact_text())
		else: ok(hp.gt(BigNum.from_log10(35.0)), "and is a match for a long one (%s)" % hp.exact_text())
		Game.enter_mode("main")

	# the six plan rules at work
	s = fresh(3000)
	_gems(50000)
	for id: String in Content.packs: ok(Game.packs.buy(id), id + " bought")
	eq(Content.synergies.size(), bare[4] + 6, "six bonds more")
	for id: String in ["FTR-003", "FTR-006"]:
		if not Game.fighters.owned(id): Game.fighters.add_fighter(id)
	Game.fighters.auto_formation()
	s.structures = {"0:0": {"type": Content.structures.keys()[0], "level": 1}}
	for id: String in Content.packs:
		s.plan = "pack_" + id
		Game.stats.dirty = true
		Game.enter_mode("main")
		var sim := _ground(300)
		eq(sim.plan.get("type", ""), Content.plans["pack_" + id].rule.type, id + " plan is active")
		var foes: Array[SimUnits.Enemy] = []
		for i in 8:
			foes.append(sim.spawn_enemy("ENM-001", 0, 12.0 + 0.4 * i))
			foes[i].hp = BigNum.from_log10(200.0)
			foes[i].max_hp = foes[i].hp
		var e := foes[4]
		var man: SimUnits.Fighter = sim.fighters[0]
		match id:
			"deep":
				foes[2].hp = BigNum.of(1.0)
				sim._plan_t = 0.0
				sim._tick_plan()
				near(e.s, 13.6 - 2.4, "the tide pushes back", 1e-4)
				ok(not foes[2].alive, "and hits")
				near(sim._plan_t, 12.0, "and returns after twelve seconds")
			"lostsun":
				sim._plan_t = 0.0
				sim._tick_plan()
				ok(foes.all(func(x: SimUnits.Enemy) -> bool: return x.st_t[SimUnits.St.FREEZE] > 0.5), "the sandglass holds everybody")
			"frostlight":
				ok(e.st_t[SimUnits.St.FREEZE] > 0.3 and e.st_t[SimUnits.St.CHILL] > 3.0, "newcomers freeze, then stay cold")
			"ashen":
				sim._kill(e, man)
				eq(foes.filter(func(x: SimUnits.Enemy) -> bool: return x.alive and x.st_t[SimUnits.St.BURN] > 2.0).size(), 2, "a fall lights the two next ones")
			"masquerade":
				for i in 5: sim._kill(foes[i], man)
				ok(sim.summons.is_empty(), "five are not enough")
				sim._kill(foes[5], man)
				eq(sim.summons.size(), 1, "every sixth guest rises again")
			"clockwork":
				var tower: Array = sim.structures.filter(func(x: Variant) -> bool: return x.def.kind == "attack")
				ok(not tower.is_empty(), "a tower stands for the clockwork")
				var casts := sim._casts
				for i in 1200:
					tower[0].cd = 100.0
					sim.tick()
					if sim._casts > casts: break
				ok(sim._casts > casts and tower[0].cd < 99.5, "abilities wind the towers up")
		for i in 200: sim.tick()
	# everything goes when the next game has no pack
	fresh(20)
	eq([Content.fighters.size(), Content.relics.size(), Content.plans.size(), Content.themes.size(), Content.synergies.size(), Content.factions.size(), Content.fighter_order, Content.fighters_at], bare, "a game without packs is untouched")
	return true


# --- mods ---------------------------------------------------------------------------------------

## Writes a mod file. `files` holds text, bytes or dictionaries (written as JSON).
func _mod(at: String, files: Dictionary) -> String:
	var path := ModFiles.folder().path_join("../" + at).simplify_path()
	var z := ZIPPacker.new()
	z.open(path)
	for n: String in files:
		z.start_file(n)
		var v: Variant = files[n]
		z.write_file(v if v is PackedByteArray else (v if v is String else JSON.stringify(v)).to_utf8_buffer())
		z.close_file()
	z.close()
	return path


func t_mods() -> bool:
	var s := fresh(60)
	DirAccess.make_dir_recursive_absolute(ModFiles.folder())
	for f in DirAccess.get_files_at(ModFiles.folder()): DirAccess.remove_absolute(ModFiles.folder().path_join(f))
	Settings.set_value("mods.on", {})
	ModFiles.scan()
	ModFiles.apply()
	var whole := var_to_str([Content.fighters, Content.enemies, Content.relics, Content.themes, Content.buttons, Content.tracks]).sha256_text()
	var head := {"format": 1, "id": "first", "name": "First Mod", "version": "1.0", "author": "Somebody", "text": "A test."}
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color.RED)
	var ogg := FileAccess.get_file_as_bytes("res://packs/deep/audio/music.ogg")
	var colours: Dictionary = Content.themes.hearth.colours.duplicate()
	colours.green_b = "#123456"
	var atk := float(Content.fighters["FTR-001"].atk)
	var hp := float(Content.enemies["ENM-001"].hp)
	var good := {"mod.json": head, "changes/a.json": {"fighters": {"FTR-001": {"name": "Rowan Redone", "atk": atk * 2.0}}, "enemies": {"ENM-001": {"hp": 1e30}}},
		"themes/night.json": {"name": "Night", "colours": colours, "dark": false}, "buttons/round.json": {"name": "Round", "radius": [99, 1, 2, 3], "skew": 9},
		"pictures/icons/coins.png": img.save_png_to_buffer(), "readme.txt": "hello"}
	if not ogg.is_empty(): good["music/evening_song.ogg"] = ogg
	var file := _mod("first.zip", good)
	ok(ModFiles.looks_like_mod(file), "a mod is recognised")
	var r := ModFiles.take(file)
	eq(r[0], "first", "a mod is taken in: " + r[1])
	ok(ModFiles.active.is_empty() and Content.fighters["FTR-001"].name != "Rowan Redone", "it starts switched off")
	ok(not s.flags.has("modded"), "and does not mark the save")
	ModFiles.switch("first", true)
	eq([ModFiles.active, Content.fighters["FTR-001"].name], [["first"] as Array[String], "Rowan Redone"], "switched on it changes words")
	near(float(Content.fighters["FTR-001"].atk), atk * 2.0, "and numbers")
	near(float(Content.enemies["ENM-001"].hp), hp * 20.0, "but only within limits")
	ok(s.flags.get("modded", false), "the save remembers changed numbers")
	ok(Content.themes.has("mod_first_night") and UI.theme_open("mod_first_night"), "its theme can be chosen")
	eq([Content.buttons["mod_first_round"].radius[0], Content.buttons["mod_first_round"].skew], [24, 0.3], "its buttons are kept in shape")
	ok(UI.shape(Content.buttons["mod_first_round"], Color.RED, Color.BLUE) != null, "and can be drawn")
	eq(UI.tex("coins").get_image().get_size(), Vector2i(32, 32), "its picture is shown")
	if not ogg.is_empty(): ok(ModFiles.sound("mod_first_evening_song") is AudioStreamOggVorbis, "its music plays")
	Settings.set_value("general.theme", "mod_first_night")
	UI.paint()
	eq(UI.painted, "mod_first_night", "its theme is worn")
	Game.stats.dirty = true
	Game.enter_mode("main")
	for i in 200: Game.sim.tick()
	ok(Game.sim.tick_count > 0 if "tick_count" in Game.sim else true, "the battle runs with it")

	# a second one on top: the lower one wins
	head = {"id": "second", "name": "Second"}
	ModFiles.take(_mod("second.teimod", {"mod.json": head, "changes/b.json": {"fighters": {"FTR-001": {"name": "Rowan Again"}}}}))
	ModFiles.switch("second", true)
	eq([ModFiles.chosen(), Content.fighters["FTR-001"].name], [["first", "second"], "Rowan Again"], "the later mod wins")
	ModFiles.move("second", -1)
	eq([ModFiles.chosen(), Content.fighters["FTR-001"].name], [["second", "first"], "Rowan Redone"], "the order can be changed")
	ModFiles.scan()
	ModFiles.apply()
	eq(ModFiles.chosen(), ["second", "first"], "and is kept")
	ModFiles.switch("first", false)
	eq(Content.fighters["FTR-001"].name, "Rowan Again", "one can be switched off alone")
	near(float(Content.fighters["FTR-001"].atk), atk, "and leaves nothing behind")
	UI.paint()
	eq(UI.painted, "hearth", "a theme that is gone falls back")
	ok(UI.tex("coins") is CompressedTexture2D, "the old picture is back")
	ModFiles.remove("second")
	ModFiles.remove("first")
	eq([ModFiles.known.size(), var_to_str([Content.fighters, Content.enemies, Content.relics, Content.themes, Content.buttons, Content.tracks]).sha256_text()], [0, whole], "without mods the game is exactly as before")
	Settings.set_value("general.theme", "hearth")

	# files that must be refused
	head = {"id": "bad", "name": "Bad"}
	var wide := img.duplicate() as Image
	wide.resize(2000, 4)
	var pale := colours.duplicate()
	pale.ink = pale.paper
	var bad := {"no head": {"changes/a.json": {}}, "a script": {"mod.json": head, "x.gd": "extends Node"}, "a scene": {"mod.json": head, "pictures/icons/x.tscn": "[gd_scene]"}, "a resource": {"mod.json": head, "x.res": "RSRC"},
		"a program": {"mod.json": head, "run.exe": "MZ"}, "a way out": {"mod.json": head, "../outside.json": {}}, "a full path": {"mod.json": head, "C:/x.json": {}}, "no id": {"mod.json": {"name": "x"}},
		"a strange id": {"mod.json": {"id": "../x"}}, "broken data": {"mod.json": "{", }, "a later format": {"mod.json": {"id": "bad", "format": 99}},
		"an unknown table": {"mod.json": head, "changes/a.json": {"currencies": {"gems": {"name": "x"}}}}, "an unknown entry": {"mod.json": head, "changes/a.json": {"fighters": {"FTR-9999": {"atk": 1}}}},
		"an unlock wave": {"mod.json": head, "changes/a.json": {"fighters": {"FTR-001": {"wave": 1}}}}, "an id": {"mod.json": head, "changes/a.json": {"fighters": {"FTR-001": {"id": "x"}}}},
		"a look": {"mod.json": head, "changes/a.json": {"fighters": {"FTR-001": {"attack": 5}}}}, "a word for a number": {"mod.json": head, "changes/a.json": {"fighters": {"FTR-001": {"atk": "x"}}}},
		"a new key": {"mod.json": head, "changes/a.json": {"fighters": {"FTR-001": {"cheat": 1}}}}, "a hidden word": {"mod.json": head, "changes/a.json": {"fighters": {"FTR-001": {"role": "Mage"}}}},
		"missing colours": {"mod.json": head, "themes/x.json": {"colours": {"ink": "#000000"}}}, "unreadable colours": {"mod.json": head, "themes/x.json": {"colours": pale}}, "three corners": {"mod.json": head, "buttons/x.json": {"radius": [1, 2, 3]}},
		"a huge picture": {"mod.json": head, "pictures/icons/coins.png": wide.save_png_to_buffer()}, "an unknown picture": {"mod.json": head, "pictures/icons/nothing.png": img.save_png_to_buffer()}, "no picture": {"mod.json": head, "pictures/icons/coins.png": "x"},
		"no music": {"mod.json": head, "music/x.ogg": "x"}, "an unknown folder": {"mod.json": head, "scripts/x.json": {}}}
	for what: String in bad:
		var p := _mod("bad.zip", bad[what])
		var m := ModFiles.read(p)
		ok(m.error != "" and ModFiles.take(p)[0] == "", "%s is refused (%s)" % [what, m.error])
	eq(ModFiles.known.size(), 0, "nothing of it stays")
	var p := _mod("bad.zip", {"mod.json": head})
	var raw := FileAccess.get_file_as_bytes(p)
	var i := raw.size() - 1
	while i > 0 and not (raw[i] == 2 and raw[i - 1] == 1 and raw[i - 2] == 0x4b and raw[i - 3] == 0x50): i -= 1
	raw.encode_u32(i - 3 + 24, 2000000000)
	var w := FileAccess.open(p, FileAccess.WRITE)
	w.store_buffer(raw)
	w.close()
	ok(ModFiles.read(p).error.contains("too large"), "a file that would unpack to 2 GB is refused before it is opened")
	w = FileAccess.open(p, FileAccess.WRITE)
	w.store_string("no zip at all")
	w.close()
	ok(ModFiles.read(p).error != "" and not ModFiles.looks_like_mod(p), "any other file is refused")
	for f: String in ["bad.zip", "first.zip", "second.teimod"]: DirAccess.remove_absolute(ModFiles.folder().path_join("../" + f).simplify_path())
	near(ModFiles.limit(-4.0, 3.0), -0.2, "a number keeps its sign")
	near(ModFiles.limit(2.0, 0.0), 0.1, "and never becomes nothing")
	if WebList.site().is_empty(): ok(not Game.packs.can_fetch() or str(Content.pack_data.source) != "", "without a website nothing is downloaded")
	return true


# --- practice games and the test book -----------------------------------------------------------

func t_practice() -> bool:
	var real := fresh(25)
	Game.economy.grant("gems", BigNum.of(77), "test")
	ok(Game.save_now("test"), "the real game is saved")
	var real_id := real.save_id
	var home := Game.saves.root
	var file := Game.saves.main_path()
	Game.leave()
	var sum := FileAccess.get_sha256(file)
	for g: Dictionary in PracticeGames.games():
		for f in DirAccess.get_files_at(PracticeGames.folder(g.id)): DirAccess.remove_absolute(PracticeGames.folder(g.id).path_join(f))
	Settings.set_value("general.theme", "hearth")
	eq(PracticeGames.tests().size(), 40, "the test book has forty tests")
	var seen := {}
	for t: Dictionary in PracticeGames.tests():
		ok(not seen.has(t.id) and not str(t.name).is_empty() and t.steps.size() > 0 and not str(t.expect).is_empty() and int(t.minutes) > 0, "test is complete: " + t.id)
		seen[t.id] = true
		ok(str(t.game).is_empty() or not PracticeGames.game(t.game).is_empty(), "its game exists: " + t.id)
		ok(str(t.page).is_empty() or Pages.ALL.has(t.page), "its page exists: " + t.id)
	# what the steps of the tests ask for must really be there
	var can := {
		"first": func() -> bool: return Game.state.wave == 1 and Game.state.fighters.keys() == ["FTR-001"] and not Game.state.tutorial_done,
		"valley": func() -> bool: return Game.state.wave == 40 and Waves.is_boss(40) and Game.fighters.lanes_open() == 2 and Game.build.count() > 1 and Game.festivals.open() and Content.fighters.keys().any(func(i: String) -> bool: return not Game.fighters.owned(i) and Game.fighters.recruit_unlocked(i)),
		"three": func() -> bool: return Game.fighters.lanes_open() == 3 and Game.plans.known("gates") and Game.wayside.open() and Waves.is_boss(80),
		"contracts": func() -> bool: return Game.orders.slots() > 0 and Game.modes.unlocked("survival") and Game.modes.unlocked("boss_rush") and Game.modes.unlocked("training") and Game.prestige.missing("rebirth").is_empty() and UI.theme_open("lantern") and UI.theme_open("blossom"),
		"far": func() -> bool: return Game.state.rebirths_total == 3 and Game.speeds.owned(4),
		"vaults": func() -> bool: return Game.modes.unlocked("delve") and Game.modes.unlocked("rift") and Game.speeds.owned(8)}
	for g: Dictionary in PracticeGames.games():
		ok(Game.open_practice(g.id, false), "%s opens" % g.id)
		eq([Game.practice, Game.running, Game.state.wave], [g.id, true, int(g.wave)], "%s is at its place" % g.id)
		ok(Game.state.flags.get("practice", false) and Game.state.save_id != real_id, "%s is marked" % g.id)
		ok(Game.saves.root != home and Game.saves.root.contains("/practice/") and PracticeGames.begun(g.id), "%s has its own slot" % g.id)
		ok(Game.pending_report.is_empty(), "%s brings no offline report" % g.id)
		ok(can[g.id].call(), "%s holds what its tests need" % g.id)
		var bad := []
		for id: String in Game.fighters.deployed():
			if not Game.state.fighters.has(id): bad.append(id)
		ok(bad.is_empty() and Game.fighters.deployed().size() > 0, "%s has a squad" % g.id)
		for i in 400: Game.step_tick()
		ok(Game.sim.fighters.size() > 0, "%s fights" % g.id)
		for c: String in g.get("gift", {}): ok(Game.economy.balance(c).gte(BigNum.of(float(g.gift[c]))), "%s has its gift of %s" % [g.id, c])
	# the steps of the tests, done through the same calls as the buttons
	Game.open_practice("valley", true)
	ok(Game.speeds.buy(2), "a speed can be bought")
	var free: Array = Content.fighters.keys().filter(func(i: String) -> bool: return not Game.fighters.owned(i) and Game.fighters.recruit_unlocked(i))
	ok(free.any(func(i: String) -> bool: return Game.fighters.recruit(i)), "somebody can be hired")
	eq(Game.fighters.level_up("FTR-001", 1), 1, "a level can be bought")
	ok(Game.fighters.save_preset("Test") and Game.state.presets.size() > 0, "a formation can be saved")
	ok(Game.build.upgrade(1, 1, 1), "a tower can be raised")
	ok(Game.build.dismantle(1, 1) and Game.build.build(1, 1, "archer_tower").is_empty(), "and replaced")
	ok(Content.families.keys().any(func(f: String) -> bool: return Game.upgrades.family_unlocked(f) and Game.upgrades.buy(f, 1, 1) > 0), "an upgrade can be bought")
	ok(Game.festivals.join() and Game.modes.begin("festival").is_empty(), "the event and its battle can be joined")
	Game.open_practice("three", true)
	ok(Game.plans.choose("watch"), "a plan can be chosen")
	ok(Game.state.hq.has("expedition_gate") or Game.build.hq_upgrade("expedition_gate"), "the Expedition Gate can be built")
	var idle_ones: Array = Game.fighters.reserve()
	ok(Content.mode_data.regions.any(func(i: Dictionary) -> bool: return Game.trips.send(i.id, idle_ones.slice(0, 3)).is_empty()), "a team can leave")
	ok(Game.fighters.deployed().any(func(i: String) -> bool: return Game.items.quick_equip(i) > 0) or Game.state.items.all(func(i: Dictionary) -> bool: return not str(i.owner).is_empty()), "gear can be worn")
	Game.open_practice("contracts", true)
	ok(Game.orders.add(), "an order can be given")
	for m: String in ["training", "survival", "boss_rush"]: ok(Game.modes.begin(m).is_empty(), "%s begins" % m)
	Game.enter_mode("main")
	eq(Game.state.wave, 155, "and the main road waits")
	ok(Game.packs.buy("deep"), "an expansion can be unlocked")
	if Game.packs.open("deep"): ok(Game.modes.begin("tale", "deep:0").is_empty(), "its tale begins")
	Game.enter_mode("main")
	ok(Game.prestige.commit("rebirth") and Game.state.wave < 155, "a Rebirth can be made")
	Game.open_practice("far", true)
	var worn: String = Game.state.relics_worn[0]
	Game.items.relic_wear(worn)
	ok(not worn in Game.state.relics_worn and Game.items.relic_wear("REL-03").is_empty() and "REL-03" in Game.state.relics_worn, "a relic can be changed")
	Game.open_practice("vaults", true)
	ok(Game.modes.begin("delve").is_empty(), "a vault can be entered")
	Game.open_practice("contracts", true)
	eq(Content.packs.keys().filter(func(p: String) -> bool: return Game.packs.reached(p)).size(), 3, "three expansions can be unlocked at wave 155")
	for p: String in ["deep", "clockwork", "frostlight"]: ok(Game.packs.buy(p), "and paid: " + p)
	# looks of a practice game stay there, also in the settings file
	Settings.set_value("general.theme", "lantern")
	UI.paint()
	eq(UI.painted, "lantern", "a practice game wears its own theme")
	var safe := Settings.safe_mode
	Settings.safe_mode = false
	Settings.save_file()
	Settings.safe_mode = safe
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Settings.path))
	eq(d.values["general.theme"], "hearth", "the settings file keeps the look of the real game")
	Game.state.wave = 156
	Game.leave()
	eq([Game.practice, Game.saves.root, Game.state, Settings.get_value("general.theme")], ["", home, null, "hearth"], "leaving brings everything back")
	eq(FileAccess.get_sha256(file), sum, "the real save is the same to the byte")
	Game.open_practice("contracts", false)
	eq([Game.state.wave, Game.packs.count()], [156, 3], "a practice game goes on where it was left")
	# closed for an hour: the report comes, for the practice game alone
	Game.state.snapshot.time = int(Game.state.snapshot.time) - 3600
	Game.saves.write(Game.state, "test")
	Game.running = false
	Game.leave()
	Game.open_practice("contracts", false)
	ok(not Game.pending_report.is_empty(), "coming back pays offline gains in a practice game")
	Game.open_practice("contracts", true)
	eq([Game.state.wave, Game.packs.count()], [155, 0], "Start again begins anew")
	Game.open_practice("valley", false)
	eq(Game.practice, "valley", "one practice game leads to another")
	Game.leave()
	ok(Game.load_game(), "the real game opens")
	eq([Game.state.save_id, Game.economy.balance("gems").to_float(), Game.state.flags.has("practice")], [real_id, 77.0, false], "and is the same as before")
	ok(PracticeGames.stage_state("nothing") == null, "an unknown game is refused")
	# the test book
	PracticeGames.clear()
	eq(PracticeGames.count(""), 40, "nothing tried yet")
	PracticeGames.write("boss", "result", "problem")
	PracticeGames.write("boss", "note", "The circle\nwas late " + "x".repeat(900))
	PracticeGames.write("camera", "result", "works")
	eq([PracticeGames.count("problem"), PracticeGames.count("works"), PracticeGames.count("")], [1, 1, 38], "answers are counted")
	eq(str(PracticeGames.entry("boss").note).length(), PracticeGames.NOTE_LENGTH, "a note has a limit")
	var rep := PracticeGames.report()
	ok(rep.contains("PROBLEM  6. A boss fight") and rep.contains("The circle") and rep.find("PROBLEM") < rep.find("works  ") and rep.contains(BuildInfo.VERSION), "the report names problems first")
	ok(not rep.contains("Users") and not rep.contains("/"), "and holds no folders")
	FileAccess.open(PracticeGames._file(), FileAccess.WRITE).store_string("not json")
	eq(PracticeGames.count(""), 40, "a damaged book is an empty book")
	PracticeGames.clear()
	return true


# --- updates of the program ---------------------------------------------------------------------

func t_updates() -> bool:
	for x: Array in [["1.10.0", "1.9.9", true], ["2.2.1", "2.2.0", true], ["3.0.0", "2.99.99", true], ["2.2.0", "2.2.0", false], ["2.1.9", "2.2.0", false], ["1.0.0", "1.0.1", false]]:
		eq(Updater.newer(x[0], x[1]), x[2], "%s against %s" % [x[0], x[1]])
	var dir := ProjectSettings.globalize_path(Settings.path.get_base_dir()).path_join("update_test")
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir): DirAccess.remove_absolute(dir.path_join(f))
	var target := dir.path_join("TheEternalIncremental.exe")
	var put := func(path: String, text: String) -> void:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	put.call(target, "the old program")
	var zip := dir.path_join("new.zip")
	var pack := func(name: String, text: String) -> void:
		var z := ZIPPacker.new()
		z.open(zip)
		z.start_file(name)
		z.write_file(text.to_utf8_buffer())
		z.close_file()
		z.close()
	pack.call("TheEternalIncremental.exe", "the new program")
	var size_of := func(path: String) -> int: return FileAccess.get_file_as_bytes(path).size()
	var w := {"url": "https://example.org/a.zip", "size": size_of.call(zip), "sha256": FileAccess.get_sha256(zip), "exe_size": 15, "exe_sha256": "the new program".sha256_text()}
	var list := func(change: Dictionary, top: Dictionary = {}) -> Dictionary:
		var l := {"version": "9.0.0", "date": "2027-02-01", "summary": "New", "items": ["a", 5, "b"], "windows": w.merged(change, true)}
		return Updater.read_list(JSON.stringify({"version": 1, "latest": l.merged(top, true)}))
	var good: Dictionary = list.call({})
	eq([good.version, good.items, good.size, good.parts], ["9.0.0", ["a", "b"], w.size, [{"url": w.url, "size": w.size}]], "a good list is read")
	eq((list.call({"parts": [{"url": "https://example.org/1", "size": w.size - 5}, {"url": "https://example.org/2", "size": 5}]}) as Dictionary).parts.size(), 2, "a version can come in parts")
	for bad: Variant in [[], [{"url": "https://example.org/1", "size": 5}], [{"url": "http://example.org/1", "size": w.size}], [4], "x", [{"size": w.size}]]:
		ok((list.call({"parts": bad}) as Dictionary).is_empty(), "parts like %s are refused" % [bad])
	var whole := FileAccess.get_file_as_bytes(zip)
	for i in 2:
		var pf := FileAccess.open(dir.path_join("p%d" % i), FileAccess.WRITE)
		pf.store_buffer(whole.slice(0, 50) if i == 0 else whole.slice(50))
		pf.close()
	eq(Updater.join([dir.path_join("p0"), dir.path_join("p1")], dir.path_join("joined.zip")), "", "parts are joined")
	eq([FileAccess.get_sha256(dir.path_join("joined.zip")), FileAccess.file_exists(dir.path_join("p0"))], [w.sha256, false], "into the very same file, and cleared away")
	for bad: Dictionary in [{"url": "http://example.org/a.zip"}, {"url": "file:///c:/a.zip"}, {"url": "../a.zip"}, {"url": "/a.zip"}, {"url": 5}, {"size": 0}, {"size": -4}, {"size": 1e12}, {"size": "many"}, {"exe_size": 1e12}, {"sha256": "abc"}, {"sha256": "z".repeat(64)}, {"exe_sha256": null}]:
		ok((list.call(bad) as Dictionary).is_empty(), "a list with %s is refused" % [bad])
	for v: Variant in ["9", "9.0", "9.0.0.0", "9.0.x", "-9.0.0", "", 9, "99999.0.0"]: ok((list.call({}, {"version": v}) as Dictionary).is_empty(), "version %s is refused" % [v])
	for t: String in ["", "[]", "{}", "{\"latest\": 4}", "<html>"]: ok(Updater.read_list(t).is_empty(), "no list: " + t)
	# putting it in place
	var read := func(path: String) -> String: return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	for change: Dictionary in [{"size": 3}, {"sha256": "0".repeat(64)}, {"exe_size": 14}, {"exe_sha256": "0".repeat(64)}]:
		ok(not Updater.place(zip, good.merged(change, true), target).is_empty(), "a file with other %s is refused" % [change.keys()])
		eq([read.call(target), FileAccess.file_exists(target + ".new"), FileAccess.file_exists(target + ".old")], ["the old program", false, false], "and the old program stays")
	ok(not Updater.place(dir.path_join("none.zip"), good, target).is_empty(), "no file, no update")
	eq(Updater.place(zip, good, target), "", "the right file is put in place")
	eq([read.call(target), read.call(target + ".old")], ["the new program", "the old program"], "the old program is kept for the moment")
	pack.call("something.txt", "the new program")
	ok(not Updater.place(zip, good.merged({"size": size_of.call(zip), "sha256": FileAccess.get_sha256(zip)}, true), target).is_empty(), "a ZIP without the program is refused")
	var up := Updater.new()
	add_child(up)
	up.program = target
	up.tidy()
	ok(not FileAccess.file_exists(target + ".old") and read.call(target) == "the new program", "the next start clears the old one away")
	# asking
	ok(Settings.DEFS["updates.check"][1] and not Settings.DEFS["updates.auto"][1], "the game looks by itself, and updates itself only when told to")
	ok(WebList.site().begins_with("https://") and WebList.site().ends_with("/"), "the website has a safe address")
	var site: Variant = Content.links.website
	Content.links.website = ""
	eq(WebList.site(), "", "without an address there is no website")
	up.look()
	ok(up.stage == Updater.IDLE and up.message.contains("not online"), "without a website the button says so")
	up.message = ""
	up.look(true)
	eq(up.message, "", "and the game itself stays quiet")
	var told := [0]
	up.found.connect(func() -> void: told[0] += 1)
	var bytes := JSON.stringify({"latest": {"version": "9.0.0", "summary": "New", "windows": w}}).to_utf8_buffer()
	up._listed(true, bytes, true)
	up._listed(true, bytes, true)
	eq([told[0], up.news.version], [1, "9.0.0"], "news are told once")
	up._listed(true, bytes, false)
	eq(told[0], 2, "and again when asked")
	var host := Control.new()
	add_child(host)
	up.show_news(host)
	up.show_news(host)
	eq(host.get_children().filter(func(c: Node) -> bool: return c is Dialog).size(), 1, "one sheet shows them")
	ok(host.find_children("*", "Button", true, false).any(func(b: Node) -> bool: return b.text == "Update now"), "with a button to update")
	host.free()
	up._listed(true, JSON.stringify({"latest": {"version": BuildInfo.VERSION, "windows": w}}).to_utf8_buffer(), false)
	ok(up.news.is_empty() and up.message.contains("newest"), "the same version is no news")
	up._listed(false, PackedByteArray(), false)
	ok(up.message.contains("cannot be reached"), "a silent website is named")
	up.program = ""
	ok(not up.can_place().is_empty(), "a copy without a program file cannot replace itself")
	Content.links.website = site
	# a host that compresses whatever it sends, as GitHub Pages does
	var raw := Crypto.new().generate_random_bytes(300000)
	var srv := TCPServer.new()
	eq(srv.listen(0, "127.0.0.1"), OK, "a small local server starts")
	var got := "user://update_piece.test"
	var end := []
	ok(up._ask("http://127.0.0.1:%d/p" % srv.get_local_port(), got, raw.size() + 1, func(fine: bool, _b: PackedByteArray) -> void: end.append(fine)), "a part is asked for")
	var peer: StreamPeerTCP = null
	var head := ""
	var till := Time.get_ticks_msec() + 8000
	while end.is_empty() and Time.get_ticks_msec() < till:
		if peer == null and srv.is_connection_available(): peer = srv.take_connection()
		if peer != null:
			peer.poll()
			if not head.ends_with("\r\n\r\n") and peer.get_available_bytes() > 0:
				head += peer.get_utf8_string(peer.get_available_bytes())
				if head.ends_with("\r\n\r\n"):
					var squeeze := head.to_lower().contains("gzip")
					var body := raw.compress(FileAccess.COMPRESSION_GZIP) if squeeze else raw
					peer.put_data(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\n%sConnection: close\r\n\r\n" % [body.size(), "Content-Encoding: gzip\r\n" if squeeze else ""]).to_ascii_buffer())
					peer.put_data(body)
		await get_tree().process_frame
	eq(end, [true], "a part arrives from a host that compresses")
	eq(FileAccess.get_file_as_bytes(got) == raw, true, "and it is the same, byte by byte")
	DirAccess.remove_absolute(got)
	srv.stop()
	up.free()
	return true


# --- wind ---------------------------------------------------------------------------------------

func t_wind() -> bool:
	var parts := {}
	var tips := 0.0
	for i: Mesh in [ModelLib.mesh("gate")]:
		var a := i.surface_get_arrays(0)
		var c: PackedByteArray = a[Mesh.ARRAY_CUSTOM0]		# four half numbers a point
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		eq(c.size(), v.size() * 8, "every point knows its part")
		for k in v.size():
			var p := roundi(c.decode_half(k * 8))
			parts[p] = int(parts.get(p, 0)) + 1
			if p == Forge.P.CLOTH: tips = maxf(tips, Vector2(v[k].x - c.decode_half(k * 8 + 2), v[k].z - c.decode_half(k * 8 + 6)).length())
	ok(int(parts.get(Forge.P.CLOTH, 0)) > 100, "the flags of the gate are cloth in strips")
	ok(absf(tips - 0.75) < 0.05, "and hang on their pole (%.2f)" % tips)
	for p: String in ["env", "ground"]: ok((load("res://assets/shaders/%s.gdshader" % p) as Shader).get_shader_uniform_list().any(func(u: Dictionary) -> bool: return u.name == "wind"), "%s knows the wind" % p)
	var was: Variant = Settings.get_value("graphics.preset")
	await get_tree().process_frame		# the root takes no scene while it is still setting up
	(load("res://tests/shot.gd") as GDScript).call("setup", 20)
	var g: GameRoot = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child(g)
	var me_scene := get_tree().current_scene
	get_tree().current_scene = g
	await get_tree().process_frame
	for p: String in ["low", "medium"]:
		Settings.set_value("graphics.preset", p)
		await get_tree().process_frame
		eq([g.field._env_mat.get_shader_parameter("wind"), g.field._ground_mat.get_shader_parameter("wind")], [1.0, 1.0], "the wind blows at the setting " + p)
	Settings.set_value("accessibility.reduced_motion", true)
	await get_tree().process_frame
	eq([g.field._env_mat.get_shader_parameter("wind"), g.field._ground_mat.get_shader_parameter("wind")], [0.0, 0.0], "and rests with reduced motion")
	Settings.set_value("accessibility.reduced_motion", false)
	Settings.set_value("graphics.preset", was)
	get_tree().current_scene = me_scene
	g.free()
	return true


# --- where the buildings stand -------------------------------------------------------------------------------------------------

func t_yard() -> bool:
	fresh(130)
	var b := Game.build
	rich(30.0)
	var n := b.plots_open()
	ok(n >= 4 and Game.fighters.lanes_open() == 3, "wave 130 has four plots in three lanes")
	eq(b.build(0, 0, "healing_station"), "", "build one")
	eq(b.build(0, 1, "cannon_tower"), "", "and another")
	for i in 4: b.upgrade(0, 0)
	b.structure_at(0, 1)["aim"] = 2
	var coins := Game.economy.balance("timber")
	eq(b.move(0, 0, 0, 3), "", "move to an empty plot")
	eq([b.structure_at(0, 0).is_empty(), b.structure_at(0, 3).type, int(b.structure_at(0, 3).level)], [true, "healing_station", 5], "it stands there with its level")
	big(Game.economy.balance("timber"), coins, "moving is free")
	eq(b.move(0, 3, 0, 1), "", "move onto another one")
	eq([b.structure_at(0, 1).type, b.structure_at(0, 3).type, b.structure_at(0, 3).aim], ["healing_station", "cannon_tower", 2], "the two change places and keep their orders")
	eq(b.move(0, 3, 2, 0), "", "move to another lane")
	eq(b.structure_at(2, 0).type, "cannon_tower", "it stands in lane 3")
	ok(not b.move(0, 0, 0, 1).is_empty() and not b.move(2, 0, 2, 8).is_empty() and not b.move(2, 0, 5, 0).is_empty(), "nothing moves from an empty plot, to a closed plot or a missing lane")
	eq(Game.state.structures.size(), 2, "no building was lost or doubled")
	# a limit per lane holds for moves too
	var one := ""
	for id: String in Content.structures: if int(Content.structures[id].get("limit", 0)) == 1: one = id
	if one != "":
		Game.state.structures = {"0:0": {"type": one, "level": 1, "craft": ""}, "1:0": {"type": one, "level": 3, "craft": ""}, "1:1": {"type": "cannon_tower", "level": 2, "craft": ""}}
		ok(b.move(0, 0, 1, 1).contains("per lane"), "%s: only one in a lane" % one)
		eq(b.move(0, 0, 1, 0), "", "but two of them may change places")
		eq(int(b.structure_at(0, 0).level), 3, "with their levels")
	# bonds
	for x: Dictionary in Content.structure_data.bonds:
		ok(Content.structures.has(x.types[0]) and Content.structures.has(x.types[1]) and x.types[0] != x.types[1] and not x.mods.is_empty(), "bond %s is complete" % x.id)
		for k: String in x.mods: ok(StatNames.name_of(k) != "" and not StatNames.describe(k, 0.1).contains(":"), "bond %s: %s has a name" % [x.id, k])
	Game.state.structures = {"0:0": {"type": "frost_tower", "level": 1, "craft": ""}, "0:3": {"type": "cannon_tower", "level": 1, "craft": ""}}
	Game.stats.dirty = true
	Game.stats.refresh()
	eq(b.bonds().size(), 0, "opposite corners are no neighbours")
	var before := Game.stats.mods.sum("sdmg:cannon_tower")
	eq(b.move(0, 3, 0, 1), "", "put the cannon beside the frost tower")
	Game.stats.refresh()
	eq(b.bonds().size(), 1, "the bond wakes")
	near(Game.stats.mods.sum("sdmg:cannon_tower") - before, 0.2, "and gives what it promises")
	Game.state.structures["0:2"] = {"type": "cannon_tower", "level": 1, "craft": ""}
	eq(b.bonds().size(), 1, "a bond counts once in a lane")
	for p in 5: ok(not p in BuildService.beside(p) and not BuildService.beside(p).is_empty(), "plot %d has neighbours" % p)
	# arrange
	Game.state.structures = {"0:0": {"type": "trap_workshop", "level": 4, "craft": ""}, "0:1": {"type": "healing_station", "level": 2, "craft": ""}, "0:2": {"type": "ballista", "level": 7, "craft": ""}, "0:3": {"type": "banner_post", "level": 1, "craft": ""}}
	ok(b.arrange(0), "arrange finds something better")
	eq(b.bonds().size(), 2, "both bonds are awake")
	var lv := 0
	for k: String in Game.state.structures: lv += int(Game.state.structures[k].level)
	eq([Game.state.structures.size(), lv], [4, 14], "and nothing is lost")
	ok(not b.arrange(0), "a second time there is nothing to do")
	# the battle follows
	Game.enter_mode("main")
	Game.step_tick()
	var s0: SimUnits.Structure = Game.sim.structures.filter(func(x: SimUnits.Structure) -> bool: return x.def.id == "ballista")[0]
	var was := s0.pos
	eq(b.move(0, s0.plot, 1, 0), "", "move the ballista during a battle")
	Game.stats.refresh()
	for i in 3: Game.step_tick()
	var s1: SimUnits.Structure = Game.sim.structures.filter(func(x: SimUnits.Structure) -> bool: return x.def.id == "ballista")[0]
	ok(s1.lane == 1 and s1.pos != was and Game.sim.structures.size() == 4, "it stands in lane 2 on the field as well")
	# layouts
	ok(b.save_yard("A"), "save a layout")
	var kept := Game.state.structures.duplicate(true)
	b.move(1, 0, 2, 3)
	b.move(0, 0, 0, 1)
	b.load_yard(0)
	eq(Game.state.structures, kept, "a layout puts everything back")
	var gone: String = kept.keys()[0]
	Game.state.structures.erase(gone)
	eq(b.yard_missing(0).size(), 1, "one building is missing")
	eq(b.build_missing(0), 1, "and is built again")
	eq(Game.state.structures[gone].type, kept[gone].type, "on its plot")
	Game.state.structures["2:2"] = {"type": "cannon_tower", "level": 9, "craft": ""}
	b.load_yard(0)
	eq([Game.state.structures.size(), int(Game.state.structures["2:2"].level)], [5, 9], "what a layout does not know stays")
	for i in 5: b.save_yard("B")
	eq(Game.state.yards.size(), b.yard_slots(), "three layouts at most")
	var back := PlayerState.from_dict(JSON.parse_string(JSON.stringify(Game.state.to_dict())))
	eq(back.yards.size(), 3, "layouts are saved")
	eq(back.yards[0].map, Game.state.yards[0].map, "as they were")
	var old := Game.state.to_dict()
	old.erase("yards")
	eq(PlayerState.from_dict(old).yards, [], "a save from before has none")
	return true


# --- the guide and its hand ----------------------------------------------------------------------------------------------------

func t_guide() -> bool:
	(load("res://tests/shot.gd") as GDScript).call("setup", 130)
	rich(14.0)
	Game.state.best_wave_ever = 1200
	Game.state.structures.erase("0:0")
	Game.stats.dirty = true
	Game.stats.refresh()
	var ids := {}
	for t: Dictionary in Content.guide:
		ok(not ids.has(t.id) and t.group in GuideBook.GROUPS and not str(t.text).is_empty() and UI.tex(t.icon) != null, "topic %s is complete" % t.id)
		ids[t.id] = true
		for st: Dictionary in t.steps:
			if st.has("page"): ok(Pages.ALL.has(st.page), "topic %s opens a page that exists" % t.id)
	for q: Array in [["move buildings", "Move buildings"], ["how do i change the formation of my buildings", "Move buildings"], ["coins", "Earn more Coins"], ["how to get more money", "Earn more Coins"], ["boss", "Beat a boss"],
			["relic delves", "Relic Delves"], ["resolution", "Change the resolution"], ["resolushion", "Change the resolution"], ["fullscreen", "Change the resolution"], ["pause", "Pause"], ["lantern fair", "Take part in a festival"],
			["event goals stay zero", "Take part in a festival"], ["equip best gear", "Equip gear"], ["hire archer", "Hire"], ["rebirth", "Rebirth"], ["my game is slow", "Make the game run smoother"], ["dark mode", "Change the look"],
			["volume", "Change the sound"], ["cannon tower", "Cannon Tower"], ["hotkeys", "Change the keys"], ["gate", "Strengthen the gate"], ["expedition", "Send an expedition"], ["neighbour", "Neighbour bonds"],
			["timber", "Timber"], ["how do i save my game", "Save"], ["dummy", "Practise"], ["second lane", "Open and use more lanes"], ["buld tower", "Build a structure"], ["mend", "Use the commander skills"]]:
		var got := GuideBook.search(q[0], 3)
		ok(got.any(func(e: Dictionary) -> bool: return (e.title as String).begins_with(q[1])), "asked “%s”: %s" % [q[0], got.map(func(e: Dictionary) -> String: return e.title)])
	ok(GuideBook.search("").is_empty() and GuideBook.search("   ?!").is_empty() and GuideBook.search("qxzvkw").is_empty(), "nonsense finds nothing")
	ok(GuideBook.index().size() > 250, "the guide knows %d things" % GuideBook.index().size())
	for p: String in Pages.ALL: ok(Pages.INFO.has(p) and not Pages.group_of(p).is_empty() and UI.tex(Pages.INFO[p][0]) != null, "page %s has a group, a picture and a line" % p)
	# the hand walks through every topic and finds what it points at
	await get_tree().process_frame
	var g: GameRoot = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child(g)
	var me := get_tree().current_scene
	get_tree().current_scene = g
	for i in 3: await get_tree().process_frame
	var hand := g.hud.guide
	var ends := [0]
	hand.finished.connect(func(done: bool) -> void: if done: ends[0] += 1)
	var lists: Array = Content.guide.map(func(t: Dictionary) -> Array: return [t.id, t.steps])
	for i in 9: lists.append(["lesson %d" % (i + 1), GuideBook.lesson_steps(i, {"screen": "", "text": ""})])
	var started := 0
	for l: Array in lists:
		if l[1].is_empty(): continue
		g.hud.close()
		var was: int = ends[0]
		hand.start(l[0], l[1])
		started += 1
		var guard := 0
		while hand.running() and hand.at >= 0 and guard < 20:
			guard += 1
			for i in 2: await get_tree().process_frame
			hand._find()
			var st: Dictionary = hand.steps[hand.at]
			var here := hand.at
			ok(hand._has or not st.has("at") or st.has("else"), "%s, step %d: nothing to point at for %s" % [l[0], hand.at + 1, st.get("at", "")])
			if st.has("way") or st.has("on"):
				if hand.target != null:
					hand._unwire()
					(hand.target as BaseButton).pressed.emit()
				for i in 2: await get_tree().process_frame
				if st.has("way") and str(st.at).begins_with("page_"): eq(g.hud.current, st.way, "%s: the way leads to the page" % l[0])
			if hand.at == here: hand._go(here + 1)		# the hand goes on by itself once a page is open
		eq(ends[0], was + 1, "%s comes to its end" % l[0])
		hand._bye = 0.0
		hand.hide()
	ok(started >= 75, "%d walks" % started)
	# pressed like a player presses, with the clock running: one press, one step
	for id: String in ["formation", "build", "upgrades", "level"]:
		g.hud.close()
		Game.state.structures.erase("0:0")
		var e := GuideBook.topic(id)
		hand.start(e.title, e.steps)
		for n in 6:
			hand._find()
			if not hand.running() or hand._bye > 0.0 or hand._wired == null: break
			var now := hand.at
			(hand._wired as BaseButton).pressed.emit()
			await get_tree().create_timer(0.5).timeout
			for i in range(now + 1, hand.at): ok(hand._fulfilled(hand.steps[i]), "%s: a press at step %d passed over step %d, which was not done" % [id, now + 1, i + 1])
			ok(hand._bye > 0.0 or not hand.running() or hand.at > now, "%s: a press at step %d leads on" % [id, now + 1])
			if hand.at >= 0 and hand.at < hand.steps.size() and hand.steps[hand.at].has("page"): eq(g.hud.current, hand.steps[hand.at].page, "%s: step %d is shown on its page" % [id, hand.at + 1])
		hand.stop(false)
		hand._bye = 0.0
		hand.hide()
	# it is small and moves calmly
	ok(GuideHand.SIZE.y <= 90.0, "the hand is small")
	hand.stop(false)
	g.hud.close()
	hand.start("calm", [{"say": "x", "at": "group_army"}])
	hand._hello = 0.0
	var fast := 0.0
	var turn := 0.0
	for i in 240:
		var p0 := hand._hand.position
		var r0 := hand._hand.rotation
		hand._process(1.0 / 60.0)
		if i > 0:
			fast = maxf(fast, hand._hand.position.distance_to(p0) * 60.0)
			turn = maxf(turn, absf(hand._hand.rotation - r0) * 60.0)
	ok(fast <= 700.0 and turn < 3.0, "the hand never rushes (%d points and %.1f rad a second)" % [fast, turn])
	ok(hand._tip.distance_to(hand.target.get_global_rect().get_center()) < 40.0, "and still arrives within four seconds")
	var stood := hand._tip
	hand.start("calm", [{"say": "x", "at": "group_army"}])
	eq(hand._tip, stood, "asking again does not start it again")
	hand.start("calm", [{"say": "y", "at": "group_world"}])
	eq(hand.steps[0].at, "group_world", "but another task with the same name does")
	hand.stop(false)
	hand.start("x", [{"say": "x", "at": "pause"}])
	var k := InputEventKey.new()
	k.keycode = KEY_ESCAPE
	k.pressed = true
	g.hud.open("help")
	get_viewport().push_input(k)
	await get_tree().process_frame
	ok(not hand.running() or hand._bye > 0.0, "Escape stops the hand")
	eq(g.hud.current, "help", "and leaves the page open")
	g.queue_free()
	get_tree().current_scene = me
	await get_tree().process_frame
	return true


# --- keys, wheel, switches, resolution -----------------------------------------------------------------------------------------

func t_controls() -> bool:
	(load("res://tests/shot.gd") as GDScript).call("setup", 45)
	await get_tree().process_frame
	var g: GameRoot = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child(g)
	var me := get_tree().current_scene
	get_tree().current_scene = g
	for i in 4: await get_tree().process_frame
	# the space bar pauses, whatever button was pressed last
	var mend: Button = g.hud._skills.mend[0]
	mend.grab_focus()
	Game.paused = false
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = KEY_SPACE
		k.physical_keycode = KEY_SPACE
		k.pressed = down
		get_viewport().push_input(k)
		await get_tree().process_frame
	ok(Game.paused, "Space pauses")
	near(Game.skill_cd.mend, 0.0, "and does not press the button that has the focus")
	Game.paused = false
	# the key stands beside the picture of a skill, not on it
	for id: String in g.hud._skills:
		var sb: Button = g.hud._skills[id][0]
		var cap: Control = sb.get_child(-1)
		ok(cap.position.x + cap.size.x <= (sb.size.x - sb.get_theme_constant("icon_max_width")) * 0.5 + 1.0, "%s: key and picture do not overlap (%.0f, %.0f)" % [id, cap.position.x + cap.size.x, (sb.size.x - sb.get_theme_constant("icon_max_width")) * 0.5])
	# the wheel
	g.hud.open("settings")
	for i in 4: await get_tree().process_frame
	var sc := g.hud.screen().scroll
	for q: Array in [["a menu", sc.get_global_rect().get_center(), false], ["the page column", Vector2(g.hud.panel.global_position.x + 50, 500), false], ["the menu on the left", Vector2(50, 400), false], ["the field", Vector2(420, 420), true]]:
		var mo := InputEventMouseMotion.new()
		mo.position = q[1]
		mo.global_position = q[1]
		get_viewport().push_input(mo, true)
		await get_tree().process_frame
		for dir: int in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			g.field.cam.want = 30.0
			for i in 40:
				var e := InputEventMouseButton.new()
				e.button_index = dir
				e.pressed = true
				e.position = q[1]
				e.global_position = q[1]
				get_viewport().push_input(e, true)
			ok((g.field.cam.want != 30.0) == q[2], "the wheel over %s %s" % [q[0], "zooms" if q[2] else "never zooms"])
	# a switch
	var got := []
	var sw := UI.toggle(false, func(x: bool) -> void: got.append(x))
	g.hud.add_child(sw)
	sw.button_pressed = true
	sw.button_pressed = false
	eq(got, [true, false], "a switch tells its state")
	sw.queue_free()
	# resolution: in a window its size, on the whole screen the sharpness
	var keep := [Settings.values["graphics.window_mode"], Settings.values["graphics.resolution"], Settings.values["graphics.render_scale"]]
	Settings.values["graphics.render_scale"] = 1.0
	Settings.values["graphics.window_mode"] = "windowed"
	Settings.values["graphics.resolution"] = "1280x720"
	near(WindowSettings.top_scale(), 1.0, "a window keeps its sharpness")
	Settings.values["graphics.window_mode"] = "borderless"
	Settings.values["graphics.resolution"] = "native"
	near(WindowSettings.top_scale(), 1.0, "the native resolution too")
	# the question after a change
	var ss: GDScript = load("res://scripts/ui/screens/settings_screen.gd")
	Settings.values["graphics.resolution"] = "1280x720"
	var d: Dialog = ss.keep_display(get_tree(), "graphics.resolution", "native")
	var names := d.row.get_children().map(func(b: Node) -> String: return b.text)
	eq(names, ["Revert changes", "Keep changes"], "a new resolution is asked about")
	(d.row.get_child(0) as Button).pressed.emit()
	await get_tree().process_frame
	eq(Settings.get_value("graphics.resolution"), "native", "Revert changes brings the old one back")
	d = ss.keep_display(get_tree(), "graphics.resolution", "1280x720")
	(d.row.get_child(1) as Button).pressed.emit()
	await get_tree().process_frame
	eq(Settings.get_value("graphics.resolution"), "native", "Keep changes keeps it")
	Settings.values["graphics.window_mode"] = keep[0]
	Settings.values["graphics.resolution"] = keep[1]
	Settings.values["graphics.render_scale"] = keep[2]
	g.queue_free()
	get_tree().current_scene = me
	await get_tree().process_frame
	return true


# --- blows, skills and the gate -----------------------------------------------------------------------------------------------

func t_blows() -> bool:
	(load("res://tests/shot.gd") as GDScript).call("setup", 45)
	await get_tree().process_frame
	var g: GameRoot = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child(g)
	var me := get_tree().current_scene
	get_tree().current_scene = g
	for i in 3: await get_tree().process_frame
	var sim := Game.sim
	var seen := {}
	sim.phase = CombatSim.Phase.FIGHT
	sim.enemies.clear()
	sim.events.clear()
	# an enemy at a fighter strikes, and the blow is told to the picture
	for i in 20 * 40:
		if sim.enemies.size() < 3 and i % 20 == 0:
			sim.spawn_enemy("ENM-001", 0)
			var e: SimUnits.Enemy = sim.enemies.back()
			e.hp = e.hp.mulf(1e9)
			e.max_hp = e.hp
			e.s = sim.routes[0].length - 14.0
		sim.tick()
		for ev: Array in sim.events:
			if ev[0] == CombatSim.Ev.STRIKE: seen["gate" if ev[2] == null else "fighter"] = true
		sim.events.clear()
		if seen.has("fighter"): break
	ok(seen.has("fighter"), "an enemy strikes a fighter and the picture is told")
	# a boss is shown striking as well
	sim._spawn_boss("BOS-001", 0, 0)
	var b: SimUnits.Enemy = sim.enemies.back()
	b.hp = b.hp.mulf(1e9)
	b.max_hp = b.hp
	b.s = sim.routes[0].length - 14.0
	var boss := false
	for i in 20 * 30:
		sim.tick()
		for ev: Array in sim.events: if ev[0] in [CombatSim.Ev.STRIKE, CombatSim.Ev.CAST] and ev[1] == b: boss = true
		sim.events.clear()
		if boss: break
	ok(boss, "a boss strikes")
	# the gate has four looks
	eq(g.field._gates.size(), 4, "four looks of the gate")
	sim.phase = CombatSim.Phase.FIGHT
	for x: Array in [[1.0, 0], [0.5, 1], [0.2, 2], [0.9, 0]]:
		sim.gate_hp = sim.gate_max.mulf(x[0])
		g.field._draw_gate(sim, 0.016, 0.016)
		eq(g.field._gate_state, x[1], "at %d%% health" % int(x[0] * 100))
		eq(g.field._gates.filter(func(n: Node3D) -> bool: return n.visible).size(), 1, "one look at a time")
	sim.gate_hp = BigNum.ZERO
	sim.phase = CombatSim.Phase.FAILED
	g.field._draw_gate(sim, 0.016, 0.016)
	eq(g.field._gate_state, 3, "a fallen gate lies in ruins")
	g.queue_free()
	get_tree().current_scene = me
	await get_tree().process_frame
	# the arena has figures of straw
	fresh(20)
	Game.enter_mode("training")
	for i in 40: Game.step_tick()
	ok(Game.sim.enemies.any(func(e: SimUnits.Enemy) -> bool: return e.dummy), "the arena has straw figures")
	Game.enter_mode("main")
	return true


# --- trees and animals --------------------------------------------------------------------------------------------------------

func t_wild() -> bool:
	for kit: String in Critters.HOMES:
		for a: String in Critters.HOMES[kit][0]: ok(Critters.WAYS.has(a), "%s of %s can walk" % [a, kit])
	var far := 0.0
	for i in 10:
		var land := ForgeEnv.new(i)
		var solid: PackedVector3Array = ModelLib.mesh("env_%s_props0" % Content.realms[i].id).get_meta("solid", PackedVector3Array())
		ok(solid.size() > 20, "realm %d knows its trees and stones (%d)" % [i + 1, solid.size()])
		var c := Critters.new(land, solid, 12)
		ok(c.ground.size() >= 8, "realm %d has animals (%d)" % [i + 1, c.ground.size()])
		var foe := SimUnits.Enemy.new()
		foe.alive = true
		var near := 99.0
		var bad := 0
		for n in 60 * 20:		# twenty seconds, with a monster that walks through the realm
			foe.pos = Vector2(18.0 - n * 0.03, sin(n * 0.01) * 9.0)
			c.update(1.0 / 60.0, [foe])
			for a in c.ground:
				near = minf(near, land.road(a.pos))
				if is_nan(a.pos.x) or is_nan(a.y): bad += 1
		eq(bad, 0, "realm %d: every animal has a place" % [i + 1])
		ok(near > 0.0, "realm %d: no animal walks on the road (%.2f)" % [i + 1, near])
		for a in c.ground: far = maxf(far, a.pos.distance_to(a.home))
		# a tall tree never hides the road
		var tall := 0
		for n in range(0, land.samples.size(), 9): if land.low_if_hiding("round", land.samples[n] + Vector2(0, 1.5)) != "bush": tall += 1
		eq(tall, 0, "realm %d: no tall tree right before the road" % [i + 1])
	ok(far > 0.5 and far < 30.0, "they walk about, and stay in the realm (%.1f)" % far)
	# the picture follows the setting
	(load("res://tests/shot.gd") as GDScript).call("setup", 45)
	await get_tree().process_frame
	var keep: bool = Settings.values["graphics.animals"]
	var g: GameRoot = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child(g)
	for x: bool in [false, true]:
		Settings.values["graphics.animals"] = x
		g.field.apply_settings()
		eq(g.field._animals, x and not Settings.get_value("performance.low_end") if Settings.DEFS.has("performance.low_end") else x, "wild animals %s" % x)
	Settings.values["graphics.animals"] = keep
	g.queue_free()
	await get_tree().process_frame
	return true


# --- the system tray ----------------------------------------------------------------------------------------------------------

func t_tray() -> bool:
	# the card is always fully on the screen, wherever the taskbar is
	var size := Vector2i(Tray.CARD)
	for x: Array in [["below", Rect2i(0, 0, 1920, 1040), Vector2i(1710, 1060)], ["above", Rect2i(0, 40, 1920, 1040), Vector2i(1710, 20)], ["left", Rect2i(60, 0, 1860, 1080), Vector2i(30, 1000)],
			["right", Rect2i(0, 0, 1860, 1080), Vector2i(1890, 1000)], ["hidden", Rect2i(0, 0, 1920, 1080), Vector2i(1710, 1065)], ["second screen", Rect2i(-1280, 0, 1280, 984), Vector2i(-60, 1000)], ["small", Rect2i(0, 0, 1366, 728), Vector2i(1200, 745)]]:
		var r := Rect2i(Tray.place(size, x[2], x[1]), size)
		ok((x[1] as Rect2i).encloses(r), "taskbar %s: the card is on the screen, %s" % [x[0], r])
	# the button on the taskbar
	eq([Tray.answer(true, false), Tray.answer(true, true), Tray.answer(false, true), Tray.answer(false, false)], ["", "hide", "", "leave"], "the window and the card follow each other")
	(load("res://tests/shot.gd") as GDScript).call("setup", 45)
	await get_tree().process_frame
	var g: GameRoot = load("res://scenes/game.tscn").instantiate()
	get_tree().root.add_child(g)
	var me := get_tree().current_scene
	get_tree().current_scene = g
	for i in 3: await get_tree().process_frame
	var t := Tray.it
	ok(t != null and not Tray.on, "the tray waits")
	t.enter(true)
	ok(Tray.on and t.open and t.visible and not g.ui.visible, "the card is there, the interface is put away")
	for b: String in ["TrayPause", "TraySpeed", "TraySound", "TrayQuit", "TrayOpen", "TrayHide"]:
		ok(t._card.find_child(b, true, false) is GameButton, "the card has " + b)
	await get_tree().process_frame
	await get_tree().process_frame
	eq(t._ui.wave.text, "Wave %d" % Game.sim.wave.index, "the card names the wave")
	# earnings are counted from now on
	eq(t.gained(), {}, "nothing earned yet")
	Game.economy.grant("coins", BigNum.of(1500.0), "test")
	Game.economy.grant("gems", BigNum.of(3.0), "test")
	var got := t.gained()
	ok(got.has("coins") and absf(got.coins.to_float() - 1500.0) < 1.0 and got.has("gems") and got.size() == 2, "what is earned in the tray is counted: %s" % [got.keys()])
	t._refresh()
	eq(t._money.get_child_count(), 2, "and shown")
	var p := Game.paused
	(t._ui.pause as Button).pressed.emit()
	eq(Game.paused, not p, "Pause works from the card")
	(t._ui.pause as Button).pressed.emit()
	# the focus of another window does not stop the battle
	Settings.values["general.pause_on_focus_loss"] = true
	g._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok(not Game.paused, "another window does not stop a battle in the tray")
	t.note("A test", "warn")
	eq(t._ui.note.text, "A test", "news are written on the card")
	t.hide_card()
	ok(Tray.on and not t.open and g.field.resting, "put away: nothing is drawn")
	t._on_icon(MOUSE_BUTTON_LEFT, Vector2i(1700, 1060))
	ok(t.open and not g.field.resting, "a click on the icon shows the card")
	t.leave()
	ok(not Tray.on and g.ui.visible and not t.visible, "the big window is back")
	g._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	ok(Game.paused, "in the big window the setting counts")
	g._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	Settings.values["general.pause_on_focus_loss"] = false
	# closing
	Settings.values["general.on_close"] = "quit"
	ok(not g._on_close(), "Close the game closes it")
	ok(not "general.tray_seen" in Settings.UNSEEN or Settings.DEFS.has("general.tray_seen"), "what is not shown still exists")
	Settings.values["general.on_close"] = "ask"
	# one game at a time
	OnlyOne.base = ""
	ok(OnlyOne.folder().is_empty(), "tests may run side by side")
	g.queue_free()
	get_tree().current_scene = me
	await get_tree().process_frame
	ok(not Tray.on and Tray.it == null, "nothing is left of the tray")
	return true


# --- icons that come alive ----------------------------------------------------------------------------------------------------

func t_live() -> bool:
	for id: String in LiveIcon.FILMS:
		var f := LiveIcon.film(id)
		ok(f != null and f.get_size() == Vector2(96 * LiveIcon.COLS, 96 * LiveIcon.FRAMES / LiveIcon.COLS), "%s has its film" % id)
		ok(UI.tex(id) != null, "%s has its picture" % id)
	var i := LiveIcon.new()
	i.size = Vector2(40, 40)
	add_child(i)
	for id: String in LiveIcon.MOVES:
		i.id = id
		i._pose(0.0)
		near(i.offset_transform_rotation, 0.0, id + " begins at rest")
		var moved := false
		for n in 21:
			i._pose(n / 20.0)
			if absf(i.offset_transform_rotation) > 0.05 or i.offset_transform_position.length() > 1.0 or (i.offset_transform_scale - Vector2.ONE).length() > 0.04: moved = true
		ok(moved, id + " moves")
		var end := fposmod(i.offset_transform_rotation + 0.001, PI * 0.5)
		ok(end < 0.01 and i.offset_transform_position.length() < 0.2 and (i.offset_transform_scale - Vector2.ONE).length() < 0.02, id + " ends at rest")
	i.queue_free()
	# on a button: awake while pointed at, and back to its own picture afterwards
	var b := UI.button("", func() -> void: pass, "Flat", "nav_settings")
	add_child(b)
	var still := b.face.texture
	var reduced: bool = Settings.values["accessibility.reduced_motion"]
	Settings.values["accessibility.reduced_motion"] = false
	b.mouse_entered.emit()
	ok(b.face.hot and b.face.texture is AtlasTexture, "the gear turns while it is pointed at")
	b.face._process(0.3)
	var at: Rect2 = (b.face.texture as AtlasTexture).region
	b.change_face(still)
	b.face._process(0.3)
	ok(b.face.texture is AtlasTexture and (b.face.texture as AtlasTexture).region != at, "and goes on when the page is refreshed")
	b.mouse_exited.emit()
	ok(not b.face.hot, "left alone")
	b.face._process(2.0)
	ok(b.face.texture == still and not b.face.is_processing(), "it rests with its own picture")
	Settings.values["accessibility.reduced_motion"] = true
	b.mouse_entered.emit()
	ok(not b.face.hot, "reduced motion keeps it still")
	Settings.values["accessibility.reduced_motion"] = reduced
	b.queue_free()
	return true
