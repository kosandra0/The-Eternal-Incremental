class_name AnalyticsService
extends RefCounted
## The player's own analysis of their play: totals per day, sources and uses of every resource, the shape of runs and the
## places where the line broke. Everything stays in the save on this computer; nothing is sent anywhere.
## The player decides what is recorded, for how long, and may delete or export any part.

## [id, name, unit]; the order is the order in a day's record, so new ones go to the end.
const COUNTS := [["play", "Time played", "time"], ["waves", "Waves cleared", ""], ["kills", "Enemies defeated", ""], ["elites", "Elites defeated", ""], ["bosses", "Bosses defeated", ""],
	["defeats", "Defeats", ""], ["coins", "Coins earned", ""], ["xp", "Fighter XP earned", ""], ["damage", "Damage dealt", ""], ["levels", "Fighter levels bought", ""],
	["upgrades", "Upgrade ranks bought", ""], ["crits", "Critical hits", ""]]
const PERIODS := ["Session", "Today", "7 days", "30 days", "This run", "All time"]
const PARTS := {"days": ["Totals per day", "Time, waves, enemies, resources and damage of each day."], "flows": ["Sources and uses", "Where every resource came from and what it was spent on."],
	"curve": ["Shape of runs", "How fast a run went forward, so that it can be compared with your best one."], "falls": ["Defeats", "The last forty places where the line broke."]}
const KEEP := [7, 30, 90, 365]
const FALLS := 40
const CURVE := 120
const PINS := ["play", "waves", "kills", "bosses", "coins", "damage"]
## Figures made of two counters: [name, first, second, factor, unit]
const RATES := {"r_waves": ["Waves per hour", "waves", "play", 3600.0], "r_kills": ["Enemies per minute", "kills", "play", 60.0], "r_coins": ["Coins per minute", "coins", "play", 60.0],
	"r_defeats": ["Defeats per 100 waves", "defeats", "waves", 100.0], "r_kpw": ["Enemies per wave", "kills", "waves", 1.0], "r_dps": ["Damage per second played", "damage", "play", 1.0]}

var game: Node
var state: PlayerState
var data: Dictionary
var _seen: Array = []			# counters at the last look
var _start: Array = []			# counters when the game was opened
var _today: Array = []
var _date := ""
var _flow_seen := {true: {}, false: {}}
var _t := 0.0


func _init(g: Node) -> void:
	game = g
	state = g.state
	data = state.analytics
	for k: String in ["record", "days", "flows"]:
		if not data.get(k) is Dictionary: data[k] = {}
	for k: String in ["falls", "curve", "best_curve", "run0"]:
		if not data.get(k) is Array: data[k] = []
	if not data.get("pins") is Array: data["pins"] = PINS.duplicate()
	data["pins"] = data.pins.filter(func(x: Variant) -> bool: return x is String and (index(x) >= 0 or RATES.has(x)))
	data["keep"] = int(data.get("keep", 30)) if int(data.get("keep", 30)) in KEEP else 30
	_seen = read()
	_start = _seen.duplicate()
	if data.run0.size() != COUNTS.size():
		data["run0"] = _pack(_seen)
		data["run_partial"] = state.best_wave > 0


static func index(id: String) -> int:
	for i in COUNTS.size():
		if COUNTS[i][0] == id: return i
	return -1


static func today() -> String:
	return Time.get_date_string_from_system()


func records(part: String) -> bool:
	return data.record.get(part, true)


func set_record(part: String, on: bool) -> void:
	data.record[part] = on


# --- reading --------------------------------------------------------------------------------

## All counters as they stand now, in the order of COUNTS.
func read() -> Array:
	var out := []
	for c: Array in COUNTS:
		match c[0]:
			"play": out.append(BigNum.of(state.playtime))
			"coins": out.append(state.lifetime.get("coins", BigNum.ZERO))
			"xp": out.append(state.lifetime.get("fighter_xp", BigNum.ZERO))
			_: out.append(state.stat_big(c[0]))
	return out


static func _less(a: Array, b: Array) -> Array:
	var out := []
	for i in a.size():
		var d := (a[i] as BigNum).sub(b[i])
		out.append(d if d.signum() > 0 else BigNum.ZERO)
	return out


static func _plus(a: Array, b: Array) -> Array:
	var out := []
	for i in a.size(): out.append((a[i] as BigNum).add(b[i]))
	return out


static func _zero() -> Array:
	return COUNTS.map(func(_c: Array) -> BigNum: return BigNum.ZERO)


static func _pack(a: Array) -> Array:
	return a.map(func(b: BigNum) -> String: return b.to_save())


## A stored day. Shorter ones come from an older version, damaged entries count as nothing.
static func _open(v: Variant) -> Array:
	var out := _zero()
	if v is Array:
		for i in mini(v.size(), out.size()):
			var b := BigNum.parse_save(v[i]) if v[i] is String else null
			if b != null: out[i] = b
	return out


## Totals of one period, in the order of COUNTS.
func totals(period: String) -> Array:
	match period:
		"Session": return _less(read(), _start)
		"This run": return _less(read(), _open(data.run0))
		"Today": return _day(today())
		"7 days", "30 days":
			var out := _zero()
			for d: String in last_days(int(period.get_slice(" ", 0))): out = _plus(out, _day(d))
			return out
	return read()


func _day(d: String) -> Array:
	return _today if d == _date and not _today.is_empty() else _open(data.days.get(d))


## Dates of the last n days, oldest first, whether something was recorded or not.
static func last_days(n: int) -> Array:
	var t := int(Time.get_unix_time_from_datetime_string(today()))
	return range(n - 1, -1, -1).map(func(k: int) -> String: return Time.get_date_string_from_unix_time(t - k * 86400))


## [[date, value]] of one counter for a chart.
func day_series(id: String, n: int) -> Array:
	var i := index(id)
	return last_days(n).map(func(d: String) -> Array: return [d, _day(d)[i]])


static func figure_name(id: String) -> String:
	return RATES[id][0] if RATES.has(id) else COUNTS[index(id)][1]


## One figure of a period as text.
static func figure(id: String, t: Array) -> String:
	if RATES.has(id):
		var r: Array = RATES[id]
		var by: BigNum = t[index(r[2])]
		if by.signum() <= 0: return "–"
		var v := (t[index(r[1])] as BigNum).div(by).mulf(r[3])
		return NumberFormat.f(v.to_float(), 1) if v.lt(BigNum.of(1000)) else UI.num(v)
	var v: BigNum = t[index(id)]
	return NumberFormat.duration(v.to_float()) if COUNTS[index(id)][2] == "time" else UI.num(v)


# --- recording ------------------------------------------------------------------------------

func process(dt: float) -> void:
	_t += dt
	if _t < 5.0: return
	_t = 0.0
	flush()


func flush() -> void:
	var now := read()
	var step := _less(now, _seen)
	_seen = now
	var d := today()
	if d != _date:
		_date = d
		_today = _open(data.days.get(d))
		_forget_old()
	if records("days") and step.any(func(b: BigNum) -> bool: return b.signum() > 0):
		_today = _plus(_today, step)
		data.days[d] = _pack(_today)
	_flows()


func _forget_old() -> void:
	var keep := last_days(int(data.keep))
	for d: String in data.days.keys():
		if d < keep[0]: data.days.erase(d)


## The economy counts per reason since the game was opened; what is new since the last look is added here.
func _flows() -> void:
	var on := records("flows")
	for gain: bool in [true, false]:
		var all: Dictionary = game.economy.totals[gain]
		var seen: Dictionary = _flow_seen[gain]
		for id: String in all:
			if not seen.has(id): seen[id] = {}
			for r: String in all[id]:
				var v: BigNum = all[id][r]
				var had: BigNum = seen[id].get(r, BigNum.ZERO)
				if v.eq(had): continue
				seen[id][r] = v
				if not on: continue
				var f: Dictionary = data.flows.get_or_add(id, {})
				var side: Dictionary = f.get_or_add("in" if gain else "out", {})
				var key := r.trim_prefix("auto ")
				var old := BigNum.parse_save(side.get(key, "0"))
				side[key] = (old if old != null else BigNum.ZERO).add(v.sub(had)).to_save()


## [[name, amount]] since recording began, largest first.
func flow(id: String, gain: bool) -> Array:
	flush()
	var side: Dictionary = data.flows.get(id, {}).get("in" if gain else "out", {})
	var sum := {}
	for r: String in side:
		var b := BigNum.parse_save(side[r])
		var n := StatTracker.reason_name(r)
		if b != null: sum[n] = (sum.get(n, BigNum.ZERO) as BigNum).add(b)
	var out := sum.keys().map(func(n: String) -> Array: return [n, sum[n]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as BigNum).gt(b[1]))
	return out


## A wave was cleared: the line of this run gets a point when it went farther than before.
func passed() -> void:
	if not records("curve"): return
	var c: Array = data.curve
	if not c.is_empty() and state.best_wave <= int(c[-1][1]): return
	c.append([roundf(state.run_time), state.best_wave])
	if c.size() > CURVE:
		var thin := []
		for i in c.size():
			if i % 2 == 0 or i == c.size() - 1: thin.append(c[i])
		data["curve"] = thin


## Called just before a reset.
func close_run() -> void:
	flush()
	if data.curve.size() > 1 and (data.best_curve.is_empty() or int(data.curve[-1][1]) > int(data.best_curve[-1][1])): data["best_curve"] = data.curve
	data["curve"] = []
	data["run0"] = _pack(read())
	data["run_partial"] = false


func fell(wave: int, boss: String) -> void:
	if not records("falls"): return
	data.falls.push_front({"wave": wave, "at": int(Time.get_unix_time_from_system()), "run": roundf(state.run_time), "boss": boss, "rule": Waves.rule(wave).get("name", "")})
	if data.falls.size() > FALLS: data.falls.resize(FALLS)


# --- choices of the player ------------------------------------------------------------------

func pinned(id: String) -> bool:
	return id in data.pins


func pin(id: String, on: bool) -> void:
	data.pins.erase(id)
	if on: data.pins.append(id)


func move_pin(id: String, by: int) -> void:
	var i: int = data.pins.find(id)
	var j := clampi(i + by, 0, data.pins.size() - 1)
	if i < 0 or i == j: return
	data.pins.remove_at(i)
	data.pins.insert(j, id)


func set_keep(days: int) -> void:
	data["keep"] = days
	_forget_old()


## Deletes one recorded part. Progress and the lifetime counters are never touched.
func erase(part: String) -> void:
	match part:
		"days":
			data["days"] = {}
			_today = _zero()
		"flows": data["flows"] = {}
		"curve":
			data["curve"] = []
			data["best_curve"] = []
		"falls": data["falls"] = []


func amount(part: String) -> String:
	match part:
		"days": return "%d day%s" % [data.days.size(), "" if data.days.size() == 1 else "s"]
		"flows": return "%d resource%s" % [data.flows.size(), "" if data.flows.size() == 1 else "s"]
		"curve": return "%d points" % (data.curve.size() + data.best_curve.size())
	return "%d defeat%s" % [data.falls.size(), "" if data.falls.size() == 1 else "s"]


# --- export ---------------------------------------------------------------------------------

func folder() -> String:
	return (game.saves.root as String).get_base_dir() + "/reports"


static func _cell(s: String) -> String:
	return '"%s"' % s.replace('"', '""') if s.contains(",") or s.contains('"') else s


func csv() -> String:
	flush()
	var out := PackedStringArray(["Totals per day", "Date," + ",".join(COUNTS.map(func(c: Array) -> String: return c[1] + (" (seconds)" if c[2] == "time" else "")))])
	var ds: Array = data.days.keys()
	ds.sort()
	for d: String in ds: out.append(d + "," + ",".join(_open(data.days[d]).map(func(b: BigNum) -> String: return _plain(b))))
	out.append_array(["", "Sources and uses", "Resource,Direction,Reason,Amount"])
	for id: String in data.flows:
		for gain: bool in [true, false]:
			for r: Array in flow(id, gain): out.append(",".join([_cell(Content.currency_name(id)), "earned" if gain else "spent", _cell(r[0]), _plain(r[1])]))
	out.append_array(["", "Defeats", "Wave,Date,Seconds into the run,Boss,Wave rule"])
	for f: Dictionary in data.falls: out.append(",".join([str(int(f.wave)), Time.get_datetime_string_from_unix_time(int(f.at), true), str(int(f.run)), _cell(Content.bosses.get(f.boss, {}).get("name", "")), _cell(f.rule)]))
	out.append_array(["", "Finished runs", "Wave,Seconds,Ended by,Date"])
	for r: Dictionary in state.runs: out.append(",".join([str(int(r.wave)), str(int(r.time)), r.layer, Time.get_datetime_string_from_unix_time(int(r.at), true)]))
	return "\r\n".join(out) + "\r\n"


## Digits a spreadsheet can read: ordinary numbers in full, larger ones with an exponent.
static func _plain(b: BigNum) -> String:
	if b.signum() <= 0: return "0"
	if b.lt(BigNum.of(1e15)): return str(int(b.to_float()))
	var l := b.log10f()
	return "%.4fE+%d" % [pow(10.0, l - floorf(l)), int(floorf(l))]


## Writes the report beside the saves and returns its path, or "" when that failed.
func export_csv() -> String:
	DirAccess.make_dir_recursive_absolute(folder())
	var path := "%s/statistics_%s.csv" % [folder(), Time.get_datetime_string_from_system().replace(":", "-")]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null: return ""
	f.store_buffer(PackedByteArray([0xEF, 0xBB, 0xBF]))		# so that spreadsheets read names correctly
	f.store_string(csv())
	f.close()
	return path
