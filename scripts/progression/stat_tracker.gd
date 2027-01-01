class_name StatTracker
extends RefCounted
## Watches progress for the profile and statistics pages: a live window of the last two minutes, a slow history over
## the whole save, and the best runs. It only reads the game; nothing here changes a result.

const WINDOW := 120				# live samples, one per second
const POINTS := 240				# history points; when full, every second one is dropped and the step doubles
const RUNS := 20
const LIVE := ["damage", "coins", "xp", "kills", "waves"]

## Readable names for the reason codes of the economy. "auto" codes share the name of the same purchase by hand.
const REASONS := {"combat": "Defeated enemies", "wave bonus": "Wave bonuses", "wave": "Wave finds", "elite": "Elite enemies", "boss": "Bosses", "offline": "Time away",
	"outpost": "Outposts", "outpost watch": "Outpost during side modes", "expedition": "Expeditions", "mining": "Mining", "milestone": "Milestones", "achievement": "Achievements",
	"dismantle": "Dismantled structures", "research refund": "Returned research", "rebirth": "Rebirth", "ascension": "Ascension", "transcendence": "Transcendence", "salvage": "Salvaged gear",
	"level": "Fighter levels", "upgrade": "Upgrades", "gate": "Gate", "speed": "Battle speeds", "battle speed": "Battle speeds", "recruit": "Recruiting", "evolve": "Evolutions",
	"fighter ascension": "Fighter ascensions", "retune": "Retuned gear", "item rank": "Gear ranks", "craft": "Crafted gear", "relic": "Relics", "perk": "Renewal perks",
	"build": "New structures", "structure level": "Structure levels", "structure craft": "Master crafts", "headquarters": "Headquarters", "restoration": "Restoration works", "research": "Research", "festival": "Events", "pack": "Expansions"}

var game: Node
var state: PlayerState
var ring: Array = []			# [seconds, damage, coins, xp, kills, waves]
var _clock := 0.0
var _acc := 0.0


func _init(g: Node) -> void:
	game = g
	state = g.state


func process(dt: float) -> void:
	_clock += dt
	_acc += dt
	if _acc < 1.0: return
	_acc = 0.0
	ring.append(_now())
	if ring.size() > WINDOW + 1: ring.pop_front()
	var step := float(state.timeline_step)
	if state.timeline.is_empty() or state.playtime - float(state.timeline[-1][0]) >= step: _mark()


func _now() -> Array:
	return [_clock, state.stat_big("damage"), state.lifetime.get("coins", BigNum.ZERO), state.lifetime.get("fighter_xp", BigNum.ZERO),
		state.stat_big("kills"), state.stat_big("waves")]


## Forgets the live window, so that a payout for time away does not look like a rate.
func restart() -> void:
	ring.clear()


## Change of one counter per second over the last `seconds`.
func rate(what: String, seconds: float = 60.0) -> BigNum:
	if ring.size() < 2: return BigNum.ZERO
	var i := LIVE.find(what) + 1
	var last: Array = ring[-1]
	var first: Array = ring[0]
	for r: Array in ring:
		first = r
		if last[0] - r[0] <= seconds: break
	var t: float = last[0] - first[0]
	return BigNum.ZERO if t <= 0.0 else (last[i] as BigNum).sub(first[i]).mulf(1.0 / t)


## Sources (`gain`) or uses of a currency since the game was opened: [[name, amount]], largest first.
func flow(id: String, gain: bool) -> Array:
	var sum := {}
	for r: Array in game.economy.shares(id, gain):
		var n := reason_name(r[0])
		sum[n] = (sum.get(n, BigNum.ZERO) as BigNum).add(r[1])
	var out := sum.keys().map(func(n: String) -> Array: return [n, sum[n]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as BigNum).gt(b[1]))
	return out


static func reason_name(r: String) -> String:
	var code := r.trim_prefix("auto ")
	return REASONS.get(code, Content.modes[code].name if Content.modes.has(code) else code.capitalize())


## Points of a live chart: [seconds before now, value per second], smoothed over five samples.
func series(what: String) -> Array:
	var i := LIVE.find(what) + 1
	var out := []
	for k in range(5, ring.size()):
		var a: Array = ring[k - 5]
		var b: Array = ring[k]
		out.append([b[0] - ring[-1][0], (b[i] as BigNum).sub(a[i]).mulf(1.0 / maxf(0.001, b[0] - a[0]))])
	return out


# --- history --------------------------------------------------------------------------------

## [seconds played, best wave, log10 of squad damage, log10 of Coins ever earned, fighters owned]
func _mark() -> void:
	state.timeline.append([snappedf(state.playtime, 1.0), state.best_wave_ever, snappedf(_log(game.stats.squad_dps()), 0.001),
		snappedf(_log(state.lifetime.get("coins", BigNum.ZERO)), 0.001), state.fighters.size()])
	if state.timeline.size() > POINTS:
		var thin := []
		for i in state.timeline.size():
			if i % 2 == 0: thin.append(state.timeline[i])
		state.timeline = thin
		state.timeline_step = float(state.timeline_step) * 2.0


static func _log(v: BigNum) -> float:
	return v.log10f() if v.signum() > 0 else 0.0


## Called just before a reset: the run that ends is written into the list of best runs.
func close_run(layer: String) -> void:
	if state.best_wave < 1: return
	state.runs.append({"at": int(Time.get_unix_time_from_system()), "layer": layer, "wave": state.best_wave, "time": roundf(state.run_time)})
	state.runs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.wave) > int(b.wave) if int(a.wave) != int(b.wave) else float(a.time) < float(b.time))
	if state.runs.size() > RUNS: state.runs.resize(RUNS)


# --- profile --------------------------------------------------------------------------------

func rank() -> Dictionary:
	var out: Dictionary = Content.ranks[0]
	for r: Dictionary in Content.ranks:
		if state.best_wave_ever >= int(r.wave): out = r
	return out


func next_rank() -> Dictionary:
	for r: Dictionary in Content.ranks:
		if int(r.wave) > state.best_wave_ever: return r
	return {}


## Fighter shown on the profile: the chosen one, else the strongest on the field.
func face() -> String:
	var f: String = state.flags.get("profile_face", "")
	if state.fighters.has(f): return f
	var ids := strongest(1)
	return ids[0] if ids.size() > 0 else ""


func strongest(n: int) -> Array:
	var key := {}
	for id: String in state.fighters: key[id] = _log(game.stats.fighter(id).theoretical_dps())
	var ids: Array = key.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return key[a] > key[b])
	return ids.slice(0, n)


## [name, have, all] for everything that can be collected.
func collections() -> Array:
	var kinds := {}
	for k: String in state.structures: kinds[state.structures[k].type] = true
	var seen := func(from: Dictionary) -> int: return from.keys().filter(func(id: String) -> bool: return state.codex.has(id)).size()
	return [["Fighters", state.fighters.size(), Content.fighters.size()], ["Enemies met", seen.call(Content.enemies), Content.enemies.size()],
		["Bosses met", seen.call(Content.bosses), Content.bosses.size()], ["Field notes", Game.notes.learned(), 5 * (Content.enemies.size() + Content.bosses.size())], ["Achievements", state.achievements.size(), Content.achievements.size()],
		["Turning points", state.milestones.size(), Content.milestones.size()], ["Structures known", seen.call(Content.structures), Content.structures.size()],
		["Relics", state.relics.size(), Content.relics.size()], ["Battle speeds", state.speeds.size() + 1, Content.speeds.size()],
		["Themes", Content.themes.keys().filter(func(id: String) -> bool: return UI.theme_open(id)).size(), Content.themes.size()]]


## [mode name, text] for every mode with a record.
func records() -> Array:
	var out := []
	for m: String in Content.modes:
		var p: Dictionary = state.modes.get(m, {})
		if int(p.get("best", 0)) < 1: continue
		var say: String = {"endless": "Wave %s", "boss_rush": "%s bosses", "survival": "%s seconds", "hunt": "Rank %s", "rift": "Depth %s", "delve": "Room %s", "citadel": "Floor %s",
			"gauntlet": "%s bosses", "crucible": "%s waves"}.get(m, "%s")
		out.append([Content.modes[m].name, say % NumberFormat.group(int(p.best))])
	return out


## Plain text for sharing. It holds nothing but game progress and the name the player typed.
func summary() -> String:
	var s := state
	var t := PackedStringArray(["%s, %s" % [s.name, rank().name], "The Eternal Incremental %s" % ProjectSettings.get_setting("application/config/version"),
		"Best wave %s  |  Rebirths %d  |  Played %s" % [NumberFormat.group(s.best_wave_ever), s.rebirths_total, NumberFormat.duration(s.playtime)],
		"Squad damage %s per second" % NumberFormat.fmt(game.stats.squad_dps())])
	var c := PackedStringArray()
	for x: Array in collections(): c.append("%s %s/%s" % [x[0], NumberFormat.group(x[1]), NumberFormat.group(x[2])])
	t.append(", ".join(c))
	for x: Array in records(): t.append("%s: %s" % x)
	return "\n".join(t)
