extends Node
## Typed, versioned settings. Defaults follow the specification's key register. Stored apart from progress,
## so resetting settings can never touch a save.

const SCHEMA := 1

## key -> [type, default, options or [min, max, step]]
const DEFS := {
	"general.language": ["enum", "system", ["system", "en"]],
	"general.ui_scale": ["float", 1.0, [0.8, 1.4, 0.05]],
	"general.text_size": ["enum", "normal", ["small", "normal", "large", "extra_large"]],
	"general.tooltip_mode": ["enum", "hover_and_click", ["hover", "click", "hover_and_click"]],
	"general.tutorial_hints": ["bool", true],
	"general.pause_on_focus_loss": ["bool", false],
	"general.startup_page": ["enum", "battlefield", ["battlefield", "fighters", "upgrades", "research", "headquarters", "profile", "statistics"]],
	"general.confirm_expensive": ["bool", true],
	"general.welcome_back": ["bool", true],
	"general.on_close": ["enum", "ask", ["ask", "tray", "quit"]],
	"general.tray_icon": ["bool", true],
	"general.tray_sound": ["bool", false],
	"general.tray_seen": ["bool", false],
	"general.compact_hud": ["bool", false],
	"general.theme": ["name", "hearth"],
	"general.buttons": ["name", "classic"],
	"general.scenery": ["name", "road"],
	"general.track": ["name", "road"],
	"mods.on": ["dict", {}],
	"general.theme_light": ["bool", true],
	"graphics.resolution": ["enum", "native", ["native", "960x540", "1280x720", "1366x768", "1600x900", "1920x1080", "2560x1440", "3840x2160"]],
	"graphics.window_mode": ["enum", "borderless", ["windowed", "borderless", "fullscreen"]],
	"graphics.title_bar": ["bool", true],
	"graphics.vsync": ["bool", true],
	"graphics.fps_limit": ["enum", "60", ["30", "45", "60", "90", "120", "unlimited"]],
	"graphics.render_scale": ["float", 1.0, [0.5, 1.0, 0.05]],
	"graphics.auto_scale": ["bool", false],
	"graphics.preset": ["enum", "low", ["low", "medium", "high", "custom"]],
	"graphics.texture_quality": ["enum", "medium", ["low", "medium", "high"]],
	"graphics.shadow_quality": ["enum", "low", ["off", "low", "medium", "high"]],
	"graphics.shadow_distance": ["enum", "near", ["off", "near", "medium", "far"]],
	"graphics.anti_aliasing": ["enum", "off", ["off", "fxaa", "msaa_2x", "msaa_4x"]],
	"graphics.foliage_density": ["enum", "low", ["low", "medium", "high"]],
	"graphics.animals": ["bool", true],
	"graphics.particle_quality": ["enum", "low", ["off", "low", "medium", "high"]],
	"graphics.model_detail": ["enum", "medium", ["low", "medium", "high"]],
	"graphics.animation_detail": ["enum", "medium", ["low", "medium", "high"]],
	"graphics.weather_effects": ["bool", true],
	"graphics.bloom": ["bool", false],
	"graphics.camera_shake": ["float", 0.0, [0.0, 1.0, 0.1]],
	"graphics.damage_text_density": ["enum", "reduced", ["all", "reduced", "critical", "off"]],
	"graphics.show_fps": ["bool", false],
	"audio.master": ["float", 1.0, [0.0, 1.0, 0.05]],
	"audio.music": ["float", 0.7, [0.0, 1.0, 0.05]],
	"audio.effects": ["float", 0.8, [0.0, 1.0, 0.05]],
	"audio.combat": ["float", 0.8, [0.0, 1.0, 0.05]],
	"audio.ui": ["float", 0.7, [0.0, 1.0, 0.05]],
	"audio.ambient": ["float", 0.5, [0.0, 1.0, 0.05]],
	"audio.mute_unfocused": ["bool", false],
	"audio.limit_repeated_effects": ["bool", true],
	"audio.variation": ["bool", true],
	"game.default_speed": ["enum", "1x", ["1x", "last"]],
	"game.default_target": ["enum", "recommended", ["recommended", "first", "last", "strongest", "weakest", "nearest", "boss", "armoured", "support", "marked"]],
	"game.auto_wave": ["bool", false],
	"game.boss_speed_cap": ["enum", "none", ["none", "1x", "2x"]],
	"game.damage_display": ["enum", "all", ["all", "critical", "boss", "aggregate", "off"]],
	"game.enemy_health": ["enum", "damaged", ["always", "damaged", "elite", "off"]],
	"game.fighter_health": ["enum", "damaged", ["always", "damaged", "off"]],
	"game.dps_window": ["enum", "15s", ["5s", "15s", "60s", "encounter"]],
	"game.number_notation": ["enum", "short", ["normal", "short", "full", "scientific", "engineering", "layered"]],
	"game.number_decimals": ["int", 2, [0, 6, 1]],
	"game.number_grouping": ["enum", "locale", ["locale", "comma", "thin_space", "none"]],
	"game.exact_value_copy": ["bool", true],
	"game.offline_report_detail": ["enum", "normal", ["compact", "normal", "detailed"]],
	"game.auto_claim": ["bool", false],
	"accessibility.reduced_motion": ["bool", false],
	"accessibility.reduce_flashes": ["bool", false],
	"accessibility.high_contrast": ["bool", false],
	"accessibility.colour_assist": ["enum", "off", ["off", "protan", "deutan", "tritan"]],
	"accessibility.large_text": ["bool", false],
	"accessibility.damage_outline": ["bool", true],
	"controls.camera_sensitivity": ["float", 1.0, [0.3, 2.5, 0.1]],
	"controls.zoom_sensitivity": ["float", 1.0, [0.3, 2.5, 0.1]],
	"controls.invert_drag": ["bool", false],
	"controls.invert_zoom": ["bool", false],
	"controls.bindings": ["dict", {}],
	"save.auto_backup": ["bool", true],
	"save.backup_count": ["int", 3, [1, 10, 1]],
	"performance.low_end": ["bool", false],
	"performance.effect_cap": ["int", 120, [20, 300, 20]],
	"performance.background_simulation": ["bool", true],
	"updates.notify": ["bool", true],
	"updates.check": ["bool", true],
	"updates.auto": ["bool", false],
}

## Kept like settings, but shown in no list.
const UNSEEN := ["controls.bindings", "general.tray_seen"]
const PRESET_KEYS := ["graphics.texture_quality", "graphics.shadow_quality", "graphics.shadow_distance", "graphics.anti_aliasing",
	"graphics.foliage_density", "graphics.particle_quality", "graphics.model_detail", "graphics.animation_detail", "graphics.bloom"]
const PRESETS := {
	"low": ["low", "low", "near", "off", "low", "low", "low", "low", false],
	"medium": ["medium", "medium", "medium", "fxaa", "medium", "medium", "medium", "medium", false],
	"high": ["high", "high", "far", "msaa_2x", "high", "high", "high", "high", true],
}

## action -> [label, default key]
const ACTIONS := {
	"pause": ["Pause", KEY_SPACE], "speed_1": ["Speed 1×", KEY_1], "speed_2": ["Speed 2×", KEY_2], "speed_3": ["Speed 3×", KEY_3], "speed_4": ["Speed 4×", KEY_4],
	"speed_5": ["Speed 5×", KEY_5], "speed_8": ["Speed 8×", KEY_6], "speed_10": ["Speed 10×", KEY_7], "speed_12": ["Speed 12×", KEY_8],
	"lane_1": ["Work on lane 1", KEY_Z], "lane_2": ["Work on lane 2", KEY_X], "lane_3": ["Work on lane 3", KEY_C],
	"advance": ["Next wave", KEY_N], "auto_wave": ["Toggle auto-advance", KEY_B],
	"skill_1": ["Rally", KEY_Q], "skill_2": ["Falling Star", KEY_E], "skill_3": ["Mend", KEY_R],
	"cam_left": ["Camera left", KEY_A], "cam_right": ["Camera right", KEY_D], "cam_up": ["Camera forward", KEY_W], "cam_down": ["Camera back", KEY_S],
	"cam_reset": ["Reset camera", KEY_HOME], "focus_boss": ["Focus boss", KEY_F],
	"hide_ui": ["Hide or show the interface", KEY_H],
	"open_fighters": ["Fighters", KEY_F1], "open_formation": ["Formation", KEY_F2], "open_upgrades": ["Upgrades", KEY_F3], "open_buildings": ["Buildings", KEY_F4],
	"open_research": ["Research", KEY_F5], "open_modes": ["Modes", KEY_F6], "open_settings": ["Settings", KEY_F10], "open_help": ["Guide", KEY_G],
}

var values: Dictionary = {}
var path := "user://settings.json"
var safe_mode := false
var _save_queued := false
var _held: Dictionary = {}			# looks of the real game while a practice game is open, see hold()


func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--profile="):
			var dir := "user://test_profiles/" + a.trim_prefix("--profile=").validate_filename()
			DirAccess.make_dir_recursive_absolute(dir)
			path = dir + "/settings.json"
		if a == "--safe-graphics":
			safe_mode = true
	load_file()
	_apply_formats()


func load_file() -> void:
	values = {}
	for k: String in DEFS:
		values[k] = _copy(DEFS[k][1])
	if FileAccess.file_exists(path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if d is Dictionary and d.get("values") is Dictionary:
			for k: String in d.values:
				if DEFS.has(k):
					values[k] = validate(k, d.values[k])
		else:
			push_warning("Settings file unreadable; defaults are used.")
			DirAccess.copy_absolute(path, path + ".damaged")
	if safe_mode:
		for k in ["graphics.window_mode", "graphics.resolution", "graphics.render_scale", "graphics.preset"]:
			values[k] = {"graphics.window_mode": "windowed", "graphics.resolution": "1280x720", "graphics.render_scale": 0.75, "graphics.preset": "low"}[k]
		_preset_values("low")


static func _copy(v: Variant) -> Variant:
	return v.duplicate(true) if v is Dictionary else v


func validate(key: String, v: Variant) -> Variant:
	var d: Array = DEFS[key]
	match d[0]:
		"bool":
			return v if v is bool else d[1]
		"float":
			return clampf(float(v), d[2][0], d[2][1]) if v is float or v is int else d[1]
		"int":
			return clampi(int(v), int(d[2][0]), int(d[2][1])) if v is float or v is int else d[1]
		"enum":
			return v if v in d[2] else d[1]
		"name":		# of content that may come with a pack; whoever uses it falls back when it is not there
			return v if v is String and v.length() <= 40 and v.is_valid_identifier() else d[1]
		"dict":
			return v if v is Dictionary else _copy(d[1])
	return d[1]


func get_value(key: String) -> Variant:
	return values[key]


func set_value(key: String, v: Variant) -> void:
	v = validate(key, v)
	if values[key] == v and not v is Dictionary:
		return
	values[key] = v
	if key == "graphics.preset" and PRESETS.has(v):
		_preset_values(v)
	elif key in PRESET_KEYS and values["graphics.preset"] != "custom":
		values["graphics.preset"] = "custom"
	_apply_formats()
	Events.settings_changed.emit(key)
	queue_save()


func _preset_values(p: String) -> void:
	for i in PRESET_KEYS.size():
		values[PRESET_KEYS[i]] = PRESETS[p][i]


func reset_category(cat: String) -> void:
	for k: String in DEFS:
		if k.begins_with(cat + "."):
			values[k] = _copy(DEFS[k][1])
	if cat == "graphics":
		_preset_values("low")
	_apply_formats()
	Events.settings_changed.emit(cat + ".*")
	queue_save()


func queue_save() -> void:
	if _save_queued:
		return
	_save_queued = true
	_flush.call_deferred()


func _flush() -> void:
	_save_queued = false
	save_file()


func save_file() -> bool:
	if safe_mode:
		return true
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Settings could not be saved")
		return false
	f.store_string(JSON.stringify({"schema": SCHEMA, "values": values.merged(_held, true)}, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK


## A practice game may wear any look it has earned. The file keeps the looks of the real game all the while, so that closing the
## program in the middle of it changes nothing.
func hold(keys: Array) -> void:
	for k: String in keys:
		if not _held.has(k): _held[k] = _copy(values[k])


func release() -> void:
	var back := _held
	_held = {}
	for k: String in back: set_value(k, back[k])


func _apply_formats() -> void:
	NumberFormat.notation = ["normal", "short", "full", "scientific", "engineering", "layered"].find(values["game.number_notation"])
	NumberFormat.decimals = values["game.number_decimals"]
	NumberFormat.separator = {"locale": ",", "comma": ",", "thin_space": "\u2009", "none": ""}[values["game.number_grouping"]]


func reduced_motion() -> bool:
	return values["accessibility.reduced_motion"]


# --- key bindings ---------------------------------------------------------------------

func key_for(action: String) -> int:
	return int(values["controls.bindings"].get(action, ACTIONS[action][1]))


func conflict(action: String, key: int) -> String:
	for a: String in ACTIONS:
		if a != action and key_for(a) == key:
			return a
	return ""


func bind(action: String, key: int) -> void:
	values["controls.bindings"][action] = key
	Events.settings_changed.emit("controls.bindings")
	queue_save()


func action_for(key: int) -> String:
	for a: String in ACTIONS:
		if key_for(a) == key:
			return a
	return ""


func key_name(action: String) -> String:
	return OS.get_keycode_string(key_for(action))
