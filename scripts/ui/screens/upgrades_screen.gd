extends Screen
## Sixty families in groups; each opens to its eight branches. Buy one, ten or as many as you can afford.

const CATS := [["Fighters", "fighter"], ["Squad", "squad"], ["Structures", "structure"], ["Outpost", "account"], ["Modes", "mode"], ["Renewal", "prestige"]]
const SIGNS := {"ICE": "portraits/frost_tower", "MED": "portraits/healing_station", "BAN": "portraits/banner_post", "ECO": "portraits/resource_outpost", "RST": "grp_world",
	"LAN": "pg_lanes", "FOR": "pg_formation", "ELE": "essence", "CRI": "pg_practice", "SPD": "skill_rally", "RNG2": "slot_weapon", "XP1": "nav_fighters", "COL": "grp_army", "PHS": "boss_sigils",
	"MAT": "pg_mining", "RES": "nav_research", "OFF": "nav_headquarters", "DUR": "pg_account", "CNV": "pg_realms", "EXP": "pg_expeditions", "MIN": "pg_mining"}
static var cat := "Fighters"
static var batch := 1
static var opened := ""


func _init() -> void:
	setup("Upgrades", "nav_upgrades")


func start() -> void:
	if only == "Automation": setup_title("Automation")
	watch(Events.upgrade_purchased, 2)
	watch(Events.fighter_recruited, 1)
	watch(Events.wave_completed, 1)


func build() -> void:
	if only == "Automation":
		_automation()
		return
	bar.add_child(tabs(CATS.map(func(x: Array) -> String: return x[0]), cat, func(n: String) -> void:
		cat = n
		opened = ""
		to_top()
		rebuild()))
	var h := UI.hbox(5)
	h.add_child(UI.label("Buy", 18, UI.soft()))
	for n: int in [1, 5, 12, 0]:
		h.add_child(UI.button("×%d" % n if n > 0 else "Max", func() -> void:
			batch = n
			rebuild(), "On" if batch == n else ""))
	h.add_child(UI.gap())
	h.add_child(UI.button("Buy everything affordable", _buy_all, "Green"))
	bar.add_child(h)
	var key := ""
	for c: Array in CATS:
		if c[0] == cat: key = c[1]
	var locked: Array = []
	for id: String in Content.families:
		if Content.families[id].category != key: continue
		if Game.upgrades.family_unlocked(id): _family(id)
		else: locked.append(id)
	for i in mini(6, locked.size()):
		var c := UI.card(UI.DEEP, UI.LINE, 10)
		var r := UI.hbox(10)
		c.add_child(r)
		r.add_child(UI.icon("g_lock", 22, UI.SOFT))
		r.add_child(UI.label(Content.families[locked[i]].name, 20, UI.soft()))
		r.add_child(UI.gap())
		r.add_child(UI.label(Game.describe(Content.families[locked[i]].unlock), 18, UI.soft()))
		body.add_child(c)
	if locked.size() > 6: note("%d more families are still locked." % (locked.size() - 6))


func _count(fam: String, br: int) -> int:
	var left := Game.upgrades.max_rank(fam, br) - Game.upgrades.rank(fam, br)
	if batch > 0: return clampi(batch, 1, maxi(1, left))
	return maxi(1, Game.upgrades.affordable(fam, br))


func _family(id: String) -> void:
	var f: Dictionary = Content.families[id]
	var up := Game.upgrades
	var open := opened == id
	var c := UI.card(UI.CARD, UI.BROWN if open else UI.LINE, 10)
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	var h := UI.hbox(10)
	v.add_child(h)
	h.add_child(_picture(f))
	var t := UI.vbox(0)
	h.add_child(t)
	t.add_child(UI.label(f.name, 21, null, true))
	var total := 0
	var fx := PackedStringArray()
	for b in range(1, 9):
		if up.exists(id, b):
			total += up.rank(id, b)
	fx.append(up.effect_text(id, 1, up.rank(id, 1)) if up.rank(id, 1) > 0 else f.intent)
	t.add_child(UI.para(("%d rank%s  ·  " % [total, "" if total == 1 else "s"] if total > 0 else "") + fx[0], 18, UI.soft()))
	if not open and up.exists(id, 1) and up.rank(id, 1) < up.max_rank(id, 1) and up.lock_reason(id, 1).is_empty():
		_buy_box(h, id, 1)
	h.add_child(UI.button("Less" if open else "More", func() -> void:
		opened = "" if open else id
		rebuild()))
	if not open:
		return
	if up.rank(id, 1) > 0: v.add_child(UI.para(f.intent, 18, UI.soft()))
	for b in range(1, 9):
		if up.exists(id, b): _branch(v, id, b)


## A face, a structure or a sign that says what the training is about.
static func _picture(f: Dictionary) -> Control:
	var who := str(f.scope).get_slice(":", 1)
	if f.category == "fighter":
		if f.unlock.has("fighter"): return UI.face(f.unlock.fighter, 58)
		for id: String in Content.fighter_order:
			if Content.fighters[id].role == who: return UI.face(id, 58)
	var k: String = str(f.primary).get_slice(":", 1)
	var ic: String = SIGNS.get(f.id, "portraits/" + k if Content.structures.has(k) else f.currency)
	var t := UI.icon(ic, 50)
	t.custom_minimum_size = Vector2(58, 54)
	return t


func _branch(box: VBoxContainer, fam: String, br: int) -> void:
	var up := Game.upgrades
	var d: Dictionary = Content.branches[br]
	var lock := up.lock_reason(fam, br)
	var r := up.rank(fam, br)
	var top := up.max_rank(fam, br)
	box.add_child(HSeparator.new())
	var h := UI.hbox(10)
	box.add_child(h)
	var v := UI.vbox(1)
	h.add_child(v)
	var nm: String = str(Content.families[fam].synergy_name) if br == 7 else str(d.name)
	var hd := UI.hbox(8)
	v.add_child(hd)
	hd.add_child(UI.label(nm, 20, null, true))
	hd.add_child(UI.label("%d / %d" % [r, top], 18, UI.soft()))
	UI.tip(hd, "%s\n%s" % [d.tag, d.intent])
	if not lock.is_empty():
		v.add_child(UI.label(lock, 18, UI.soft()))
		h.add_child(UI.icon("g_lock", 24, UI.SOFT))
		return
	var e := UI.para("", 18, UI.soft())
	v.add_child(e)
	if r >= top:
		var tiered := br in UpgradeService.TIERED_BRANCHES and not UpgradeService.is_bounded(Content.families[fam].primary)
		e.text = up.effect_text(fam, br, r) + ("  ·  more ranks open at wave %s" % NumberFormat.group(Waves.next_ranks_at(Game.state.best_wave_ever)) if tiered else "")
		h.add_child(UI.chip("Full", UI.GREEN))
		return
	_buy_box(h, fam, br)
	live(func() -> void:
		var n := _count(fam, br)
		UI.set_text(e, "%s  →  %s" % [up.effect_text(fam, br, r), up.effect_text(fam, br, r + n)] if r > 0 else up.effect_text(fam, br, n)))


func _buy_box(h: HBoxContainer, fam: String, br: int) -> void:
	var up := Game.upgrades
	var bx := VBoxContainer.new()
	bx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bx.add_theme_constant_override("separation", 3)
	h.add_child(bx)
	var b := UI.button("Buy", func() -> void:
		if up.buy(fam, br, _count(fam, br)) > 0: Audio.play("buy"), "Green")
	b.custom_minimum_size.x = 108
	bx.add_child(b)
	var c := CostRow.make({}, 18)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	bx.add_child(c)
	live(func() -> void:
		var n := _count(fam, br)
		b.text = "Buy %d" % n if n > 1 else "Buy"
		c.set_cost(up.cost(fam, br, n))
		b.disabled = not c.refresh())


## Cheapest first across the open tab. Rare prestige currencies are never spent this way.
func _buy_all() -> void:
	var key := ""
	for c: Array in CATS:
		if c[0] == cat: key = c[1]
	if key == "prestige":
		Events.toast.emit("Rare currencies are never spent in bulk.", "info")
		return
	var n := 0
	for pass_i in 60:
		var best: Array = []
		var low: BigNum = null
		for id: String in Content.families:
			if Content.families[id].category != key or Content.families[id].currency in AutomationService.RARE or not Game.upgrades.family_unlocked(id): continue
			for b in range(1, 9):
				if Game.upgrades.exists(id, b) and Game.upgrades.rank(id, b) < Game.upgrades.max_rank(id, b) and Game.upgrades.lock_reason(id, b).is_empty():
					var c := Game.upgrades.cost(id, b)
					var cur: String = c.keys()[0]
					if Game.economy.can_afford(c):
						var share: BigNum = (c[cur] as BigNum).div(Game.economy.balance(cur))
						if low == null or share.lt(low):
							low = share
							best = [id, b]
		if best.is_empty(): break
		n += Game.upgrades.buy(best[0], best[1], maxi(1, Game.upgrades.affordable(best[0], best[1], 0.8)))
	Audio.play("buy" if n > 0 else "deny")
	Events.toast.emit("Bought %d rank%s" % [n, "" if n == 1 else "s"] if n > 0 else "Nothing is affordable right now", "info")


func _automation() -> void:
	var a := Game.state.automation
	note("Automation is opt-in, respects your reserve, and never spends seeds, sigils or the currencies of the long road.")
	_auto_choice("Buy upgrades", "upgrades", "upgrades", [["Off", "off"], ["One at a time", "one"], ["Up to ten", "batch"], ["Maximum", "max"]])
	_auto_choice("Level fighters", "levels", "levels", [["Off", "off"], ["Evenly", "even"], ["Maximum", "max"]])
	_auto_choice("Retry after a defeat", "retry", "retry", [["Off", false], ["On", true]])
	_auto_choice("Salvage Common gear", "salvage", "salvage", [["Off", false], ["On", true]])
	_auto_choice("Repeat the last expedition", "expeditions", "expeditions", [["Off", false], ["On", true]])
	_auto_choice("Raise the gate and structures", "build", "build", [["Off", false], ["On", true]])
	_auto_choice("Raise the village buildings", "village", "build", [["Off", false], ["On", true]])
	_auto_choice("Evolve and ascend the squad", "evolve", "evolve", [["Off", false], ["On", true]])
	_auto_choice("Improve worn gear", "forge", "forge", [["Off", false], ["On", true]])
	_auto_choice("Start research", "research", "research", [["Off", false], ["On", true]])
	_auto_choice("Answer visitors with the careful choice", "wayside", "", [["Off", false], ["On", true]])
	_auto_choice("Buy battle speeds", "speeds", "", [["Off", false], ["On", true]])
	var c := UI.card()
	var v := UI.vbox(4)
	c.add_child(v)
	var l := UI.label("", 20, null, true)
	v.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 0.9
	s.step = 0.05
	s.value = float(a.reserve)
	s.custom_minimum_size.y = 30
	s.value_changed.connect(func(x: float) -> void:
		a.reserve = x
		l.text = "Keep %s of every currency" % NumberFormat.percent(x, 0))
	l.text = "Keep %s of every currency" % NumberFormat.percent(s.value, 0)
	v.add_child(s)
	body.add_child(c)
	if Game.automation.has("policy"): _reserves()
	else: note("Research Standing Policy (wave 7,500) to keep a separate reserve for every currency.")
	section("Recent actions")
	if Game.state.auto_log.is_empty(): note("Nothing yet.")
	for i in range(Game.state.auto_log.size() - 1, maxi(-1, Game.state.auto_log.size() - 13), -1):
		var e: Array = Game.state.auto_log[i]
		body.add_child(UI.label("%s%s" % [e[1], " ×%d" % int(e[2]) if int(e[2]) > 1 else ""], 18, UI.soft()))


## One reserve per currency; a value that was never set follows the common one.
func _reserves() -> void:
	section("Separate reserves")
	var own: Dictionary = Game.state.automation.reserves
	var c := UI.card()
	body.add_child(c)
	var g := UI.grid(3, 12, 4)
	c.add_child(g)
	for cur: String in ["coins", "fighter_xp", "training_manuals", "timber", "stone", "iron", "arcane_dust", "essence", "boss_sigils"]:
		var h := UI.hbox(6)
		h.add_child(UI.icon(cur, 26))
		h.add_child(UI.label(Content.currencies[cur].name, 18))
		g.add_child(h)
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.05
		s.value = Game.automation.reserve_of(cur)
		s.custom_minimum_size = Vector2(170, 28)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(s)
		var l := UI.label("", 18, null, true)
		l.custom_minimum_size.x = 74
		g.add_child(l)
		var show := func() -> void: UI.set_text(l, "keep all" if s.value >= 1.0 else NumberFormat.percent(s.value, 0))
		show.call()
		s.value_changed.connect(func(x: float) -> void:
			own[cur] = x
			show.call())


func _auto_choice(text: String, key: String, feature: String, opts: Array) -> void:
	var a := Game.state.automation
	var has := feature.is_empty() or Game.automation.has(feature)
	var c := UI.card(UI.CARD if has else UI.DEEP)
	var h := UI.hbox(6)
	c.add_child(h)
	var v := UI.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(UI.label(text, 20, null, true))
	if not has:
		var from := ""
		for r: String in Content.research:
			if Content.research[r].mods.has("auto_" + feature): from = "Research: " + str(Content.research[r].name)
		for p: String in Content.perks:
			if from.is_empty() and Content.perks[p].mods.has("auto_" + feature): from = "%s: %s" % [Content.prestige[Content.perks[p].layer].name, Content.perks[p].name]
		v.add_child(UI.label("Unlocked by " + (from if not from.is_empty() else "later progress"), 18, UI.soft()))
		h.add_child(UI.icon("g_lock", 24, UI.SOFT))
	else:
		if opts.size() == 2 and opts[0][1] is bool:
			h.add_child(UI.toggle(a[key], func(x: bool) -> void: a[key] = x))
			body.add_child(c)
			return
		for o: Array in opts:
			h.add_child(UI.button(o[0], func() -> void:
				a[key] = o[1]
				rebuild(), "On" if a[key] == o[1] else ""))
	body.add_child(c)
