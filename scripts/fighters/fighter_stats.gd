class_name FighterStats
extends RefCounted
## Final, cached statistics of one deployed or owned fighter. Rebuilt only when a modifier changes.

var id := ""
var def: Dictionary
var dmg: BigNum = BigNum.ONE
var hp: BigNum = BigNum.ONE
var heal: BigNum = BigNum.ZERO
var interval := 1.0
var range := 5.0
var armour := 0.0
var crit := 0.05
var critdmg := 1.6
var crit_hit := 1.0			# multiplier of critical hits (battle plans, visitors)
var plain_hit := 1.0			# and of all others
var pen := 0.0
var cdr := 0.0
var ability := 1.0
var guard := 0.0			# damage reduction
var vs_boss := 0.0
var vs_mark := 0.0
var phase := 0.0			# against bosses below half health
var opener := 0.0
var finisher := 0.0
var execute := 1.0
var burn := 1.0
var chill := 0.0
var buff := 0.0
var debuff := 0.0
var device := 1.0
var summon := 1.0
var summon_life := 0.0
var companion := 1.0
var splash := 0.0
var resist_pen := 0.0
var status_dur := 0.0
var physical := true
var when: Array = []		# conditional damage: [condition, amount, limit]
var evo := 0
var policy := 0


## Sustained theoretical damage per second against one ordinary target, before armour.
func theoretical_dps() -> BigNum:
	var crit_mult := (1.0 - crit) * plain_hit + crit * critdmg * crit_hit
	var basic := crit_mult / interval * pattern_worth(def.get("attack", {}))
	var extra := 0.0
	for a: Dictionary in def.abilities:
		var cd := maxf(1.0, float(a.cd) * (1.0 - cdr))
		for fx: Dictionary in a.fx:
			match fx.type:
				"hit", "line", "aoe", "execute", "chain", "pounce":
					extra += float(fx.coef) * float(fx.get("count", 1)) * ability * crit_mult / cd
				"summon":
					var life := float(fx.life) * (1.0 + summon_life)
					var n := minf(float(fx.cap), life / cd)
					extra += float(fx.coef) / float(fx.interval) * n * (device if fx.kind == "turret" else summon)
				"volley", "rain": extra += float(fx.coef) * float(fx.count) * ability * crit_mult / cd
				"consume", "lifestrike", "sacrifice", "snipe": extra += float(fx.coef) * ability * crit_mult / cd
				"boomerang": extra += float(fx.coef) * 2.0 * ability * crit_mult / cd
				"judge": extra += (float(fx.coef) + float(fx.each) * 2.0) * ability * crit_mult / cd
				"field": extra += float(fx.coef) * float(fx.dur) * ability * crit_mult / cd
				"status":
					if fx.id in ["burn", "poison"]:
						extra += float(fx.power) * burn * minf(1.0, float(fx.dur) / cd)
	var oh: Dictionary = def.passive.get("on_hit", {})
	if oh.get("id", "") in ["burn", "poison"]:
		extra += float(oh.power) * burn
	if def.has("companion"):
		extra += float(def.companion.coef) / float(def.companion.interval) * companion * crit_mult
	return dmg.mulf(basic + extra)


## Damage of a basic attack with a pattern against one enemy, compared with a plain one.
static func pattern_worth(a: Dictionary) -> float:
	match a.get("kind", ""):
		"burst": return float(a.n) * float(a.coef)
		"ramp": return 1.0 + float(a.max) * 0.7
		"heavy": return 1.0 + (float(a.coef) - 1.0) / float(a.every)
		"field": return 1.0 + float(a.coef) * float(a.dur) / float(a.every)
		"bounce": return 1.0 + float(a.coef)
	return 1.0
