extends Screen
## Battle plans: choose how the road is held, see what each plan gives and what it costs.

var boss := false			# choosing the plan for boss waves


func _init() -> void:
	setup("Battle plans", "nav_formation")


func start() -> void:
	watch(Events.plan_changed)


func build() -> void:
	var ps := Game.plans
	note("A plan changes how the whole outpost fights. Every plan gives something up. Changing is free and counts from the next wave on.")
	if not Game.orders.plan.is_empty(): note("A standing order has chosen %s for now." % Content.plans[Game.orders.plan].name)
	if not ps.any_known():
		note("The first plan opens at wave %d." % int(Content.plans.values()[0].wave))
	if ps.boss_open():
		bar.add_child(tabs(["Every wave", "Boss waves"], "Boss waves" if boss else "Every wave", func(n: String) -> void:
			boss = n == "Boss waves"
			rebuild()))
	else: boss = false
	var now: String = Game.state.plan_boss if boss else Game.state.plan
	var none := UI.card(UI.GOOD if now.is_empty() else UI.CARD, UI.GREEN if now.is_empty() else UI.LINE, 10)
	body.add_child(none)
	var h := UI.hbox(10)
	none.add_child(h)
	var v := UI.vbox(0)
	h.add_child(v)
	v.add_child(UI.label("The usual plan" if boss else "No plan", 21, null, true))
	v.add_child(UI.para("Boss waves are fought like all others." if boss else "Nobody is stronger, nobody is weaker.", 18, UI.soft()))
	h.add_child(_pick("", now))
	var next := ""
	for id: String in Content.plans:
		if ps.known(id): _card(id, now)
		elif next.is_empty(): next = id
	if not next.is_empty():
		var c := UI.card(UI.DEEP)
		body.add_child(c)
		var n := UI.hbox(10)
		c.add_child(n)
		n.add_child(UI.icon("g_lock", 24, UI.SOFT))
		n.add_child(UI.para("%s opens at wave %d." % [Content.plans[next].name, int(Content.plans[next].wave)], 19, UI.soft()))


func _pick(id: String, now: String) -> Button:
	var b := UI.button("In use" if id == now else "Use", func() -> void:
		if Game.plans.choose(id, boss): Audio.play("equip"), "On" if id == now else "Green")
	b.custom_minimum_size.x = 92
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _card(id: String, now: String) -> void:
	var ps := Game.plans
	var p: Dictionary = Content.plans[id]
	var on := id == now
	var r := ps.rank(id)
	var c := UI.card(UI.GOOD if on else UI.CARD, UI.GREEN if on else UI.LINE, 12)
	body.add_child(c)
	var v := UI.vbox(4)
	c.add_child(v)
	var h := UI.hbox(10)
	v.add_child(h)
	h.add_child(UI.icon(p.icon, 40, UI.BROWN if (p.icon as String).begins_with("g_") else null))
	var t := UI.vbox(0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	t.add_child(UI.head(p.name, 23))
	t.add_child(UI.para(p.text, 17, UI.soft()))
	h.add_child(_pick(id, now))
	v.add_child(UI.para(p.rule_text, 19))
	var w := ps.words(id, r)
	if p.has("relic") and Game.state.relics_worn.is_empty(): w[1] += (", " if not w[1].is_empty() else "") + "You wear no relic yet"
	_line(v, "g_plus", w[0], UI.GREEN)
	_line(v, "g_minus", w[1], UI.TERRA)
	var n := ps.next_at(id)
	var row := UI.hbox(8)
	v.add_child(row)
	row.add_child(UI.chip("Rank " + PlanService.ROMAN[r - 1], UI.GOLD.darkened(0.25)))
	if n == 0: row.add_child(UI.label("%s waves held. This is the highest rank." % NumberFormat.group(ps.held(id)), 17, UI.soft()))
	else:
		var b := UI.bar(UI.GOLD, 10)
		var from := int(Content.plan_data.ranks[r - 1])
		b.value = (ps.held(id) - from) / float(n - from)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		var l := UI.label("%s of %s waves" % [NumberFormat.group(ps.held(id)), NumberFormat.group(n)], 17, UI.soft())
		row.add_child(UI.tip(l, "Waves in the farther half of your road count. Each rank makes what the plan gives %s stronger, never what it costs." % NumberFormat.percent(float(Content.plan_data.per_rank), 0)))


func _line(v: Container, ic: String, text: String, k: Color) -> void:
	if text.is_empty(): return
	var h := UI.hbox(6)
	v.add_child(h)
	var i := UI.icon(ic, 18, k)
	i.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(i)
	h.add_child(UI.para(text, 18, UI.soft()))
