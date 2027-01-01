class_name MilestoneService
extends RefCounted
## Turning points of the road. Each fires once, pays once and stays recorded in the save.

var game: Node
var state: PlayerState


func _init(g: Node) -> void:
	game = g
	state = g.state


func reached(id: String) -> bool:
	return state.milestones.has(id)


## `quiet`: used when a save is opened, for points that were passed in an older version.
func check(quiet: bool = false) -> int:
	var n := 0
	for m: Dictionary in Content.milestones:
		if int(m.wave) > state.best_wave_ever: break
		if state.milestones.has(m.id): continue
		state.milestones[m.id] = int(Time.get_unix_time_from_system())
		for c: String in m.rewards:
			game.economy.grant(c, BigNum.of(float(m.rewards[c])), "milestone")
		n += 1
		if not quiet: Events.milestone_reached.emit(m.id)
	if n > 0: game.mark_dirty()		# sets and deep mastery hang on milestones
	return n


func next() -> Dictionary:
	for m: Dictionary in Content.milestones:
		if int(m.wave) > state.best_wave_ever: return m
	return {}


# --- World Restoration ------------------------------------------------------------------

func restoration_open() -> bool:
	return state.best_wave_ever >= 4000


func project_level(id: String) -> int:
	return int(state.world.get(id, 0))


func project_cost(id: String) -> Dictionary:
	var p: Dictionary = Content.restoration[id]
	return EconomyService.costs(p.cost, BigNum.powi(p.growth, project_level(id)))


func project_done(id: String) -> bool:
	return project_level(id) >= int(Content.restoration[id].max)


func restore(id: String) -> bool:
	if not restoration_open() or project_done(id) or not game.economy.spend(project_cost(id), "restoration"):
		return false
	state.world[id] = project_level(id) + 1
	state.bump("restored")
	game.mark_dirty()
	Events.world_changed.emit()
	return true
