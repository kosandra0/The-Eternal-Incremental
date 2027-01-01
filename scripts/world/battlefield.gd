class_name Battlefield
extends Node3D
## Draws the running simulation. Reads Game.sim, never changes combat results (except the player's focus mark).

signal picked(kind: String, a: Variant, b: Variant)

const St := SimUnits.St
const UNIT_SHADER := "res://assets/shaders/unit.gdshader"
const ENV_SHADER := "res://assets/shaders/env.gdshader"
const Ev := CombatSim.Ev
const EL := {"Physical": "#e8dcc0", "Nature": "#a8d070", "Fire": "#ff9a4a", "Ice": "#a8dcf0", "Lightning": "#ffe98a", "Wind": "#bfe6cf", "Earth": "#c9a878", "Shadow": "#a48ad0",
	"Light": "#ffe08a", "Arcane": "#c4a4f4", "Support": "#f5b8a8", "Mechanical": "#d9a06a", "heal": "#a8e08a", "chill": "#a8dcf0", "freeze": "#c9ecfa", "summon": "#c49ae0", "slam": "#d9b48a", "stone": "#c9b490",
	"trap": "#c0c4c4", "disrupt": "#b58ac0", "ember": "#ff9a4a", "phase": "#fff0c0", "star": "#ffeaa0", "arcane": "#c4a4f4", "gold": "#ffd45a", "root": "#9ab860", "shadow": "#8a78b0", "burn": "#ff9a4a", "weaken": "#a48ad0",
	"poison": "#a4e07a", "shock": "#ffe98a", "mark": "#f0c860", "vulnerability": "#e8a0c8", "armour_break": "#d8b48a", "silence": "#c0b8d8"}
## Colour assistance: danger rings, marks, free or taken places, health bars.
const ASSIST := {"off": ["#e0532f", "#e2683a", "#5f8a45", "#c23d29", "#5c9940"], "protan": ["#2a4fd6", "#1e3fb8", "#3f6fd0", "#d98a00", "#2f74c9"],
	"deutan": ["#3a2fc8", "#2a2fb0", "#3f6fd0", "#d98a00", "#2f74c9"], "tritan": ["#d4145a", "#c0104e", "#138a86", "#c8203c", "#138a86"]}
const SHOT_COL := {"arrow": "#f3e6c4", "bolt": "#d9c4a0", "orb": "#cba8ff", "ember": "#ffa04a", "shard": "#b4e6fa", "spark": "#ffee96", "leaf": "#b4dc78", "note": "#ffd98a", "stone": "#b4a68e", "dagger": "#d8c8ec",
	"vial": "#a4e88a", "rune": "#d8c4ff"}


class UnitView:
	extends RefCounted
	var phase := 0.0
	var move := 0.0
	var atk := 0.0
	var flash := 0.0
	var yaw := 0.0
	var down := 0.0
	var act := ""			# what the body does besides an ordinary blow: jump, throw, cast, shake
	var act_t := 0.0
	var act_dur := 1.0
	var act_h := 1.0
	var wobble := 0.0		# a practice figure swings after a hit
	var glow := 0.0			# seconds until the next sign of a fighter under Rally


class Shot:
	extends RefCounted
	var kind := ""
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var target: SimUnits.Enemy
	var t := 0.0
	var dur := 0.3
	var arc := 0.0


class Fx:
	extends RefCounted
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var t := 0.0
	var life := 0.5
	var size := 1.0
	var k := Color.WHITE
	var kind := 0
	var uid := 0
	var b := Vector3.ZERO


class Txt:
	extends RefCounted
	var uid := 0
	var pos := Vector3.ZERO
	var value: BigNum
	var text := ""
	var t := 0.0
	var crit := false
	var boss := false
	var k := Color.WHITE
	var dx := 0.0


var cam: CameraRig
var texts: Array[Txt] = []
var show_slots := false
var critters: Critters
var resting := false			# nobody looks: nothing is moved or drawn, the battle itself goes on
var show_yard := false				# the Buildings page is open: every plot is marked, and neighbours with a bond shine
var show_lane := false			# arrows along the selected lane while a lane page is open
var _lane_t := 0.0					# seconds the arrows stay after a quick lane change
var selected_plot := Vector2i(-1, -1)
var clock := 0.0

var _realm := -1
var _env: Node3D
var _env_mat: ShaderMaterial
var _ground_mat: ShaderMaterial
var _life: Array[Node3D] = []		# what people built, by how far the road has been held
var _town: Node3D				# headquarters buildings and restored landmarks
var _town_key := ""
var _spots: Array[Vector2] = []
var _foliage := 1
var _animals := true
const LIFE_WAVES := [0, 25, 150]
const PALACE_WAVES := [0, 40, 120]		# the palace behind the gate grows with the best wave
const GATE := Vector3(-18.0, 0, 0)
var _sun: DirectionalLight3D
var _world: WorldEnvironment
var _layers: Array[Node3D] = []
var _dress := ""						# id of the scenery that stands now
var _weather: MultiMeshInstance3D
var _weather_mat: ShaderMaterial
var _sky := ""							# the sky that is shown, and how far it has come up
var _sky_mix := 0.0
var _batches: Dictionary = {}		# model key -> Batch
var _shots: Array[Shot] = []
var _shot_batch: Dictionary = {}
var _bar_mat: ShaderMaterial
var _pal: Array = ASSIST.off
var _fx: Array[Fx] = []				# decals
var _puffs: Array[Fx] = []
var _beams: Array[Fx] = []
var _bars: Batch
var _decals: Batch
var _puff_batch: Batch
var _beam_batch: Batch
var _views: Dictionary = {}			# object id -> UnitView
var _dying: Array = []				# [enemy, view, t]
var _low := false
var _shadows := true
var _fx_cap := 120
var _puff_scale := 1.0
var _text_mode := "reduced"
var _text_show := "all"
var _anim := 1.0
var _mat: ShaderMaterial
var _flash_ok := true
var fx: BattleFx
var _gates: Array[Node3D] = []		# the gate whole, hurt, broken and fallen
var _gate_state := 0
var _gate_shake := 0.0
var _gate_fall := 0.0
var _rally_t := 0.0
var _rally_tick := 0.0
var _later: Array = []				# [seconds left, what happens then], follows the speed of the battle


func _ready() -> void:
	_mat = ShaderMaterial.new()		# its own copy: the figures on the pages keep their studio light
	_mat.shader = load(UNIT_SHADER)
	cam = CameraRig.new()
	add_child(cam)
	cam.current = true
	_world = WorldEnvironment.new()
	_world.environment = Environment.new()
	add_child(_world)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52, 38, 0)
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.shadow_bias = 0.06
	_sun.shadow_normal_bias = 1.2
	_sun.shadow_opacity = 0.72
	add_child(_sun)
	_env_mat = ShaderMaterial.new()
	_env_mat.shader = load(ENV_SHADER)
	_bar_mat = ShaderMaterial.new()
	var bar_mat := _bar_mat
	bar_mat.shader = load("res://assets/shaders/bar.gdshader")
	bar_mat.render_priority = 10
	var q := QuadMesh.new()
	_bars = Batch.make(q, bar_mat, 160)
	add_child(_bars)
	var dm := ShaderMaterial.new()
	dm.shader = load("res://assets/shaders/decal.gdshader")
	var pl := PlaneMesh.new()
	pl.size = Vector2(2, 2)
	_decals = Batch.make(pl, dm, 320)
	add_child(_decals)
	var pf := Forge.new(3)
	pf.jitter = 0.0
	pf.c("#ffffff").lathe([Vector2(0, -0.5), Vector2(0.5, 0), Vector2(0, 0.5)], 4, false)
	var um := StandardMaterial3D.new()
	um.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	um.vertex_color_use_as_albedo = true
	_puff_batch = Batch.make(pf.mesh(false), um, 320)
	add_child(_puff_batch)
	var bf := Forge.new(4)
	bf.jitter = 0.0
	bf.c("#ffffff").box(Vector3(0, 0, 0.5), Vector3(1, 1, 1))
	_beam_batch = Batch.make(bf.mesh(false), um, 160)
	add_child(_beam_batch)
	_make_shots(um)
	fx = BattleFx.new()
	add_child(fx)
	fx.marks = _mark_ground
	fx.shake = func(amount: float) -> void: cam.shake(amount)
	Events.battlefield_rebuild.connect(rebuild)
	Events.lane_selected.connect(focus_lane)
	Events.headquarters_changed.connect(func(_i: String) -> void: _build_town())
	Events.world_changed.connect(_build_town)
	Events.wave_started.connect(func(_w: int) -> void: _build_town())
	Events.settings_changed.connect(func(k: String) -> void:
		if k in ["general.scenery", "general.*"]: dress()
		if k in ["general.theme", "general.theme_light", "general.*"]: light()
		if k.begins_with("graphics") or k.begins_with("access") or k.begins_with("perf") or k.begins_with("game"): apply_settings())
	apply_settings()
	rebuild()


func _make_shots(um: Material) -> void:
	var make := func(kind: String, f: Forge) -> void:
		var b := Batch.make(f.mesh(false), um, 90)
		_shot_batch[kind] = b
		add_child(b)
	for kind: String in SHOT_COL:
		var f := Forge.new(5)
		f.c(SHOT_COL[kind])
		match kind:
			"arrow", "bolt":
				var l := 0.75 if kind == "arrow" else 0.95
				f.rod(Vector3(0, 0, -l * 0.5), Vector3(0, 0, l * 0.4), 0.03, 0.03, 4)
				f.c("#aeb8bc").at(Vector3(0, 0, l * 0.4), Vector3(90, 0, 0)).lathe([Vector2(0.075, 0), Vector2(0, 0.2)], 4, false).pop()
				f.c("#7aa04e").box(Vector3(0, 0, -l * 0.42), Vector3(0.16, 0.015, 0.16)).box(Vector3(0, 0, -l * 0.42), Vector3(0.015, 0.16, 0.16))
			"stone":
				f.rock(Vector3.ZERO, Vector3.ONE * 0.24, 0.15, 6)
			"dagger":
				f.plate([Vector2(-0.05, -0.2), Vector2(0.05, -0.2), Vector2(0.07, 0.1), Vector2(0, 0.34), Vector2(-0.07, 0.1)], 0.03)
			"leaf":
				f.at(Vector3(0, 0, -0.2), Vector3(90, 0, 0)).leaf(0.5, 0.26, 0.1, 3).pop()
			"note":
				f.ball(Vector3(0, -0.08, 0), Vector3(0.12, 0.09, 0.07), 7, 4).rod(Vector3(0.1, -0.06, 0), Vector3(0.1, 0.26, 0), 0.022).box(Vector3(0.16, 0.24, 0), Vector3(0.14, 0.05, 0.03))
			"rune":
				f.plate(CastFighters.star(0.22, 0.09, 4), 0.05)
			"shard":
				f.at(Vector3.ZERO, Vector3(90, 0, 0)).lathe([Vector2(0, -0.2), Vector2(0.09, 0), Vector2(0, 0.34)], 5, false).pop()
			_:
				f.ball(Vector3.ZERO, 0.16 if kind != "vial" else 0.13, 7, 5)
				f.c(Color(SHOT_COL[kind]).lightened(0.4)).ball(Vector3(0, 0.04, 0.05), 0.09, 6, 4)
		make.call(kind, f)


# --- settings -----------------------------------------------------------------------

func apply_settings() -> void:
	var g := func(k: String) -> Variant: return Settings.get_value(k)
	var low: bool = g.call("performance.low_end")
	var sq: String = "off" if low else g.call("graphics.shadow_quality")
	var sd: String = g.call("graphics.shadow_distance")
	_shadows = sq != "off" and sd != "off"
	_sun.shadow_enabled = _shadows
	var single := _shadows and sq == "low"
	_mat.shader = ModelLib.one_pass(UNIT_SHADER) if single else load(UNIT_SHADER)
	_env_mat.shader = ModelLib.one_pass(ENV_SHADER) if single else load(ENV_SHADER)
	_sun.directional_shadow_max_distance = {"near": 62.0, "medium": 78.0, "far": 100.0}.get(sd, 62.0)
	RenderingServer.directional_shadow_atlas_set_size({"low": 1024, "medium": 2048, "high": 4096}.get(sq, 1024), true)
	RenderingServer.directional_soft_shadow_filter_set_quality({"low": RenderingServer.SHADOW_QUALITY_HARD, "medium": RenderingServer.SHADOW_QUALITY_SOFT_LOW}.get(sq, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM))
	_pal = ASSIST[g.call("accessibility.colour_assist")]
	_bar_mat.set_shader_parameter("enemy", Color(_pal[3]))
	_bar_mat.set_shader_parameter("ally", Color(_pal[4]))
	var reduced: bool = Settings.reduced_motion()
	_flash_ok = not g.call("accessibility.reduce_flashes")
	var detail: String = "low" if low else g.call("graphics.model_detail")
	var was := _low
	_low = detail == "low"
	if was != _low:
		for k: String in _batches:
			_batches[k].queue_free()
		_batches.clear()
	var foliage: int = 0 if low else {"low": 0, "medium": 1, "high": 2}[g.call("graphics.foliage_density")]
	for i in _layers.size():
		_layers[i].visible = i <= foliage
	_foliage = foliage
	_animals = g.call("graphics.animals") and not low
	_build_town()
	_anim = {"low": 0.75, "medium": 1.0, "high": 1.15}[g.call("graphics.animation_detail")]
	_mat.set_shader_parameter("motion", 0.35 if reduced else _anim)
	_env_mat.set_shader_parameter("wind", 0.0 if reduced else 1.0)
	if _ground_mat != null: _ground_mat.set_shader_parameter("wind", 0.0 if reduced else 1.0)
	_puff_scale = 0.0 if low else {"off": 0.0, "low": 0.5, "medium": 1.0, "high": 1.6}[g.call("graphics.particle_quality")]
	_fx_cap = int(g.call("performance.effect_cap"))
	fx.share = _puff_scale * (0.5 if reduced else 1.0)
	fx.cap = clampf(_fx_cap / 120.0, 0.25, 1.0)
	_text_mode = g.call("graphics.damage_text_density")
	_text_show = g.call("game.damage_display")
	if _weather != null:
		_weather.visible = g.call("graphics.weather_effects") and not low and not reduced
	var e := _world.environment
	e.glow_enabled = g.call("graphics.bloom") and not low
	e.glow_intensity = 0.35
	e.glow_hdr_threshold = 1.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT


# --- scenery -------------------------------------------------------------------------

func rebuild() -> void:
	_shots.clear()
	_fx.clear()
	_puffs.clear()
	_beams.clear()
	_dying.clear()
	_views.clear()
	texts.clear()
	_later.clear()
	_rally_t = 0.0
	_gate_fall = 0.0
	if fx != null: fx.clear()
	var realm := 0
	if Game.sim != null and Game.sim.wave != null:
		realm = Game.sim.wave.realm
		if Game.mode != "main":
			realm = Game._realm_of(Game.mode)
	if realm != _realm:
		_load_realm(realm)


## Something that never moves: the model, and its simplified twin for the shadow.
func _still(m: Mesh, shadows: bool = true) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = m
	p.material_override = _env_mat
	var twin := shadows and m.has_meta("shadow")
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and not twin else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if twin:
		var s := MeshInstance3D.new()
		s.mesh = m.get_meta("shadow")
		s.material_override = _env_mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		p.add_child(s)
	return p


## Sun, sky and haze of the realm, tinted by the chosen theme.
func light() -> void:
	if _realm < 0: return
	var r := world()
	var sun := Color(r.sun)
	var amb := Color(r.amb)
	var fog := Color(r.fog)
	var se := float(r.sun_e)
	var ae := float(r.amb_e)
	UI.paint()
	var f: Dictionary = Content.themes[UI.painted].get("field", {})
	if not f.is_empty() and Settings.get_value("general.theme_light"):
		sun = sun.lerp(Color(f.sun), 0.75)
		amb = amb.lerp(Color(f.amb), 0.7)
		fog = fog.lerp(Color(f.fog), 0.8)
		se *= float(f.sun_e)
		ae *= float(f.amb_e)
	var haze := 0.0
	if _sky_mix > 0.0 and Content.skies.has(_sky):
		var l: Dictionary = Content.skies[_sky].light
		var k := _sky_mix * 0.8
		sun = sun.lerp(Color(l.sun), k)
		amb = amb.lerp(Color(l.amb), k)
		fog = fog.lerp(Color(l.fog), k)
		se *= lerpf(1.0, float(l.sun_e), _sky_mix)
		ae *= lerpf(1.0, float(l.amb_e), _sky_mix)
		haze = float(l.get("haze", 0.0)) * _sky_mix
	_env_mat.set_shader_parameter("haze", haze)
	_ground_mat.set_shader_parameter("haze", haze)
	var e := _world.environment
	e.background_color = fog
	e.ambient_light_color = amb
	e.ambient_light_energy = ae
	_sun.light_color = sun
	_sun.light_energy = se
	_env_mat.set_shader_parameter("fog_color", fog)
	_ground_mat.set_shader_parameter("fog_color", fog)
	for m: ShaderMaterial in [_mat, _env_mat]:
		var a := amb.srgb_to_linear() * ae
		var b := sun.srgb_to_linear() * se
		m.set_shader_parameter("sky", Vector3(a.r, a.g, a.b))
		m.set_shader_parameter("sun", Vector3(b.r, b.g, b.b))
		m.set_shader_parameter("to_sun", _sun.global_basis.z)


const FALLS := {"petals": ["#fbd0d4", "#fff4e4", 1.0, 0.15], "leaves": ["#c9b25a", "#8fae5a", 1.1, 0.17], "snow": ["#ffffff", "#eef6fa", 1.3, 0.12],
	"embers": ["#ffb050", "#ff8a40", -0.9, 0.09], "motes": ["#fff0b8", "#e4d4ff", -0.4, 0.09]}


## What drifts through the air: the realm's own petals or snow, or the rain and stars of a sky.
func _fall() -> void:
	if _weather == null: return
	var f: Dictionary = Content.skies.get(_sky, {}).get("fall", {})
	var own: Array = FALLS[world().weather]
	_weather_mat.set_shader_parameter("tint_a", Color(f.get("a", own[0])))
	_weather_mat.set_shader_parameter("tint_b", Color(f.get("b", own[1])))
	_weather_mat.set_shader_parameter("fall", float(f.get("fall", own[2])))
	_weather_mat.set_shader_parameter("size", float(f.get("size", own[3])))
	_weather_mat.set_shader_parameter("stretch", float(f.get("stretch", 1.0)))
	_weather_mat.set_shader_parameter("slant", float(f.get("slant", 0.0)))
	_weather.multimesh.visible_instance_count = int(f.get("count", 80))


## Light fades out of one sky and into the next.
func _turn_sky(delta: float) -> void:
	var want: String = Game.skies.active
	if want == _sky and (_sky_mix >= 1.0 or _sky.is_empty()): return
	var step := 1.0 if Settings.reduced_motion() else delta / 1.6
	if want != _sky:
		_sky_mix = 0.0 if _sky.is_empty() else maxf(0.0, _sky_mix - step)
		if _sky_mix <= 0.0:
			_sky = want
			_fall()
	else: _sky_mix = minf(1.0, _sky_mix + step)
	light()


func show_bars(on: bool) -> void:
	_bars.layers = 1 if on else 0


func _scenery(id: String, shadows: bool) -> Node3D:
	var n := Node3D.new()
	var m := ModelLib.mesh(id)
	for t: Mesh in [m] + Array(m.get_meta("tiles", [])): n.add_child(_still(t, shadows))
	_env.add_child(n)
	return n


## The world that is shown: the realm of the road, or the scenery of a pack that the player chose.
func world() -> Dictionary:
	var own: Dictionary = Content.sceneries.get(Settings.get_value("general.scenery"), {})
	return own if not own.is_empty() else Content.realms[maxi(0, _realm)]


## Puts up other scenery when the choice changed.
func dress() -> void:
	if _realm < 0 or world().id == _dress: return
	_load_realm(_realm)
	Events.battlefield_rebuild.emit()


func _load_realm(index: int) -> void:
	_realm = index
	if _env != null:
		_env.queue_free()
		ModelLib.forget("env_")
	_layers.clear()
	var r := world()
	_dress = r.id
	var model: String = "env_" + r.id
	if r.id.begins_with("pack_"): model += "_%d" % (index % Route.data().layouts.size())
	_env = Node3D.new()
	add_child(_env)
	_env_mat.set_shader_parameter("fog_color", Color(r.fog))
	var gnd := MeshInstance3D.new()
	gnd.mesh = ModelLib.mesh(model + "_ground")
	_ground_mat = ModelLib.ground_material(r)
	_ground_mat.set_shader_parameter("wind", 0.0 if Settings.reduced_motion() else 1.0)
	gnd.material_override = _ground_mat
	gnd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_env.add_child(gnd)
	for i in 3:
		_layers.append(_scenery("%s_props%d" % [model, i], i == 0))
	_life.clear()
	for i in 3:
		_life.append(_scenery("%s_life%d" % [model, i], true))
	var land := ForgeEnv.new(index) if Content.realms.has(r) else ForgeEnv.new(index % Route.data().layouts.size(), r)
	_spots = land.landmarks()
	critters = Critters.new(land, ModelLib.mesh(model + "_props0").get_meta("solid", PackedVector3Array()), 12)
	_town = Node3D.new()
	_env.add_child(_town)
	_town_key = ""
	_build_town()
	_gates.clear()
	for id: String in ["gate", "gate_d1", "gate_d2", "gate_d3"]:
		var gate := _still(ModelLib.mesh(id))
		gate.position = GATE
		gate.rotation_degrees.y = 90
		gate.visible = id == "gate"
		_env.add_child(gate)
		_gates.append(gate)
	_gate_state = 0
	var e := _world.environment
	e.background_mode = Environment.BG_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	light()
	_weather = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _puff_batch.multimesh.mesh
	mm.instance_count = 480
	for i in 480:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	_weather.multimesh = mm
	_weather.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(90, 40, 80))
	_weather.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_weather_mat = ShaderMaterial.new()
	_weather_mat.shader = load("res://assets/shaders/weather.gdshader")
	_weather.material_override = _weather_mat
	_fall()
	_env.add_child(_weather)
	apply_settings()


## Shows how far the road has come: the outpost behind the gate, restored landmarks, and life along the road.
func _build_town() -> void:
	if _town == null or Game.state == null: return
	var s := Game.state
	var best := s.best_wave_ever
	for i in _life.size(): _life[i].visible = (i == 0 or _foliage > 0) and best >= int(LIFE_WAVES[i])
	var grown := PALACE_WAVES.filter(func(w: int) -> bool: return best >= w).size() - 1
	var key := "%d %d %s %s" % [_realm, grown, s.hq.keys(), s.world.keys()]
	if key == _town_key: return
	_town_key = key
	for c in _town.get_children(): c.queue_free()
	var put := func(id: String, p: Vector2, yaw: float, size: float) -> void:
		var m := _still(ModelLib.mesh(id))
		m.position = v3(p)
		m.rotation_degrees.y = yaw
		m.scale = Vector3.ONE * size
		_town.add_child(m)
	put.call("palace" if grown == 0 else "palace_t%d" % grown, Vector2(-26.2, 0), 90.0, 1.0)
	var n := 0
	for id: String in Content.hq_order:		# the houses of the outpost stand in two rows on both sides of the palace
		var row := n / 2
		if int(s.hq.get(id, 0)) > 0: put.call("hq_" + id, Vector2(-21.8 - 3.7 * (row % 2), (7.6 + 2.1 * row) * (-1.0 if n % 2 == 0 else 1.0)), 68.0 + 7.0 * (n % 4), 1.15)
		n += 1
	n = 0
	for id: String in Content.restoration_order:
		if int(s.world.get(id, 0)) > 0 and n < _spots.size(): put.call("wld_" + id, _spots[n], 20.0 - 13.0 * (n % 4), 1.2)
		n += 1


# --- per frame -------------------------------------------------------------------------

func _batch(key: String, shadow: bool = true) -> Batch:
	var b: Batch = _batches.get(key)
	if b == null:
		var unique := key.begins_with("FTR") or key.begins_with("BOS") or key.begins_with("WAY")
		b = Batch.make(ModelLib.mesh(key, _low), _mat, 4 if unique else 96, shadow)
		if key.begins_with("FTR"):		# fighters who left long ago give their node back
			var mine := _batches.keys().filter(func(k: String) -> bool: return k.begins_with("FTR"))
			if mine.size() > 48:
				for k: String in mine:
					if not Game.fighters.position_of(k.get_slice("_", 0)).x >= 0:
						_batches[k].queue_free()
						_batches.erase(k)
		_batches[key] = b
		add_child(b)
		b.begin()
	return b


func _view(o: Object, yaw: float) -> UnitView:
	var id := o.get_instance_id()
	var v: UnitView = _views.get(id)
	if v == null:
		v = UnitView.new()
		v.yaw = yaw
		_views[id] = v
	return v


static func v3(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func _process(delta: float) -> void:
	var sim := Game.sim
	if sim == null:
		return
	if resting:
		sim.events.clear()
		return
	var sp := float(Game.effective_speed()) if not Game.paused else 0.0
	var dt := delta * sp
	clock += delta * (minf(sp, 1.0) + maxf(0.0, sp - 1.0) * 0.35)
	_mat.set_shader_parameter("clock", clock)
	_env_mat.set_shader_parameter("clock", clock)
	if _ground_mat != null: _ground_mat.set_shader_parameter("clock", clock)
	if _weather_mat != null:
		_weather_mat.set_shader_parameter("clock", clock)
	for b: Batch in _batches.values():
		b.begin()
	_bars.begin()
	_decals.begin()
	_lane_t = maxf(0.0, _lane_t - delta)
	_turn_sky(delta)
	_events(sim)
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] -= dt
		if _later[i][0] <= 0.0:
			var what: Callable = _later[i][1]
			_later.remove_at(i)
			what.call()
	var a := Game.interpolation()
	_draw_enemies(sim, a, dt)
	_draw_fighters(sim, dt)
	_draw_structures(sim)
	_draw_guest()
	if critters != null and _animals:
		critters.update(0.0 if Settings.reduced_motion() else delta * minf(sp, 1.0), sim.enemies)
		critters.draw(_batch, _shade)
	_draw_shots(dt)
	_draw_gate(sim, dt, delta)
	_draw_fx(dt, delta)
	# effects follow the battle, but never run so fast that nobody can see them
	fx.draw(dt, minf(dt, delta * 1.6))
	for b: Batch in _batches.values():
		b.finish()
	_bars.finish()
	_decals.finish()
	for i in range(texts.size() - 1, -1, -1):
		texts[i].t += delta
		if texts[i].t > 0.95:
			texts.remove_at(i)


func _xf(p: Vector3, yaw: float, s: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p)


func _shade(p: Vector3, r: float) -> void:
	if not _shadows:
		_decals.put(Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(p.x, 0.03, p.z)), Color(0.12, 0.09, 0.08), Color(0, 4, 0, 0))


func _draw_enemies(sim: CombatSim, a: float, dt: float) -> void:
	var hp_mode: String = Settings.get_value("game.enemy_health")
	for e in sim.enemies:
		if not e.alive:
			continue
		var p := e.prev.lerp(e.pos, a)
		var dir := sim.routes[e.lane].dir(e.s)
		var want := atan2(dir.x, dir.y)
		if e.blocker != null:
			var to := e.blocker.pos - e.pos
			want = atan2(to.x, to.y)
		var v := _view(e, want)
		v.yaw = lerp_angle(v.yaw, want, minf(1.0, dt * 8.0))
		v.move = move_toward(v.move, 1.0 if e.moving else 0.0, dt * 6.0)
		v.phase += dt * e.speed * 4.2 / maxf(0.6, e.scale)
		if v.atk > 0.0:
			v.atk = v.atk + dt * 2.6 if v.atk + dt * 2.6 < 1.0 else 0.0
		elif (e.at_gate or e.blocker != null) and e.cd < 0.13 and e.cd > 0.0 and e.tell <= 0.0 and not e.dummy: v.atk = 0.01		# draws back before the blow
		v.flash = maxf(0.0, v.flash - dt * 6.0)
		if e.dummy:
			_draw_dummy(e, v, p, dt)
			continue
		var k := Color.WHITE
		var y := 0.0
		if e.st_t[St.FREEZE] > 0.0: k = Color(0.6, 0.85, 1.25)
		elif e.st_t[St.CHILL] > 0.0: k = Color(0.78, 0.94, 1.12)
		elif e.st_t[St.BURN] > 0.0: k = Color(1.18, 0.86, 0.68)
		elif e.st_t[St.POISON] > 0.0: k = Color(0.85, 1.12, 0.72)
		if e.special_t > 0.0:
			match e.def.ability.type:
				"burrow": y = -1.0 * e.scale
				"evade": k = Color(1.15, 1.1, 1.3)
				"reflect": k = Color(1.2, 1.1, 0.8)
		if e.brain != null and not e.brain.plates_open:
			k = k * Color(0.72, 0.74, 0.8)
		var pos := v3(p, y)
		var lean := 0.0
		var big := Vector3.ONE * e.scale
		var hit := v.atk
		# the whole body goes back and then into the blow
		if v.atk > 0.0:
			var go := -0.16 * v.atk / 0.3 if v.atk < 0.3 else 0.55 * (1.0 - smoothstep(0.35, 1.0, v.atk))
			pos += Vector3(sin(v.yaw), 0, cos(v.yaw)) * go * minf(1.5, e.scale) * _anim
			lean = go * 0.55
		if not v.act.is_empty():
			v.act_t += dt / v.act_dur
			var t := v.act_t
			if t >= 1.0: v.act = ""
			match v.act:
				"jump":			# crouches, leaps and comes down when the ring is full
					var up := sin(PI * clampf((t - 0.38) / 0.62, 0.0, 1.0))
					pos.y += up * v.act_h
					var low := smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.34, 0.44, t))
					big *= Vector3(1.0 + 0.13 * low, 1.0 - 0.17 * low, 1.0 + 0.13 * low)
					hit = 0.01 + 0.28 * t if t < 0.9 else 0.3
				"throw":
					hit = 0.01 + 0.29 * minf(1.0, t / 0.36) if t < 0.36 else 0.3 + 0.69 * (t - 0.36) / 0.64
					lean = -0.22 * minf(1.0, t / 0.33) if t < 0.36 else 0.3 * (1.0 - smoothstep(0.4, 1.0, t))
				"cast":
					pos.y += 0.22 * sin(PI * t) * e.scale * _anim
					hit = 0.3 * sin(PI * t)
					big *= 1.0 + 0.05 * sin(t * 26.0) * (1.0 - t)
				"shake":
					pos += Vector3(sin(clock * 47.0), 0, cos(clock * 39.0)) * 0.05 * e.scale * _anim
					hit = 0.01 + 0.28 * t
		_batch(e.id).put(Transform3D((Basis(Vector3.UP, v.yaw) * Basis(Vector3.RIGHT, lean)).scaled_local(big), pos), k, Color(v.phase, v.move, hit, v.flash))
		_shade(pos, 0.5 * e.scale)
		if e == sim.marked or e.st_t[St.MARK] > 0.0:
			var c := Color(_pal[1]) if e == sim.marked else Color("#e8c05a", 0.6)
			_decals.put(Transform3D(Basis.from_scale(Vector3.ONE * (0.75 * e.scale)), v3(p, 0.06)), c, Color(0, 3, 0, 0))
		var show_bar := hp_mode == "always" or (hp_mode == "damaged" and (e.frac < 0.999 or e.shield.signum() > 0)) or (hp_mode == "elite" and (e.elite or e.boss))
		if show_bar and y > -0.5:
			var h := (1.75 if e.air else 1.45) * e.scale + 0.35
			if e.boss: h = 1.95 * e.scale + 0.3
			_bars.put(_xf(v3(p, h), 0, 0.85 + 0.35 * e.scale), Color.WHITE, Color(e.frac, e.shield.ratio(e.max_hp) if e.shield.signum() > 0 else 0.0, 1.0 if e.elite or e.boss else 0.0, 1.0))
	for i in range(_dying.size() - 1, -1, -1):
		var d: Array = _dying[i]
		d[2] += dt * 2.6 if dt > 0.0 else 0.0
		if d[2] >= 1.0:
			_dying.remove_at(i)
			continue
		var e: SimUnits.Enemy = d[0]
		var v: UnitView = d[1]
		var t: float = d[2]
		var b := Basis(Vector3.UP, v.yaw) * Basis(Vector3.RIGHT, -t * 1.3)
		_batch(e.id).put(Transform3D(b.scaled(Vector3.ONE * e.scale * (1.0 - t * t)), v3(e.pos, 0.15 * t)), Color.WHITE, Color(v.phase, 0, 0, (1.0 - t) * 0.6 if _flash_ok else 0.0))


func _draw_fighters(sim: CombatSim, dt: float) -> void:
	var hp_mode: String = Settings.get_value("game.fighter_health")
	for f in sim.fighters:
		var rest := sim.routes[f.lane].dir(f.path_s) * -1.0
		var want := atan2(rest.x, rest.y)
		if f.target != null and f.target.alive and f.alive:
			var to := f.target.pos - f.pos
			want = atan2(to.x, to.y)
		var v := _view(f, want)
		v.yaw = lerp_angle(v.yaw, want, minf(1.0, dt * 9.0))
		if v.atk > 0.0:
			var r := 2.4 / clampf(f.st.interval, 0.3, 1.1) * (1.0 + f.haste_a if f.haste_t > 0.0 else 1.0)
			v.atk = v.atk + dt * r if v.atk + dt * r < 1.0 else 0.0
		v.flash = maxf(0.0, v.flash - dt * 6.0)
		v.down = move_toward(v.down, 0.0 if f.alive else 1.0, dt * 3.0)
		var k := Color.WHITE
		if not f.alive: k = Color(0.7, 0.68, 0.7)
		elif f.chill_t > 0.0: k = Color(0.78, 0.94, 1.12)
		elif f.root_t > 0.0: k = Color(0.85, 1.0, 0.75)
		elif f.haste_t > 0.0 or f.dmgbuff_t > 0.0: k = Color(1.08, 1.04, 0.92)
		var s := 1.12 + 0.05 * mini(3, f.st.evo)
		var go := 0.0
		if v.atk > 0.0 and f.alive: go = -0.3 * v.atk if v.atk < 0.3 else (0.42 if not f.ranged else -0.1) * (1.0 - smoothstep(0.35, 1.0, v.atk))
		var b := Basis(Vector3.UP, v.yaw) * Basis(Vector3.RIGHT, -v.down * 1.35 + go * 0.5)
		var pos := v3(f.pos, 0.05 + 0.18 * v.down) + Vector3(sin(v.yaw), 0, cos(v.yaw)) * go * _anim
		if _rally_t > 0.0 and f.alive:		# the glow of Rally under and around everybody it reaches
			k = k * Color(1.16, 1.08, 0.82)
			var beat := 0.5 + 0.5 * sin(clock * 9.0)
			_decals.put(Transform3D(Basis.from_scale(Vector3.ONE * (0.95 + 0.1 * beat)), v3(f.pos, 0.08)), Color("#ffc23d", minf(1.0, _rally_t)), Color(fposmod(clock * 0.35, 1.0), 7, 0, 0))
		var key := "%s_%d" % [f.id, mini(3, f.st.evo)]
		if _batches.has(key) or ModelLib.ready(key, _low): _batch(key).put(Transform3D(b.scaled(Vector3.ONE * s), pos), k, Color(0, 0, v.atk, v.flash))
		_shade(pos, 0.55)
		if f.alive and (f.guard_t > 0.0 or (f.shield_t > 0.0 and f.shield.signum() > 0)):
			_decals.put(Transform3D(Basis.from_scale(Vector3.ONE * 0.85), v3(f.pos, 0.07)), Color("#9fd0e0", 0.8), Color(0, 3, 0, 0))
		var frac := f.hp.ratio(f.max_hp) if f.alive else 0.0
		if hp_mode == "always" or (hp_mode == "damaged" and frac < 0.995):
			if f.alive:
				_bars.put(_xf(v3(f.pos, 2.35), 0, 1.15), Color.WHITE, Color(frac, f.shield.ratio(f.max_hp) if f.shield_t > 0.0 else 0.0, 2, 1))
			else:
				var full := float(Content.balance.fighter.revive)
				_bars.put(_xf(v3(f.pos, 1.2), 0, 1.0), Color.WHITE, Color(clampf(1.0 - f.revive / full, 0, 1), 0, 1, 0.75))
	for s in sim.summons:
		var v := _view(s, PI * 0.5)
		if v.atk > 0.0:
			v.atk = v.atk + dt * 3.0 if v.atk + dt * 3.0 < 1.0 else 0.0
		var sc := minf(1.0, s.life * 3.0) * 1.15
		var key: String = s.kind if s.kind == "turret" else ("sprout" if s.kind == "seedling" else "SUM-" + s.kind)
		if _batches.has(key) or ModelLib.ready(key, false): _batch(key).put(_xf(v3(s.pos), v.yaw, sc), Color.WHITE, Color(0, 0, v.atk, 0))
		_shade(v3(s.pos), 0.3)


var _guest_at := Vector2(-15.2, 5.6)
var _guest_for: Route			# the road the place was looked up for


func guest_here() -> bool:
	return Game.mode == "main" and not Game.wayside.offer().is_empty()


## A free place near the gate: off every lane, plot and post, also of lanes that are not open yet.
func _place_guest() -> void:
	var all := _closed_routes()
	if all[0] == _guest_for: return
	_guest_for = all[0]
	var want := Vector2(-11.0, 4.0)		# in sight of the usual camera, near the gate
	var best := INF
	for ix in 26:
		for iz in 48:
			var p := Vector2(-13.0 + ix * 0.5, -12.0 + iz * 0.5)
			var d := p.distance_to(want)
			if d >= best: continue
			var free := true
			for r in all:
				for i in 60:
					if p.distance_squared_to(r.at(r.length * i / 59.0)) < 5.8: free = false
				for q in Array(r.slots) + Array(r.plots):
					if p.distance_squared_to(q) < 3.6: free = false
				if not free: break
			if free:
				best = d
				_guest_at = p


## The visitor waits by the gate until somebody has time.
func _draw_guest() -> void:
	if not guest_here(): return
	_place_guest()
	var key := "WAY-%s_0" % Game.wayside.offer().id
	if not _batches.has(key) and not ModelLib.ready(key, _low): return
	var sway := 0.0 if Settings.reduced_motion() else sin(clock * 0.9) * 0.12
	_batch(key).put(_xf(v3(_guest_at, 0.02), PI * 0.62 + sway, 1.3), Color.WHITE, Color(0, 0, 0, 0))
	_shade(v3(_guest_at), 0.6)
	_decals.put(Transform3D(Basis.from_scale(Vector3.ONE * 0.95), v3(_guest_at, 0.07)), Color(_pal[1]).lightened(0.25), Color(0, 3, 0, 0))


func _draw_structures(sim: CombatSim) -> void:
	var open := Game.build.plots_open()
	if not sim.rules.has("no_structures"):
		for s in sim.structures:
			var yaw := PI * 0.5
			var v := _view(s, yaw)
			if s.target != null and s.target.alive and s.def.id in ["cannon_tower", "ballista", "archer_tower", "watchtower"]:
				var to := s.target.pos - s.pos
				yaw = atan2(to.x, to.y)
				v.yaw = lerp_angle(v.yaw, yaw, 0.12)
			if v.atk > 0.0:
				v.atk = v.atk + 0.05 if v.atk < 0.95 else 0.0
			_batch(CastStructures.model(s.def.id, s.level)).put(_xf(v3(s.pos), v.yaw, 1.05 + minf(0.12, 0.004 * s.level)), Color(0.7, 0.7, 0.8) if s.slow_t > 0.0 else Color.WHITE, Color(0, 0, v.atk, v.flash))
			if not s.fx.is_empty():
				var second: bool = Content.structure_data.crafts[s.def.id][1].id == Game.build.structure_at(s.lane, s.plot).get("craft", "")
				_batch(("craft_b" if second else "craft_a") + ("_t1" if BuildService.craft_tier(s.level) > 1 else "")).put(_xf(v3(s.pos + Vector2(1.0, 0.95)), 0.35, 1.6), Color.WHITE, Color(0, 0, 0, 0))
			_shade(v3(s.pos), 0.95)
		for lane in sim.routes.size():
			for i in open:
				var p := sim.routes[lane].plots[i]
				if Game.build.structure_at(lane, i).is_empty():
					_batch("plot", false).put(_xf(v3(p), 0, 1.0), Color.WHITE, Color(0, 0, 0, 0))
				if selected_plot == Vector2i(lane, i):
					_decals.put(Transform3D(Basis.from_scale(Vector3.ONE * 1.35), v3(p, 0.09)), Color(_pal[1]), Color(0, 3, 0, 0))
		if show_yard:
			for lane in sim.routes.size():
				for i in open:
					if selected_plot != Vector2i(lane, i): _decals.put(Transform3D(Basis.from_scale(Vector3.ONE * 1.2), v3(sim.routes[lane].plots[i], 0.06)), Color(Color("#fff3dc"), 0.5), Color(0, 3, 0, 0))
			for x: Array in Game.build.bonds():
				if x[1] >= sim.routes.size(): continue
				var p := sim.routes[x[1]].plots[x[2]]
				var q := sim.routes[x[1]].plots[x[3]]
				for k in 7:		# a row of golden sparks from one to the other
					var t := fposmod(k / 7.0 + (0.0 if Settings.reduced_motion() else clock * 0.1), 1.0)
					_decals.put(Transform3D(Basis.from_scale(Vector3.ONE * 0.26), v3(p.lerp(q, t), 0.1)), Color("#ffd24a"), Color(0, 3, 0, 0))
				for e in [p, q]: _decals.put(Transform3D(Basis.from_scale(Vector3.ONE * 1.42), v3(e, 0.08)), Color("#ffd24a"), Color(0, 3, 0, 0))
	# lanes that are not open yet are blocked by a barricade
	if sim.routes.size() < 3 and Game.mode == "main":
		var all := _closed_routes()
		for i in range(sim.routes.size(), 3):
			var s := all[i].length * 0.5
			var d := all[i].dir(s)
			_batch("barricade", false).put(_xf(v3(all[i].at(s)), atan2(d.x, d.y), 1.3), Color.WHITE, Color(0, 0, 0, 0))
	if (show_lane or _lane_t > 0.0) and sim.routes.size() > 0:
		var r := sim.routes[mini(Game.state.lane_sel, sim.routes.size() - 1)]
		var i := 0
		var s := 3.0
		while s < r.length - 2.0:
			var d := r.dir(s)
			_decals.put(Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)).scaled(Vector3.ONE * 0.95), v3(r.at(s), 0.07)), Color(_pal[1]).lightened(0.25), Color(fposmod(clock * 0.7 - i * 0.12, 1.0) if not Settings.reduced_motion() else 0.25, 5, 0, 0))
			s += 2.4
			i += 1
	if show_slots:
		for lane in sim.routes.size():
			for i in 9:
				var used: bool = lane < Game.state.formation.size() and not (Game.state.formation[lane][i] as String).is_empty()
				_decals.put(Transform3D(Basis.from_scale(Vector3.ONE * 0.8), v3(sim.routes[lane].slots[i], 0.05)), Color(_pal[2] if used else "#fff3dc", 0.9 if lane == Game.state.lane_sel else 0.3), Color(0, 3, 0, 0))


## Moves the camera to a lane and points it out for a moment.
func focus_lane(l: int) -> void:
	if Game.sim == null or l >= Game.sim.routes.size(): return
	_lane_t = 2.5
	var p := Game.sim.routes[l].at(Game.sim.routes[l].length - 14.0)
	cam.look_at_point(Vector2(p.x + 5.0, p.y * 0.72 + 0.6), 32.0 if show_lane else 36.0)


var _closed: Array[Route] = []
var _closed_realm := -1


func _closed_routes() -> Array[Route]:
	if _closed_realm != _realm:
		_closed_realm = _realm
		_closed = Route.for_realm(_realm, 3)
	return _closed


# --- events -------------------------------------------------------------------------------

func _events(sim: CombatSim) -> void:
	var evs := sim.events
	if evs.is_empty():
		return
	sim.events = []
	for ev: Array in evs:
		match ev[0]:
			Ev.SHOT:
				var src: Object = ev[1]
				var from := v3(src.pos, 1.1 if src is SimUnits.Fighter else 2.0)
				_view(src, 0.0).atk = 0.01
				_shot(ev[4], from, v3(ev[2].pos, 0.8 * ev[2].scale), ev[3], ev[2])
				Audio.shot(ev[4])
			Ev.SHOT_POS:
				var src: Object = ev[1]
				_view(src, 0.0).atk = 0.01
				_shot(ev[4], v3(src.pos, 0.9), v3(ev[2], 0.7), ev[3], null)
			Ev.MELEE:
				_view(ev[1], 0.0).atk = 0.01
				if ev.size() < 4 and _fx_room():
					var to: Vector2 = (ev[1].pos as Vector2).lerp(ev[2].pos, 0.65)
					fx.swing(v3(to, 0.95), ev[1].st.def.element if ev[1] is SimUnits.Fighter else "Physical", 0.95)
				Audio.play("hit_soft", 0.5)
			Ev.HIT:
				var e: SimUnits.Enemy = ev[1]
				var v := _view(e, 0.0)
				if not ev[4] and _flash_ok: v.flash = maxf(v.flash, (1.0 if ev[3] else 0.55) * (0.4 if e.boss else 1.0))
				_text_hit(e, ev[2], ev[3], ev[4])
				if e.dummy and not ev[4]: v.wobble = 1.0
				if not ev[4] and _fx_room() and (ev[3] or v.glow <= clock):		# one sign for each enemy in a tenth of a second is enough
					v.glow = clock + 0.1
					var src: SimUnits.Fighter = ev[6]
					fx.hit(src.st.def.element if src != null else "Physical", v3(e.pos, 0.8 * e.scale + (0.6 if e.air else 0.0)), clampf(0.6 + 0.3 * e.scale, 0.7, 1.5), ev[3])
			Ev.DEATH:
				var e: SimUnits.Enemy = ev[1]
				_dying.append([e, _view(e, 0.0), 0.0])
				_views.erase(e.get_instance_id())
				if e.boss:
					_burst(v3(e.pos, 1.5), Color("#ffe08a"), 26, 6.0, 0.26)
					_ring(e.pos, 6.0, Color("#ffe08a"), 0.9)
					cam.shake(0.8)
					Audio.play("boss_down")
				else:
					_burst(v3(e.pos, 0.6 * e.scale), Color(world().path).lightened(0.2), 4 if not e.elite else 10, 2.6, 0.16)
					Audio.play("pop", 0.6)
			Ev.FDOWN:
				_burst(v3(ev[1].pos, 0.8), Color("#c9b8b0"), 6, 2.0, 0.17)
				Audio.play("fighter_down")
			Ev.FREVIVE:
				_burst(v3(ev[1].pos, 0.8), Color("#ffe9a8"), 8, 2.4, 0.15)
				_ring(ev[1].pos, 1.4, Color("#ffe9a8"), 0.5)
			Ev.FHIT:
				if _flash_ok: _view(ev[1], 0.0).flash = 0.35
			Ev.ABILITY:
				var f: SimUnits.Fighter = ev[1]
				_view(f, 0.0).atk = 0.01
				_ring(f.pos, 1.3, Color(EL.get(f.st.def.element, "#ffffff")), 0.45)
				_burst(v3(f.pos, 1.7), Color(EL.get(f.st.def.element, "#ffffff")), 3, 1.6, 0.13)
				Audio.ability(f.st.def.element)
			Ev.HEAL:
				if _fx_room(): fx.mend(v3(ev[1].pos, 0.7), 4, 0.5, 1.2, 0.3)
			Ev.STRIKE: _strike(ev[1], ev[2])
			Ev.CAST: _cast(ev[1], ev[2])
			Ev.SKILL: _skill(sim, ev)
			Ev.SHIELD:
				_ring(ev[1].pos, 1.1, Color("#9fd0e0"), 0.4)
			Ev.GATE_HIT:
				var at := Vector3(-16.7, randf_range(0.7, 1.9), randf_range(-1.6, 1.6))
				_burst(at, Color("#c9a070"), 3, 2.2, 0.15)
				if _fx_room() and _gate_shake < 0.55:
					fx.pieces("plank" if randf() < 0.5 else "stone", at, 2, 2.3, 0.3)
					fx.sign_at(BattleFx.G.SMOKE, at, "#cdb793", 0.8, 0.5, Vector3(0.8, 0.5, 0), 0.0, 0.0, 0.6)
				_gate_shake = 1.0
				cam.shake(0.12)
				Audio.play("gate_hit")
			Ev.AOE:
				var k := Color(EL.get(ev[3], "#ffffff"))
				_ring(ev[1], ev[2], k, 0.55)
				_burst(v3(ev[1], 0.4), k, clampi(int(ev[2] * 2.0), 3, 14), 2.6 + ev[2] * 0.4, 0.17)
				if _fx_room(): _area(ev[1], ev[2], ev[3])
				if ev[3] in ["slam", "star", "phase"]:
					cam.shake(0.35)
					Audio.play("impact")
				elif ev[3] == "stone": Audio.play("impact", 0.45)
			Ev.CHAIN:
				_bolt(v3(ev[1], 1.0), v3(ev[2], 0.9))
				Audio.play("zap", 0.5)
			Ev.SUMMON:
				_burst(v3(ev[1].pos, 0.4), Color("#c49ae0"), 6, 1.8, 0.14)
			Ev.TELL:
				var x := Fx.new()
				x.pos = v3(ev[1], 0.06)
				x.size = ev[2]
				x.life = maxf(0.2, ev[3])
				x.k = Color(_pal[0]) if ev[4] != null else Color("#ffe08a")
				x.kind = 1
				_fx.append(x)
				if ev[4] != null and ev[4].boss: Audio.play("tell")
				if ev[4] != null: _tell(ev[4], ev[1], ev[2], maxf(0.2, ev[3]), ev[5])
			Ev.ZONE:
				var z: SimUnits.Zone = ev[1]
				var x := Fx.new()
				x.pos = v3(z.pos, 0.05)
				x.size = z.radius
				x.life = z.life
				x.k = Color("#f0803a")
				x.kind = 2
				x.uid = z.uid
				_fx.append(x)
			Ev.PORTAL:
				var x := Fx.new()
				x.pos = v3(ev[1], 0.07)
				x.size = 1.8
				x.life = ev[2]
				x.k = Color("#a884e8")
				x.kind = 2
				_fx.append(x)
			Ev.BOSS_IN:
				cam.shake(0.4)
				Audio.play("boss_in")
			Ev.BOSS_PHASE:
				Audio.play("phase")
				Events.boss_phase_changed.emit(ev[1].id, ev[2])
			Ev.TEXT:
				_text(v3(ev[1], 1.8), ev[2], Color("#fff3dc"))
			Ev.STATUS:
				if ev[2] == "exposed": _text(v3(ev[1].pos, 2.2 * ev[1].scale), "Exposed!", Color("#ffe08a"))


## Whether there is room for more effects in this picture.
func _fx_room() -> bool:
	return _puff_scale > 0.0 and fx._signs.size() < BattleFx.SIGNS * 0.8 * fx.cap


func _mark_ground(p: Vector3, size: float, k: Color, life: float, kind: int) -> void:
	if life <= 0.0:
		_decals.put(Transform3D(Basis.from_scale(Vector3(size, 1, size)), Vector3(p.x, 0.05, p.z)), k, Color(0, kind, 0, 0))
		return
	if _fx.size() >= _fx_cap: return
	var x := Fx.new()
	x.pos = Vector3(p.x, 0.055 + 0.002 * (_fx.size() % 8), p.z)
	x.size = size
	x.k = k
	x.life = life
	x.kind = kind
	_fx.append(x)


func _act(v: UnitView, what: String, secs: float, high: float = 1.0) -> void:
	v.act = what
	v.act_t = 0.0
	v.act_dur = maxf(0.15, secs)
	v.act_h = high


## Enemies of these elements throw a small bolt; the others strike with what they have in their hands.
const THROWS := ["Fire", "Arcane", "Light", "Lightning", "Ice"]

## An ordinary blow of an enemy against a fighter (or the gate when `f` is null).
func _strike(e: SimUnits.Enemy, f: SimUnits.Fighter) -> void:
	var v := _view(e, 0.0)
	v.atk = maxf(v.atk, 0.3)
	if not _fx_room(): return
	var el: String = e.def.get("element", "Physical")
	var b := v3(f.pos, 1.0) if f != null else Vector3(-16.8, 1.2, clampf(e.pos.y, -1.7, 1.7))
	var a := v3(e.pos, (1.2 if e.air else 0.75) * e.scale)
	var z := clampf(0.55 + 0.35 * e.scale, 0.6, 1.9)
	if el in THROWS or e.air or a.distance_to(b) > 2.6 + e.scale:
		fx.throw(el, a, b, 0.0, 0.2 + 0.02 * a.distance_to(b), 0.34 * z, 0.45, false)
		_later.append([0.2, func() -> void: if _fx_room(): fx.blow(el, b, z)])
	else: fx.blow(el, a.lerp(b, 0.72), z)


## A special power of an ordinary enemy that works at once.
func _cast(e: SimUnits.Enemy, what: String) -> void:
	var v := _view(e, 0.0)
	_act(v, "jump" if what in ["leap_weakest", "march"] else "cast", 0.55, 1.1)
	if not _fx_room(): return
	var at := v3(e.pos, 0.9 * e.scale)
	var look: Array = {"heal_pulse": [BattleFx.G.PLUS, "#9be87a"], "summon": [BattleFx.G.RUNE, "#c49ae0"], "raise": [BattleFx.G.WISP, "#9ab860"], "march": [BattleFx.G.UP, "#ffd45a"], "blot": [BattleFx.G.DROP, "#8a62d8"],
		"disrupt": [BattleFx.G.WISP, "#b58ac0"], "chill_pulse": [BattleFx.G.SNOW, "#bfeaff"], "chain_strike": [BattleFx.G.BOLT, "#ffe65a"], "leap_weakest": [BattleFx.G.CLAW, "#a87cf0"]}.get(what, [BattleFx.G.WAVE, "#fff0c8"])
	fx.sign_at(BattleFx.G.RUNE, v3(e.pos, 0.5), look[1], 1.1 * e.scale, 0.6, Vector3(0, 0.6, 0), 0.0, 2.0)
	for i in fx.some(5): fx.sign_at(look[0], at + Vector3(randf_range(-0.7, 0.7), randf_range(-0.2, 0.5), 0) * e.scale, look[1], 0.42 * e.scale, randf_range(0.5, 0.9), Vector3(randf_range(-0.6, 0.6), randf_range(0.8, 1.8), 0))


## Something that is announced by a ring on the ground. The body prepares it, and what it throws lands when the ring is full.
func _tell(e: SimUnits.Enemy, at: Vector2, r: float, secs: float, label: String) -> void:
	var v := _view(e, 0.0)
	var el: String = e.def.get("element", "Physical")
	var hand := v3(e.pos, 1.25 * e.scale)
	var to := v3(at, 0.1)
	var far := at.distance_to(e.pos) > 0.5 + 0.6 * e.scale
	match label:
		"Slam":
			if far and at.distance_to(e.pos) > 2.4 + e.scale:
				_act(v, "throw", secs)
				fx.throw(el, hand, to, secs * 0.36, secs * 0.64, clampf(0.55 * r, 1.0, 2.2), 3.4)
			else:
				_act(v, "jump", secs, 1.5 + 0.35 * e.scale)
				_later.append([secs, func() -> void: if e.alive: _crash(v3(e.pos), maxf(r, 1.6), el)])
		"Hot stone", "Ember":
			_act(v, "throw", secs)
			fx.throw("Fire" if label == "Ember" else el, hand, to, secs * 0.36, secs * 0.64, clampf(0.45 * r, 0.6, 1.5), 3.0)
		"Charge", "Devour":
			_act(v, "shake", secs)
			_later.append([secs, func() -> void:
				v.atk = 0.3
				if e.alive and _fx_room(): fx.blow(el, to + Vector3(0, 0.9, 0), 1.5 * clampf(e.scale * 0.6, 0.8, 2.0))])
		"Flame pulse", "Frost pulse", "Heavy ink", "Oath", "Feast", "Lightning rods":
			_act(v, "jump", secs, 0.9 + 0.2 * e.scale)
			var own: String = {"Flame pulse": "Fire", "Frost pulse": "Ice", "Heavy ink": "Shadow", "Oath": "Shadow", "Feast": "Nature", "Lightning rods": "Lightning"}[label]
			for i in fx.some(10):		# power gathers around the body
				var a := TAU * i / 10.0
				var out := Vector3(cos(a), 0.1, sin(a)) * (1.5 + 0.7 * e.scale)
				fx.sign_at(BattleFx.MISSILES[own][1], v3(e.pos, 0.9 * e.scale) + out, BattleFx.MISSILES[own][2], 0.55, secs * 0.8, -out * 0.9, 0.0, 1.5, 0.0, secs * 0.05 * (i % 4))
			_later.append([secs, func() -> void: if e.alive: _wave(v3(e.pos), minf(r, 9.0) if r > 3.1 else 6.0, own)])
		"Roots":
			_act(v, "throw", secs)
			_later.append([secs, func() -> void: if e.alive: _spikes(to, r)])
		"Summons", "Shield", "Portal", "Crosses over", "Starleap":
			_act(v, "cast" if label != "Starleap" else "jump", secs, 2.4)
			for i in 3: fx.sign_at(BattleFx.G.RUNE, v3(e.pos, 0.4 + 0.7 * i), {"Shield": "#9fd0e0", "Starleap": "#ffe38a"}.get(label, "#c49ae0"), (1.5 - 0.25 * i) * clampf(e.scale * 0.6, 0.8, 2.0), secs, Vector3(0, 0.3, 0), 0.0, 1.5 - 1.5 * i, 0.0, 0.12 * i)
			if far: fx.sign_at(BattleFx.G.RUNE, to + Vector3(0, 0.8, 0), "#c49ae0", 1.5, secs, Vector3.ZERO, 0.0, -2.0)
		_: _act(v, "shake", secs)


## A heavy body comes down.
func _crash(p: Vector3, r: float, el: String) -> void:
	if not _fx_room(): return
	_mark_ground(p, r * 1.05, Color("#33241a", 0.85), 3.0, 6)
	fx.sign_at(BattleFx.G.IMPACT, p + Vector3(0, 0.4, 0), BattleFx.MISSILES.get(el, BattleFx.MISSILES.Earth)[2], r, 0.35)
	for i in fx.some(12):
		var d := Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0))
		fx.sign_at(BattleFx.G.SMOKE, p + d * 0.8 + Vector3(0, 0.25, 0), "#cdb793", 1.0, 0.8, d * r * 1.3 + Vector3(0, 0.4, 0), 0.0, 0.3, 0.8)
	fx.pieces("rock", p, 9, 4.2, 0.45)


## A wave of one element that runs over the ground from the body.
func _wave(p: Vector3, r: float, el: String) -> void:
	if not _fx_room(): return
	var look: Array = BattleFx.MISSILES[el]
	_mark_ground(p, r, Color(str(look[2])), 0.7, 0)
	_mark_ground(p, r * 0.8, Color(str(look[2])).darkened(0.55) if el != "Ice" else Color("#dff6ff"), 2.4, 8)
	for i in fx.some(22):
		var a := TAU * i / 22.0
		var d := Vector3(cos(a), 0, sin(a))
		fx.sign_at(look[1], p + d * 0.8 + Vector3(0, 0.5, 0), look[2], randf_range(0.7, 1.15), randf_range(0.6, 0.9), d * r * randf_range(1.5, 2.1) + Vector3(0, 0.3, 0), 0.0, 1.0)
	if el == "Lightning":
		for i in fx.some(7):
			var q := p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * r * 0.8
			fx.sign_at(BattleFx.G.BOLT, q + Vector3(0, 2.2, 0), "#ffe65a", 2.4, 0.35, Vector3.ZERO, 0.0, 0.0, 0.0, 0.05 * i)
			fx.sign_at(BattleFx.G.IMPACT, q + Vector3(0, 0.2, 0), "#fff6b0", 0.9, 0.3, Vector3.ZERO, 0.0, 0.0, 0.0, 0.05 * i)


## Roots break out of the ground.
func _spikes(p: Vector3, r: float) -> void:
	if not _fx_room(): return
	_mark_ground(p, r, Color("#33241a", 0.85), 2.6, 6)
	for i in fx.some(12):
		var q := p + Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)) * r * 0.7
		fx.sign_at(BattleFx.G.LEAF, q, ["#6f9a3e", "#8ed05a", "#7a5a38"][i % 3], randf_range(0.8, 1.3), 0.9, Vector3(0, 1.6, 0), randf_range(-0.4, 0.4), 0.0, 0.0, randf() * 0.15)
	fx.pieces("rock", p, 7, 3.4, 0.35)
	fx.pieces("leaf", p, 8, 3.0, 0.7)


## Effects that strike a whole circle, by what they are made of.
func _area(at: Vector2, r: float, what: String) -> void:
	var p := v3(at, 0.5)
	match what:
		"heal": fx.mend(v3(at, 0.3), clampi(int(r * 3.0), 5, 12), r * 0.6, 1.2, 0.34)
		"chill", "freeze", "Ice":
			_mark_ground(v3(at), r, Color("#dff6ff", 0.8), 1.8, 8)
			for i in fx.some(8): fx.sign_at(BattleFx.G.SNOW, p + Vector3(randf_range(-1, 1), randf_range(0, 0.8), randf_range(-1, 1)) * r * 0.7, "#bfeaff", 0.6, randf_range(0.6, 1.1), Vector3(0, 0.6, 0), randf_range(-1, 1), 1.5)
		"ember", "burn", "Fire":
			_mark_ground(v3(at), r * 0.9, Color("#3a241a", 0.8), 2.4, 8)
			for i in fx.some(8): fx.sign_at(BattleFx.G.FLAME, p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * r * 0.65, ["#ff8a2e", "#ffb44a"][i % 2], randf_range(0.6, 1.0), randf_range(0.5, 0.9), Vector3(0, 1.2, 0))
		"slam", "stone", "Earth":
			_mark_ground(v3(at), r, Color("#33241a", 0.8), 2.2, 6)
			fx.sign_at(BattleFx.G.IMPACT, p, "#e8c48a", r * 0.7, 0.3)
			fx.pieces("rock", p, 5, 3.0, 0.35)
			for i in fx.some(5): fx.sign_at(BattleFx.G.SMOKE, p, "#cdb793", 0.8, 0.7, Vector3(cos(TAU * i / 5.0), 0.2, sin(TAU * i / 5.0)) * r * 1.2, 0.0, 0.0, 0.7)
		"shadow", "weaken", "Shadow", "disrupt": for i in fx.some(6): fx.sign_at(BattleFx.G.WISP, p + Vector3(randf_range(-1, 1), 0.3, randf_range(-1, 1)) * r * 0.5, "#8a62d8", 0.9, 0.7, Vector3(0, 0.8, 0), 0.0, 2.0)
		"arcane", "Arcane", "phase", "summon": fx.sign_at(BattleFx.G.RUNE, p + Vector3(0, 0.3, 0), "#c08cff" if what != "phase" else "#fff0c0", r * 0.8, 0.6, Vector3(0, 0.5, 0), 0.0, 2.5)
		"shock", "Lightning": for i in fx.some(4): fx.sign_at(BattleFx.G.BOLT, p + Vector3(randf_range(-1, 1), 1.2, randf_range(-1, 1)) * r * 0.5, "#ffe65a", 1.5, 0.3, Vector3.ZERO, 0.0, 0.0, 0.0, 0.04 * i)
		"poison": for i in fx.some(6): fx.sign_at(BattleFx.G.DROP, p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * r * 0.6, "#a4e07a", 0.4, 0.8, Vector3(0, 1.0, 0))
		"root", "Nature": for i in fx.some(7): fx.sign_at(BattleFx.G.LEAF, p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * r * 0.6, "#8ed05a", 0.5, 0.8, Vector3(randf_range(-0.6, 0.6), 1.3, 0), randf_range(-2, 2), 3.0)
		"Wind": for i in fx.some(4): fx.sign_at(BattleFx.G.SLASH, p + Vector3(randf_range(-0.5, 0.5), 0.4, randf_range(-0.5, 0.5)) * r * 0.5, "#d0f5e4", r * 0.6, 0.45, Vector3.ZERO, randf_range(0, TAU), 3.0)
		"gold", "Light": for i in fx.some(6): fx.sign_at(BattleFx.G.FLARE, p + Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)) * r * 0.5, "#ffe38a", 0.8, 0.7, Vector3(0, 1.2, 0))


## The three skills of the commander.
func _skill(sim: CombatSim, ev: Array) -> void:
	match ev[1]:
		"star":
			fx.star(v3(ev[2]), ev[3], maxf(0.1, ev[4]))
			Audio.play("tell")
		"rally":
			_rally_t = ev[3] if ev[3] > 0.5 else 8.0
			for f in sim.fighters:
				if not f.alive: continue
				fx.sign_at(BattleFx.G.WAVE, v3(f.pos, 0.9), "#ffd45a", 1.7, 0.55)
				for i in fx.some(6): fx.sign_at(BattleFx.G.UP, v3(f.pos, 0.3 + 0.35 * (i % 3)) + Vector3(randf_range(-0.5, 0.5), 0, 0.2), ["#ffc23d", "#ffe38a", "#ff9a3c"][i % 3], 0.42, 0.8, Vector3(0, 2.0, 0), 0.0, 0.0, 0.0, 0.08 * i)
		"mend":
			for f in sim.fighters: if f.alive: fx.mend(v3(f.pos, 0.3), 9, 0.65, 1.6, 0.36)
			for i in 3: fx.mend(GATE + Vector3(1.3, 0.4, -2.6 + 2.6 * i), 9, 1.1, 2.6, 0.55)
			_mark_ground(GATE + Vector3(1.5, 0, 0), 5.0, Color("#a8f08a"), 1.0, 0)


## The gate shows its health: whole, hurt, broken, and in ruins once it has fallen.
func _draw_gate(sim: CombatSim, dt: float, delta: float) -> void:
	if _rally_t > 0.0:
		_rally_t -= dt
		_rally_tick -= delta
		if _rally_tick <= 0.0 and dt > 0.0:
			_rally_tick = 0.16
			for f in sim.fighters:
				if f.alive and randf() < 0.55 and _fx_room(): fx.sign_at(BattleFx.G.UP if randf() < 0.5 else BattleFx.G.FLARE, v3(f.pos, 0.2) + Vector3(randf_range(-0.55, 0.55), 0, randf_range(-0.3, 0.3)), ["#ffc23d", "#ffe38a"][randi() % 2], 0.3, 0.7, Vector3(0, 1.9, 0))
	if _gates.is_empty(): return
	var left := sim.gate_hp.ratio(sim.gate_max) if sim.gate_hp.signum() > 0 else 0.0
	var fell := sim.phase == CombatSim.Phase.FAILED and sim.gate_hp.signum() <= 0
	var want := 3 if fell else (0 if left > 0.66 else (1 if left > 0.33 else 2))
	if want != _gate_state:
		var worse := want > _gate_state
		_gate_state = want
		if want == 3: _gate_fall = 1.0
		if worse:
			for i in 3 if want < 3 else 7:
				var at := GATE + Vector3(0.8, 0.6 + 0.4 * (i % 4), -3.0 + 6.0 * i / (2.0 if want < 3 else 6.0))
				fx.pieces("stone", at, 5 if want < 3 else 8, 3.4 if want < 3 else 5.0, 0.55, 2.0)
				fx.pieces("plank", at, 3 if want < 3 else 6, 3.2 if want < 3 else 4.6, 0.7, 2.0)
				for q in fx.some(3 if want < 3 else 6): fx.sign_at(BattleFx.G.SMOKE, at + Vector3(randf_range(-0.6, 1.0), randf_range(0, 1.2), randf_range(-0.8, 0.8)), ["#d8c8a6", "#bfa983", "#a8957a"][q % 3], 1.7 if want < 3 else 2.6, randf_range(0.8, 1.5), Vector3(randf_range(0.2, 1.8), randf_range(0.3, 1.2), randf_range(-0.8, 0.8)), 0.0, 0.3, 0.7, 0.05 * q)
			cam.shake(0.45 if want < 3 else 1.0)
			Audio.play("impact")
		elif want == 0 and left > 0.66: fx.mend(GATE + Vector3(1.2, 0.5, 0), 6, 2.0, 2.0, 0.45)
	_gate_shake = maxf(0.0, _gate_shake - delta * 4.0)
	_gate_fall = maxf(0.0, _gate_fall - delta * 1.5)
	for i in _gates.size():
		var g := _gates[i]
		# while it falls the broken gate sinks and tips over, and the ruin is already there
		g.visible = i == _gate_state or (i == 2 and _gate_fall > 0.0)
		if not g.visible: continue
		var jolt := Vector3(-0.07 * _gate_shake * absf(sin(clock * 60.0)), 0, 0.04 * _gate_shake * sin(clock * 71.0)) * _anim
		var down := 1.0 - _gate_fall if i == 2 and _gate_state == 3 else 0.0
		g.position = GATE + jolt - Vector3(0, 3.6 * down * down, 0)
		g.rotation = Vector3(0, PI * 0.5, -0.28 * down * down)
	for s: Array in fx.landed:		# the star throws those it hits into the air
		for e in sim.enemies:
			if e.alive and not e.boss and not e.dummy and e.pos.distance_to(Vector2(s[0].x, s[0].z)) <= s[1]: _act(_view(e, 0.0), "jump", 0.6, 1.3)
	fx.landed.clear()


## A straw figure stands still and swings when it is hit.
func _draw_dummy(e: SimUnits.Enemy, v: UnitView, p: Vector2, dt: float) -> void:
	v.wobble = maxf(0.0, v.wobble - dt * 1.5)
	var tip := sin(v.wobble * 21.0) * 0.3 * v.wobble * v.wobble * _anim
	var b := Basis(Vector3.UP, v.yaw) * Basis(Vector3.RIGHT, -tip) * Basis(Vector3.BACK, tip * 0.4)
	_batch("dummy").put(Transform3D(b.scaled(Vector3.ONE * 1.2), v3(p)), Color.WHITE, Color(0, 0, 0, v.flash))
	_shade(v3(p), 0.6)
	if e == Game.sim.marked: _decals.put(Transform3D(Basis.from_scale(Vector3.ONE), v3(p, 0.06)), Color(_pal[1]), Color(0, 3, 0, 0))


func _shot(kind: String, a: Vector3, b: Vector3, dur: float, target: SimUnits.Enemy) -> void:
	if _shots.size() >= _fx_cap:
		return
	var s := Shot.new()
	s.kind = kind if _shot_batch.has(kind) else "orb"
	s.a = a
	s.b = b
	s.dur = maxf(0.05, dur)
	s.target = target
	s.arc = {"stone": 2.6, "vial": 1.8, "ember": 0.8, "arrow": 0.5, "note": 0.7}.get(kind, 0.1)
	_shots.append(s)


func _draw_shots(dt: float) -> void:
	for b: Batch in _shot_batch.values():
		b.begin()
	for i in range(_shots.size() - 1, -1, -1):
		var s := _shots[i]
		s.t += dt / s.dur
		if s.t >= 1.0:
			_shots.remove_at(i)
			continue
		if s.target != null and s.target.alive:
			s.b = v3(s.target.pos, 0.8 * s.target.scale + (0.6 if s.target.air else 0.0))
		var p := s.a.lerp(s.b, s.t)
		p.y += sin(PI * s.t) * s.arc
		var d := s.b - s.a
		d.y += cos(PI * s.t) * PI * s.arc
		var basis_ := Basis.IDENTITY
		if d.length_squared() > 0.001 and absf(d.normalized().y) < 0.99:
			basis_ = Basis.looking_at(d, Vector3.UP, true)
		_shot_batch[s.kind].put(Transform3D(basis_.scaled(Vector3.ONE * 1.25), p), Color.WHITE, Color(0, 0, 0, 0))
	for b: Batch in _shot_batch.values():
		b.finish()


func _ring(p: Vector2, r: float, k: Color, life: float) -> void:
	if _fx.size() >= _fx_cap or _puff_scale <= 0.0 and r < 2.0:
		return
	var x := Fx.new()
	x.pos = v3(p, 0.08)
	x.size = r
	x.k = k
	x.life = life
	_fx.append(x)


func _burst(p: Vector3, k: Color, n: int, speed: float, size: float) -> void:
	n = roundi(n * _puff_scale)
	for i in n:
		if _puffs.size() >= _fx_cap * 2:
			return
		var x := Fx.new()
		x.pos = p
		x.vel = Vector3(randf_range(-1, 1), randf_range(0.5, 1.4), randf_range(-1, 1)) * speed
		x.life = randf_range(0.35, 0.65)
		x.size = size * randf_range(0.7, 1.3)
		x.k = k.lightened(randf_range(-0.05, 0.15))
		_puffs.append(x)


func _bolt(a: Vector3, b: Vector3) -> void:
	if _beams.size() > 100:
		return
	var p := a
	for i in 3:
		var q := a.lerp(b, (i + 1) / 3.0)
		if i < 2: q += Vector3(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3))
		var x := Fx.new()
		x.pos = p
		x.b = q
		x.life = 0.16
		_beams.append(x)
		p = q


func _draw_fx(dt: float, real: float) -> void:
	for i in range(_fx.size() - 1, -1, -1):
		var x := _fx[i]
		x.t += dt
		if x.t >= x.life:
			_fx.remove_at(i)
			continue
		_decals.put(Transform3D(Basis.from_scale(Vector3(x.size, 1, x.size)), x.pos), x.k, Color(x.t / x.life, x.kind, 0, 0))
	_puff_batch.begin()
	for i in range(_puffs.size() - 1, -1, -1):
		var x := _puffs[i]
		x.t += dt
		if x.t >= x.life:
			_puffs.remove_at(i)
			continue
		x.vel.y -= 7.0 * dt
		x.pos += x.vel * dt
		if x.pos.y < 0.05: x.pos.y = 0.05
		_puff_batch.put(Transform3D(Basis(Vector3.UP, x.t * 6.0).scaled(Vector3.ONE * x.size * (1.0 - x.t / x.life)), x.pos), x.k, Color(0, 0, 0, 0))
	_puff_batch.finish()
	_beam_batch.begin()
	for i in range(_beams.size() - 1, -1, -1):
		var x := _beams[i]
		x.t += maxf(dt, real * 0.5)
		if x.t >= x.life:
			_beams.remove_at(i)
			continue
		var d := x.b - x.pos
		if d.length() > 0.02 and absf(d.normalized().y) < 0.99:
			var w := 0.09 * (1.0 - x.t / x.life)
			_beam_batch.put(Transform3D(Basis.looking_at(d, Vector3.UP, true).scaled_local(Vector3(w, w, d.length())), x.pos), Color("#fff2a8"), Color(0, 0, 0, 0))
	_beam_batch.finish()


# --- floating numbers ------------------------------------------------------------------------

func _text_hit(e: SimUnits.Enemy, amount: BigNum, crit: bool, dot: bool) -> void:
	if _text_mode == "off" or _text_show == "off":
		return
	if _text_show == "boss" and not e.boss: return
	if (_text_show == "critical" or _text_mode == "critical") and not crit: return
	if dot and _text_mode != "all": return
	var window := 0.10 if _text_mode == "all" else 0.38
	if _text_show == "aggregate": window = 0.8
	for x in texts:
		if x.uid == e.uid and x.t < window and x.value != null:
			x.value = x.value.add(amount)
			x.text = NumberFormat.fmt(x.value, 1)
			if crit and not x.crit:
				x.crit = true
			return
	if texts.size() >= (40 if _text_mode == "all" else 18):
		return
	var x := Txt.new()
	x.uid = e.uid
	x.value = amount
	x.text = NumberFormat.fmt(amount, 1)
	x.crit = crit
	x.boss = e.boss
	x.pos = v3(e.pos, 1.3 * e.scale + 0.5)
	x.dx = randf_range(-14, 14)
	x.k = Color("#fff6e4")
	texts.append(x)


func _text(p: Vector3, t: String, k: Color) -> void:
	if _text_mode == "off" or texts.size() > 30:
		return
	var x := Txt.new()
	x.pos = p
	x.text = t
	x.k = k
	texts.append(x)


# --- picking ---------------------------------------------------------------------------------

func pick(screen: Vector2) -> void:
	var sim := Game.sim
	if sim == null:
		return
	var g := cam.ground_point(screen)
	if g == Vector2.INF:
		return
	var best := 1.6
	var kind := ""
	var hit: Variant = null
	var extra: Variant = null
	for e in sim.enemies:
		if e.alive:
			var d := g.distance_to(e.pos) - 0.45 * e.scale
			if d < best - 0.4:
				best = d
				kind = "enemy"
				hit = e
	for f in sim.fighters:
		var d := g.distance_to(f.pos)
		if d < best:
			best = d
			kind = "fighter"
			hit = f.id
	for lane in sim.routes.size():
		for i in Game.build.plots_open():
			var d := g.distance_to(sim.routes[lane].plots[i]) - 0.4
			if d < best:
				best = d
				kind = "plot"
				hit = lane
				extra = i
	if guest_here() and g.distance_to(_guest_at) < best:
		kind = "guest"
		hit = null
	if kind == "enemy":
		sim.marked = null if sim.marked == hit else hit
		Audio.play("mark")
	if not kind.is_empty():
		picked.emit(kind, hit, extra)
