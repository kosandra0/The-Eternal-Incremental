class_name SkyService
extends RefCounted
## Weather over the road. Some stretches of ten waves lie under a sky that favours certain elements and changes the fight.
## The same wave always has the same sky, so it can be seen ahead and planned for.

var game: Node
var state: PlayerState
var active := ""				# the sky over the running wave
var _vane := 1.0				# how much stronger the Weather Vane makes what a sky gives
var _told := 0					# stretch that was announced last, so that a retry says nothing


func _init(g: Node) -> void:
	game = g
	state = g.state
	active = wanted()


## Id of the sky over a wave of the main road, or "".
static func over(wave: int) -> String:
	var d: Dictionary = Content.sky_data
	if wave < int(d.first): return ""
	var n := int(d.length)
	var b := (wave - 1) / n
	if absi(hash(b * 97 + 13)) % 100 >= int(d.share): return ""
	var start := b * n + 1
	var may := Content.skies.keys().filter(func(id: String) -> bool: return int(Content.skies[id].wave) <= start)
	return may[absi(hash(b * 61 + 5)) % may.size()]


static func of(wave: int) -> Dictionary:
	return Content.skies.get(over(wave), {})


## First and last wave of the stretch that holds `wave`.
static func stretch(wave: int) -> Vector2i:
	var n := int(Content.sky_data.length)
	return Vector2i((wave - 1) / n * n + 1, (wave - 1) / n * n + n)


## First wave of the next stretch under a sky, after the one `wave` is in.
static func next_from(wave: int) -> int:
	var w := maxi(stretch(wave).y + 1, int(Content.sky_data.first))
	while over(w).is_empty(): w += int(Content.sky_data.length)
	return w


func wanted() -> String:
	return over(state.wave) if game.mode == "main" else ""


## Called before a wave begins. True when the sky changes and every number has to be worked out again.
func turn() -> bool:
	var id := wanted()
	if id == active: return false
	active = id
	game.stats.dirty = true
	if not id.is_empty():
		var s: Dictionary = Content.skies[id]
		var span := stretch(state.wave)
		if not state.skies.has(id):
			state.skies[id] = 0
			Events.toast.emit("%s until wave %s. %s" % [s.name, NumberFormat.group(span.y), s.rule_text], "info")
		elif _told != span.x: Events.toast.emit("%s until wave %s" % [s.name, NumberFormat.group(span.y)], "info")
		_told = span.x
	Events.sky_changed.emit()
	return true


## A wave was held. Boss waves end a stretch: whoever holds one has seen this sky through.
func credit(wave: int) -> void:
	var id := over(wave)
	if id.is_empty() or not Waves.is_boss(wave): return
	state.skies[id] = int(state.skies.get(id, 0)) + 1
	state.stats["skies_held"] = state.skies.values().filter(func(n: Variant) -> bool: return int(n) > 0).size()


func current() -> Dictionary:
	return Content.skies.get(active, {})


func good(s: Dictionary) -> Dictionary:
	var out := {}
	for k: String in s.mods: out[k] = float(s.mods[k]) * (_vane if float(s.mods[k]) > 0.0 else 1.0)
	return out


## Part of every rebuild of the numbers, before the fighters are worked out.
func apply(ms: ModifierSet) -> void:
	_vane = 1.0 + game.items.relic_rule("vane")
	var s := current()
	if not s.is_empty(): ms.apply(good(s), 1.0, 1.0, s.name)


## What the sky does to the damage of one fighter.
func factor(d: Dictionary) -> float:
	var k := float(current().get("elements", {}).get(d.element, 1.0))
	return 1.0 + (k - 1.0) * _vane if k > 1.0 else k


## [what it strengthens, what it weakens], for the pages.
static func words(s: Dictionary) -> Array[String]:
	var up := PackedStringArray()
	var down := PackedStringArray()
	for e: String in s.elements: (up if float(s.elements[e]) > 1.0 else down).append("%s ×%s" % [e, NumberFormat.f(float(s.elements[e]), 1)])
	return [", ".join(up), ", ".join(down)]
