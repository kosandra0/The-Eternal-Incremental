extends Screen
## Rebirth, Ascension and Transcendence: exact preview, what goes, what stays, and permanent perks.

static var layer := "rebirth"


func _init() -> void:
	setup("Renewal", "nav_prestige")


func start() -> void:
	watch(Events.wave_completed, 1)


func build() -> void:
	var pr := Game.prestige
	var names := {}
	for l: String in PrestigeService.LAYERS: names[PrestigeService.TITLE[l]] = l
	bar.add_child(tabs(names.keys(), PrestigeService.TITLE[layer], func(n: String) -> void:
		layer = names[n]
		to_top()
		rebuild()))
	var cur: String = PrestigeService.CURRENCY[layer]
	var c := UI.card(UI.WARM, UI.TERRA, 14)
	body.add_child(c)
	var v := UI.vbox(6)
	c.add_child(v)
	v.add_child(UI.para({"rebirth": "Start the climb again from the first wave. Renewal Seeds make every later run faster.",
		"ascension": "A deeper reset. Ancient Sigils change how you grow.", "transcendence": "The deepest reset. Eternal Essence never leaves you."}[layer], 20))
	var h := UI.hbox(10)
	v.add_child(h)
	h.add_child(UI.icon(cur, 46))
	var gain := UI.label("", 28, UI.GREEN.darkened(0.2), true)
	h.add_child(gain)
	h.add_child(UI.gap())
	h.add_child(UI.label("You hold %s" % UI.num(Game.economy.balance(cur)), 19, UI.soft()))
	live(func() -> void: UI.set_text(gain, "+%s %s" % [UI.num(pr.payout(layer)), Content.currency_name(cur, UI.num(pr.payout(layer)))]))
	var miss := pr.missing(layer)
	for m: String in miss:
		var r := UI.hbox(8)
		r.add_child(UI.icon("g_lock", 20, UI.SOFT))
		r.add_child(UI.para(m, 19, UI.soft()))
		v.add_child(r)
	if layer == "rebirth" and miss.is_empty():
		v.add_child(UI.para("Each further wave adds more. Every seed you earn also strengthens everyone, even after you spend it: now ×%s." % UI.num(Game.stats.prestige_mult()), 18, UI.soft()))
		var worth := UI.para("", 19, UI.GREEN.darkened(0.2))
		v.add_child(worth)
		live(func() -> void:
			var f := pr.stronger("rebirth")
			UI.set_text(worth, "Beginning again now makes every fighter ×%s stronger, even before you spend a seed.%s" % [UI.num(BigNum.of(f)), "" if f >= 1.5 else " Going a little farther first pays off."]))
	var b := UI.button(PrestigeService.TITLE[layer] + " now", _ask, "Terra")
	b.custom_minimum_size.y = 54
	b.disabled = not miss.is_empty() or pr.payout(layer).signum() <= 0
	v.add_child(b)
	var two := UI.hbox(10)
	body.add_child(two)
	for x: Array in [["Resets", pr.resets(layer), UI.TERRA, "g_close"], ["Stays", pr.keeps(layer), UI.GREEN, "g_check"]]:
		var k := UI.card(UI.CARD, x[2], 10)
		k.size_flags_vertical = Control.SIZE_FILL
		two.add_child(k)
		var kv := UI.vbox(3)
		k.add_child(kv)
		kv.add_child(UI.label(x[0], 21, x[2], true))
		for t: String in x[1]:
			var r := UI.hbox(6)
			var ic := UI.icon(x[3], 16, x[2])
			r.add_child(ic)
			r.add_child(UI.para(t, 17))
			kv.add_child(r)
	section(Content.prestige[layer].name)
	for p: Dictionary in Content.prestige[layer].perks: _perk(p)


func _perk(p: Dictionary) -> void:
	var pr := Game.prestige
	var rk := pr.perk_rank(p.id)
	var c := UI.card(UI.CARD, UI.GREEN if pr.perk_maxed(p.id) else UI.LINE, 10)
	body.add_child(c)
	var v := UI.vbox(3)
	c.add_child(v)
	var h := UI.hbox(8)
	v.add_child(h)
	h.add_child(UI.label(p.name, 21, null, true))
	h.add_child(UI.label("rank %d%s" % [rk, " of %d" % int(p.max) if int(p.max) > 0 else ""], 18, UI.soft()))
	v.add_child(UI.para(p.text, 18, UI.soft()))
	if not pr.perk_maxed(p.id):
		v.add_child(price_button("Learn", func() -> Dictionary: return pr.perk_cost(p.id), func() -> void:
			if pr.perk_buy(p.id):
				Audio.play("evolve")
				rebuild()))


func _ask() -> void:
	var pr := Game.prestige
	var d := Dialog.confirm(get_tree().current_scene.ui, PrestigeService.TITLE[layer] + "?", "You receive %s %s. A backup of this moment is saved first." % [UI.num(pr.payout(layer)), Content.currency_name(PrestigeService.CURRENCY[layer], UI.num(pr.payout(layer)))], PrestigeService.TITLE[layer], func() -> void:
		if not pr.commit(layer): Events.toast.emit("Not possible right now.", "warn"))
	d.content.add_child(UI.label("These reset:", 20, UI.TERRA, true))
	d.content.add_child(UI.para(", ".join(pr.resets(layer)) + ".", 19))
