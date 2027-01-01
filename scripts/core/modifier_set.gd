class_name ModifierSet
extends RefCounted
## Collected bonuses. Additive values with the same key sum; "x:" keys form a separate multiplier group.
## total(key) = max(0, 1 + sum) * product

## Bonuses that are used as ordinary numbers stop here, so that a product of four of them still fits into a float.
## Values used through total() have no such limit.
const FLOAT_LIMIT := 1e75
const SUM_LIMIT := 1e300

var adds: Dictionary = {}
var mults: Dictionary = {}
var sources: Dictionary = {}
var track_sources := false


func add(key: String, value: float, source: String = "") -> void:
	if value == 0.0:
		return
	adds[key] = minf(SUM_LIMIT, float(adds.get(key, 0.0)) + value)
	if track_sources and not source.is_empty():
		_note(key, source, StatNames.describe(key, value), false, value)


func mul(key: String, value: BigNum, source: String = "") -> void:
	mults[key] = value if not mults.has(key) else (mults[key] as BigNum).mul(value)
	if track_sources and not source.is_empty():
		_note(key, source, "×" + NumberFormat.fmt(value, 2), true, value.log10f() if value.signum() > 0 else 0.0)


## Applies a content dictionary such as {"dmg:all": 0.1, "x:coin_gain": 0.5} at a level.
func apply(mods: Dictionary, level: float = 1.0, scale: float = 1.0, source: String = "") -> void:
	for k: String in mods:
		var v := float(mods[k]) * scale
		if k.begins_with("x:"):
			mul(k.substr(2), BigNum.powi(1.0 + v, level), source)
		else:
			add(k, v * level, source)


func sum(key: String) -> float:
	return adds.get(key, 0.0)


func total(key: String) -> BigNum:
	var a := maxf(0.0, 1.0 + float(adds.get(key, 0.0)))
	if mults.has(key):
		return (mults[key] as BigNum).mulf(a)
	return BigNum.of(a)


func totalf(key: String) -> float:
	return minf(FLOAT_LIMIT, total(key).to_float())


## Remaining share of a price after bounded discounts.
func discount(key: String, cap: float) -> float:
	return 1.0 - minf(cap, float(adds.get(key, 0.0)))


## [source, text, whether it multiplies, its size: the share added, or the log10 of the factor]
func _note(key: String, source: String, text: String, times: bool, amount: float) -> void:
	if not sources.has(key):
		sources[key] = []
	sources[key].append([source, text, times, amount])
