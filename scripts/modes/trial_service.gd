class_name TrialService
extends RefCounted
## The modes opened by the long road: Contracts, Champion Hunt, Rift Defense, Relic Delves, Chrono Citadel,
## Eternal Gauntlet and Transcendent Crucible. Rules and pay come from data/modes/modes.json.

const PAY := {"contracts": "contracts", "hunt": "contracts", "rift": "rift", "citadel": "citadel", "gauntlet": "gauntlet", "crucible": "crucible"}	# mode -> shop

var game: Node
var state: PlayerState


func _init(g: Node) -> void:
	game = g
	state = g.state


func _p(mode: String) -> Dictionary:
	if not state.modes.has(mode): state.modes[mode] = {}
	return state.modes[mode]


func best() -> int:
	return maxi(1, state.best_wave_ever)


# --- offers ---------------------------------------------------------------------------------

## The three posted contracts. The same list stays up until one of them is done.
func contracts() -> Array:
	var all: Array = Content.modes.contracts.offers
	var n := int(_p("contracts").get("done", 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([state.save_id, "contracts", n])
	var pool := all.duplicate()
	var out := []
	while out.size() < 3:
		out.append(pool.pop_at(rng.randi() % pool.size()))
	return out


func hunt_rank() -> int:
	return int(_p("hunt").get("rank", 0))


## The champion waiting at the current rank: {boss, traits, strength}.
func champion() -> Dictionary:
	var r := hunt_rank()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([state.save_id, "hunt", r])
	var ids: Array = Content.bosses_known(state.best_wave_ever)
	var traits: Array = solo_traits()
	var a: Dictionary = traits.pop_at(rng.randi() % traits.size())
	var b: Dictionary = traits.pop_at(rng.randi() % traits.size())
	return {"boss": ids[rng.randi() % ids.size()], "traits": [a, b], "strength": pow(10.0, -1.1 + 0.12 * r)}


## Boss traits that mean something when the boss stands alone.
static func solo_traits() -> Array:
	return Waves.data().boss_affixes.filter(func(a: Dictionary) -> bool: return not a.mods.has("budget"))


func rift_level() -> int:
	return int(_p("rift").get("level", 0))


# --- run ------------------------------------------------------------------------------------

func prepare(mode: String, arg: String, run: Dictionary) -> String:
	match mode:
		"contracts":
			var c := contracts().filter(func(x: Dictionary) -> bool: return x.id == arg)
			if c.is_empty(): return "This contract is no longer posted."
			run["offer"] = c[0]
			run.rules = (c[0].rules as Dictionary).duplicate()
		"festival":
			if not game.festivals.joined(): return "Take part in the running event first."
			run["offer"] = game.festivals.event().battle
			run.rules = (run.offer.rules as Dictionary).duplicate()
		"tale":
			run["offer"] = game.packs.battle(arg)
			if run.offer.is_empty(): return "This chapter is not open yet."
			run["chapter"] = arg
			run.rules = (run.offer.rules as Dictionary).duplicate()
		"hunt":
			run["champion"] = champion()
		"rift":
			var deep := arg.trim_prefix("three:")
			run["three"] = arg.begins_with("three:")
			if run.three and not threefold_open(): return "Threefold rifts open at wave %s." % NumberFormat.group(int(Content.modes.rift.threefold.wave))
			run["level"] = clampi(int(deep) if deep.is_valid_int() else rift_level(), 0, rift_level())
			run["mods"] = {}
		"delve":
			run["mods"] = {}
			run["pay"] = 0.0
			run["essence"] = 0.0
			run["gear"] = 0
			run["room"] = Content.modes.delve.rooms[0]
			run["path"] = []
		"citadel":
			run["floor0"] = maxi(0, int(_p("citadel").get("best", 0)) - 4)
			run["limit"] = float(Content.modes.citadel.limit)
	return ""


static func merge(into: Dictionary, mods: Dictionary) -> void:
	Waves.merge(into, mods)


## Rift convergence: from wave 40,000 three rifts can be held at once.
func threefold_open() -> bool:
	return state.best_wave_ever >= int(Content.modes.rift.threefold.wave)


func _strength(drop: float) -> int:
	var w := mini(best(), maxi(1, state.best_wave)) if game.modes.run.get("mode", "") in ["festival", "tale"] else best()		# these can be won soon after a renewal too
	return Waves.below(w, drop) if w > 200 else maxi(10, int(w * (0.9 if drop < 2.0 else 0.75)))


func _wave(run: Dictionary, lanes: int, drop: float, mods: Dictionary) -> WaveDef:
	var w := _strength(drop)
	return EncounterDirector.build(w, w, lanes, int(run.seed) + int(run.step), mods)


func next_wave(run: Dictionary, lanes: int) -> WaveDef:
	var step: int = run.step
	var m: Dictionary = Content.modes[run.mode]
	match run.mode:
		"contracts", "festival", "tale":
			var c: Dictionary = run.offer
			if step > int(c.waves): return null
			var mods := {"no_boss": 1}
			merge(mods, {"enemy_hp": 0.5 / float(c.ease) * pow(1.12, step - 1), "enemy_dmg": 0.8})
			for k: String in ["enemy_armour", "enemy_speed", "window", "budget", "enemy_hp", "enemy_dmg"]:
				if c.rules.has(k): merge(mods, {k: c.rules[k]})
			return _wave(run, lanes, 1.0, mods)
		"hunt":
			if step > 1: return null
			var ch: Dictionary = run.champion
			var mods := {"boss": ch.boss, "boss_only": 1, "enemy_hp": ch.strength}
			for t: Dictionary in ch.traits: merge(mods, t.mods)
			return _wave(run, lanes, 0.5, mods)
		"rift":
			if step > int(m.steps): return null
			var rng := RandomNumberGenerator.new()
			rng.seed = int(run.seed) + step * 7
			var pool: Array = m.surges.duplicate()
			var names := PackedStringArray()
			for i in 3 if run.get("three", false) else 1:
				var s: Dictionary = pool.pop_at(rng.randi() % pool.size())
				merge(run.mods, s.mods)
				names.append(s.name)
			run["surge"] = ", ".join(names)
			run["lean"] = rng.randi() % lanes
			var mods: Dictionary = (run.mods as Dictionary).duplicate()
			mods["no_boss"] = 1
			merge(mods, {"enemy_hp": 0.35 * pow(10.0, 0.12 * int(run.level)) * pow(1.06, step), "enemy_dmg": pow(10.0, 0.06 * int(run.level)) * 0.8, "budget": 1.1})
			var d := _wave(run, lanes, 1.0, mods)
			if run.get("three", false): return d		# three rifts press on every lane alike
			for i in d.spawns.size():
				if lanes > 1 and i % 5 < 3: d.spawns[i][2] = run.lean
			return d
		"delve":
			var mods: Dictionary = (run.mods as Dictionary).duplicate()
			var last: bool = step >= int(m.steps)
			if step > int(m.steps): return null
			merge(mods, {"enemy_hp": (0.3 if not last else 0.12) * pow(1.12, step), "enemy_dmg": 0.75})
			merge(mods, run.room.get("mods", {}) if run.room.kind == "fight" and not last else {})
			if last:
				var ids: Array = Content.bosses_known(state.best_wave_ever)
				mods["boss"] = ids[int(run.seed) % ids.size()]
				run.room = {"id": "guardian", "name": "Guardian of the last room", "kind": "fight", "pay": 4.0}
			else: mods["no_boss"] = 1
			return _wave(run, lanes, 1.0, mods)
		"citadel":
			var f := int(run.floor0) + step
			var h: Dictionary = m.hours[f % m.hours.size()]
			run["hour"] = h
			var mods := {"no_boss": 1, "window": 0.55, "enemy_hp": 0.12 * pow(1.1, f), "enemy_dmg": 0.6 * pow(1.06, f)}
			merge(mods, h.mods)
			return _wave(run, lanes, 1.0, mods)
		"gauntlet":
			var ids: Array = Content.bosses_known(state.best_wave_ever)
			var mods := {"boss": ids[(int(run.seed) + step * 5) % ids.size()], "boss_only": 1, "enemy_hp": 0.08 * pow(1.22, step), "enemy_dmg": 0.7 * pow(1.1, step)}
			var a: Array = solo_traits()
			if step % 3 == 0: merge(mods, a[(step / 3) % a.size()].mods)
			return _wave(run, lanes, 1.0, mods)
		"crucible":
			var r: Array = Waves.data().rules
			var one: Dictionary = r[(int(run.seed) + step) % r.size()]
			var two: Dictionary = r[(int(run.seed) + step * 3 + 1) % r.size()]
			run["pair"] = [Waves.named(one, _strength(1.0)), Waves.named(two, _strength(1.0))]
			var mods := {"no_boss": 1, "enemy_hp": 0.2 * pow(1.14, step), "enemy_dmg": 0.7 * pow(1.08, step)}
			merge(mods, one.mods)
			if two != one: merge(mods, two.mods)
			return _wave(run, lanes, 1.0, mods)
	return null


# --- doors ----------------------------------------------------------------------------------

func offer_doors(run: Dictionary) -> bool:
	if int(run.step) >= int(Content.modes.delve.steps) - 1:
		run["doors"] = []
		return false
	if run.get("doors_at", -1) != run.step:
		run["doors_at"] = run.step
		var pool: Array = Content.modes.delve.rooms.duplicate()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([run.seed, "doors", run.step])
		var out := []
		while out.size() < 3: out.append(pool.pop_at(rng.randi() % pool.size()))
		if not out.any(func(r: Dictionary) -> bool: return r.kind == "fight"): out[0] = Content.modes.delve.rooms[0]
		run["doors"] = out
		run["taken"] = false
	return not run.taken


func take_door(run: Dictionary, i: int) -> void:
	var r: Dictionary = run.doors[clampi(i, 0, run.doors.size() - 1)]
	run.path.append(r.id)
	run.taken = true
	run.room = r
	if r.kind == "rest":
		run.step += 1
		merge(run.mods, r.get("mods", {}))
		run.pay += float(r.get("pay", 0.0))
		run.gear += int(r.get("item", 0))


# --- results --------------------------------------------------------------------------------

func scale() -> float:
	return 1.0 + log(maxf(1.0, best() / 100.0)) * 0.8


func finish(run: Dictionary, cleared: bool, done: int, p: Dictionary, rewards: Dictionary, notes: Array[String]) -> void:
	var m: Dictionary = Content.modes[run.mode]
	match run.mode:
		"contracts":
			run["headline"] = ("Contract kept: " if cleared else "Contract open: ") + str(run.offer.name)
			if cleared:
				p["done"] = int(p.get("done", 0)) + 1
				rewards["contract_seals"] = BigNum.of(ceilf(float(run.offer.pay) * scale()))
				state.stats["contracts"] = p.done
				notes.append("Three new contracts are posted.")
		"festival":
			run["headline"] = ("Won: " if cleared else "Not won: ") + str(run.offer.name)
			if cleared:
				rewards["festival_ribbons"] = BigNum.of(ceilf(float(run.offer.pay) * scale()))
				game.festivals.battle_won()
		"tale":
			run["headline"] = ("Told: " if cleared else "Not told yet: ") + str(run.offer.name)
			if cleared and game.packs.won(run.chapter):
				rewards["gems"] = BigNum.of(20.0 * (int((run.chapter as String).get_slice(":", 1)) + 1))
				var t: Dictionary = game.packs.tale((run.chapter as String).get_slice(":", 0))
				notes.append("%s for good" % Content.text_mods(t.bonus))
		"hunt":
			run["headline"] = ("Champion defeated: " if cleared else "The champion stands: ") + str(Content.bosses[run.champion.boss].name)
			if cleared:
				var r := hunt_rank()
				p["rank"] = r + 1
				p["best"] = r + 1
				rewards["contract_seals"] = BigNum.of(ceilf((2.0 + r * 0.25) * scale()))
				rewards["boss_sigils"] = BigNum.of(ceilf((2.0 + r * 0.3) * game.stats.mods.totalf("boss_reward")))
				var ids: Array = game.fighters.deployed()
				if ids.size() > 0:
					var id: String = ids[r % ids.size()]
					game.fighters.add_echoes(id, 3 + r / 4)
					notes.append("%d echoes of %s" % [3 + r / 4, Content.fighters[id].name])
				notes.append("Hunt rank %d" % (r + 1))
		"rift":
			run["headline"] = "Rift closed at depth %d" % int(run.level) if cleared else "%d of %d surges held" % [done, int(m.steps)]
			rewards["rift_shards"] = BigNum.of(floorf(done * (0.6 + 0.25 * int(run.level)) * scale() * (1.5 if cleared else 1.0) * (float(m.threefold.pay) if run.get("three", false) else 1.0)))
			if run.get("three", false):
				run.headline = "Threefold " + (run.headline as String).to_lower()
				if cleared: p["three"] = maxi(int(p.get("three", 0)), int(run.level) + 1)
			if cleared and int(run.level) >= rift_level():
				p["level"] = rift_level() + 1
				p["best"] = p.level
				notes.append("Depth %d is open: tougher surges, more shards." % p.level)
		"delve":
			run["headline"] = "The vault is yours" if cleared else "Out after %d rooms" % done
			var fights := maxi(0, done - (run.path as Array).filter(func(x: String) -> bool: return x in ["shrine", "armoury", "vault"]).size())
			var k := (float(run.pay) + fights * 1.0 + (run.path as Array).count("elite") * 1.0 + (4.0 if cleared else 0.0)) * scale()
			rewards["relic_fragments"] = BigNum.of(ceilf(k * 2.0))
			rewards["essence"] = BigNum.of(ceilf(k * 6.0 * (2.0 if "crowd" in run.path else 1.0)))
			if cleared:
				for i in 1 + int(run.gear):
					var it: Dictionary = game.items.create(game.items.item_level(), game.items.roll_rarity(1.0))
					if not it.is_empty(): notes.append("Found: %s (%s)" % [it.name, Content.items.rarities[it.rarity].name])
				p["done"] = int(p.get("done", 0)) + 1
			p["best"] = maxi(int(p.get("best", 0)), done)
		"citadel":
			var top := int(run.floor0) + done
			run["headline"] = "Floor %d" % top
			rewards["chronal_marks"] = BigNum.of(floorf(done * (1.0 + top * 0.08) * scale() * 0.6))
			if top > int(p.get("best", 0)):
				p["best"] = top
				notes.append("New highest floor: %d" % top)
		"gauntlet":
			var n: int = run.beaten.size()
			run["headline"] = "%d boss%s defeated" % [n, "" if n == 1 else "es"]
			rewards["eternal_sigils"] = BigNum.of(floorf(n * (1.0 + n * 0.1) * scale() * 0.35))
			if n > int(p.get("best", 0)):
				p["best"] = n
				notes.append("New record: %d" % n)
		"crucible":
			run["headline"] = "%d waves in the crucible" % done
			rewards["crucible_embers"] = BigNum.of(floorf(done * (1.0 + done * 0.08) * scale() * 0.4))
			if done > int(p.get("best", 0)):
				p["best"] = done
				notes.append("New record: %d" % done)
	var pay: String = {"hunt": "contracts"}.get(run.mode, run.mode)
	var more: float = game.stats.mods.totalf("trial_reward:" + pay)
	if more > 1.0:
		for k: String in rewards: rewards[k] = (rewards[k] as BigNum).mulf(more).ceilb()
