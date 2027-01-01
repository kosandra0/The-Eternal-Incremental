class_name AchievementService
extends RefCounted
## Checks counters once a second and pays each reward exactly once.

var game: Node
var state: PlayerState


func _init(g: Node) -> void:
	game = g
	state = g.state


func value(a: Dictionary) -> BigNum:
	match a.stat:
		"coins":
			return state.lifetime.get("coins", BigNum.ZERO)
		"damage":
			return state.stat_big("damage")
		"best_wave":
			return BigNum.of(state.best_wave_ever)
		"fighters":
			return BigNum.of(state.fighters.size())
		"unique_bosses":
			return BigNum.of(game.modes.beaten_bosses().size())
		"codex":
			return BigNum.of(state.codex.size())
	return state.stat_big(a.stat)


func progress(a: Dictionary) -> float:
	return clampf(value(a).ratio(BigNum.of(a.target)), 0.0, 1.0)


func check() -> void:
	for a: Dictionary in Content.achievements:
		if state.achievements.has(a.id) or value(a).lt(BigNum.of(a.target)):
			continue
		state.achievements[a.id] = int(Time.get_unix_time_from_system())
		for k: String in a.reward:
			if k == "title":
				state.titles.append(a.reward.title)
			else:
				game.economy.grant(k, BigNum.of(a.reward[k]), "achievement")
		Events.achievement_unlocked.emit(a.id)


static func reward_text(a: Dictionary) -> String:
	var out := PackedStringArray()
	for k: String in a.reward:
		out.append("Title: " + a.reward.title if k == "title" else "%s %s" % [NumberFormat.f(a.reward[k]), Content.currency_name(k, NumberFormat.f(a.reward[k]))])
	return ", ".join(out)
