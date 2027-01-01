extends Screen
## Expansion packs: what is inside, unlocking them with gems or ribbons, fetching the file, and the chapters of their tales.

static var inside := ""			# pack that is opened up


func _init() -> void:
	setup("Expansions", "g_pack")


func start() -> void:
	watch(Events.packs_changed)
	watch(Events.mode_changed, 1)
	if arg is String and Content.packs.has(arg): inside = arg


func build() -> void:
	var ps := Game.packs
	note("%d of %d unlocked. Packs cost gems or event ribbons that you earn by playing. Real money is never asked for." % [ps.count(), Content.packs.size()])
	for id: String in Content.packs: _card(id)
	section("Files")
	note("A pack is one file. Drop it anywhere on this window, or put it into the folder below. The game opens only the original files and leaves every other file alone.")
	if not ps.can_fetch(): note("Downloading from here opens together with the game's website.")
	var h := UI.hbox(10)
	body.add_child(h)
	h.add_child(UI.button("Open the folder", func() -> void:
		DirAccess.make_dir_recursive_absolute(PackFiles.own_folder())
		OS.shell_open(ProjectSettings.globalize_path(PackFiles.own_folder()))))
	h.add_child(UI.button("Look again", func() -> void:
		PackFiles.mount_all()
		ps.changed()))


static func megabytes(n: int) -> String:
	return "%.1f MB" % (n / 1000000.0)


func _card(id: String) -> void:
	var ps := Game.packs
	var p: Dictionary = Content.packs[id]
	var c := UI.card(UI.GOOD if ps.open(id) else UI.CARD if ps.reached(id) else UI.DEEP, Color(p.colour), 12)
	body.add_child(c)
	var v := UI.vbox(7)
	c.add_child(v)
	var h := UI.hbox(12)
	v.add_child(h)
	h.add_child(_picture(id, p))
	var t := UI.vbox(2)
	h.add_child(t)
	t.add_child(UI.head(p.name, 23))
	t.add_child(UI.para(p.text, 18, UI.soft()))
	if ps.open(id): t.add_child(UI.label("Unlocked and ready", 18, UI.GREEN, true))
	elif ps.owned(id): t.add_child(UI.label("Unlocked, the file is missing" if PackFiles.find(id).is_empty() else "Unlocked, load the new file", 18, UI.TERRA, true))
	elif not ps.reached(id): t.add_child(UI.label("Opens at wave %d" % int(p.wave), 18, UI.TERRA, true))
	h.add_child(UI.button("Less" if inside == id else "Look inside", func() -> void:
		inside = "" if inside == id else id
		rebuild(), "On" if inside == id else ""))
	if inside == id: _inside(v, id, p)
	if not ps.owned(id): _shop(v, id)
	elif not ps.open(id): _file(v, id, p)
	elif inside == id: _tale(v, id)


func _picture(id: String, p: Dictionary) -> Control:
	var path := "res://assets/packs/%s.jpg" % id
	if ResourceLoader.exists(path):
		var t := TextureRect.new()
		t.texture = load(path)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.custom_minimum_size = Vector2(168, 96)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return t
	var r := ColorRect.new()
	r.color = Color(p.colour)
	r.custom_minimum_size = Vector2(12, 64)
	return r


func _inside(v: VBoxContainer, id: String, p: Dictionary) -> void:
	v.add_child(HSeparator.new())
	v.add_child(UI.para("For good, everywhere: %s" % Content.text_mods(p.mods), 19, UI.GREEN))
	for row: Array in [["Origin", "%s, a people of six fighters with a bond of their own" % p.origin], ["Fighters", ", ".join(p.fighters)], ["Battle plan", p.plan], ["Relic", p.relic],
			["Tale", "%s, five battles with a lasting bonus" % p.tale], ["Scenery", "%s. %s" % [p.scenery, p.scenery_text]], ["Theme", p.theme], ["Buttons", p.button], ["Music", p.track], ["File", megabytes(int(p.size))]]:
		var h := UI.hbox(8)
		v.add_child(h)
		var l := UI.label(row[0], 18, UI.soft(), true)
		l.custom_minimum_size.x = 104
		l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(l)
		h.add_child(UI.para(row[1], 18))
	if not Game.packs.open(id): return
	var g := UI.hbox(4)
	v.add_child(g)
	for f: Dictionary in PackFiles.mounted[id].fighters: g.add_child(UI.tip(UI.face(f.id, 58), "%s\n%s, wave %d" % [f.name, f.role, int(f.wave)]))
	var b := UI.hbox(8)
	v.add_child(b)
	b.add_child(UI.button("Theme, buttons, scenery, music", func() -> void: Events.open_screen.emit("themes", null), "", "g_palette"))


func _shop(v: VBoxContainer, id: String) -> void:
	var ps := Game.packs
	for which: String in ["price", "price2"]:
		v.add_child(price_button("Unlock", func() -> Dictionary: return ps.price(id, which), func() -> void:
			if ps.buy(id, which): Audio.play("unlock")
			else: Audio.play("deny"), func() -> bool: return ps.reached(id)))
	if PackFiles.mounted.has(id): v.add_child(UI.label("The file is already on this computer.", 17, UI.soft()))


func _file(v: VBoxContainer, id: String, p: Dictionary) -> void:
	var ps := Game.packs
	v.add_child(UI.para(("You own this pack for good. Its file, %s (%s), is not on this computer yet." if PackFiles.find(id).is_empty() else "You own this pack for good. Its file on this computer, %s, is from another version of the game. Load the new one (%s) once.") % [p.file, megabytes(int(p.size))], 18))
	if ps.loading == id:
		var b := UI.bar(UI.GREEN, 14)
		v.add_child(b)
		var h := UI.hbox(8)
		v.add_child(h)
		var l := UI.label("", 18, UI.soft())
		h.add_child(l)
		h.add_child(UI.gap())
		h.add_child(UI.button("Stop", func() -> void: ps.cancel()))
		live(func() -> void:
			b.value = ps.share()
			UI.set_text(l, "%d%%" % int(ps.share() * 100.0)))
		return
	if ps.can_fetch(): v.add_child(UI.button("Download", func() -> void:
		var e := ps.fetch(id)
		if not e.is_empty(): Events.toast.emit(e, "warn"), "Green"))


func _tale(v: VBoxContainer, id: String) -> void:
	var ps := Game.packs
	var t := ps.tale(id)
	var done := ps.chapter(id)
	v.add_child(HSeparator.new())
	v.add_child(UI.head(t.name, 21))
	v.add_child(UI.para("%s Each chapter gives %s for good (now ×%d). The battles are as hard as your current run." % [t.text, Content.text_mods(t.bonus), done], 18, UI.soft()))
	for n in t.chapters.size():
		var ch: Dictionary = t.chapters[n]
		var h := UI.hbox(10)
		v.add_child(h)
		h.add_child(UI.icon("g_check" if n < done else "g_sword" if n == done else "g_lock", 22, UI.GREEN if n < done else UI.TERRA if n == done else UI.soft()))
		var w := UI.vbox(0)
		h.add_child(w)
		w.add_child(UI.label("%d. %s" % [n + 1, ch.name], 19, null if n <= done else UI.soft(), true))
		w.add_child(UI.para("%s %d waves." % [ch.text, int(ch.waves)], 17, UI.soft()))
		if n > done: continue
		h.add_child(UI.button("Again" if n < done else "Enter", func() -> void:
			if Game.mode != "main":
				Events.toast.emit("Finish the current run first.", "warn")
				return
			var e := Game.modes.begin("tale", "%s:%d" % [id, n])
			if e.is_empty(): closed.emit()
			else: Events.toast.emit(e, "warn"), "" if n < done else "Terra"))
