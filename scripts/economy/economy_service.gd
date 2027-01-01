class_name EconomyService
extends RefCounted
## The only code that changes currency balances. Every change is atomic and carries a reason code.

const LEDGER_SIZE := 60

var state: PlayerState
var ledger: Array = []		# [reason, currency, text] newest last; diagnostics only
var totals := {true: {}, false: {}}		# gained and spent since the game was opened: {currency: {reason: amount}}; never saved
var _batch := {}


func _init(s: PlayerState) -> void:
	state = s


func balance(id: String) -> BigNum:
	return state.currencies.get(id, BigNum.ZERO)


func grant(id: String, amount: BigNum, reason: String) -> bool:
	if amount == null or amount.signum() < 0 or not Content.currencies.has(id):
		push_warning("Rejected grant of %s (%s)" % [id, reason])
		return false
	if amount.is_zero():
		return true
	state.currencies[id] = balance(id).add(amount)
	state.lifetime[id] = (state.lifetime.get(id, BigNum.ZERO) as BigNum).add(amount)
	_log(reason, id, amount, true)
	Events.currency_changed.emit(id)
	return true


func can_afford(cost: Dictionary) -> bool:
	for id: String in cost:
		if balance(id).lt(cost[id]):
			return false
	return true


## Takes every part of the price or nothing.
func spend(cost: Dictionary, reason: String) -> bool:
	for id: String in cost:
		var c: BigNum = cost[id]
		if c == null or c.signum() < 0 or balance(id).lt(c):
			return false
	for id: String in cost:
		var c: BigNum = cost[id]
		if c.is_zero():
			continue
		var left := balance(id).sub(c)
		state.currencies[id] = left if left.signum() >= 0 else BigNum.ZERO
		state.spent[id] = (state.spent.get(id, BigNum.ZERO) as BigNum).add(c)
		_log(reason, id, c, false)
		Events.currency_changed.emit(id)
	return true


func reset(id: String) -> void:
	state.currencies[id] = BigNum.ZERO
	Events.currency_changed.emit(id)


func _log(reason: String, id: String, amount: BigNum, gain: bool) -> void:
	var by: Dictionary = totals[gain]
	if not by.has(id): by[id] = {}
	by[id][reason] = amount if not by[id].has(reason) else (by[id][reason] as BigNum).add(amount)
	if ledger.size() > 0 and ledger[-1][0] == reason and ledger[-1][1] == id and ledger[-1][3] == gain:
		ledger[-1][2] = (ledger[-1][2] as BigNum).add(amount)
		return
	ledger.append([reason, id, amount, gain])
	if ledger.size() > LEDGER_SIZE:
		ledger.pop_front()


## Where a currency came from or went since the game was opened: [[reason, amount]], largest first.
func shares(id: String, gain: bool) -> Array:
	var by: Dictionary = (totals[gain] as Dictionary).get(id, {})
	var out := by.keys().map(func(r: String) -> Array: return [r, by[r]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as BigNum).gt(b[1]))
	return out


static func costs(d: Dictionary, mult: BigNum = null) -> Dictionary:
	var o := {}
	for k: String in d:
		var b := BigNum.of(float(d[k]))
		o[k] = (b.mul(mult) if mult != null else b).ceilb()
	return o


static func cost_text(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for k: String in cost:
		parts.append("%s %s" % [NumberFormat.fmt(cost[k]), Content.currency_name(k, NumberFormat.fmt(cost[k]))])
	return " + ".join(parts) if parts.size() > 0 else "Free"
