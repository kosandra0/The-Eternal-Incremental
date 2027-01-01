extends Screen
## Recruitment calls with their exact odds.

const NOTE := {"coins": ["Open call", "Travellers of the road."], "contract_seals": ["Contract call", "People who work with a signature."], "rift_shards": ["Rift call", "Those who came through."],
	"chronal_marks": ["Hour call", "They already know that you will ask."], "eternal_sigils": ["Eternal call", "The last volunteers."]}
var open := ""


func _init() -> void:
	setup("Recruitment calls", "nav_fighters")


func start() -> void:
	watch(Events.fighter_recruited, 1)


func build() -> void:
	bar.add_child(UI.button("All fighters", func() -> void: Events.open_screen.emit("fighters", null), "", "g_back"))
	note("A call costs 70% of the average direct price. Somebody new always answers: no duplicates, and every tenth call brings at least an Epic if one is waiting. Direct recruiting stays possible.")
	var any := false
	for p: String in RecruitService.POOLS:
		var list := Game.recruits.candidates(p)
		if list.size() < 2: continue
		any = true
		_pool(p, list)
	if not any:
		var c := UI.card(UI.DEEP, UI.LINE, 16)
		body.add_child(c)
		var h := UI.hbox(16)
		c.add_child(h)
		h.add_child(UI.icon("pg_recruit", 76))
		var v := UI.vbox(4)
		h.add_child(v)
		v.add_child(UI.head("The horn is silent", 23))
		v.add_child(UI.para("A call makes sense when at least two fighters are waiting. New ones come along the road, so reach further waves.", 19, UI.soft()))


func _pool(p: String, list: Array) -> void:
	var c := UI.card()
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	var h := UI.hbox(8)
	v.add_child(h)
	h.add_child(UI.icon(p, 32))
	h.add_child(UI.head(NOTE[p][0], 23))
	h.add_child(UI.gap())
	var left := Game.recruits.calls_until_sure(p)
	h.add_child(UI.label("Epic or better: %s" % ("this call" if left <= 1 else "in %d calls at the latest" % left), 17, UI.soft()))
	v.add_child(UI.para(NOTE[p][1], 18, UI.soft()))
	var odds := Game.recruits.odds(p, list)
	var sum := {}
	for id: String in odds: sum[Content.fighters[id].rarity] = float(sum.get(Content.fighters[id].rarity, 0.0)) + odds[id]
	var rows := HFlowContainer.new()
	v.add_child(rows)
	for r: String in RecruitService.WEIGHT:
		if sum.has(r): rows.add_child(UI.chip("%s %s" % [r, NumberFormat.percent(sum[r], 1)], Color(load("res://scripts/ui/screens/fighters_screen.gd").RCOL[r])))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	v.add_child(f)
	for id: String in list:
		var x := Button.new()
		x.theme_type_variation = "RailButton"
		Motion.wire(x)
		x.custom_minimum_size = Vector2(72, 72)
		x.tooltip_text = "%s, %s\n%s: %s chance" % [Content.fighters[id].name, Content.fighters[id].role, Content.fighters[id].rarity, NumberFormat.percent(odds[id], 1)]
		var i := UI.face(id, 64)
		i.position = Vector2(4, 4)
		x.add_child(i)
		x.pressed.connect(func() -> void: Events.open_screen.emit("fighters", id))
		f.add_child(x)
	v.add_child(price_button("Call", func() -> Dictionary: return Game.recruits.price(p) if Game.recruits.candidates(p).size() > 1 else {}, func() -> void:
		var got := Game.recruits.call_out(p)
		if not got.is_empty():
			Audio.play("recruit")
			Events.toast.emit("%s answered: %s, %s" % [Content.fighters[got].name, Content.fighters[got].rarity, Content.fighters[got].role], "good"), Callable(), "Terra"))
