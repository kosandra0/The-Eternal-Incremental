class_name EncounterDirector
extends RefCounted
## Builds waves from budgets. The same (wave, lanes, seed) always gives the same encounter.


## The first waves are gentler and pay better; the effect fades within about a dozen waves.
static func _early(wave: int, key: String) -> float:
	var e: Dictionary = Content.balance.enemy.early
	return float(e[key]) * exp(-(wave - 1) / float(e.waves))


static func _split(wave: int) -> Array:
	var w := mini(wave, int(Waves.data().legacy_until))
	return [w, Waves.beyond(wave)]


static func hp_unit(wave: int) -> BigNum:
	var b: Dictionary = Content.balance.enemy
	return BigNum.from_log10(Waves.hp_log(wave) + Waves.hardened(wave, "hp")).mulf(float(b.hp_base) * (1.0 - _early(wave, "hp")))


static func dmg_unit(wave: int) -> BigNum:
	var b: Dictionary = Content.balance.enemy
	var s := _split(wave)
	var w: int = s[0]
	return BigNum.from_log10(Waves.legacy_dmg(w) + float(s[1]) * float(Waves.data().dmg_ratio) - Waves.settled(wave, "enemy_damage") + Waves.hardened(wave, "dmg")).mulf(float(b.dmg_base) * (1.0 - _early(wave, "dmg")))


static func coin_unit(wave: int) -> BigNum:
	var b: Dictionary = Content.balance.enemy
	var s := _split(wave)
	var w: int = s[0]
	return BigNum.powi(b.coin_growth, w - 1).mul(BigNum.from_log10(float(b.coin_accel) * w * w + float(s[1]) * float(Waves.data().coin_ratio))).mulf(float(b.coin_base) * (1.0 + _early(wave, "coins")))


static func xp_unit(wave: int) -> BigNum:
	var b: Dictionary = Content.balance.enemy
	var s := _split(wave)
	return BigNum.powi(b.xp_growth, int(s[0]) - 1).mulf(b.xp_base).mul(BigNum.from_log10(float(s[1]) * float(Waves.data().xp_ratio)))


static func budget(wave: int) -> float:
	var w: Dictionary = Content.balance.wave
	return minf(float(w.budget_max), float(w.budget_base) * (1.0 - 0.55 * exp(-(wave - 1) / 3.0)) + float(w.budget_per_wave) * wave)


## `pool_wave` picks realm and enemy types; `power_wave` picks strength. They differ in side modes.
static func build(power_wave: int, pool_wave: int, lanes: int, seed_value: int, mods: Dictionary = {}) -> WaveDef:
	var d := WaveDef.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, power_wave, pool_wave])
	d.index = power_wave
	d.realm = Content.realm_index(pool_wave)
	d.hp = hp_unit(power_wave).mulf(float(mods.get("enemy_hp", 1.0)))
	d.dmg = dmg_unit(power_wave).mulf(float(mods.get("enemy_dmg", 1.0)))
	d.coins = coin_unit(power_wave)
	d.xp = xp_unit(power_wave)
	d.armour_add = float(mods.get("enemy_armour", 0.0))
	d.speed_mult = float(mods.get("enemy_speed", 1.0)) * (1.0 + _early(power_wave, "speed"))
	d.clear_bonus = d.coins.mulf(float(Content.balance.wave.clear_bonus))
	d.modifiers = mods
	d.ward = float(mods.get("enemy_shield", 0.0))
	d.frenzy = float(mods.get("frenzy", 0.0))
	d.regrowth = float(mods.get("regrowth", 0.0))
	d.led = float(mods.get("led", 0.0))
	d.title = Waves.title(power_wave)
	if mods.has("attuned"): d.attuned = Waves.attuned(power_wave)
	var boss: String = mods.get("boss", Content.boss_for(pool_wave) if not mods.has("no_boss") else "")
	if not boss.is_empty():
		d.bosses.append(boss)
		if mods.has("double_boss"):
			var alt: Array = Content.realms[maxi(0, d.realm - 1)].bosses
			d.bosses.append(alt[0])
	var points := budget(pool_wave) * float(mods.get("budget", 1.0)) * (0.45 if not boss.is_empty() else 1.0)
	if mods.has("boss_only"):
		points = 0.0
	var pool: Array = []
	var elites: Array = []
	var from: Array = Content.enemies.keys() if mods.has("mixed") else Content.realms[d.realm].pool
	for id: String in from:
		var e: Dictionary = Content.enemies[id]
		if int(e.from) > pool_wave:
			continue
		if e.get("elite", false):
			elites.append(e)
		else:
			pool.append(e)
	if pool.is_empty():
		pool.append(Content.enemies["ENM-001"])
	var picks: Array = []
	if boss.is_empty() and elites.size() > 0 and pool_wave % int(Content.balance.enemy.elite_every) == 0 and points > 6.0:
		var e: Dictionary = elites[rng.randi() % elites.size()]
		picks.append(e.id)
		points -= float(e.budget) * 0.6
	elif d.led > 0.0:		# a captain on any wave of this rule; realms without an elite borrow one
		var e: Dictionary = elites[rng.randi() % elites.size()] if elites.size() > 0 else Content.enemies["ENM-014"]
		picks.append(e.id)
		points -= float(e.budget) * 0.6
	for i in int(mods.get("menders", 0)):
		picks.append("ENM-005")
		points -= float(Content.enemies["ENM-005"].budget)
	# Two or three enemy types per wave keep each encounter readable.
	var types: Array = []
	for i in mini(pool.size(), 2 + (1 if pool_wave > 12 else 0)):
		var c: Dictionary = pool[rng.randi() % pool.size()]
		if not c in types:
			types.append(c)
	if not types.any(func(x: Dictionary) -> bool: return not x.get("support", false)):
		types.append(pool[0])
	var support := 0
	var guard := 0
	while points > 0.35 and guard < 80:
		guard += 1
		var c: Dictionary = types[rng.randi() % types.size()]
		if c.get("support", false):
			if support >= 2:
				continue
			support += 1
		picks.append(c.id)
		points -= float(c.budget)
	var window := float(Content.balance.wave.spawn_window) * clampf(picks.size() / 10.0, 0.5, 1.15) * float(mods.get("window", 1.0))
	var spear := absi(hash(power_wave * 17 + 3)) % maxi(1, lanes)
	for i in picks.size():
		var lane := i % lanes if lanes > 1 else 0
		if mods.has("spearhead") and lanes > 1: lane = spear if i % 3 != 2 else (spear + 1 + (i / 3) % (lanes - 1)) % lanes
		if not boss.is_empty() and lanes > 1 and rng.randf() < 0.3:
			lane = 0
		d.spawns.append([window * i / maxf(1.0, picks.size()) + rng.randf_range(0.0, 0.5), picks[i], lane])
	d.spawns.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return d


## What waits on a wave, for the preview panel.
static func preview(wave: int, lanes: int) -> Dictionary:
	var d := build(wave, wave, lanes, wave, Waves.mods(wave))
	var count := {}
	for s: Array in d.spawns:
		count[s[1]] = count.get(s[1], 0) + 1
	var led_by := d.spawns.filter(func(s: Array) -> bool: return Content.enemies[s[1]].get("elite", false))
	return {"enemies": count, "bosses": d.bosses, "title": d.title if not led_by.is_empty() else {}}
