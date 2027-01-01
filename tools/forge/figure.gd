class_name Figure
extends RefCounted
## Builds one character from a "look": race, build, clothes, hair, hat, weapon, back item and colours.
## Everything is original geometry made by this code. The body has real cross-sections, and clothes are cut from the same
## sections, so belts, coats and armour follow the body. +Z is the front, +X the weapon arm.
## Heights in body units: ankle 0.08, hip 0.56, waist 0.70, shoulder 1.02, chin 1.13, crown 1.74.

const P := Forge.P
const BUILDS := {			# leg length, width, belly, shoulders, head, limb thickness
	"standard": [1.0, 1.0, 1.0, 1.0, 1.0, 1.0], "slim": [1.08, 0.88, 0.9, 0.92, 0.98, 0.86], "tall": [1.28, 0.96, 0.95, 1.04, 0.95, 0.95],
	"stout": [0.8, 1.22, 1.32, 1.12, 1.03, 1.12], "small": [0.74, 0.88, 1.02, 0.84, 1.08, 0.88], "broad": [0.98, 1.16, 1.08, 1.32, 0.96, 1.22],
	"hulk": [0.86, 1.34, 1.2, 1.62, 0.92, 1.5], "round": [0.68, 1.3, 1.55, 1.1, 1.05, 1.02]}
const SKINS := ["#f6d3b4", "#e8b890", "#cf9468", "#a06c49", "#75492f", "#fae0c8"]
const HEAD := [[-0.3, 0.03, 0.03, 0, 0.06], [-0.285, 0.1, 0.085, 0, 0.055], [-0.235, 0.168, 0.16, 0, 0.032], [-0.15, 0.228, 0.226, 0, 0.012], [-0.04, 0.268, 0.264, 0, 0],
	[0.06, 0.281, 0.278, 0, -0.004], [0.15, 0.266, 0.27, 0, -0.01], [0.225, 0.222, 0.23, 0, -0.016], [0.28, 0.145, 0.152, 0, -0.02], [0.308, 0.06, 0.064, 0, -0.022], [0.314, 0.0001, 0.0001, 0, -0.022]]

var f: Forge
var o: Dictionary
var e := 0						# evolution 0..3
var w := 1.0
var belly := 1.0
var sh := 0.225					# shoulder half width
var hs := 1.0
var limb := 1.0
var up := 0.0					# upper body offset from leg length
var torso: Array = []
var main: Color
var second: Color
var trim: Color
var metal: Color
var leather: Color
var glow: Color
var skin: Color
var hairc: Color
var dark := Color("#33292a")


static func build(look: Dictionary, evo: int = 0, seed_value: int = 1) -> Forge:
	var g := Figure.new()
	g.f = Forge.new(seed_value)
	g.f.jitter = 0.016
	g.o = look
	g.e = evo
	g._make()
	return g.f.soft_shade(0.24).ground_shade(0.7, 0.16)


func s(key: String, other: String = "") -> String:
	return str(o.get(key, other))


func has_x(id: String) -> bool:
	return id in o.get("extra", [])


func _make() -> void:
	var b: Array = BUILDS[s("build", "standard")]
	w = b[1]
	belly = b[2]
	sh = 0.225 * float(b[3])
	hs = b[4]
	limb = b[5]
	up = 0.56 * (float(b[0]) - 1.0)
	var c: Array = o.pal
	main = Color(str(c[0]))
	second = Color(str(c[1]))
	trim = Color(str(c[2]))
	metal = Color(str(c[3]) if c.size() > 3 else "#b3bcc2")
	leather = Color(str(c[4]) if c.size() > 4 else "#7a5236")
	glow = Color(str(c[5]) if c.size() > 5 else str(c[2]))
	skin = Color(SKINS[int(o.skin)]) if o.get("skin", 0) is float or o.get("skin", 0) is int else Color(str(o.skin))
	hairc = Color(s("hair_col", "#6b4630"))
	var m := w * belly
	torso = [[0.49, 0.1 * w, 0.09 * w], [0.52, 0.168 * w, 0.14 * w], [0.59, 0.198 * w, 0.162 * w], [0.7, 0.172 * m, 0.146 * m, 0, 0.012 * belly], [0.82, 0.19 * w * lerpf(1.0, belly, 0.6), 0.154 * w * lerpf(1.0, belly, 0.6), 0, 0.012],
		[0.93, 0.2 * lerpf(w, sh / 0.225, 0.5), 0.154 * w, 0, 0.004], [1.01, 0.186 * lerpf(w, sh / 0.225, 0.7), 0.128 * w], [1.07, 0.125 * w, 0.1 * w], [1.1, 0.078, 0.075], [1.17, 0.068, 0.068]]
	_legs()
	f.at(Vector3(0, up, 0))
	_torso()
	FigureGear.shoulders(self)
	FigureGear.back(self)
	FigureArms.pose(self)
	f.at(Vector3(0, 1.42 + 0.02 * (hs - 1.0), 0.012), Vector3.ZERO, hs)
	FigureHead.make(self)
	f.pop()
	if e >= 2: _aura()
	f.pop()
	FigureGear.companion(self)


## Interpolated body section at a height, grown by `off`.
func sec(y: float, off: float = 0.0) -> Array:
	for i in torso.size() - 1:
		if y <= torso[i + 1][0] or i == torso.size() - 2:
			var a: Array = torso[i]
			var b: Array = torso[i + 1]
			var t := clampf(inverse_lerp(a[0], b[0], y), 0.0, 1.0)
			t = smoothstep(0.0, 1.0, t) * 0.35 + t * 0.65
			return [y, lerpf(a[1], b[1], t) + off, lerpf(a[2], b[2], t) + off, 0.0, lerpf(a[4] if a.size() > 4 else 0.0, b[4] if b.size() > 4 else 0.0, t)]
	return torso[-1]


func band(y0: float, y1: float, off: float, rows: int = 3, seg: int = 16, open: float = 0.0) -> void:
	var r: Array = [sec(y0, off * 0.4)] if open <= 0.0 else []
	for i in rows + 1: r.append(sec(lerpf(y0, y1, float(i) / rows), off))
	if open <= 0.0: r.append(sec(y1, off * 0.4))
	f.loft(r, seg, 2.25, 0.0, open, 0, 0.0, open > 0.0)


## Point on the body surface: angle in degrees from the front, height, distance above the surface.
func on_body(a: float, y: float, off: float = 0.0) -> Vector3:
	var q := sec(y, off)
	return Vector3(sin(deg_to_rad(a)) * q[1], y, cos(deg_to_rad(a)) * q[2] + q[4])


# --- legs ------------------------------------------------------------------------------------------------------

func _legs() -> void:
	var lg := 1.0 + up / 0.56
	var kind := s("legs", "fitted")
	var bk := s("boots", "boots")
	for q: int in [-1, 1]:
		var hip := Vector3(0.095 * w * q, 0.56 * lg, 0)
		var knee := Vector3(0.112 * w * q, 0.31 * lg, 0.022)
		var ank := Vector3(0.118 * w * q, 0.1, -0.012)
		f.on(P.LEG_L if q < 0 else P.LEG_R, hip)
		var t := limb * (1.0 if w < 1.1 else 1.08)
		var legc := Color(s("leg_col")) if o.has("leg_col") else second.darkened(0.12)
		match kind:
			"bare":
				f.c(skin).sweep([hip, knee, ank], [0.092 * t, 0.068 * t, 0.05 * t], 9, 1.0, 2)
				f.c(legc).sweep([hip + Vector3(0, 0.02, 0), hip.lerp(knee, 0.65)], [0.112 * t, 0.112 * t, 0.115 * t], 9)
			"baggy":
				f.c(legc).sweep([hip, hip.lerp(knee, 0.6), knee, knee.lerp(ank, 0.55), ank], [0.105 * t, 0.128 * t, 0.122 * t, 0.112 * t, 0.055 * t], 10, 1.0, 2)
			"armour":
				f.c(legc).sweep([hip, knee, ank], [0.095 * t, 0.075 * t, 0.06 * t], 8, 1.0, 2)
				f.c(metal).sweep([hip.lerp(knee, 0.25), hip.lerp(knee, 0.75)], [0.105 * t, 0.112 * t, 0.092 * t], 9)
				f.sweep([knee.lerp(ank, 0.12), knee.lerp(ank, 0.5), ank], [0.078 * t, 0.088 * t, 0.068 * t], 9)
				f.c(trim).ball(knee + Vector3(0, 0, 0.055 * t), Vector3(0.06, 0.066, 0.045) * t, 8, 5)
			_:
				f.c(legc).sweep([hip, hip.lerp(knee, 0.5), knee, ank], [0.1 * t, 0.092 * t, 0.072 * t, 0.055 * t], 9, 1.0, 2)
		_boot(bk, ank, t, q)


func _boot(kind: String, a: Vector3, t: float, q: int) -> void:
	var c := leather if not o.has("boot_col") else Color(s("boot_col"))
	var x := a.x
	match kind:
		"paws":
			f.c(skin).ball(Vector3(x, 0.05, 0.04), Vector3(0.09, 0.055, 0.125) * t, 10, 6, -0.75)
			for i in 3: f.ball(Vector3(x + (i - 1) * 0.045 * t, 0.038, 0.14 * t), Vector3(0.027, 0.03, 0.035) * t, 6, 4)
			return
		"hooves":
			f.c(dark).loft([[0.0, 0.075 * t, 0.095 * t, x, 0.03], [0.05, 0.064 * t, 0.08 * t, x, 0.022], [0.11, 0.05 * t, 0.056 * t, x, 0]], 9)
			f.c(skin.lightened(0.15)).ball(Vector3(x, 0.13, 0), Vector3(0.078, 0.05, 0.078) * t, 8, 5)
			return
		"sandals":
			f.c(skin).sweep([Vector3(x, 0.055, -0.05), Vector3(x, 0.055, 0.04), Vector3(x, 0.04, 0.13)], [0.05 * t, 0.058 * t, 0.045 * t], 9, 0.8)
			f.c(c).box(Vector3(x, 0.012, 0.04), Vector3(0.12 * t, 0.024, 0.26 * t))
			f.sweep([Vector3(x - 0.06 * t, 0.03, 0.06), Vector3(x, 0.1, 0.045), Vector3(x + 0.06 * t, 0.03, 0.06)], [0.014, 0.014], 5, 1.0, 2)
			f.sweep([a + Vector3(0, 0.02, 0), a + Vector3(0, 0.05, 0)], [0.064 * t, 0.064 * t], 9)
			return
	# sole, foot, shaft
	var shoe := metal if kind == "sabatons" else c
	f.c(shoe.darkened(0.42)).loft([[0.0, 0.07 * t, 0.142 * t, x, 0.045], [0.026, 0.074 * t, 0.148 * t, x, 0.045], [0.03, 0.04 * t, 0.1 * t, x, 0.045]], 11, 2.6)
	f.loft([[0.0, 0.0001, 0.0001, x, 0.045], [0.0, 0.07 * t, 0.142 * t, x, 0.045]], 11, 2.6)
	f.c(shoe).loft([[0.026, 0.07 * t, 0.142 * t, x, 0.045], [0.06, 0.073 * t, 0.136 * t, x, 0.04], [0.095, 0.066 * t, 0.104 * t, x, 0.018], [0.13, 0.06 * t, 0.072 * t, x, -0.008], [0.16, 0.058 * t, 0.062 * t, x, -0.012]], 11, 2.3)
	match kind:
		"shoes":
			f.c(trim).ball(Vector3(x, 0.1, 0.085 * t), Vector3(0.03, 0.02, 0.022), 6, 4)
		"tall":
			f.c(shoe).loft([[0.14, 0.06 * t, 0.063 * t, x, -0.011], [0.24, 0.079 * t, 0.082 * t, x, 0.0], [0.31, 0.088 * t, 0.092 * t, x, 0.006]], 10)
			f.c(trim).loft([[0.29, 0.086 * t, 0.09 * t, x, 0.006], [0.295, 0.102 * t, 0.106 * t, x, 0.006], [0.335, 0.104 * t, 0.108 * t, x, 0.008], [0.338, 0.08 * t, 0.082 * t, x, 0.008]], 10)
		"wraps":
			f.c(second.lightened(0.3))
			for i in 4: f.at(Vector3(x, 0.13 + 0.045 * i, -0.008), Vector3(8, 0, 7 * q)).loft([[-0.02, 0.055 * t, 0.055 * t], [-0.014, 0.068 * t, 0.068 * t], [0.014, 0.07 * t, 0.07 * t], [0.02, 0.055 * t, 0.055 * t]], 9).pop()
		"fur":
			f.c(second.lightened(0.35))
			for i in 9: f.at(Vector3(x + sin(TAU * i / 9.0) * 0.066 * t, 0.18, cos(TAU * i / 9.0) * 0.066 * t - 0.01), Vector3(-cos(TAU * i / 9.0) * 150, 0, sin(TAU * i / 9.0) * 150)).lathe([Vector2(0.034, -0.02), Vector2(0.026, 0.03), Vector2(0, 0.08)], 4).pop()
		"sabatons":
			f.c(metal.darkened(0.1)).loft([[0.06, 0.078 * t, 0.13 * t, x, 0.045], [0.09, 0.074 * t, 0.112 * t, x, 0.03]], 10)
			f.c(trim).loft([[0.15, 0.064 * t, 0.068 * t, x, -0.01], [0.158, 0.076 * t, 0.08 * t, x, -0.01], [0.185, 0.076 * t, 0.08 * t, x, -0.008], [0.19, 0.06 * t, 0.064 * t, x, -0.008]], 10)
		_:
			f.c(shoe).loft([[0.14, 0.06 * t, 0.063 * t, x, -0.011], [0.21, 0.074 * t, 0.077 * t, x, -0.004]], 10)
			f.c(shoe.lightened(0.16)).loft([[0.195, 0.07 * t, 0.073 * t, x, -0.004], [0.2, 0.09 * t, 0.092 * t, x, -0.004], [0.24, 0.093 * t, 0.095 * t, x, -0.002], [0.243, 0.07 * t, 0.072 * t, x, -0.002]], 10)


# --- torso and clothes -------------------------------------------------------------------------------------------

func _torso() -> void:
	f.on(P.BODY)
	var kind := s("outfit", "tunic")
	var bare := kind in ["straps", "gi_open"]
	f.c(skin if bare else main).loft(torso.slice(0, 8) if not bare else torso.slice(0, 9), 16, 2.25)
	f.c(skin).loft([torso[7], torso[8], torso[9]], 10)
	match kind:
		"tunic":
			_skirt(0.7, 0.4, 0.07, main, 7, 0.035)
			_neckline(trim)
			_belt()
		"robe":
			_skirt(0.7, 0.07, 0.15, main, 9, 0.05)
			_panel(second, 26.0, 0.1, 0.13)
			_neckline(trim)
			_sash(trim)
		"coat":
			band(0.7, 1.03, 0.018, 4, 18, 34.0)
			var r: Array = []
			for i in 5: r.append(_flare(lerpf(0.26, 0.71, i / 4.0), 0.71, 0.26, 0.13, 0.024))
			f.loft(r, 18, 2.2, 0.0, 40.0, 7, 0.03, true)
			for q: int in [-1, 1]:
				f.c(trim).sweep([on_body(20 * q, 0.7, 0.028), on_body(17 * q, 0.86, 0.03), on_body(26 * q, 0.98, 0.03), on_body(60 * q, 1.06, 0.03)], [0.016, 0.034, 0.042, 0.02], 6, 0.5, 2)
			f.c(second)
			for i in 3: f.ball(on_body(9, 0.75 + 0.07 * i, 0.012), Vector3(0.014, 0.014, 0.01), 6, 4)
			_belt()
		"plate":
			_skirt(0.64, 0.42, 0.05, second, 6, 0.03)
			f.c(metal).loft([sec(0.7, 0.012), sec(0.74, 0.03), sec(0.84, 0.042), sec(0.93, 0.045), sec(1.0, 0.03), sec(1.05, 0.02), sec(1.07, 0.004)], 18, 2.5)
			f.c(metal.lightened(0.14)).sweep([on_body(0, 0.73, 0.03), on_body(0, 0.88, 0.05), on_body(0, 1.0, 0.03)], [0.012, 0.026, 0.012], 5, 0.6, 2)
			for i in 3:
				f.c(metal.darkened(0.06 * i)).loft([sec(0.7, 0.01), _flare(0.655 - 0.058 * i, 0.7, 0.5, 0.05, 0.026), _flare(0.64 - 0.058 * i, 0.7, 0.5, 0.05, 0.034), _flare(0.69 - 0.058 * i, 0.7, 0.5, 0.05, 0.02)], 16, 2.4)
			f.c(trim).loft([sec(1.03, 0.012), sec(1.045, 0.045), sec(1.085, 0.055), sec(1.1, 0.03)], 14)
			_belt(0.026)
		"scale":
			_skirt(0.7, 0.4, 0.06, second, 6, 0.03)
			for i in 4: _petals(0.99 - 0.085 * i, 11, 0.075, 0.1, metal.lerp(main, 0.12 * i), 0.018, i % 2)
			_neckline(trim)
			_belt(0.03)
		"leather":
			_skirt(0.66, 0.44, 0.05, main, 6, 0.03)
			f.c(leather)
			band(0.69, 1.0, 0.016, 4, 18, 30.0)
			f.c(leather.darkened(0.25))
			for q: int in [-1, 1]: f.sweep([on_body(16 * q, 0.7, 0.024), on_body(15 * q, 0.85, 0.026), on_body(24 * q, 1.0, 0.024)], [0.013, 0.013], 5, 1.0, 2)
			for i in 3: f.sweep([on_body(-15, 0.75 + 0.07 * i, 0.02), on_body(0, 0.76 + 0.07 * i, 0.012), on_body(15, 0.75 + 0.07 * i, 0.02)], [0.008, 0.008], 4)
			_strap(1)
			_belt(0.026)
		"gi", "gi_open":
			if kind == "gi_open":
				f.c(main)
				band(0.56, 1.03, 0.014, 5, 18, 60.0)
			_skirt(0.7, 0.42, 0.05, main, 6, 0.03)
			for q: int in [1, -1]:
				f.c(second).sweep([on_body(-14 * q, 0.72, 0.022), on_body(2 * q, 0.86, 0.026 + (0.006 if q > 0 else 0.0)), on_body(24 * q, 0.99, 0.024), on_body(62 * q, 1.07, 0.022), on_body(120 * q, 1.08, 0.02)], [0.03, 0.032, 0.028, 0.024], 6, 0.42, 2)
			_sash(trim)
		"apron":
			_skirt(0.7, 0.42, 0.06, main, 7, 0.03)
			_panel(second, 78.0, 0.3, 0.09, 0.98)
			f.c(second.darkened(0.16)).box(on_body(0, 0.55, 0.085), Vector3(0.16, 0.085, 0.02))
			_neckline(trim)
			_belt(0.03)
		"dress":
			_skirt(0.7, 0.16, 0.17, main, 9, 0.06)
			_skirt(0.7, 0.36, 0.17, second, 8, 0.05, 0.012)
			_neckline(trim)
			_sash(trim)
		"leaf":
			_petals(0.68, 9, 0.12, 0.3, main.darkened(0.12), 0.012, 0)
			_petals(0.69, 8, 0.12, 0.22, second, 0.026, 1)
			_petals(1.03, 8, 0.11, 0.16, main.lightened(0.1), 0.02, 0)
			_belt()
		"fur":
			_skirt(0.7, 0.4, 0.07, main, 6, 0.04)
			_tufts(0.41, 14, second.lightened(0.2), 0.075)
			_tufts(1.03, 13, second.lightened(0.2), 0.05)
			_strap(-1)
			_belt()
		"straps":
			_skirt(0.68, 0.38, 0.06, main, 7, 0.04)
			_strap(1)
			_strap(-1)
			f.c(metal).ball(on_body(0, 0.88, 0.02), Vector3(0.05, 0.05, 0.022), 9, 5)
			_belt()
		"mantle":
			_skirt(0.7, 0.2, 0.12, main, 8, 0.045)
			_panel(trim, 20.0, 0.16, 0.12)
			f.c(second).loft([_flare(0.8, 1.06, 0.8, 0.12, 0.07), _flare(0.88, 1.06, 0.8, 0.1, 0.07), sec(0.98, 0.06), sec(1.06, 0.03), sec(1.09, 0.02)], 18, 2.0, 0.0, 0.0, 9, 0.04, true)
			_belt()
		"stone":
			for i in 7:
				var a := i * 51.0
				f.c(main.darkened(0.05 * (i % 3))).rock(on_body(a, 0.62 + 0.09 * (i % 4), 0.0), Vector3(0.11, 0.09, 0.08) * w, 0.16, 6)
			f.c(second).ball(on_body(0, 0.98, 0.0), Vector3(0.1, 0.035, 0.05), 8, 4).ball(on_body(140, 0.99, 0.0), Vector3(0.11, 0.03, 0.06), 8, 4)
			f.c(glow, 0.7).ball(on_body(0, 0.84, 0.03), Vector3(0.05, 0.06, 0.03), 7, 5)
		"machine":
			f.c(metal).loft([sec(0.56, 0.0), sec(0.6, 0.03), sec(0.8, 0.035), sec(0.98, 0.035), sec(1.04, 0.01)], 14, 3.4)
			f.c(trim)
			band(0.665, 0.69, 0.045, 1)
			band(0.99, 1.012, 0.04, 1)
			f.c(dark).at(on_body(0, 0.84, 0.03), Vector3(90, 0, 0)).lathe([Vector2(0, 0.0), Vector2(0.085, 0.0), Vector2(0.085, 0.03), Vector2(0.066, 0.03), Vector2(0.06, 0.012), Vector2(0, 0.012)], 14, false).pop()
			f.c(glow, 0.8).ball(on_body(0, 0.84, 0.045), Vector3(0.052, 0.052, 0.02), 10, 5)
			for q: int in [-1, 1]:
				for y: float in [0.74, 0.93]: f.c(trim).ball(on_body(36 * q, y, 0.042), 0.014, 5, 4)
		_:
			_belt()
	if e >= 1 and not kind in ["stone", "machine"]:
		# first evolution: a crest on the chest
		_emblem(on_body(0, 0.9, 0.055 if kind in ["plate", "scale"] else 0.036), 0.052 + 0.008 * e)


func _flare(y: float, top: float, bottom: float, amount: float, off: float) -> Array:
	var q := sec(maxf(y, 0.585) if y < top else y, off)
	if y < 0.585: q = sec(0.585, off)
	var t := clampf(inverse_lerp(top, bottom, y), 0.0, 1.0)
	return [y, q[1] + amount * pow(t, 1.25), q[2] + amount * pow(t, 1.25) * 0.9, 0.0, q[4]]


func _skirt(top: float, bottom: float, flare: float, k: Color, folds: int, depth: float, off: float = 0.0) -> void:
	var low := bottom - up if bottom < 0.3 else bottom
	if bottom < 0.3 and up < 0.0: low = bottom - up
	var r: Array = [_flare(low + 0.012, top, low, flare, -0.012 + off)]
	for i in 6: r.append(_flare(lerpf(low, top, i / 5.0), top, low, flare, 0.014 + off))
	r.append(sec(top + 0.012, 0.0))
	f.c(k)
	f.fade = k.darkened(0.16)
	f.loft(r, 22, 2.1, 0.0, 0.0, folds, depth)
	f.fade = null
	# hem
	f.c(trim if k == main else k.lightened(0.22)).loft([_flare(low, top, low, flare, 0.004 + off), _flare(low + 0.004, top, low, flare, 0.026 + off), _flare(low + 0.04, top, low, flare, 0.024 + off), _flare(low + 0.044, top, low, flare, 0.006 + off)], 22, 2.1, 0.0, 0.0, folds, depth)


func _panel(k: Color, width: float, low: float, flare: float, top: float = 0.7) -> void:
	low = low - up if low < 0.3 else low
	var rows: Array = []
	var n := 7
	for i in n:
		var y := lerpf(low, top, i / float(n - 1))
		var q := _flare(y, 0.7, low, flare, 0.034) if y < 0.7 else sec(y, 0.026)
		var row := PackedVector3Array()
		for j in 6:
			var a := deg_to_rad(lerpf(-width, width, j / 5.0) * (0.62 if y > 0.75 else 1.0) * 0.5)
			row.append(Vector3(sin(a) * q[1], y, cos(a) * (q[2] + 0.006) + q[4]))
		rows.append(row)
	f.c(k).surface(rows, false, true)


func _neckline(k: Color) -> void:
	f.c(k).loft([sec(1.0, 0.004), sec(1.012, 0.022), sec(1.065, 0.026), sec(1.095, 0.022), sec(1.1, 0.0)], 14)


func _belt(off: float = 0.022) -> void:
	f.c(leather)
	band(0.672, 0.728, off, 2)
	f.c(trim).at(on_body(0, 0.7, off + 0.008)).box(Vector3.ZERO, Vector3(0.08, 0.07, 0.02)).c(leather.darkened(0.3)).box(Vector3(0, 0, 0.004), Vector3(0.046, 0.038, 0.02)).pop()
	if s("belt") == "pouches" or has_x("pouches"):
		for a: float in [-62.0, 58.0]:
			f.c(leather.lightened(0.1)).at(on_body(a, 0.65, off + 0.03), Vector3(0, a, 0)).ball(Vector3.ZERO, Vector3(0.052, 0.058, 0.036), 8, 6).c(leather.darkened(0.2)).box(Vector3(0, 0.028, 0.014), Vector3(0.086, 0.036, 0.05)).c(trim).ball(Vector3(0, 0.014, 0.042), 0.01, 5, 3).pop()


func _sash(k: Color) -> void:
	f.c(k)
	band(0.66, 0.745, 0.028, 3)
	f.ball(on_body(38, 0.7, 0.045), Vector3(0.04, 0.036, 0.03), 8, 5)
	for i in 2:
		var p := on_body(38 + 9 * i, 0.69, 0.045)
		f.sweep([p, p + Vector3(0.012 + 0.02 * i, -0.12, 0.05), p + Vector3(0.0 + 0.05 * i, -0.27 + 0.05 * i, 0.055)], [0.022, 0.03, 0.036], 5, 0.3, 2)


func _strap(q: int) -> void:
	f.c(leather.darkened(0.1)).sweep([on_body(58 * q, 1.03, 0.016), on_body(20 * q, 0.95, 0.032), on_body(-18 * q, 0.83, 0.034), on_body(-52 * q, 0.72, 0.03)], [0.024, 0.024], 5, 0.4, 3)
	f.c(trim).ball(on_body(0, 0.89, 0.042), Vector3(0.022, 0.022, 0.012), 7, 4)


## A ring of pointed cloth, scales or leaves that hang from height y.
func _petals(y: float, n: int, width: float, length: float, k: Color, off: float, shift: int) -> void:
	f.c(k)
	for i in n:
		var a := 360.0 * (i + 0.5 * shift) / n
		var p := on_body(a, y, off)
		f.at(p, Vector3(0, a, 0)).at(Vector3.ZERO, Vector3(168, 0, 0)).leaf(length, width * w * 1.3, 0.12, 3).pop().pop()


func _tufts(y: float, n: int, k: Color, size: float) -> void:
	for i in n:
		var a := 360.0 * i / n
		var q := _flare(y, 0.7, 0.4, 0.07, 0.02) if y < 0.7 else sec(y, 0.02)
		var p := Vector3(sin(deg_to_rad(a)) * q[1], y, cos(deg_to_rad(a)) * q[2])
		f.c(k.darkened(0.08 * (i % 2))).at(p, Vector3(0, a, 0)).at(Vector3.ZERO, Vector3(120 + 14 * (i % 2), 0, 0)).lathe([Vector2(0, -0.03), Vector2(size * 0.55, 0), Vector2(size * 0.4, size * 0.7), Vector2(0, size * 1.7)], 5).pop().pop()


func _emblem(p: Vector3, r: float) -> void:
	f.at(p, Vector3(-6, 0, 0))
	f.c(trim).at(Vector3.ZERO, Vector3(90, 0, 0)).lathe([Vector2(0, -0.012), Vector2(r, -0.012), Vector2(r * 1.05, 0.004), Vector2(r * 0.86, 0.012), Vector2(0, 0.012)], 14).pop()
	f.at(Vector3(0, 0, 0.014)).c(glow, 0.45)
	emblem_shape(s("emblem", "star"), r * 0.72, 0.014)
	f.pop().pop()


## Small flat sign used on chests, shields, banners and books.
func emblem_shape(id: String, r: float, d: float) -> void:
	match id:
		"sun": f.plate(star(r, r * 0.55, 8), d)
		"moon": f.plate([Vector2(0.35, 0.95) * r, Vector2(-0.35, 0.85) * r, Vector2(-0.9, 0.2) * r, Vector2(-0.8, -0.45) * r, Vector2(-0.2, -0.95) * r, Vector2(0.45, -0.85) * r, Vector2(-0.1, -0.5) * r, Vector2(-0.3, 0.05) * r, Vector2(-0.1, 0.55) * r], d)
		"leaf": f.plate([Vector2(0, -r), Vector2(r * 0.55, -r * 0.3), Vector2(r * 0.55, r * 0.3), Vector2(0, r), Vector2(-r * 0.55, r * 0.3), Vector2(-r * 0.55, -r * 0.3)], d)
		"drop": f.plate([Vector2(0, r), Vector2(-r * 0.5, 0), Vector2(-r * 0.6, -r * 0.45), Vector2(-r * 0.3, -r * 0.9), Vector2(r * 0.3, -r * 0.9), Vector2(r * 0.6, -r * 0.45), Vector2(r * 0.5, 0)], d)
		"bolt": f.plate([Vector2(0.15, 1.0) * r, Vector2(-0.5, 0.0) * r, Vector2(-0.05, 0.0) * r, Vector2(-0.25, -1.0) * r, Vector2(0.55, 0.2) * r, Vector2(0.08, 0.2) * r], d)
		"gear": f.plate(gear(r, 8), d)
		"cross": f.plate([Vector2(-0.3, 1) * r, Vector2(-0.3, 0.3) * r, Vector2(-1, 0.3) * r, Vector2(-1, -0.3) * r, Vector2(-0.3, -0.3) * r, Vector2(-0.3, -1) * r, Vector2(0.3, -1) * r, Vector2(0.3, -0.3) * r, Vector2(1, -0.3) * r, Vector2(1, 0.3) * r, Vector2(0.3, 0.3) * r, Vector2(0.3, 1) * r], d)
		"gem": f.plate([Vector2(0, -r), Vector2(r * 0.8, 0.15 * r), Vector2(r * 0.45, r * 0.75), Vector2(-r * 0.45, r * 0.75), Vector2(-r * 0.8, 0.15 * r)], d)
		"flame": f.plate([Vector2(0.05, 1) * r, Vector2(-0.35, 0.35) * r, Vector2(-0.65, 0.4) * r, Vector2(-0.7, -0.4) * r, Vector2(-0.25, -0.95) * r, Vector2(0.3, -0.95) * r, Vector2(0.7, -0.4) * r, Vector2(0.45, 0.3) * r], d)
		"eye": f.plate([Vector2(-r, 0), Vector2(-r * 0.4, -r * 0.5), Vector2(r * 0.4, -r * 0.5), Vector2(r, 0), Vector2(r * 0.4, r * 0.5), Vector2(-r * 0.4, r * 0.5)], d)
		"paw":
			f.ball(Vector3(0, -r * 0.3, 0), Vector3(r * 0.5, r * 0.42, d), 8, 5)
			for i in 4: f.ball(Vector3((i - 1.5) * r * 0.45, r * (0.4 if i in [1, 2] else 0.18), 0), Vector3(r * 0.2, r * 0.25, d), 6, 4)
		_: f.plate(star(r, r * 0.45), d)


static func star(r: float, q: float, n: int = 5) -> Array:
	var out: Array = []
	for i in n * 2:
		var a := PI * 0.5 + PI * i / n
		out.append(Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else q))
	return out


static func gear(r: float, teeth: int) -> Array:
	var out: Array = []
	for i in teeth * 4:
		var a := TAU * i / (teeth * 4.0)
		out.append(Vector2(cos(a), sin(a)) * r * (1.0 if i % 4 < 2 else 0.76))
	return out


## Second and third evolution: light that belongs to the character, around the feet and behind the shoulders.
func _aura() -> void:
	var n := 3 if e == 2 else 6
	match s("aura", "motes"):
		"runes":
			f.on(P.SPIN_Y, Vector3(0, 0.9, 0))
			for i in n:
				var a := 360.0 * i / n
				f.at(Vector3(sin(deg_to_rad(a)) * 0.62, 0.95, cos(deg_to_rad(a)) * 0.62), Vector3(0, a, 0)).c(glow, 0.75).plate([Vector2(0, 0.085), Vector2(-0.05, 0), Vector2(0, -0.085), Vector2(0.05, 0)], 0.02).pop()
		"shards":
			for i in n: f.on(P.FLOAT, Vector3(i * 1.1, 0, 0)).c(glow, 0.45).crystal(Vector3(sin(i * 2.4) * 0.52, 0.78 + 0.16 * (i % 3), cos(i * 2.4) * 0.4 - 0.12), 0.17, 0.045, Vector3(0, 0, 14 * sin(i)))
		"leaves":
			f.on(P.SPIN_Y, Vector3(0, 0.8, 0)).c(glow, 0.2)
			for i in n + 2:
				var a := 360.0 * i / (n + 2)
				f.at(Vector3(sin(deg_to_rad(a)) * 0.58, 0.65 + 0.16 * (i % 3), cos(deg_to_rad(a)) * 0.58), Vector3(30, a, 70)).leaf(0.15, 0.08, 0.3, 3).pop()
		"gears":
			# an open wheel, so the back of the fighter stays visible: rim, teeth, spokes and a glowing hub
			var r := 0.27 + 0.04 * e
			f.on(P.SPIN_Z, Vector3(0, 1.1, -0.42)).at(Vector3(0, 1.1, -0.42), Vector3(90, 0, 0)).c(trim, 0.15).ring(Vector3.ZERO, r, 0.026, 24, 5)
			for i in 12:
				var a := TAU * i / 12.0
				f.at(Vector3(sin(a) * r, 0, cos(a) * r), Vector3(0, rad_to_deg(a), 0)).box(Vector3(0, 0, 0.045), Vector3(0.06, 0.036, 0.06)).pop()
			for i in 5:
				var a := TAU * i / 5.0
				f.rod(Vector3(sin(a) * 0.05, 0, cos(a) * 0.05), Vector3(sin(a) * r, 0, cos(a) * r), 0.016, 0.012, 5)
			f.ring(Vector3.ZERO, 0.07, 0.018, 14, 5).c(glow, 0.8).ball(Vector3.ZERO, Vector3(0.045, 0.03, 0.045), 9, 5).pop()
		_:
			for i in n: f.on(P.FLOAT, Vector3(i * 1.3, 0, 0)).c(glow, 0.9).ball(Vector3(sin(i * 2.4) * 0.5, 0.7 + 0.17 * (i % 4), cos(i * 2.4) * 0.4 - 0.1), 0.028 + 0.006 * (i % 2), 6, 4)
	if e >= 3:
		f.on(P.SPIN_Z, Vector3(0, 1.45, -0.36)).at(Vector3(0, 1.45, -0.36), Vector3(90, 0, 0))
		f.c(glow, 0.5).ring(Vector3.ZERO, 0.47, 0.016, 26, 4)
		for i in 8:
			var a := TAU * i / 8.0
			f.at(Vector3(sin(a) * 0.52, 0, cos(a) * 0.52), Vector3(90, 0, 0)).at(Vector3.ZERO, Vector3(0, 0, -rad_to_deg(a))).plate([Vector2(-0.028, 0), Vector2(0.028, 0), Vector2(0, 0.09 if i % 2 == 0 else 0.05)], 0.014).pop().pop()
		f.pop()
