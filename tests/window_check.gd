extends Node
## Looks at the real window: size, 3D scale and round corners for a few settings. Prints one line for each.
func _ready() -> void:
	Settings.safe_mode = true
	for x: Array in [["windowed", "1280x720"], ["windowed", "960x540"], ["borderless", "1280x720"], ["borderless", "native"], ["windowed", "1366x768"]]:
		Settings.values["graphics.window_mode"] = x[0]
		Settings.values["graphics.resolution"] = x[1]
		WindowSettings.apply("graphics.*")
		await get_tree().create_timer(1.0).timeout
		print("window ", x, " size ", get_window().size, " scale3d ", snappedf(get_window().scaling_3d_scale, 0.001))
	TitleBar.attach(Control.new())
	await get_tree().create_timer(1.0).timeout
	TitleBar.round_off()
	await get_tree().create_timer(0.6).timeout
	var p := get_window().position
	var pic := DisplayServer.screen_get_image_rect(Rect2i(p, Vector2i(60, 60)))
	if pic != null: pic.save_png("user://corner.png")
	var s := get_window().size
	pic = DisplayServer.screen_get_image_rect(Rect2i(p + s - Vector2i(60, 60), Vector2i(60, 60)))
	if pic != null: pic.save_png("user://corner2.png")
	print(ProjectSettings.globalize_path("user://corner.png"))
	get_tree().quit()
