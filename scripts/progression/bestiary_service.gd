class_name BestiaryService
extends RefCounted
## What the outpost learns about enemies by defeating them. Each kind has five field notes; every note adds a little to
## the damage of fighters against that kind. Nothing resets them.

const STEPS := {"enemy": [50, 500, 5000, 50000, 500000], "elite": [10, 100, 1000, 10000, 100000], "boss": [1, 10, 50, 250, 1000]}
const GAIN := {"enemy": 0.01, "elite": 0.01, "boss": 0.02}

var state: PlayerState


func _init(g: Node) -> void:
	state = g.state


static func kind(id: String) -> String:
	if Content.bosses.has(id): return "boss"
	return "elite" if Content.enemies.get(id, {}).get("elite", false) else "enemy"


## Defeats counted since 1.8.0.
func count(id: String) -> int:
	return int(state.notes.get(id, 0))


func rank(id: String) -> int:
	return rank_at(kind(id), count(id))


static func rank_at(k: String, n: int) -> int:
	return (STEPS[k] as Array).filter(func(s: int) -> bool: return n >= s).size()


## Defeats at which the next note is learned, 0 when all five are known.
func next_at(id: String) -> int:
	var r := rank(id)
	return STEPS[kind(id)][r] if r < 5 else 0


## Extra damage of fighters against this kind, as a share.
func bonus(id: String) -> float:
	return rank(id) * float(GAIN[kind(id)])


func learned() -> int:
	var n := 0
	for id: String in state.notes: n += rank(id)
	return n


## Adds defeats; returns the notes learned by them.
func add(id: String, n: int) -> int:
	if n <= 0 or not (Content.enemies.has(id) or Content.bosses.has(id)): return 0
	var before := rank(id)
	state.notes[id] = count(id) + n
	var got := rank(id) - before
	if got > 0:
		state.bump("field_notes", got)
		Events.toast.emit("Field note %d of 5: %s\nFighters deal %d%% more damage to it." % [rank(id), called(id), roundi(bonus(id) * 100.0)], "info")
	return got


## {id: share} for the battle.
func bonuses() -> Dictionary:
	var out := {}
	for id: String in state.notes:
		var b := bonus(id)
		if b > 0.0: out[id] = b
	return out


static func called(id: String) -> String:
	return Content.bosses[id].name if Content.bosses.has(id) else Content.enemies[id].name


## Names of the realms where an enemy or boss lives.
static func homes(id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for r: Dictionary in Content.realms:
		if id in r.pool or id in r.bosses: out.append(r.name)
	return out
