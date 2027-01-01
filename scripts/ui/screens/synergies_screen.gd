extends Screen
## Formation bonuses: which are active, what each needs and how close the squad is.


func _init() -> void:
	setup("Synergies", "nav_fighters")


func start() -> void:
	watch(Events.formation_changed)


func build() -> void:
	var on := Game.stats.active_synergies.size()
	note("%d of %d bonuses are active. They count every fighter on the field, in all lanes." % [on, Content.synergies.size()])
	var list := Content.synergies.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.id in Game.stats.active_synergies) and not (b.id in Game.stats.active_synergies))
	for s: Dictionary in list: body.add_child(card(s))


static func card(s: Dictionary) -> Control:
	var on: bool = s.id in Game.stats.active_synergies
	var sc := UI.card(UI.CARD if on else UI.DEEP, UI.GREEN if on else UI.LINE, 9)
	var sh := UI.hbox(10)
	sc.add_child(sh)
	sh.add_child(UI.icon("g_check" if on else "g_minus", 24, UI.GREEN if on else UI.SOFT))
	var sv := UI.vbox(0)
	sh.add_child(sv)
	sv.add_child(UI.label("%s: %s" % [s.name, s.text], 19, null, on))
	sv.add_child(UI.para(Content.text_mods(s.mods), 17, UI.soft()))
	return sc
