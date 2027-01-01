class_name ModelLib
extends RefCounted
## Loads baked models once and shares the few materials every unit uses.
## The 24 founders, enemies, bosses, structures and scenery are baked files. Fighters of the catalogue are put together
## from their look (data/fighters/catalogue.json) on a worker thread the first time they are needed.

const KEEP := 64				# built models that stay in memory

static var _cache: Dictionary = {}
static var _unit_mat: ShaderMaterial
static var _built: Dictionary = {}		# key -> last use, for models made at run time
static var _queue: Array = []
static var _task := -1
static var _lock := Mutex.new()
static var _done: Dictionary = {}


static func mesh(id: String, low: bool = false) -> Mesh:
	var key := id + ("_lo" if low else "")
	if not _cache.has(key):
		var path := "res://assets/models/%s.res" % key
		if id.begins_with("env_pack_"): path = "res://packs/%s/models/%s.res" % [id.get_slice("_", 2), id]
		if not ResourceLoader.exists(path):
			path = "res://assets/models/%s.res" % id
		if ResourceLoader.exists(path): _cache[key] = load(path)
		else: _store(key, build(id, low))
	if _built.has(key): _built[key] = Time.get_ticks_msec()
	return _cache[key]


## The painted ground of a realm: its own shader, because road edges are drawn per pixel.
static func ground_material(r: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/ground.gdshader")
	m.set_shader_parameter("grain", load("res://assets/textures/ground_noise.png"))
	m.set_shader_parameter("path", Color(r.path))
	m.set_shader_parameter("edge", Color(r.edge))
	m.set_shader_parameter("bloom", Color(r.accent[2]))
	m.set_shader_parameter("fog_color", Color(r.fog))
	return m


## True when the model can be drawn now. Otherwise work on it starts and a later frame will have it.
static func ready(id: String, low: bool = false) -> bool:
	var key := id + ("_lo" if low else "")
	if _cache.has(key): return true
	if ResourceLoader.exists("res://assets/models/%s.res" % id): return true
	_lock.lock()
	for k: String in _done: _store(k, _done[k])
	_done.clear()
	var known := _queue.any(func(q: Array) -> bool: return q[2] == key)
	if not known and not _cache.has(key): _queue.append([id, low, key])
	_lock.unlock()
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _task < 0 and not _cache.has(key): _task = WorkerThreadPool.add_task(_work, false, "fighter models")
	return _cache.has(key)


static func _work() -> void:
	while true:
		_lock.lock()
		var q: Array = _queue.front() if not _queue.is_empty() else []
		_lock.unlock()
		if q.is_empty(): return
		var m := build(q[0], q[1])
		_lock.lock()
		_done[q[2]] = m
		_queue.pop_front()
		_lock.unlock()


## Waits for running work; call before the game closes.
static func finish() -> void:
	_lock.lock()
	_queue.resize(mini(1, _queue.size()))
	_lock.unlock()
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_done.clear()


## Puts a fighter together from its look. `id` is "FTR-1234_2": the fighter and its evolution.
static func build(id: String, low: bool) -> Mesh:
	if id.begins_with("SUM-"): return FigureGear.helper(id.trim_prefix("SUM-")).mesh()
	var cut := id.rfind("_")
	var before := Forge.quality
	Forge.quality = 0.62 if low else 1.0
	var m := CastFighters.build(id.left(cut), int(id.substr(cut + 1))).mesh()
	Forge.quality = before
	return m


static func _store(key: String, m: Mesh) -> void:
	_cache[key] = m
	_built[key] = Time.get_ticks_msec()
	if _built.size() > KEEP:
		var oldest := key
		for k: String in _built: if _built[k] < _built[oldest]: oldest = k
		_built.erase(oldest)
		_cache.erase(oldest)


static func fighter(id: String, evo: int, low: bool = false) -> Mesh:
	return mesh("%s_%d" % [id, clampi(evo, 0, 3)], low)


static var _one_pass: Dictionary = {}


static func unit_material() -> ShaderMaterial:
	if _unit_mat == null:
		_unit_mat = ShaderMaterial.new()
		_unit_mat.shader = load("res://assets/shaders/unit.gdshader")
	return _unit_mat


## The same shader with its ONE_PASS branch switched on.
static func one_pass(path: String) -> Shader:
	if not _one_pass.has(path):
		var s := Shader.new()
		s.code = (load(path) as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define ONE_PASS")
		_one_pass[path] = s
	return _one_pass[path]


## Drops scenery of realms that are no longer shown.
static func forget(prefix: String) -> void:
	for k: String in _cache.keys():
		if k.begins_with(prefix):
			_cache.erase(k)
