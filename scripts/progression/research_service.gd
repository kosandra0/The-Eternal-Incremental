class_name ResearchService
extends RefCounted
## Timed research in real time. Progress continues offline (see IdleService).

var game: Node
var state: PlayerState


func _init(g: Node) -> void:
	game = g
	state = g.state


func desks() -> int:
	return 1 + (1 if state.hq.get("observatory", 0) >= 5 else 0)


func level(id: String) -> int:
	return state.research.get(id, 0)


func open() -> bool:
	return state.hq.get("research_lodge", 0) > 0


func cost(id: String) -> Dictionary:
	var n: Dictionary = Content.research[id]
	var disc: float = game.stats.mods.discount("research_cost", 0.5)
	return {"arcane_dust": BigNum.powi(n.cost_growth, level(id)).mulf(float(n.cost) * disc).ceilb()}


func duration(id: String) -> float:
	var n: Dictionary = Content.research[id]
	return float(n.time) * pow(float(n.time_growth), level(id)) / maxf(0.1, game.stats.mods.totalf("research_speed"))


func running(id: String) -> Dictionary:
	for q: Dictionary in state.research_queue:
		if q.id == id:
			return q
	return {}


func lock_reason(id: String) -> String:
	var n: Dictionary = Content.research[id]
	if not open():
		return "Build the Research Lodge"
	if state.best_wave_ever + 1 < int(n.wave):
		return "Reach wave %d" % int(n.wave)
	if n.requires != null and level(n.requires) < 1:
		return "Needs " + Content.research[n.requires].name
	if level(id) >= int(n.max):
		return "Complete"
	return ""


func start(id: String) -> String:
	var r := lock_reason(id)
	if not r.is_empty():
		return r
	if not running(id).is_empty():
		return "Already in progress."
	if state.research_queue.size() >= desks():
		return "Every research desk is busy."
	if not game.economy.spend(cost(id), "research"):
		return "Not enough Arcane Dust."
	var t := duration(id)
	state.research_queue.append({"id": id, "left": t, "total": t})
	Events.research_changed.emit()
	return ""


## Stops a project and returns its full price.
func cancel(id: String) -> void:
	var q := running(id)
	if q.is_empty():
		return
	state.research_queue.erase(q)
	var c := cost(id)
	for k: String in c:
		game.economy.grant(k, c[k], "research refund")
	Events.research_changed.emit()


func advance(seconds: float) -> Array[String]:
	var done: Array[String] = []
	for q: Dictionary in state.research_queue.duplicate():
		q.left = float(q.left) - seconds
		if q.left <= 0.0:
			state.research_queue.erase(q)
			state.research[q.id] = level(q.id) + 1
			state.bump("research")
			done.append(q.id)
	if done.size() > 0:
		game.mark_dirty()
		for id in done:
			Events.research_completed.emit(id)
		Events.research_changed.emit()
	return done
