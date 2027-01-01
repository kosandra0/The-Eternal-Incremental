class_name Waves
extends RefCounted
## The road as data: bands of waves with their own pace, realms, boss rhythm and rules (data/waves/bands.json).
## Nothing ends: the last band has no upper limit. All strengths are kept as logarithms, so no wave can overflow.

static var _d: Dictionary = {}
static var _base: Array = []		# per band: [first wave, log10 of enemy health at that wave]


static func data() -> Dictionary:
	if _d.is_empty():
		_d = Content.wave_data
		_base.clear()
		var at := 0.0
		for i in (_d.bands as Array).size():
			var b: Dictionary = _d.bands[i]
			if b.get("legacy", false):
				_base.append([int(b.from), 0.0])
				continue
			if i == 0 or _d.bands[i - 1].get("legacy", false):
				at = _legacy_hp(int(b.from) - 1)
			else:
				at = float(_base[i - 1][1]) + float(_d.bands[i - 1].hp) * (int(b.from) - int(_d.bands[i - 1].from))
			_base.append([int(b.from), at])
	return _d


static func band_index(wave: int) -> int:
	var bands: Array = data().bands
	for i in range(bands.size() - 1, -1, -1):
		if wave >= int(bands[i].from): return i
	return 0


static func band(wave: int) -> Dictionary:
	return data().bands[band_index(wave)]


## The measured road grows ever steeper up to `steady_from`; from there every wave adds the same, so that a doubled
## squad is worth the same number of waves at 90 and at 190.
static func _legacy_hp(wave: int) -> float:
	var b: Dictionary = Content.balance.enemy
	var w := mini(wave, int(b.steady_from))
	return (w - 1) * log(float(b.hp_growth)) / log(10.0) + float(b.hp_accel) * w * w + (wave - w) * float(b.steady_hp)


## log10 of enemy damage on the measured road, without the base value.
static func legacy_dmg(wave: int) -> float:
	var b: Dictionary = Content.balance.enemy
	var w := mini(wave, int(b.steady_from))
	return (w - 1) * log(float(b.dmg_growth)) / log(10.0) + float(b.hp_accel) * 0.48 * w * w + (wave - w) * float(b.steady_dmg)


## log10 of enemy strength on a wave, without the base value.
static func hp_log(wave: int) -> float:
	var i := band_index(wave)
	var b: Dictionary = data().bands[i]
	if b.get("legacy", false): return _legacy_hp(wave)
	return float(_base[i][1]) + float(b.hp) * (wave - int(b.from) + 1)


## How far a wave lies beyond the measured 1.0.0 curve, in log10 of enemy strength.
static func beyond(wave: int) -> float:
	var l := int(data().legacy_until)
	return hp_log(wave) - _legacy_hp(l) if wave > l else 0.0


static func boss_every(wave: int) -> int:
	return int(band(wave).boss_every)


static func is_boss(wave: int) -> bool:
	return wave % boss_every(wave) == 0


static func next_boss(wave: int) -> int:
	var e := boss_every(wave)
	return (wave + e - 1) / e * e


## Which realm a wave is fought in. After the tenth realm the road turns back through all of them in changing order.
static func realm(wave: int) -> int:
	var n := Content.realms.size()
	if wave <= Content.waves_per_realm * n:
		return (wave - 1) / Content.waves_per_realm
	var i := realm_leg(wave)
	return (i * 3 + (i / n) * 2 + 1) % n


## Number of the realm stay since the turning point (0, 1, 2, ...). A band always starts a new stay.
static func realm_leg(wave: int) -> int:
	var leg := 0
	var bands: Array = data().bands
	for i in bands.size():
		if int(bands[i].from) <= int(data().legacy_until): continue
		if wave < int(bands[i].from): break
		var last := int(bands[i + 1].from) - 1 if i + 1 < bands.size() else wave
		var span := mini(wave, last) - int(bands[i].from) + 1
		var rw := int(bands[i].realm_waves)
		if wave <= last: return leg + (span - 1) / rw
		leg += ceili(span / float(rw))
	return leg


## First and last wave of the realm stay that contains `wave`.
static func realm_span(wave: int) -> Vector2i:
	var w := Content.waves_per_realm
	if wave <= int(data().legacy_until):
		var s := (wave - 1) / w * w + 1
		return Vector2i(s, s + w - 1)
	var b := band(wave)
	var rw := int(b.realm_waves)
	var f := int(b.from) + (wave - int(b.from)) / rw * rw
	var i := band_index(wave)
	var end := f + rw - 1
	if i + 1 < data().bands.size(): end = mini(end, int(data().bands[i + 1].from) - 1)
	return Vector2i(f, end)


static func variant(wave: int) -> Dictionary:
	return data().variants[int(band(wave).variant)]


static func realm_name(wave: int) -> String:
	var v: String = variant(wave).name
	var n: String = Content.realms[realm(wave)].name
	return n if v.is_empty() else "%s %s" % [v, n]


## Special rule of an ordinary wave, or {}.
static func rule(wave: int) -> Dictionary:
	if is_boss(wave): return {}
	var out := {}
	for r: Dictionary in data().rules:
		if wave >= int(r.from) and wave % int(r.every) == 0: out = r
	var un: Dictionary = data().instability
	if wave >= int(un.from) and wave % int(un.every) == 0: return _two_rules(wave, out)
	return named(out, wave)


const ELEMENTS := ["Physical", "Arcane", "Nature", "Earth", "Shadow", "Wind", "Fire", "Ice", "Lightning", "Light", "Mechanical"]


## [element shrugged off, element feared] of an attuned wave. The same wave always has the same pair.
static func attuned(wave: int) -> Array:
	var a := absi(hash(wave * 41 + 7)) % ELEMENTS.size()
	var b := absi(hash(wave * 59 + 11)) % (ELEMENTS.size() - 1)
	return [ELEMENTS[a], ELEMENTS[b if b < a else b + 1]]


## The text of a rule where no wave is meant.
static func general(r: Dictionary) -> String:
	return (r.text as String).format({"strong": "one element", "weak": "another"})


## Puts the elements of this wave into the notice of a rule.
static func named(r: Dictionary, wave: int) -> Dictionary:
	if not (r.get("mods", {}) as Dictionary).has("attuned"): return r
	var p := attuned(wave)
	var out := r.duplicate()
	out.text = (r.text as String).format({"strong": p[0], "weak": p[1]})
	return out


## Late waves hold two rules at once. The same wave always has the same pair.
static func _two_rules(wave: int, first: Dictionary) -> Dictionary:
	var all: Array = data().rules
	var a: Dictionary = first if not first.is_empty() else all[absi(hash(wave * 13)) % all.size()]
	var b: Dictionary = all[absi(hash(wave * 29 + 5)) % all.size()]
	if a == b: b = all[(all.find(a) + 1) % all.size()]
	a = named(a, wave)
	b = named(b, wave)
	var m: Dictionary = (a.mods as Dictionary).duplicate()
	merge(m, b.mods)
	return {"id": "%s+%s" % [a.id, b.id], "name": "%s and %s" % [a.name, b.name], "text": "%s %s" % [a.text, b.text], "mods": m, "pair": [a, b]}


## Joins wave modifiers: armour adds, switches stay on, everything else multiplies.
static func merge(into: Dictionary, mods: Dictionary) -> void:
	for k: String in mods:
		if k == "enemy_armour": into[k] = float(into.get(k, 0.0)) + float(mods[k])
		elif k in ["double_boss", "mixed"]: into[k] = 1
		else: into[k] = float(into.get(k, 1.0)) * float(mods[k])


## Extra trait of a boss on later waves, or {}.
static func boss_affix(wave: int) -> Dictionary:
	if not is_boss(wave): return {}
	var open: Array = data().boss_affixes.filter(func(a: Dictionary) -> bool: return wave >= int(a.from))
	if open.is_empty() or hash(wave * 7) % 100 < 35: return {}
	return open[absi(hash(wave * 31)) % open.size()]


## Title of the elites of a wave, or {}. The same wave always has the same one.
static func title(wave: int) -> Dictionary:
	var t: Dictionary = data().titles
	if wave < int(t.from) or absi(hash(wave * 53 + 19)) % 100 >= int(t.share): return {}
	var may: Array = t.list.filter(func(x: Dictionary) -> bool: return wave >= int(x.from))
	return may[absi(hash(wave * 71 + 23)) % may.size()]


## Wave modifiers of a main-road wave.
static func mods(wave: int) -> Dictionary:
	var r := rule(wave)
	if r.is_empty(): r = boss_affix(wave)
	var m := (r.get("mods", {}) as Dictionary).duplicate()
	merge(m, SkyService.of(wave).get("wave_mods", {}))
	return m


## How many waves one clear counts for: as many as the squad would sweep aside just as easily.
## Never passes a boss, a milestone or an unlock, so nothing is skipped without being seen.
## Up to `known`, the record, the road was walked before: there `known_stride` waves may go by at once.
static func stride(wave: int, spare_log: float, known: int = 0) -> int:
	var most := int(band(wave).stride)
	if wave < known: most = maxi(most, mini(int(data().known_stride), known - wave + 1))
	if most <= 1 or spare_log <= 0.0 or is_boss(wave): return 1
	var stop := mini(next_boss(wave + 1) - 1, wave + most - 1)
	for m: Dictionary in Content.milestones:
		if int(m.wave) >= wave: stop = mini(stop, int(m.wave))
	var n := 1
	var here := hp_log(wave)
	while wave + n <= stop and hp_log(wave + n) - here < spare_log:
		n += 1
	return n


## The wave whose enemies are weaker than those of `wave` by `drop` orders of magnitude. Side activities use it to
## stay a fair distance below the record on every part of the road.
static func below(wave: int, drop: float) -> int:
	var want := hp_log(wave) - drop
	var lo := 1
	var hi := maxi(1, wave)
	while lo < hi:
		var m := (lo + hi + 1) / 2
		if hp_log(m) <= want: lo = m
		else: hi = m - 1
	return lo


## Share of the record used by older modes; on the long road the same distance is measured in strength.
static func share(wave: int, part: float) -> int:
	return int(wave * part) if wave <= int(data().legacy_until) else below(wave, 6.0)


## log10 of the price level of a fighter who joins at `wave`. Up to the end of the measured road this is the 1.0.0
## curve; later it follows the Coins a wave pays, so a new face costs about the same number of waves at any distance.
static func unlock_log(wave: int) -> float:
	var g := log(float(Content.balance.fighter.cost_unlock_growth)) / log(10.0)
	var l := int(data().legacy_until)
	return (mini(wave, l) - 1) * g + beyond(wave) * float(data().coin_ratio) * 0.93 if wave > l else (wave - 1) * g


# --- pace of growth -------------------------------------------------------------------------

## log10 taken off `what` ("fighter" or "enemy_damage") while the road leaves its measured part behind.
static func settled(wave: int, what: String) -> float:
	var s: Dictionary = data().settle
	return float(s[what]) * (1.0 - exp(-beyond(wave) / float(s.over)))


## Upgrade tiers a player may own at a best wave. One per twenty waves on the measured road, then one per fixed step of
## enemy strength, so that upgrades neither fall behind nor run away on any part of the road.
static func tiers(wave: int) -> int:
	var l := int(data().legacy_until)
	if wave <= l: return 1 + wave / Content.waves_per_realm
	return 1 + l / Content.waves_per_realm + int(beyond(wave) * float(data().tiers_per_log))


## Ranks of a tiered upgrade a player may own. Whole tiers open on the measured road; later the twelve ranks of a tier
## open one after another, so that strength arrives as steadily as the enemies do.
static func ranks_open(wave: int) -> int:
	if wave <= int(data().legacy_until): return 12 * tiers(wave)
	return 12 * near_tiers() + int(12.0 * beyond(wave) * float(data().tiers_per_log))


## The best wave at which the next ranks open.
static func next_ranks_at(wave: int) -> int:
	var have := ranks_open(wave)
	var hi := maxi(2, wave)
	while ranks_open(hi) <= have: hi *= 2
	var lo := wave
	while hi - lo > 1:
		var m := (lo + hi) / 2
		if ranks_open(m) > have: hi = m
		else: lo = m
	return hi


## log10 by which enemies are tougher ("hp") or hit harder ("dmg") than the pay of their wave says. The table answers
## everything a company gathers beside levels: upgrade branches, gear, research and Renewal.
static func hardened(wave: int, what: String) -> float:
	var x := beyond(wave)
	if x <= 0.0: return 0.0
	var t: Array = data().hardening[what]
	for i in range(1, t.size()):
		if x <= float(t[i][0]) or i == t.size() - 1:		# past the last entry the last slope goes on
			return lerpf(float(t[i - 1][1]), float(t[i][1]), (x - float(t[i - 1][0])) / (float(t[i][0]) - float(t[i - 1][0])))
	return 0.0


## Tiers of the measured road; later ones follow the prices below.
static func near_tiers() -> int:
	return 1 + int(data().legacy_until) / Content.waves_per_realm


## log10 of the price step between two far tiers paid in Coins: what waves pay more by the time the next one opens.
static func tier_step_log() -> float:
	return float(data().coin_ratio) / float(data().tiers_per_log)


## `v` to the power 1 + p, where only the first `power_reach` orders of magnitude of v earn the bonus.
static func powered(v: BigNum, p: float) -> BigNum:
	if p <= 0.0 or v.signum() <= 0: return v
	return v.mul(BigNum.from_log10(p * minf(v.log10f(), float(data().power_reach))))
