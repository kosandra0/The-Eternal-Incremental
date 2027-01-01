class_name WindowSettings
extends RefCounted
## Applies window, frame-rate and render-scale settings.

const LOWEST := 0.6
static var _gpu := 0.0
static var _seen := 0


## The next 3D scale for a measured GPU time: down when the frame budget is nearly used, up again only with clear room.
static func next_scale(now: float, gpu_ms: float, budget_ms: float, top: float) -> float:
	if gpu_ms > budget_ms * 0.88: return maxf(minf(LOWEST, top), snappedf(now * clampf(sqrt(budget_ms * 0.8 / gpu_ms), 0.8, 0.97), 0.05))
	if gpu_ms * pow((now + 0.05) / now, 2.0) < budget_ms * 0.78: return minf(top, now + 0.05)
	return now


## Called every frame by the playing screen; looks at one second at a time.
static func adapt() -> void:
	if Tray.on or not Settings.get_value("graphics.auto_scale") or DisplayServer.get_name() == "headless": return
	var w := (Engine.get_main_loop() as SceneTree).root
	_gpu += RenderingServer.viewport_get_measured_render_time_gpu(w.get_viewport_rid())
	_seen += 1
	if _seen < 60: return
	var to := next_scale(w.scaling_3d_scale, _gpu / _seen, 1000.0 / clampf(Engine.max_fps if Engine.max_fps > 0 else 60, 30, 60), top_scale())
	if not is_equal_approx(to, w.scaling_3d_scale): w.scaling_3d_scale = to
	_gpu = 0.0
	_seen = 0


## How finely the 3D picture is drawn. In a window the window itself has the chosen size; on the whole screen the picture is
## worked out at the chosen resolution and then fitted to the screen, while texts and buttons stay sharp.
static func top_scale() -> float:
	var own: float = Settings.get_value("graphics.render_scale")
	var r: String = Settings.get_value("graphics.resolution")
	if r == "native" or Settings.get_value("graphics.window_mode") == "windowed": return own
	var screen := DisplayServer.screen_get_size((Engine.get_main_loop() as SceneTree).root.current_screen)
	return clampf(own * float(r.get_slice("x", 1)) / maxf(1.0, screen.y), 0.25, 2.0)


static func apply(key: String = "") -> void:
	if DisplayServer.get_name() == "headless" or Tray.on:
		return
	var w := (Engine.get_main_loop() as SceneTree).root
	if key.is_empty() or key in ["graphics.window_mode", "graphics.resolution", "graphics.title_bar", "graphics.*"]:
		var mode: String = Settings.get_value("graphics.window_mode")
		var target: int = {"windowed": Window.MODE_WINDOWED, "borderless": Window.MODE_FULLSCREEN, "fullscreen": Window.MODE_EXCLUSIVE_FULLSCREEN}[mode]
		if w.mode != target:
			w.mode = target
		if mode == "windowed":
			w.borderless = TitleBar.wanted()
			w.min_size = Vector2i(960, 540)
			var r: String = Settings.get_value("graphics.resolution")
			var scr := DisplayServer.screen_get_usable_rect(w.current_screen)
			var size := scr.size - Vector2i(80, 90)
			if r != "native":
				size = Vector2i(int(r.split("x")[0]), int(r.split("x")[1])).min(scr.size)
			w.size = size
			w.position = scr.position + (scr.size - size) / 2
		TitleBar.round_off()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Settings.get_value("graphics.vsync") else DisplayServer.VSYNC_DISABLED)
	var f: String = Settings.get_value("graphics.fps_limit")
	Engine.max_fps = 0 if f == "unlimited" else int(f)
	w.scaling_3d_scale = top_scale()
	_gpu = 0.0
	_seen = 0
	RenderingServer.viewport_set_measure_render_time(w.get_viewport_rid(), Settings.get_value("graphics.auto_scale"))
	var aa: String = Settings.get_value("graphics.anti_aliasing")
	w.msaa_3d = {"msaa_2x": Viewport.MSAA_2X, "msaa_4x": Viewport.MSAA_4X}.get(aa, Viewport.MSAA_DISABLED)
	w.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if aa == "fxaa" else Viewport.SCREEN_SPACE_AA_DISABLED
	w.content_scale_factor = Settings.get_value("general.ui_scale")
