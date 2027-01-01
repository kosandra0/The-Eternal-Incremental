extends Screen
## Progress in numbers, in four groups: what happens now, how it came to this, everything ever counted, and the tools with
## which the player decides what is recorded, looks for reasons and takes the figures along.

const GROUPS := {"Now": ["Overview", "Live", "Squad"], "History": ["Days", "Growth", "Runs", "Resources"], "Totals": ["Lifetime", "Records"], "Tools": ["Sources", "Manage"]}
const TABS := ["Overview", "Live", "Squad", "Days", "Growth", "Runs", "Resources", "Lifetime", "Records", "Sources", "Manage"]
const SOURCES := [["dmg:all", "All damage"], ["hp:all", "Fighter health"], ["aspd:all", "Attack speed"], ["crit:all", "Critical chance"], ["critdmg:all", "Critical damage"], ["dmg_boss", "Damage to bosses"], ["sdmg:all", "Structure damage"],
	["gate_hp", "Gate health"], ["heal_power", "Healing"], ["coin_gain", "Coins"], ["xp_gain", "Fighter XP"], ["material_gain", "Materials"], ["research_speed", "Research speed"], ["offline_eff", "Offline efficiency"], ["seed_gain", "Renewal Seeds"]]
static var tab := "Overview"
static var period := "Session"
static var choosing := false
static var day_figure := "waves"
static var day_span := 14
static var money := "coins"
static var source := "dmg:all"


func _init() -> void:
	setup("Statistics", "nav_journal")


func start() -> void:
	if arg is String and arg in TABS: tab = arg


func build() -> void:
	var group: String = GROUPS.keys().filter(func(g: String) -> bool: return tab in GROUPS[g])[0]
	bar.add_child(tabs(GROUPS.keys(), group, func(n: String) -> void: _go(GROUPS[n][0])))
	bar.add_child(tabs(GROUPS[group], tab, _go))
	call("_show_" + tab.to_lower())


func _go(n: String) -> void:
	tab = n
	to_top()
	rebuild()


## A list to choose from; every entry is [name, value].
func _pick(items: Array, now: Variant, cb: Callable) -> OptionButton:
	var b := OptionButton.new()
	b.fit_to_longest_item = false
	b.clip_text = true
	b.custom_minimum_size = Vector2(150, 42)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in items.size(): b.add_item(items[i][0], i)
	b.selected = items.find_custom(func(x: Array) -> bool: return x[1] == now)
	b.item_selected.connect(func(i: int) -> void:
		cb.call(items[i][1])
		rebuild())
	return b


# --- overview -------------------------------------------------------------------------------

func _show_overview() -> void:
	var an := Game.analytics
	body.add_child(tabs(AnalyticsService.PERIODS, period, func(n: String) -> void:
		period = n
		rebuild()))
	if not an.records("days") and period in ["Today", "7 days", "30 days"]: note("Totals per day are switched off (Tools > Manage).")
	if period == "This run" and an.data.get("run_partial", false): note("This run is counted from the moment the new statistics arrived.")
	var tile: Callable = preload("res://scripts/ui/screens/profile_screen.gd").tile
	var g := UI.grid(3, 8, 8)
	body.add_child(g)
	var shown := []
	for id: String in an.data.pins: shown.append([id, tile.call(g, an.figure_name(id))])
	live(func() -> void:
		var t := an.totals(period)
		for x: Array in shown: UI.set_text(x[1], an.figure(x[0], t)))
	if shown.is_empty(): note("No figures chosen.")
	var h := UI.hbox(8)
	body.add_child(h)
	h.add_child(UI.button("Done" if choosing else "Choose figures", func() -> void:
		choosing = not choosing
		rebuild(), "On" if choosing else ""))
	h.add_child(UI.button("Copy as text", func() -> void:
		var t := an.totals(period)
		DisplayServer.clipboard_set("%s\n" % period + "\n".join(an.data.pins.map(func(id: String) -> String: return "%s: %s" % [an.figure_name(id), an.figure(id, t)])))
		Events.toast.emit("The figures were copied as text", "info")))
	if choosing: _choose()


## Every figure with a switch; the chosen ones stand first, in the player's own order.
func _choose() -> void:
	var an := Game.analytics
	section("Your figures")
	var c := UI.card()
	body.add_child(c)
	var v := UI.vbox(5)
	c.add_child(v)
	var rest: Array = (AnalyticsService.COUNTS.map(func(x: Array) -> String: return x[0]) + AnalyticsService.RATES.keys()).filter(func(id: String) -> bool: return not an.pinned(id))
	for id: String in an.data.pins + rest:
		var on := an.pinned(id)
		var h := UI.hbox(6)
		v.add_child(h)
		var n := UI.para(an.figure_name(id), 19, null if on else UI.soft())
		h.add_child(n)
		if on:
			for by: int in [-1, 1]:
				var b := UI.button("", func() -> void:
					an.move_pin(id, by)
					rebuild(), "", "g_up" if by < 0 else "g_down")
				b.tooltip_text = "Earlier" if by < 0 else "Later"
				b.disabled = id == an.data.pins[0 if by < 0 else -1]
				h.add_child(b)
		h.add_child(UI.button("Shown" if on else "Hidden", func() -> void:
			an.pin(id, not on)
			rebuild(), "On" if on else ""))


# --- days -----------------------------------------------------------------------------------

func _show_days() -> void:
	var an := Game.analytics
	if not an.records("days"): note("Totals per day are switched off (Tools > Manage). What was recorded before is still shown.")
	var h := UI.hbox(8)
	body.add_child(h)
	h.add_child(_pick(AnalyticsService.COUNTS.map(func(x: Array) -> Array: return [x[1], x[0]]), day_figure, func(x: String) -> void: day_figure = x))
	h.add_child(_pick([["Last 7 days", 7], ["Last 14 days", 14], ["Last 30 days", 30], ["Last 90 days", 90]], day_span, func(x: int) -> void: day_span = x))
	var i := AnalyticsService.index(day_figure)
	var timed: bool = AnalyticsService.COUNTS[i][2] == "time"
	# resources grow by whole powers of ten, so their days are drawn by magnitude and say so
	var steep := day_figure in ["coins", "xp", "damage"]
	section("%s per day" % AnalyticsService.COUNTS[i][1])
	if steep: note("Every step up is a multiple, because these figures grow by powers of ten.")
	var c := UI.card()
	body.add_child(c)
	var ch := BarChart.new(func(y: float) -> String: return UI.num(BigNum.from_log10(y)) if steep else (NumberFormat.duration(y) if timed else UI.num(BigNum.of(y))))
	c.add_child(ch)
	live(func() -> void: ch.put(an.day_series(day_figure, day_span).map(func(d: Array) -> Array:
		var v: BigNum = d[1]
		return [d[0], maxf(0.0, v.log10f()) if steep and v.signum() > 0 else v.to_float(), NumberFormat.duration(v.to_float()) if timed else UI.num(v)])))
	section("Together and on average")
	var sum := func() -> BigNum: return an.day_series(day_figure, day_span).reduce(func(a: BigNum, d: Array) -> BigNum: return a.add(d[1]), BigNum.ZERO)
	var played := func() -> int: return an.day_series("play", day_span).filter(func(d: Array) -> bool: return (d[1] as BigNum).signum() > 0).size()
	var say := func(v: BigNum) -> String: return NumberFormat.duration(v.to_float()) if timed else UI.num(v)
	_list([["Together", func() -> String: return say.call(sum.call())], ["Days played", func() -> String: return "%d of %d" % [played.call(), day_span]],
		["On a day played", func() -> String: return say.call((sum.call() as BigNum).mulf(1.0 / maxi(1, played.call())))],
		["Best day", func() -> String:
			var best: Array = an.day_series(day_figure, day_span).reduce(func(a: Array, d: Array) -> Array: return d if (d[1] as BigNum).gt(a[1]) else a)
			return "%s on %s" % [say.call(best[1]), best[0]] if (best[1] as BigNum).signum() > 0 else "–"]])


# --- runs -----------------------------------------------------------------------------------

func _show_runs() -> void:
	var an := Game.analytics
	section("This run beside your best one")
	var c := UI.card()
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	var key := UI.hbox(8)
	v.add_child(key)
	key.add_child(UI.label("━ This run", 17, UI.TERRA, true))
	var there := UI.label("", 17, UI.BLUE, true)
	key.add_child(there)
	var ch := LineChart.new(func(s: float) -> String: return NumberFormat.duration(s) if s >= 1.0 else "start", func(y: float) -> String: return NumberFormat.group(roundi(y)), 190)
	ch.empty_text = "The line begins after a few waves"
	v.add_child(ch)
	var pts := func(a: Array) -> Array: return a.map(func(p: Array) -> Array: return [float(p[0]), float(p[1])])
	live(func() -> void:
		ch.put(pts.call(an.data.curve), pts.call(an.data.best_curve))
		UI.set_text(there, "╌ Best run, wave %s" % NumberFormat.group(int(an.data.best_curve[-1][1])) if an.data.best_curve.size() > 1 else "A finished run will appear here to compare"))
	section("Finished runs")
	if Game.state.runs.is_empty(): note("Every rebirth, ascension and transcendence adds its run here.")
	preload("res://scripts/ui/screens/profile_screen.gd").runs(body, StatTracker.RUNS)
	section("Where the line broke")
	if an.data.falls.is_empty():
		note("No defeats recorded." if an.records("falls") else "Defeats are not recorded (Tools > Manage).")
		return
	var by := {}
	for f: Dictionary in an.data.falls:
		var why: String = Content.bosses[f.boss].name if Content.bosses.has(f.boss) else (f.rule if not str(f.rule).is_empty() else "Ordinary waves")
		by[why] = (by.get(why, BigNum.ZERO) as BigNum).add(BigNum.ONE)
	var rows: Array = by.keys().map(func(k: String) -> Array: return [k, by[k]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as BigNum).gt(b[1]))
	_shares("What stopped you, last %d defeats" % an.data.falls.size(), func() -> Array: return rows, 8)
	_list(an.data.falls.slice(0, 12).map(func(f: Dictionary) -> Array: return ["Wave %s, %s into the run" % [NumberFormat.group(int(f.wave)), NumberFormat.duration(float(f.run))],
		Content.bosses[f.boss].name if Content.bosses.has(f.boss) else (str(f.rule) if not str(f.rule).is_empty() else "–")]))


# --- resources -------------------------------------------------------------------------------

func _show_resources() -> void:
	var an := Game.analytics
	if not an.records("flows"): note("Sources and uses are switched off (Tools > Manage). What was recorded before is still shown.")
	var known: Array = Content.currency_order.filter(func(id: String) -> bool: return (Game.state.lifetime.get(id, BigNum.ZERO) as BigNum).signum() > 0)
	if known.is_empty():
		note("Nothing earned yet.")
		return
	if not money in known: money = known[0]
	body.add_child(_pick(known.map(func(id: String) -> Array: return [Content.currency_name(id), id]), money, func(x: String) -> void: money = x))
	_list([["Held now", func() -> String: return UI.num(Game.economy.balance(money))], ["Earned, all time", func() -> String: return UI.num(Game.state.lifetime.get(money, BigNum.ZERO))],
		["Spent, all time", func() -> String: return UI.num(Game.state.spent.get(money, BigNum.ZERO))]])
	_shares("Where it came from", func() -> Array: return an.flow(money, true), 12)
	_shares("What it was spent on", func() -> Array: return an.flow(money, false), 12)
	note("Counted since version 1.9.0, or since you last deleted these records.")


# --- sources of a bonus ---------------------------------------------------------------------

func _show_sources() -> void:
	note("Every bonus of the game and where you got it. Multipliers count most, so they stand first.")
	body.add_child(_pick(SOURCES.map(func(x: Array) -> Array: return [x[1], x[0]]), source, func(x: String) -> void: source = x))
	var ms := Game.stats.build(Game.mode, true)
	var all: Array = ms.sources.get(source, [])
	_list([["Together", "×" + UI.num(ms.total(source))], ["From added bonuses", "+" + NumberFormat.percent(ms.sum(source))], ["From multipliers", "×" + UI.num(ms.mults.get(source, BigNum.ONE))]])
	for times: bool in [true, false]:
		var sum := {}
		for x: Array in all: if x[2] == times: sum[x[0]] = float(sum.get(x[0], 0.0)) + float(x[3])
		if sum.is_empty(): continue
		var rows: Array = sum.keys()
		rows.sort_custom(func(a: String, b: String) -> bool: return absf(sum[a]) > absf(sum[b]))
		section("Multipliers" if times else "Added together")
		var top := absf(sum[rows[0]])
		var c := UI.card()
		body.add_child(c)
		var v := UI.vbox(5)
		c.add_child(v)
		for n: String in rows.slice(0, 20):
			var h := UI.hbox(10)
			v.add_child(h)
			var l := UI.label(n, 18)
			l.custom_minimum_size.x = 210
			l.clip_text = true
			l.tooltip_text = n
			h.add_child(l)
			var p := UI.bar(UI.TERRA if sum[n] >= 0.0 else UI.BLUE, 12)
			p.value = absf(sum[n]) / maxf(1e-12, top)
			h.add_child(p)
			var t := UI.label("×" + UI.num(BigNum.from_log10(sum[n])) if times else ("+" if sum[n] >= 0.0 else "−") + NumberFormat.percent(absf(sum[n])), 18, null, true)
			t.custom_minimum_size.x = 100
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			h.add_child(t)
		if rows.size() > 20: note("And %d smaller ones." % (rows.size() - 20))
	if all.is_empty(): note("Nothing strengthens this yet.")


# --- manage ---------------------------------------------------------------------------------

func _show_manage() -> void:
	var an := Game.analytics
	note("These records are yours. They lie in your save on this computer, the game sends them nowhere, and you decide what is kept.")
	section("What is recorded")
	for id: String in AnalyticsService.PARTS:
		var c := UI.card()
		body.add_child(c)
		var h := UI.hbox(8)
		c.add_child(h)
		var v := UI.vbox(0)
		h.add_child(v)
		v.add_child(UI.label(AnalyticsService.PARTS[id][0], 20, null, true))
		v.add_child(UI.para("%s Now: %s." % [AnalyticsService.PARTS[id][1], an.amount(id)], 17, UI.soft()))
		var on := an.records(id)
		h.add_child(UI.button("On" if on else "Off", func() -> void:
			an.set_record(id, not on)
			rebuild(), "On" if on else ""))
		h.add_child(UI.button("Delete", func() -> void: Dialog.confirm(get_tree().current_scene.ui, "Delete these records?",
			"%s: %s. Your progress and the lifetime totals stay as they are. This cannot be undone." % [AnalyticsService.PARTS[id][0], an.amount(id)], "Delete", func() -> void:
				an.erase(id)
				rebuild())))
	section("How long")
	var k := UI.hbox(8)
	body.add_child(k)
	k.add_child(UI.para("Keep the totals of the last", 19))
	k.add_child(_pick(AnalyticsService.KEEP.map(func(n: int) -> Array: return ["%d days" % n if n < 365 else "Year", n]), int(an.data.keep), func(n: int) -> void: an.set_keep(n)))
	section("Take them along")
	note("A table with days, sources and uses, defeats and runs, for any spreadsheet program.")
	var h := UI.hbox(8)
	body.add_child(h)
	h.add_child(UI.button("Export as table", func() -> void:
		var p := an.export_csv()
		Events.toast.emit("Saved: %s" % p.get_file() if not p.is_empty() else "The file could not be written", "info" if not p.is_empty() else "warn"), "Green"))
	h.add_child(UI.button("Open the folder", func() -> void:
		DirAccess.make_dir_recursive_absolute(an.folder())
		OS.shell_open(ProjectSettings.globalize_path(an.folder()))))


# --- live -----------------------------------------------------------------------------------

func _live_chart(caption: String, what: String, per: float) -> void:
	section(caption)
	var c := UI.card()
	body.add_child(c)
	var ch := LineChart.new(func(x: float) -> String: return "now" if x > -1.0 else "%d s ago" % roundi(-x), Callable())
	ch.empty_text = "Collecting the first seconds"
	c.add_child(ch)
	# values can be far beyond ordinary numbers: the line is drawn in units of its own largest value
	var top := [BigNum.ONE]
	ch.y_text = func(y: float) -> String: return UI.num((top[0] as BigNum).mulf(maxf(0.0, y)))
	live(func() -> void:
		var s := Game.tracker.series(what)
		var hi := BigNum.ZERO
		for p: Array in s: hi = BigNum.maxb(hi, p[1])
		if hi.signum() <= 0: hi = BigNum.ONE
		top[0] = hi.mulf(per)
		ch.put(s.map(func(p: Array) -> Array: return [p[0], (p[1] as BigNum).div(hi).to_float()])))


func _show_live() -> void:
	var tile: Callable = preload("res://scripts/ui/screens/profile_screen.gd").tile
	var t := Game.tracker
	var g := UI.grid(3, 8, 8)
	body.add_child(g)
	for x: Array in [["Damage per second", func() -> String: return UI.num(t.rate("damage"))], ["Coins per minute", func() -> String: return UI.num(t.rate("coins").mulf(60.0))],
			["Fighter XP per minute", func() -> String: return UI.num(t.rate("xp").mulf(60.0))], ["Enemies per minute", func() -> String: return UI.num(t.rate("kills").mulf(60.0))],
			["Waves per minute", func() -> String: return NumberFormat.f(t.rate("waves").mulf(60.0).to_float(), 1)], ["Squad strength/s", func() -> String: return UI.num(Game.stats.squad_dps())]]:
		var l: Label = tile.call(g, x[0])
		live(func() -> void: UI.set_text(l, x[1].call()))
	note("Rates are measured over the last minute.")
	_live_chart("Damage per second, last two minutes", "damage", 1.0)
	_live_chart("Coins per minute, last two minutes", "coins", 60.0)
	_shares("Where Coins came from since you opened the game", func() -> Array: return Game.tracker.flow("coins", true), 6)
	_shares("What Coins were spent on since you opened the game", func() -> Array: return Game.tracker.flow("coins", false), 6)
	section("This battle")
	var c := UI.card()
	body.add_child(c)
	var bg := UI.grid(2, 20, 6)
	c.add_child(bg)
	for x: Array in [["Wave", func() -> String: return "%s of %s" % [NumberFormat.group(Game.state.wave), Waves.realm_name(Game.state.wave)] if Game.mode == "main" else str(Content.modes[Game.mode].name)],
			["Time in this wave", func() -> String: return "%.1f s" % (Game.sim.wave_time if Game.sim != null else 0.0)],
			["Enemies on the road", func() -> String: return str(Game.sim.enemies.filter(func(e: SimUnits.Enemy) -> bool: return e.alive).size() if Game.sim != null else 0)],
			["Battle speed", func() -> String: return "%d×" % Game.state.speed_sel], ["This run", func() -> String: return NumberFormat.duration(Game.state.run_time)]]:
		bg.add_child(UI.label(x[0], 19, UI.soft()))
		var l := UI.label("", 19, null, true)
		bg.add_child(l)
		live(func() -> void: UI.set_text(l, x[1].call()))
	_shares("Damage in this battle", func() -> Array:
		return Game.damage_table().map(func(r: Array) -> Array: return [Content.fighters[r[0]].name if r[0] != "structures" else "Structures", r[1], r[0]]))


## Ranked bars in one colour; the longest bar belongs to the largest value.
func _shares(caption: String, rows: Callable, most: int = 10) -> void:
	section(caption)
	var c := UI.card()
	body.add_child(c)
	var v := UI.vbox(5)
	c.add_child(v)
	var none := UI.label("Nothing yet", 18, UI.soft())
	v.add_child(none)
	var lines: Array = []
	for i in most:
		var h := UI.hbox(10)
		var n := UI.label("", 18)
		n.custom_minimum_size.x = 170
		n.clip_text = true
		h.add_child(n)
		var p := UI.bar(UI.TERRA, 12)
		h.add_child(p)
		var x := UI.label("", 18, null, true)
		x.custom_minimum_size.x = 128
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(x)
		v.add_child(h)
		lines.append([h, n, p, x])
	live(func() -> void:
		var list: Array = rows.call()
		var sum := BigNum.ZERO
		for r: Array in list: sum = sum.add(r[1])
		none.visible = sum.signum() <= 0
		for i in most:
			var on: bool = i < list.size() and sum.signum() > 0 and (list[i][1] as BigNum).signum() > 0
			lines[i][0].visible = on
			if not on: continue
			UI.set_text(lines[i][1], list[i][0])
			lines[i][2].value = (list[i][1] as BigNum).div(BigNum.maxb(list[0][1], BigNum.sci(1, -300))).to_float()
			UI.set_text(lines[i][3], "%s  %s" % [UI.num(list[i][1]), _share((list[i][1] as BigNum).div(sum).to_float())]))


# --- growth ---------------------------------------------------------------------------------

func _show_growth() -> void:
	note("One point is noted at regular steps of play time. Longer histories keep their shape and lose detail.")
	var x := func(s: float) -> String: return NumberFormat.duration(s) if s >= 1.0 else "start"
	var pow_text := func(y: float) -> String: return UI.num(BigNum.from_log10(y))
	for d: Array in [["Best wave", 1, func(y: float) -> String: return NumberFormat.group(roundi(y)), true], ["Squad damage per second (every step up is a multiple)", 2, pow_text, false],
			["Coins ever earned (every step up is a multiple)", 3, pow_text, false], ["Fighters recruited", 4, func(y: float) -> String: return NumberFormat.group(roundi(y)), true]]:
		section(d[0])
		var c := UI.card()
		body.add_child(c)
		var ch := LineChart.new(x, d[2], 160)
		ch.from_zero = d[3]
		ch.empty_text = "The first points appear after a few minutes of play"
		c.add_child(ch)
		live(func() -> void: ch.put(Game.state.timeline.map(func(p: Array) -> Array: return [float(p[0]), float(p[d[1]])])))


# --- squad ----------------------------------------------------------------------------------

func _show_squad() -> void:
	var by := func(key: Callable) -> Array:
		var sum := {}
		for id: String in Game.fighters.deployed():
			var k: String = key.call(Content.fighters[id])
			sum[k] = (sum.get(k, BigNum.ZERO) as BigNum).add(Game.stats.fighter(id).theoretical_dps())
		var out := sum.keys().map(func(k: String) -> Array: return [k, sum[k]])
		out.sort_custom(func(a: Array, b: Array) -> bool: return (a[1] as BigNum).gt(b[1]))
		return out
	_shares("Strength by fighter", func() -> Array: return by.call(func(d: Dictionary) -> String: return d.name), 15)
	_shares("Strength by element", func() -> Array: return by.call(func(d: Dictionary) -> String: return d.element))
	_shares("Strength by row", func() -> Array: return by.call(func(d: Dictionary) -> String: return (d.row as String).capitalize() + " row"), 3)
	section("Averages")
	var ids: Array = Game.fighters.deployed()
	if ids.is_empty(): return
	var lv := 0.0
	var ma := 0.0
	var ev := 0.0
	for id: String in ids:
		lv += float(Game.state.fighters[id].level)
		ma += Game.fighters.mastery_level(id)
		ev += float(Game.state.fighters[id].evo)
	_list([["Fighters on the field", str(ids.size())], ["Average level", NumberFormat.f(lv / ids.size(), 1)], ["Average mastery", NumberFormat.f(ma / ids.size(), 1)],
		["Average evolution", NumberFormat.f(ev / ids.size(), 1)], ["Formation bonuses", str(Game.stats.active_synergies.size())], ["Gate health", UI.num(Game.stats.gate_hp())]])


# --- lifetime -------------------------------------------------------------------------------

func _list(rows: Array) -> void:
	var c := UI.card()
	body.add_child(c)
	var g := UI.grid(2, 20, 6)
	c.add_child(g)
	for x: Array in rows:
		g.add_child(UI.label(x[0], 19, UI.soft()))
		var l := UI.label("", 20, null, true)
		g.add_child(l)
		if x[1] is Callable: live(func() -> void: UI.set_text(l, x[1].call()))
		else: l.text = x[1]


static func _n(k: String) -> Callable:
	return func() -> String: return UI.num(Game.state.stat_big(k))


func _show_lifetime() -> void:
	var s := Game.state
	section("Battle")
	_list([["Best wave", func() -> String: return NumberFormat.group(s.best_wave_ever)], ["Best wave this run", func() -> String: return NumberFormat.group(s.best_wave)], ["Waves cleared", _n("waves")], ["Defeats", _n("defeats")],
		["Enemies defeated", _n("kills")], ["Elites defeated", _n("elites")], ["Elites with a title", _n("titled")], ["Bosses defeated", _n("bosses")], ["Damage dealt", _n("damage")], ["Damage to bosses", _n("boss_damage")],
		["Critical hits", _n("crits")], ["Largest hit", _n("best_hit")], ["Commander skills used", _n("skills")]])
	section("Growth")
	_list([["Fighters recruited", _n("recruits")], ["Fighter levels bought", _n("levels")], ["Evolutions", _n("evolutions")], ["Fighter ascensions", _n("fighter_ascensions")], ["Highest mastery", _n("best_mastery")],
		["Upgrade ranks bought", _n("upgrades")], ["Bought by automation", _n("auto_buys")], ["Research levels", _n("research")], ["Structures built", _n("built")], ["Restoration works", _n("restored")]])
	section("Journeys and craft")
	_list([["Expeditions", _n("expeditions")], ["Decisions on the way", _n("journey_events")], ["Finds in the cabinet", _n("finds")], ["Gear crafted", _n("crafted")], ["Materials mined", _n("mined")], ["Contracts kept", _n("contracts")], ["Challenges cleared", _n("challenges")], ["Events joined", _n("festivals_joined")], ["Event battles won", _n("festival_battles")], ["Expansions unlocked", _n("packs")], ["Tale chapters told", _n("tales")]])
	section("Renewal and time")
	_list([["Rebirths", str(s.rebirths_total)], ["Ascensions", _n("ascensions")], ["Transcendences", str(s.transcendences)], ["Time played", func() -> String: return NumberFormat.duration(s.playtime)],
		["Time in this run", func() -> String: return NumberFormat.duration(s.run_time)], ["Time away rewarded", func() -> String: return NumberFormat.duration(float(s.stats.get("offline_seconds", 0.0)))],
		["Save started", Time.get_date_string_from_unix_time(s.created_at)]])
	section("Earned and spent")
	var c := UI.card()
	body.add_child(c)
	var g := UI.grid(4, 14, 6)
	c.add_child(g)
	for t: String in ["Currency", "Earned", "Spent", "Held"]: g.add_child(UI.label(t, 17, UI.soft()))
	for id: String in Content.currency_order:
		if (s.lifetime.get(id, BigNum.ZERO) as BigNum).signum() <= 0: continue
		var h := UI.hbox(6)
		h.add_child(UI.icon(id, 24))
		h.add_child(UI.label(Content.currencies[id].name, 18))
		g.add_child(h)
		for src: Callable in [func() -> BigNum: return s.lifetime.get(id, BigNum.ZERO), func() -> BigNum: return s.spent.get(id, BigNum.ZERO), func() -> BigNum: return Game.economy.balance(id)]:
			var l := UI.label("", 18, null, true)
			g.add_child(l)
			live(func() -> void: UI.set_text(l, UI.num(src.call())))


# --- records --------------------------------------------------------------------------------

func _show_records() -> void:
	var r := Game.tracker.records()
	section("Side modes")
	if r.is_empty(): note("No records yet.")
	else: _list(r)
	section("Turning points")
	var rows := []
	for m: Dictionary in Content.milestones:
		if Game.state.milestones.has(m.id): rows.append(["Wave %s, %s" % [NumberFormat.group(int(m.wave)), m.name], Time.get_date_string_from_unix_time(int(Game.state.milestones[m.id]))])
	if rows.is_empty(): note("The first turning point waits at wave 25.")
	else: _list(rows)


## A small part is not nothing.
static func _share(x: float) -> String:
	return "<1%" if x > 0.0 and x < 0.005 else NumberFormat.percent(x, 0)
