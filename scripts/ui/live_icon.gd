class_name LiveIcon
extends TextureRect
## The picture on a button. It comes alive while the button is pointed at: gears turn, the globe spins, the bell rings. Pictures of the menu
## play a short film of their own model (assets/icons/live, 24 pictures in six columns); one-colour signs move in a way that fits what they do.
## It always ends the movement it has begun, so nothing ever jumps back.

const FRAMES := 24
const COLS := 6
## Films: seconds of one round.
const FILMS := {"grp_battle": 1.0, "grp_army": 1.5, "grp_growth": 1.4, "grp_world": 1.7, "grp_progress": 1.2, "grp_system": 0.9, "nav_settings": 0.9, "pg_updates": 0.9, "pg_help": 1.1}
## Signs: [movement, seconds of one round].
const MOVES := {"g_eye": ["blink", 1.1], "g_eye_off": ["blink", 1.1], "g_menu": ["wave", 0.8], "g_chest": ["hop", 0.7], "g_pause": ["beat", 0.8], "g_play": ["right", 0.7], "g_next": ["right", 0.7], "g_back": ["left", 0.7],
	"g_up": ["up", 0.7], "g_down": ["down", 0.7], "g_tray": ["down", 0.8], "g_auto": ["turn", 1.0], "g_swap": ["turn", 1.2], "g_clock": ["turn", 1.6], "g_close": ["quarter", 0.5], "g_plus": ["quarter", 0.5], "g_bell": ["ring", 0.9],
	"g_hand": ["down", 0.7], "g_sword": ["chop", 0.7], "g_heart": ["beat", 0.8], "g_star": ["turn", 1.4], "g_save": ["hop", 0.7], "g_search": ["round", 1.0], "g_sound": ["beat", 0.6], "g_mute": ["shake", 0.6],
	"g_lock": ["shake", 0.5], "g_shield": ["beat", 0.8], "g_flame": ["wave", 0.7], "g_info": ["hop", 0.7], "g_warn": ["shake", 0.6], "g_target": ["beat", 0.8], "g_check": ["hop", 0.6],
	"skill_rally": ["flag", 0.9], "skill_star": ["fall", 0.8], "skill_mend": ["beat", 0.8]}

static var _films := {}

var id := ""
var hot := false
var _t := 0.0
var _round := 1.0
var _still: Texture2D
var _film: AtlasTexture


func _ready() -> void: set_process(false)


func _init() -> void:
	offset_transform_enabled = true
	offset_transform_visual_only = true
	offset_transform_pivot_ratio = Vector2(0.5, 0.5)


## The other pictures of the game (pages, nav, currencies) get one friendly movement.
static func move_of(what: String) -> Array:
	if MOVES.has(what): return MOVES[what]
	return ["nod", 0.9]


static func film(what: String) -> Texture2D:
	if not FILMS.has(what) or ModFiles.pictures.has("icons/" + what): return null		# a mod's own picture has no film
	if not _films.has(what):
		var p := "res://assets/icons/live/%s.png" % what
		_films[what] = load(p) if ResourceLoader.exists(p) else null
	return _films[what]


func wake() -> void:
	if hot or Settings.reduced_motion(): return
	hot = true
	if is_processing(): return
	_t = 0.0
	var f := film(id)
	_round = FILMS[id] if f != null else move_of(id)[1]
	if f != null:
		_still = texture
		_film = AtlasTexture.new()
		_film.atlas = f
		_film.region = Rect2(Vector2.ZERO, f.get_size() / Vector2(COLS, FRAMES / COLS))
		texture = _film
	set_process(true)


func sleep() -> void: hot = false


## Another picture at rest. A film that is running goes on when it is still the same one.
func change(t: Texture2D) -> void:
	if _film != null:
		if t == _still: return
		_film = null
	if texture != t: texture = t


func _process(delta: float) -> void:
	_t += delta
	if _t >= _round:
		if hot and is_visible_in_tree(): _t = fposmod(_t, _round)
		else:
			set_process(false)
			hot = false
			_pose(0.0)
			if _film != null:
				if texture == _film: texture = _still
				_film = null
			return
	if _film != null:
		var i := mini(FRAMES - 1, int(_t / _round * FRAMES))
		_film.region.position = Vector2(i % COLS, i / COLS) * _film.region.size
	else: _pose(_t / _round)


## `u` runs from 0 to 1; every movement begins and ends at rest.
func _pose(u: float) -> void:
	var turn := 0.0
	var at := Vector2.ZERO
	var big := Vector2.ONE
	var s := sin(u * PI)
	match move_of(id)[0]:
		"turn": turn = TAU * smoothstep(0.0, 1.0, u)
		"quarter": turn = PI * 0.5 * smoothstep(0.0, 0.7, u) if u > 0.0 else 0.0
		"ring": turn = 0.36 * sin(u * TAU * 2.0) * (1.0 - u * 0.6) * minf(1.0, (1.0 - u) * 5.0)
		"shake": turn = 0.2 * sin(u * TAU * 2.0) * s
		"wave", "flag": turn = 0.16 * sin(u * TAU)
		"nod":
			turn = 0.13 * sin(u * TAU)
			at.y = -0.05 * s
			big = Vector2.ONE * (1.0 + 0.07 * s)
		"chop": turn = -0.5 * s * s
		"beat": big = Vector2.ONE * (1.0 + 0.16 * maxf(0.0, sin(u * TAU * 1.5)) * minf(1.0, (1.0 - u) * 4.0))
		"hop":
			at.y = -0.2 * absf(sin(u * PI))
			big = Vector2(1.0 - 0.06 * s, 1.0 + 0.1 * s)
		"blink": big.y = 1.0 - 0.9 * (maxf(0.0, 1.0 - absf(u - 0.3) * 9.0) + maxf(0.0, 1.0 - absf(u - 0.62) * 9.0))
		"up": at.y = -0.2 * s
		"down": at.y = 0.2 * s
		"right": at.x = 0.18 * s
		"left": at.x = -0.18 * s
		"round": at = Vector2(sin(u * TAU), 1.0 - cos(u * TAU)) * 0.1
		"fall":
			at = Vector2(0.22, -0.22) * (1.0 - absf(u * 2.0 - 1.0)) * 0.8
			turn = -0.25 * s
	offset_transform_rotation = turn
	offset_transform_position = at * size
	offset_transform_scale = big
