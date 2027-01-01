class_name SpeedService
extends RefCounted
## Battle speeds bought once with Coins and kept through every reset. The table lives in data/balance/speeds.json.

enum {SELECTED, OWNED, READY, POOR, LOCKED}

var game: Node
var state: PlayerState


func _init(g: Node) -> void:
	game = g
	state = g.state


func tiers() -> Array:
	return Content.speeds


func tier(x: int) -> Dictionary:
	for t: Dictionary in Content.speeds:
		if int(t.x) == x: return t
	return {}


func owned(x: int) -> bool:
	return x == 1 or state.speeds.any(func(v: Variant) -> bool: return int(v) == x)


func wave_met(x: int) -> bool:
	return state.best_wave_ever >= int(tier(x).get("wave", 0))


func cost(x: int) -> Dictionary:
	return {"coins": BigNum.of(float(tier(x).coins))}


func status(x: int) -> int:
	if owned(x): return SELECTED if game.speed == x else OWNED
	if not wave_met(x): return LOCKED
	return READY if game.economy.can_afford(cost(x)) else POOR


## Why a tier cannot be bought right now, or "".
func reason(x: int) -> String:
	match status(x):
		LOCKED: return "Clear wave %s first. Your best is %d." % [NumberFormat.group(int(tier(x).wave)), state.best_wave_ever]
		POOR: return "You need %s more Coins." % NumberFormat.fmt((cost(x).coins as BigNum).sub(game.economy.balance("coins")).ceilb())
	return ""


func buy(x: int, why: String = "battle speed") -> bool:
	if tier(x).is_empty() or owned(x) or not wave_met(x) or not game.economy.spend(cost(x), why):
		return false
	state.speeds.append(x)
	state.bump("speeds_bought")
	Events.speed_changed.emit()
	return true


func select(x: int) -> bool:
	if tier(x).is_empty() or not owned(x):
		return false
	game.speed = x
	state.speed_sel = x
	Events.speed_changed.emit()
	return true


func fastest() -> int:
	var m := 1
	for t: Dictionary in Content.speeds:
		if owned(int(t.x)): m = maxi(m, int(t.x))
	return m


## The speed a loaded game starts with.
func initial() -> int:
	return state.speed_sel if Settings.get_value("game.default_speed") == "last" and owned(state.speed_sel) else 1
