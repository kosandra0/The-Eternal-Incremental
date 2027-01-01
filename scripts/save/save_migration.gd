class_name SaveMigration
extends RefCounted
## Converts older schemas step by step. Schema 1 is the first released format.
## Add one function per step: `_from_1(d) -> d` for schema 1 to 2, with a fixture in tests/fixtures.


static func migrate(d: Dictionary, from_schema: int) -> Dictionary:
	var s := maxi(0, from_schema)
	if s == 0:
		d = _from_0(d)
		s = 1
	if s == 1:
		d = _from_1(d)
	return d


## Schema 1 (version 1.0.0): every speed was free, no lane was remembered and milestones were not recorded.
## Nothing the player owned is changed; the new fields start with safe values. Milestones that were already
## passed are marked as reached by Game.adopt_milestones, so their rewards and messages come once.
static func _from_1(d: Dictionary) -> Dictionary:
	for pair: Array in [["speeds", []], ["speed_sel", 1], ["lane_sel", 0], ["milestones", {}], ["marks", {}], ["world", {}]]:
		if not d.has(pair[0]):
			d[pair[0]] = pair[1]
	return d


## Schema 0: pre-release test saves stored currencies as plain numbers.
static func _from_0(d: Dictionary) -> Dictionary:
	for key: String in ["currencies", "lifetime", "spent"]:
		var src: Variant = d.get(key, {})
		var out := {}
		if src is Dictionary:
			for k: String in src:
				out[k] = BigNum.of(float(src[k])).to_save() if src[k] is float or src[k] is int else src[k]
		d[key] = out
	return d
