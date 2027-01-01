class_name FestivalService
extends RefCounted
## Events. A calendar that never ends brings one event a week; each returns after a full round, so nothing is lost by
## missing one. Whoever takes part gets the event's effect on the main road, goals that pay ribbons, and an event battle.

static var shift_days := 0			# tests look at other days with this

var game: Node
var state: PlayerState
var active := ""					# event whose effect counts now
var _t := 0.0


func _init(g: Node) -> void:
	game = g
	state = g.state
	active = wanted()


# --- calendar -------------------------------------------------------------------------------

## Local time in days since 1970, with the time of day as the fraction.
static func now() -> float:
	var bias := float(Time.get_time_zone_from_system().bias) * 60.0
	return (Time.get_unix_time_from_system() + bias) / 86400.0 + shift_days


static func first_day() -> int:
	return int(Time.get_unix_time_from_datetime_string(Content.festival_data.first_day)) / 86400


## Number of the week in the calendar. Each number stands for one edition of one event.
static func slot(day: float) -> int:
	return floori((day - first_day()) / float(Content.festival_data.slot))


static func of_slot(n: int) -> Dictionary:
	var all: Array = Content.festivals.values()
	return all[posmod(n, all.size())]


static func starts(n: int) -> int:
	return first_day() + n * int(Content.festival_data.slot)


static func ends(n: int) -> int:
	return starts(n) + int(Content.festival_data.days)


## The edition that runs now, or -1 on the day of rest between two events.
static func running() -> int:
	var d := now()
	var n := slot(d)
	return n if d < float(ends(n)) and n >= 0 else -1


## The next editions that have not begun, soonest first.
static func upcoming(n: int) -> Array:
	var from := maxi(0, slot(now()) + 1)
	return range(from, from + n)


static func day_text(day: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(day * 86400)
	return "%d %s" % [d.day, ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][int(d.month) - 1]]


# --- taking part ----------------------------------------------------------------------------

func open() -> bool:
	return state.best_wave_ever + 1 >= int(Content.festival_data.wave)


func joined() -> bool:
	return running() >= 0 and int(state.festival.get("edition", -1)) == running()


func event() -> Dictionary:
	var n := running()
	return of_slot(n) if n >= 0 else {}


func wanted() -> String:
	return event().id if joined() else ""


func join() -> bool:
	if not open() or running() < 0 or joined(): return false
	var base := {}
	for g: Dictionary in event().goals: base[g.stat] = state.stat_big(g.stat).to_save()
	state.festival.merge({"edition": running(), "base": base, "done": [], "battles": 0}, true)
	state.bump("festivals_joined")
	turn()
	Events.festival_changed.emit()
	return true


## Puts the event's effect in force or takes it away. Called often; acts only on a change.
func turn() -> void:
	var id := wanted()
	if id == active: return
	active = id
	game.mark_dirty()


func apply(ms: ModifierSet) -> void:
	if not active.is_empty(): ms.apply(Content.festivals[active].mods, 1.0, 1.0, Content.festivals[active].name)
	for id: String in keepsakes():
		if Content.festivals.has(id): ms.apply(Content.festivals[id].keepsake.mods, float(level(id)), 1.0, Content.festivals[id].keepsake.name)


# --- goals ----------------------------------------------------------------------------------

func count(i: int) -> int:
	if not joined(): return 0
	var g: Dictionary = event().goals[i]
	if is_done(i): return int(g.n)
	if g.stat == "battles": return mini(int(g.n), int(state.festival.get("battles", 0)))
	var from := BigNum.parse_save(state.festival.get("base", {}).get(g.stat, "0"))
	return clampi(int(state.stat_big(g.stat).sub(from if from != null else BigNum.ZERO).to_float()), 0, int(g.n))


func is_done(i: int) -> bool:
	return (state.festival.get("done", []) as Array).any(func(x: Variant) -> bool: return int(x) == i)


static func goal_text(g: Dictionary) -> String:
	return (g.text as String).replace("{n}", NumberFormat.group(int(g.n)))


## Reached goals pay at once: nothing waits to be collected and nothing can be forgotten.
func check() -> void:
	if not joined(): return
	var ev := event()
	for i in ev.goals.size():
		if is_done(i) or count(i) < int(ev.goals[i].n): continue
		state.festival.done.append(i)
		var pay := BigNum.of(ceilf(float(ev.goals[i].pay) * game.modes.trials.scale()))
		game.economy.grant("festival_ribbons", pay, "festival")
		Events.toast.emit("%s: %s. +%s Ribbons" % [ev.name, goal_text(ev.goals[i]), UI.num(pay)], "unlock")
		if state.festival.done.size() == ev.goals.size(): _keepsake(ev)
		Events.festival_changed.emit()


func _keepsake(ev: Dictionary) -> void:
	var k: Dictionary = keepsakes()
	k[ev.id] = mini(int(Content.festival_data.keepsake_max), level(ev.id) + 1)
	state.festival["keepsakes"] = k
	state.stats["keepsakes"] = k.size()
	game.mark_dirty()
	Events.unlock_reached.emit("Keepsake: %s" % ev.keepsake.name, "events")


func keepsakes() -> Dictionary:
	return state.festival.get("keepsakes", {})


func level(id: String) -> int:
	return int(keepsakes().get(id, 0))


func battle_won() -> void:
	state.bump("festival_battles")
	if joined(): state.festival["battles"] = int(state.festival.get("battles", 0)) + 1


# --- reminders ------------------------------------------------------------------------------

func reminds(id: String) -> bool:
	return id in state.festival.get("remind", [])


func remind(id: String, on: bool) -> void:
	var r: Array = state.festival.get("remind", [])
	r.erase(id)
	if on: r.append(id)
	state.festival["remind"] = r


## True while an event runs that the player has not looked at yet.
func fresh() -> bool:
	return open() and running() >= 0 and int(state.festival.get("seen", -1)) != running()


func process(dt: float) -> void:
	_t += dt
	if _t < 1.0: return
	_t = 0.0
	turn()
	check()
	var n := running()
	if not open() or n < 0 or int(state.festival.get("told", -1)) == n: return
	state.festival["told"] = n
	if reminds(event().id) or not state.festival.has("edition"): Events.unlock_reached.emit("%s has begun" % event().name, "events")
