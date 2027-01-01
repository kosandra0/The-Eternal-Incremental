extends Node
## First scene: checks content, applies settings, then opens the title screen.

func _ready() -> void:
	if await OnlyOne.somebody(get_tree()):
		get_tree().quit()
		return
	Game.add_child(OnlyOne.new())
	RenderingServer.set_default_clear_color(UI.PAPER)
	WindowSettings.apply()
	Events.settings_changed.connect(func(k: String) -> void:
		if k.begins_with("graphics") or k.begins_with("general"): WindowSettings.apply(k))
	if Content.load_errors.size() > 0:
		var l := Label.new()
		l.text = "Some game files are missing or damaged. Please reinstall the game.\n\n" + "\n".join(Content.load_errors)
		l.position = Vector2(80, 80)
		l.add_theme_color_override("font_color", UI.INK)
		add_child(l)
		return
	await get_tree().process_frame
	PackFiles.mount_all()
	ModFiles.scan()
	ModFiles.apply()
	Game.updater.start()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
