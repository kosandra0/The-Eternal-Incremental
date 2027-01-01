class_name FigureArms
extends RefCounted
## Arms with hands, the poses, and everything a fighter can hold. Weapons have their grip at the origin and point up +Y.

const P := Forge.P
const SY := 1.0
## Where and how each weapon is held. Anything not listed is a one-handed weapon.
const POSES := {"bow": "bow", "longbow": "bow", "shortbow": "bow", "harp_bow": "bow", "crossbow": "gun", "cannon": "gun", "repeater": "gun", "sling": "raise", "blunderbuss": "gun",
	"staff": "staff", "crystal_staff": "staff", "orb_staff": "staff", "crook": "staff", "lantern_staff": "staff", "sun_staff": "staff", "moon_staff": "staff", "bell_staff": "staff",
	"branch_staff": "staff", "gear_staff": "staff", "snake_staff": "staff", "spear": "staff", "trident": "staff", "halberd": "staff", "glaive": "staff", "scythe": "staff", "banner": "staff",
	"broom": "staff", "paintbrush": "staff", "oar": "staff", "rake": "staff", "parasol": "staff", "lute": "play", "drum": "play", "harp": "play", "horn": "raise", "flute": "raise",
	"book": "book", "scroll": "book", "orb": "cast", "flame": "cast", "cards": "cast", "loom": "cast", "vials": "cast", "fists": "guard", "claws": "guard", "gauntlets": "guard"}


## Shoulder to hand in one smooth sleeve, a wrist cuff and a hand with fingers and thumb.
static func arm(g: Figure, side: int, part: int, hand: Vector3, pivot: Variant = null, fist: bool = true, aim: Vector3 = Vector3.UP) -> void:
	var f := g.f
	var t := g.limb
	var sh := Vector3((g.sh - 0.012) * side, SY, 0)
	f.on(part, pivot if pivot is Vector3 else sh)
	var elbow := sh.lerp(hand, 0.52) + Vector3(0.045 * side, -0.075, -0.05) * (1.0 if sh.distance_to(hand) < 0.52 else 0.4)
	var dir := (hand - elbow).normalized()
	var wrist := hand - dir * 0.055
	var kind := g.s("sleeve", "fitted")
	var k := Color(g.s("sleeve_col")) if g.o.has("sleeve_col") else g.main.lightened(0.07)
	var glove := Color(g.s("glove_col")) if g.o.has("glove_col") else g.leather
	var bare: bool = g.s("gloves", "bare") == "bare"
	var hand_c := g.skin if bare else glove
	match kind:
		"bare":
			f.c(g.skin).sweep([sh, sh.lerp(elbow, 0.5), elbow, elbow.lerp(wrist, 0.4), wrist], [0.07 * t, 0.072 * t, 0.055 * t, 0.058 * t, 0.042 * t], 9, 1.0, 2)
		"rolled":
			f.c(g.skin).sweep([elbow, elbow.lerp(wrist, 0.4), wrist], [0.052 * t, 0.055 * t, 0.042 * t], 9, 1.0, 2)
			f.c(k).sweep([sh, sh.lerp(elbow, 0.5), elbow], [0.082 * t, 0.084 * t, 0.075 * t], 10, 1.0, 2)
			f.c(k.lightened(0.14)).sweep([sh.lerp(elbow, 0.86), sh.lerp(elbow, 1.04)], [0.086 * t, 0.082 * t], 9)
		"puff":
			f.c(k).sweep([sh, sh.lerp(elbow, 0.45), elbow], [0.085 * t, 0.122 * t, 0.07 * t], 11, 1.0, 3)
			f.c(g.trim).sweep([sh.lerp(elbow, 0.92), sh.lerp(elbow, 1.02)], [0.078 * t, 0.078 * t], 9)
			f.c(k.darkened(0.08)).sweep([elbow, wrist], [0.058 * t, 0.05 * t], 9)
		"bell":
			f.c(k).sweep([sh, sh.lerp(elbow, 0.5), elbow, wrist - dir * 0.045], [0.08 * t, 0.076 * t, 0.08 * t, 0.1 * t], 11, 1.0, 2)
			f.c(g.trim).sweep([wrist - dir * 0.075, wrist - dir * 0.042], [0.098 * t, 0.107 * t], 11)
			f.c(k.darkened(0.5)).ball(wrist - dir * 0.04, 0.085 * t, 9, 5)
			f.c(g.skin).sweep([wrist - dir * 0.06, wrist + dir * 0.03], [0.044 * t, 0.042 * t], 8)
		"armour":
			f.c(k.darkened(0.12)).sweep([sh, elbow, wrist], [0.074 * t, 0.064 * t, 0.05 * t], 9, 1.0, 2)
			f.c(g.metal).sweep([sh.lerp(elbow, 0.3), sh.lerp(elbow, 0.82)], [0.082 * t, 0.092 * t, 0.075 * t], 10)
			f.sweep([elbow.lerp(wrist, 0.18), elbow.lerp(wrist, 0.5), wrist], [0.07 * t, 0.082 * t, 0.062 * t], 10)
			f.c(g.trim).ball(elbow + Vector3(0.02 * side, 0, -0.014), Vector3(0.062, 0.058, 0.062) * t, 8, 5)
		"wraps":
			f.c(g.skin).sweep([sh, sh.lerp(elbow, 0.5), elbow, wrist], [0.07 * t, 0.072 * t, 0.055 * t, 0.044 * t], 9, 1.0, 2)
			for i in 4: f.c(g.trim.lightened(0.2 + 0.06 * (i % 2))).sweep([elbow.lerp(wrist, 0.18 + 0.2 * i), elbow.lerp(wrist, 0.36 + 0.2 * i)], [0.059 * t, 0.055 * t], 9)
		_:
			f.c(k).sweep([sh, sh.lerp(elbow, 0.5), elbow, wrist], [0.08 * t, 0.076 * t, 0.066 * t, 0.055 * t], 10, 1.0, 2)
			f.c(g.trim).sweep([wrist - dir * 0.03, wrist + dir * 0.006], [0.062 * t, 0.063 * t], 9)
	if not bare and kind != "bell":
		f.c(glove).sweep([wrist - dir * 0.09, wrist - dir * 0.04, wrist + dir * 0.012], [0.074 * t, 0.066 * t, 0.05 * t], 9)
	# hand
	f.c(hand_c)
	var q := minf(1.25, 0.6 + 0.4 * t)
	if g.s("hands") == "paws" or g.s("race") in FigureHead.FURRY: q *= 1.12
	f.at(hand, Vector3.ZERO, q)
	if fist:
		var x := aim.normalized()
		var b := Basis(Quaternion(Vector3.UP, x)) if x.dot(Vector3.UP) > -0.99 else Basis.IDENTITY
		f.push(Transform3D(b, Vector3.ZERO))
		f.ball(Vector3(0.0, 0, -0.012), Vector3(0.055, 0.052, 0.05), 9, 6)
		for i in 4 if Forge.quality >= 1.0 else 0: f.ball(Vector3(-0.006 * side, 0.038 - 0.025 * i, 0.038), Vector3(0.038, 0.0145, 0.026), 7, 4)
		if Forge.quality < 1.0: f.ball(Vector3(0, 0, 0.032), Vector3(0.04, 0.05, 0.028), 6, 4)
		f.sweep([Vector3(-0.045 * side, 0.0, 0.0), Vector3(-0.045 * side, 0.03, 0.035), Vector3(-0.01 * side, 0.052, 0.05)], [0.018, 0.018, 0.013], 5, 1.0, 2)
		f.pop()
	else:
		# open hand, palm up
		f.ball(Vector3.ZERO, Vector3(0.05, 0.026, 0.052), 9, 5)
		for i in 4: f.sweep([Vector3(-0.033 + 0.022 * i, 0.0, 0.035), Vector3(-0.036 + 0.024 * i, 0.008, 0.07), Vector3(-0.038 + 0.025 * i, 0.028, 0.092)], [0.0125, 0.0125, 0.009], 5)
		f.sweep([Vector3(-0.04 * side, 0.0, 0.0), Vector3(-0.07 * side, 0.012, 0.03), Vector3(-0.075 * side, 0.03, 0.05)], [0.015, 0.014, 0.01], 5)
	f.pop()


static func pose(g: Figure) -> void:
	var f := g.f
	var we := g.s("weapon", "sword")
	var off := g.s("off", "none")
	var x := g.sh
	match POSES.get(we, "one"):
		"one":
			var h := Vector3(x + 0.17, 0.66, 0.17)
			arm(g, 1, P.SWING, h, null, true, Vector3(-0.16, 0.8, 0.62))
			f.at(h, Vector3(36, 0, -12))
			weapon(g, we)
			f.pop()
			_off(g, off, we)
		"staff":
			var h := Vector3(x + 0.18, 0.78, 0.2)
			arm(g, 1, P.SWING, h)
			f.at(h, Vector3(3, 0, -3))
			weapon(g, we)
			f.pop()
			_off(g, off, we)
		"bow":
			var piv := Vector3(0, SY, 0)
			var h := Vector3(-0.17, 0.93, 0.44)
			arm(g, -1, P.AIM, h, piv)
			f.at(h, Vector3(0, 0, 10))
			weapon(g, we)
			f.pop()
			arm(g, 1, P.AIM, Vector3(0.07, 0.95, 0.2), piv)
		"gun":
			var piv := Vector3(0, SY, 0)
			arm(g, -1, P.AIM, Vector3(-0.06, 0.8, 0.44), piv, true, Vector3.RIGHT)
			arm(g, 1, P.AIM, Vector3(0.16, 0.78, 0.24), piv)
			f.at(Vector3(0.08, 0.84, 0.3), Vector3(0, -5, 0))
			weapon(g, we)
			f.pop()
		"book":
			var h := Vector3(-0.2, 0.8, 0.36)
			arm(g, -1, P.AIM, h, null, false)
			f.on(P.AIM, Vector3(-x, SY, 0)).at(h + Vector3(0.0, 0.055, 0.03), Vector3(-34, 6, 0))
			weapon(g, we)
			f.pop()
			var r := Vector3(x + 0.12, 0.92, 0.28)
			arm(g, 1, P.SWING, r)
			f.at(r, Vector3(14, 0, -18))
			weapon(g, off if off in ["quill", "wand", "dagger", "paintbrush"] else "quill")
			f.pop()
		"cast":
			var r := Vector3(x + 0.12, 0.86, 0.32)
			arm(g, 1, P.SWING, r, null, false)
			var l := Vector3(-x - 0.1, 0.8, 0.31)
			if off == "none" or we in ["loom", "cards", "vials"]:
				arm(g, -1, P.ARM_L, l, null, false)
				_cast(g, we, r, l)
			else:
				_cast(g, we, r, Vector3.INF)
				_off(g, off, we)
		"play": _play(g, we)
		"raise":
			var h := Vector3(0.1, 1.17, 0.36) if we in ["horn", "flute"] else Vector3(x + 0.12, 1.2, 0.16)
			arm(g, 1, P.SWING, h)
			f.at(h)
			weapon(g, we)
			f.pop()
			if we == "flute": arm(g, -1, P.ARM_L, Vector3(0.22, 1.15, 0.36))
			else: _off(g, off, we)
		"guard":
			for q: int in [-1, 1]:
				var h := Vector3((x + 0.02) * q, 0.9 if q > 0 else 0.82, 0.32)
				arm(g, q, P.SWING if q > 0 else P.ARM_L, h, null, true, Vector3(-0.5 * q, 0.8, 0.0))
				f.at(h, Vector3(18, -10 * q, -8 * q))
				weapon(g, we)
				f.pop()


## The other hand.
static func _off(g: Figure, off: String, we: String) -> void:
	var f := g.f
	var x := g.sh
	match off:
		"none", "":
			arm(g, -1, P.ARM_L, Vector3(-x - 0.14, 0.62, 0.1))
		"hip":
			arm(g, -1, P.ARM_L, Vector3(-x - 0.01, 0.74, 0.1), null, true, Vector3.RIGHT)
		"wave":
			arm(g, -1, P.ARM_L, Vector3(-x - 0.22, 1.05, 0.2), null, false)
		"round", "kite", "tower", "buckler", "leaf_shield", "gear_shield", "crystal_shield", "shell_shield", "sun_shield", "moon_shield", "bark_shield", "hex_shield", "door":
			var h := Vector3(-x - 0.1, 0.7, 0.26)
			arm(g, -1, P.ARM_L, h)
			f.at(h + Vector3(0.0, 0.03, 0.09), Vector3(0, -16, 0))
			shield(g, off)
			f.pop()
		"torch", "lantern", "bell", "censer", "vial", "book_closed", "skull", "seedling", "hourglass", "mirror", "bomb", "map", "cup", "wand_off", "orb_off", "flag":
			var h := Vector3(-x - 0.12, 0.82, 0.28)
			arm(g, -1, P.ARM_L, h)
			f.at(h)
			_held(g, off)
			f.pop()
		_:
			# a second weapon
			var h := Vector3(-x - 0.16, 0.64, 0.16)
			arm(g, -1, P.ARM_L, h, null, true, Vector3(0.16, 0.8, 0.62))
			f.at(h, Vector3(38, 0, 13))
			weapon(g, we if off == "same" else off)
			f.pop()


static func _held(g: Figure, id: String) -> void:
	var f := g.f
	match id:
		"torch": f.c(g.leather).rod(Vector3(0, -0.16, 0), Vector3(0, 0.2, 0), 0.02, 0.032).c(g.metal).ring(Vector3(0, 0.19, 0), 0.036, 0.012, 8, 4).c(g.glow, 0.95).lathe([Vector2(0, 0.18), Vector2(0.062, 0.25), Vector2(0.04, 0.34), Vector2(0, 0.44)], 8)
		"lantern":
			f.on(P.TAIL, Vector3.ZERO).c(g.metal).rod(Vector3(0, 0, 0), Vector3(0, -0.08, 0), 0.007)
			f.at(Vector3(0, -0.2, 0)).c(g.metal).lathe([Vector2(0, 0.12), Vector2(0.03, 0.115), Vector2(0.078, 0.07), Vector2(0.078, 0.055)], 8, false).lathe([Vector2(0, -0.09), Vector2(0.074, -0.09), Vector2(0.074, -0.065), Vector2(0, -0.065)], 8, false).c(g.glow, 1.0).lathe([Vector2(0.055, -0.066), Vector2(0.062, 0.0), Vector2(0.052, 0.062)], 8)
			for i in 4: f.c(g.metal).rod(Vector3(sin(i * 1.571) * 0.068, -0.07, cos(i * 1.571) * 0.068), Vector3(sin(i * 1.571) * 0.068, 0.06, cos(i * 1.571) * 0.068), 0.007, 0.007, 4)
			f.pop()
		"bell": f.c(g.leather).rod(Vector3(0, -0.05, 0), Vector3(0, 0.07, 0), 0.018).c(g.trim).at(Vector3(0, 0.08, 0)).lathe([Vector2(0.09, -0.02), Vector2(0.08, 0.02), Vector2(0.055, 0.09), Vector2(0.03, 0.125), Vector2(0, 0.13)].map(func(v: Vector2) -> Vector2: return Vector2(v.x, v.y)), 12).pop()
		"censer":
			f.on(P.TAIL, Vector3.ZERO).c(g.metal).rod(Vector3.ZERO, Vector3(0, -0.22, 0), 0.006).at(Vector3(0, -0.29, 0)).c(g.trim).ball(Vector3.ZERO, Vector3(0.075, 0.062, 0.075), 10, 6).c(g.glow, 0.7).ball(Vector3(0, 0.045, 0), Vector3(0.045, 0.034, 0.045), 7, 4).pop()
		"vial": vial(f, Vector3(0, 0.1, 0.02), 0.085, g.glow)
		"book_closed": f.at(Vector3(0, 0.09, 0.03), Vector3(-10, 25, 0)).c("#f6ead0").box(Vector3.ZERO, Vector3(0.18, 0.25, 0.05)).c(g.second).box(Vector3(0, 0, 0.032), Vector3(0.2, 0.27, 0.014)).box(Vector3(0, 0, -0.032), Vector3(0.2, 0.27, 0.014)).box(Vector3(-0.096, 0, 0), Vector3(0.014, 0.27, 0.07)).at(Vector3(0, 0, 0.044)).c(g.trim); g.emblem_shape(g.s("emblem", "star"), 0.055, 0.012); f.pop().pop()
		"skull": f.at(Vector3(0, 0.1, 0.02)).c("#efe6d2").ball(Vector3(0, 0.02, 0), Vector3(0.08, 0.078, 0.085), 9, 6).box(Vector3(0, -0.055, 0.03), Vector3(0.085, 0.05, 0.075)).c(g.glow, 0.8).ball(Vector3(-0.032, 0.012, 0.072), 0.02, 6, 4).ball(Vector3(0.032, 0.012, 0.072), 0.02, 6, 4).pop()
		"seedling":
			f.at(Vector3(0, 0.05, 0.02)).c("#b0704a").lathe([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.08, 0.1), Vector2(0.088, 0.1), Vector2(0.088, 0.125), Vector2(0.07, 0.125), Vector2(0, 0.11)], 10).c("#6f9a50").rod(Vector3(0, 0.1, 0), Vector3(0, 0.22, 0), 0.01)
			for a: float in [-52.0, 48.0, -8.0]: f.c(Color("#86b85c").lightened(0.1 if a < 0 else 0.0)).at(Vector3(0, 0.2, 0), Vector3(0, 0, a)).leaf(0.17, 0.095, 0.2, 4).pop()
			f.c(g.glow, 0.5).ball(Vector3(0, 0.3, 0.02), 0.028, 6, 4).pop()
		"hourglass": f.at(Vector3(0, 0.11, 0.02)).c(g.trim).lathe([Vector2(0, -0.12), Vector2(0.07, -0.12), Vector2(0.07, -0.1), Vector2(0, -0.1)], 10, false).lathe([Vector2(0, 0.1), Vector2(0.07, 0.1), Vector2(0.07, 0.12), Vector2(0, 0.12)], 10, false).c(g.glow, 0.45).lathe([Vector2(0.056, -0.1), Vector2(0.05, -0.05), Vector2(0.012, 0.0), Vector2(0.05, 0.05), Vector2(0.056, 0.1)], 10).pop()
		"mirror": f.c(g.trim).rod(Vector3(0, -0.06, 0), Vector3(0, 0.08, 0), 0.017).at(Vector3(0, 0.19, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.105, 0.02, 16, 5).c(g.glow, 0.5).lathe([Vector2(0.1, -0.005), Vector2(0.1, 0.008), Vector2(0, 0.014)], 14).pop()
		"bomb": f.c("#3c3a42").ball(Vector3(0, 0.12, 0.02), 0.1, 11, 7).c(g.metal).rod(Vector3(0, 0.2, 0.02), Vector3(0, 0.24, 0.02), 0.034, 0.03, 8).c("#d8c49a").sweep([Vector3(0, 0.24, 0.02), Vector3(0.02, 0.29, 0.02), Vector3(0.06, 0.3, 0.02)], [0.009, 0.009], 4).c(g.glow, 1.0).ball(Vector3(0.068, 0.302, 0.02), 0.028, 6, 4)
		"map": f.at(Vector3(0.04, 0.03, 0.04), Vector3(-20, 0, 0)).c("#f1e2bd").surface([PackedVector3Array([Vector3(-0.15, -0.08, 0.02), Vector3(-0.05, -0.08, 0), Vector3(0.05, -0.08, 0.02), Vector3(0.15, -0.08, 0)]), PackedVector3Array([Vector3(-0.15, 0.13, 0.02), Vector3(-0.05, 0.13, 0), Vector3(0.05, 0.13, 0.02), Vector3(0.15, 0.13, 0)])], false, true).c(g.glow).sweep([Vector3(-0.1, -0.03, 0.02), Vector3(0.0, 0.05, 0.018), Vector3(0.1, 0.07, 0.02)], [0.007, 0.007], 4).pop()
		"cup": f.at(Vector3(0, 0.04, 0.03)).c(g.trim).lathe([Vector2(0, -0.03), Vector2(0.045, -0.03), Vector2(0.014, 0.01), Vector2(0.016, 0.05), Vector2(0.066, 0.09), Vector2(0.072, 0.17), Vector2(0.056, 0.17), Vector2(0.05, 0.1)], 12).c(g.glow, 0.7).lathe([Vector2(0.06, 0.148), Vector2(0, 0.156)], 10).pop()
		"wand_off": weapon(g, "wand")
		"orb_off": f.c(g.glow, 0.65).ball(Vector3(0, 0.15, 0.02), 0.085, 12, 8).c(g.trim).ring(Vector3(0, 0.15, 0.02), 0.11, 0.009, 18, 4)
		"flag": f.c(g.leather).rod(Vector3(0, -0.12, 0), Vector3(0, 0.5, 0), 0.014).c(g.trim).ball(Vector3(0, 0.51, 0), 0.026, 6, 4).c(g.second).surface([PackedVector3Array([Vector3(0, 0.26, 0), Vector3(-0.12, 0.28, 0.03), Vector3(-0.26, 0.27, -0.01)]), PackedVector3Array([Vector3(0, 0.48, 0), Vector3(-0.12, 0.49, 0.03), Vector3(-0.26, 0.47, -0.01)])], false, true)


static func vial(f: Forge, p: Vector3, r: float, k: Color) -> void:
	f.c(k, 0.5).ball(p, r, 11, 7).c(k.lightened(0.45), 0.6).ball(p + Vector3(-r * 0.35, r * 0.35, r * 0.72), r * 0.2, 6, 4)
	f.c("#e4eeea").sweep([p + Vector3(0, r * 0.85, 0), p + Vector3(0, r * 1.55, 0)], [r * 0.34, r * 0.34], 8).c("#e4eeea").ring(p + Vector3(0, r * 1.55, 0), r * 0.36, r * 0.1, 9, 4)
	f.c("#a4713f").rod(p + Vector3(0, r * 1.5, 0), p + Vector3(0, r * 1.95, 0), r * 0.3, r * 0.36, 7)


static func _cast(g: Figure, we: String, r: Vector3, l: Vector3) -> void:
	var f := g.f
	match we:
		"orb":
			f.on(P.FLOAT, Vector3(0.2, 0, 0)).c(g.glow, 0.6).ball(r + Vector3(0, 0.17, 0.04), 0.1 + 0.012 * g.e, 13, 9).c(g.glow.lightened(0.5), 0.8).ball(r + Vector3(-0.03, 0.2, 0.12), 0.026, 6, 4)
			f.c(g.trim, 0.1).at(r + Vector3(0, 0.17, 0.04), Vector3(24, 0, 18)).ring(Vector3.ZERO, 0.145 + 0.012 * g.e, 0.01, 20, 4).pop()
		"flame":
			for h: Vector3 in [r] if l == Vector3.INF else [r, l]:
				f.on(P.FLOAT, Vector3(h.x, 0, 0))
				for i in 4: f.c(g.glow.lerp(Color("#fff3c0"), 0.22 * i), 0.85).sweep([h + Vector3(0, 0.05, 0.03), h + Vector3(0.05 * sin(i * 1.7), 0.14 - 0.012 * i, 0.03 + 0.045 * cos(i * 1.7)), h + Vector3(0.03 * sin(i * 1.7 + 1.0), 0.3 - 0.05 * i, 0.03)], [0.03, 0.07 - 0.011 * i, 0.004], 7, 1.0, 2)
		"cards":
			f.on(P.FLOAT, Vector3(0.4, 0, 0))
			for i in 5 + g.e:
				var a := -56.0 + 112.0 * i / (4.0 + g.e)
				f.at(Vector3(sin(deg_to_rad(a)) * 0.38, 0.94 + 0.1 * cos(deg_to_rad(a)), 0.3 + 0.18 * cos(deg_to_rad(a))), Vector3(-8, a * 0.6, -a * 0.35)).c("#fbf1dc").box(Vector3.ZERO, Vector3(0.1, 0.155, 0.01)).at(Vector3(0, 0, 0.007)).c([g.glow, g.trim, g.second][i % 3], 0.25); g.emblem_shape(["star", "moon", "sun", "gem", "leaf", "flame", "eye"][i % 7], 0.034, 0.006); f.pop().pop()
		"loom":
			f.on(P.FLOAT, Vector3(0.4, 0, 0)).c(g.glow, 0.65).at(Vector3(0, 0.98, 0.44), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.2 + 0.015 * g.e, 0.013, 22, 5).pop().at(Vector3(0, 0.98, 0.44)).plate(Figure.star(0.13, 0.05, 6), 0.022).pop()
			for i in 6: f.rod(Vector3(sin(i * 1.047) * 0.2, 0.98 + cos(i * 1.047) * 0.2, 0.44), Vector3(sin((i + 2) * 1.047) * 0.2, 0.98 + cos((i + 2) * 1.047) * 0.2, 0.44), 0.005, 0.005, 4)
			f.on(P.ARM_L, Vector3(-g.sh, SY, 0)).c(g.glow, 0.5).sweep([l + Vector3(0, 0.03, 0.04), Vector3(-0.17, 0.92, 0.42)], [0.006, 0.006], 4).on(P.SWING, Vector3(g.sh, SY, 0)).sweep([r + Vector3(0, 0.03, 0.04), Vector3(0.17, 0.95, 0.42)], [0.006, 0.006], 4)
		"vials":
			f.on(P.SWING, Vector3(g.sh, SY, 0))
			vial(f, r + Vector3(0, 0.12, 0.03), 0.082 + 0.008 * g.e, g.glow)
			f.on(P.ARM_L, Vector3(-g.sh, SY, 0))
			vial(f, l + Vector3(0, 0.115, 0.03), 0.076, g.trim.lerp(Color("#e87fa8"), 0.65))


static func _play(g: Figure, we: String) -> void:
	var f := g.f
	var w := Color(g.s("wood", "#b9783f"))
	match we:
		"lute":
			arm(g, 1, P.SWING, Vector3(0.17, 0.78, 0.33), null, true, Vector3.RIGHT)
			arm(g, -1, P.ARM_L, Vector3(-0.41, 1.02, 0.25), null, true, Vector3(-0.8, 0.6, 0))
			f.on(P.BODY).at(Vector3(0.13, 0.76, 0.25), Vector3(-6, -8, 61))
			f.c(w).at(Vector3(0, 0, 0.0)).loft([[-0.2, 0.02, 0.02], [-0.17, 0.12, 0.062], [-0.06, 0.18, 0.09], [0.06, 0.155, 0.08], [0.18, 0.08, 0.05], [0.26, 0.035, 0.03]], 16).pop()
			f.c(w.lightened(0.28)).at(Vector3(0, 0, 0.062)).plate([Vector2(-0.1, -0.16), Vector2(0.1, -0.16), Vector2(0.158, -0.06), Vector2(0.135, 0.06), Vector2(0.06, 0.19), Vector2(-0.06, 0.19), Vector2(-0.135, 0.06), Vector2(-0.158, -0.06)], 0.05).pop()
			f.c(g.dark).at(Vector3(0, 0.02, 0.09), Vector3(90, 0, 0)).lathe([Vector2(0.045, -0.005), Vector2(0.045, 0.004), Vector2(0, 0.004)], 12, false).c(g.trim).ring(Vector3(0, 0.003, 0), 0.05, 0.008, 14, 4).pop()
			f.c(w.darkened(0.35)).box(Vector3(0, 0.45, 0.055), Vector3(0.052, 0.46, 0.036)).box(Vector3(0, -0.12, 0.092), Vector3(0.11, 0.022, 0.014)).at(Vector3(0, 0.71, 0.03), Vector3(-28, 0, 0)).box(Vector3.ZERO, Vector3(0.075, 0.13, 0.026)).pop()
			for i in 4: f.c("#fbf3df").rod(Vector3(-0.018 + 0.012 * i, -0.12, 0.102), Vector3(-0.018 + 0.012 * i, 0.68, 0.078), 0.0028, 0.0028, 3).c(g.trim).ball(Vector3(0.046 if i % 2 == 0 else -0.046, 0.7 + 0.03 * (i / 2), 0.02), 0.012, 5, 3)
			f.pop()
		"drum":
			arm(g, 1, P.SWING, Vector3(g.sh + 0.04, 0.88, 0.34))
			arm(g, -1, P.ARM_L, Vector3(-g.sh - 0.04, 0.88, 0.34))
			for q: int in [-1, 1]: f.on(P.SWING if q > 0 else P.ARM_L, Vector3(g.sh * q, SY, 0)).c("#e8d6b0").rod(Vector3((g.sh + 0.04) * q, 0.88, 0.34), Vector3(0.08 * q, 0.84, 0.53), 0.013, 0.013, 6).ball(Vector3(0.08 * q, 0.84, 0.53), 0.026, 6, 4)
			f.on(P.BODY).at(Vector3(0, 0.62, 0.36), Vector3(14, 0, 0)).c(g.second).loft([[-0.12, 0.19, 0.17], [0.0, 0.21, 0.19], [0.12, 0.19, 0.17]], 16)
			for y: float in [-0.12, 0.12]: f.c(g.trim).at(Vector3(0, y, 0), Vector3.ZERO, Vector3(1, 1, 0.9)).ring(Vector3.ZERO, 0.195, 0.016, 18, 5).pop()
			f.c("#f7ecd2").loft([[0.12, 0.185, 0.166], [0.135, 0.0001, 0.0001]], 16).c(g.trim)
			for i in 10: f.rod(Vector3(sin(i * 0.628) * 0.2, -0.11, cos(i * 0.628) * 0.18), Vector3(sin((i + 0.5) * 0.628) * 0.2, 0.11, cos((i + 0.5) * 0.628) * 0.18), 0.006, 0.006, 4)
			f.pop()
		"harp":
			arm(g, 1, P.SWING, Vector3(0.24, 0.86, 0.32), null, false)
			arm(g, -1, P.ARM_L, Vector3(-0.3, 0.7, 0.3))
			f.on(P.BODY).at(Vector3(-0.12, 0.84, 0.36), Vector3(0, 12, 0)).c(g.trim)
			f.sweep([Vector3(-0.17, -0.2, 0), Vector3(-0.19, 0.1, 0), Vector3(-0.12, 0.36, 0), Vector3(0.0, 0.3, 0), Vector3(0.16, 0.38, 0), Vector3(0.2, 0.3, 0)], [0.026, 0.024, 0.024, 0.02], 7, 1.0, 3).sweep([Vector3(0.18, 0.33, 0), Vector3(0.05, 0.02, 0), Vector3(-0.17, -0.2, 0)], [0.018, 0.036, 0.03], 7, 1.0, 2)
			for i in 7: f.c(g.glow, 0.5).rod(Vector3(-0.13 + 0.042 * i, -0.13 + 0.052 * i, 0), Vector3(-0.13 + 0.042 * i, 0.31, 0), 0.0035, 0.0035, 3)
			f.pop()


# --- shields ------------------------------------------------------------------------------------------------------

static func shield(g: Figure, id: String) -> void:
	var f := g.f
	var r := 1.0 + 0.05 * g.e
	var face := Color(g.s("shield_col")) if g.o.has("shield_col") else g.second
	var out: Array = []
	match id:
		"kite": out = [[0, -0.44], [0.2, -0.16], [0.26, 0.12], [0.22, 0.29], [0, 0.35], [-0.22, 0.29], [-0.26, 0.12], [-0.2, -0.16]]
		"tower", "door": out = [[-0.24, -0.42], [0.24, -0.42], [0.26, 0.0], [0.24, 0.38], [0.1, 0.43], [-0.1, 0.43], [-0.24, 0.38], [-0.26, 0.0]]
		"leaf_shield", "bark_shield": out = [[0, -0.46], [0.18, -0.26], [0.28, 0.0], [0.24, 0.2], [0.1, 0.34], [0, 0.44], [-0.1, 0.34], [-0.24, 0.2], [-0.28, 0.0], [-0.18, -0.26]]
		"hex_shield": out = [[0, -0.36], [0.31, -0.18], [0.31, 0.18], [0, 0.36], [-0.31, 0.18], [-0.31, -0.18]]
		"crystal_shield": out = [[0.02, -0.46], [0.18, -0.2], [0.3, 0.06], [0.16, 0.24], [0.08, 0.42], [-0.08, 0.3], [-0.2, 0.36], [-0.29, 0.04], [-0.17, -0.22]]
		"moon_shield": out = [[0.1, 0.36], [-0.12, 0.34], [-0.3, 0.16], [-0.33, -0.08], [-0.2, -0.29], [0.04, -0.36], [0.24, -0.28], [0.34, -0.12], [0.2, -0.17], [0.05, -0.12], [0.0, 0.04], [0.04, 0.2]]
	if not out.is_empty():
		var o2 := out.map(func(v: Array) -> Vector2: return Vector2(v[0], v[1]) * r)
		var inn := o2.map(func(v: Vector2) -> Vector2: return v * 0.84)
		if id == "crystal_shield":
			f.c(g.glow, 0.35).plate(o2, 0.05).c(g.glow.lightened(0.3), 0.5).plate(inn.map(func(v: Vector2) -> Vector2: return v * 0.7), 0.09)
			return
		f.c(g.trim).plate(o2, 0.045).c(face).at(Vector3(0, 0, 0.016)).plate(inn, 0.05).pop()
		if id in ["tower", "door"]:
			f.c(face.darkened(0.14)).at(Vector3(0, 0, 0.038))
			for i in 3: f.box(Vector3(0, -0.24 + 0.24 * i, 0), Vector3(0.42, 0.035, 0.02) * r)
			f.pop()
		if id in ["leaf_shield", "bark_shield"]:
			f.c(face.lightened(0.2)).sweep([Vector3(0, -0.36, 0.045), Vector3(0, 0.34, 0.045)], [0.014, 0.007], 5)
			for i in 4:
				for q: int in [-1, 1]: f.sweep([Vector3(0, -0.2 + 0.13 * i, 0.045), Vector3(0.15 * q, -0.1 + 0.13 * i, 0.045)], [0.009, 0.004], 4)
		else: f.at(Vector3(0, 0.02, 0.062)).c(g.glow if id == "moon_shield" else g.trim, 0.25 if g.e >= 1 else 0.0); g.emblem_shape(g.s("emblem", "star"), 0.13 * r, 0.03); f.pop()
		return
	match id:
		"gear_shield":
			f.c(g.metal).plate(Figure.gear(0.34 * r, 12), 0.05).c(face).at(Vector3(0, 0, 0.02), Vector3(90, 0, 0)).lathe([Vector2(0.23, 0.0), Vector2(0.23, 0.025), Vector2(0.12, 0.045), Vector2(0, 0.05)], 16).pop().c(g.glow, 0.7).ball(Vector3(0, 0, 0.07), Vector3(0.06, 0.06, 0.03), 9, 5)
		"shell_shield":
			f.at(Vector3.ZERO, Vector3(90, 0, 0)).c(face).lathe([Vector2(0.3 * r, 0), Vector2(0.27 * r, 0.06), Vector2(0.15 * r, 0.13), Vector2(0, 0.15)], 14).c(g.trim).ring(Vector3.ZERO, 0.3 * r, 0.028, 18, 5).pop()
			for i in 7:
				var a := i * TAU / 6.0
				var p := Vector3(sin(a) * 0.17, cos(a) * 0.17, 0.095) * r if i < 6 else Vector3(0, 0, 0.142) * r
				f.c(face.lightened(0.16)).ball(p, Vector3(0.068, 0.068, 0.022) * r, 6, 4)
		"sun_shield":
			for i in 12: f.at(Vector3.ZERO, Vector3(0, 0, 30 * i)).c(g.trim, 0.15).plate([Vector2(-0.05, 0.24), Vector2(0.05, 0.24), Vector2(0, 0.4 if i % 2 == 0 else 0.33)], 0.03).pop()
			f.at(Vector3.ZERO, Vector3(90, 0, 0)).c(face).lathe([Vector2(0, -0.02), Vector2(0.27, -0.02), Vector2(0.27, 0.02), Vector2(0.14, 0.055), Vector2(0, 0.06)], 18).c(g.trim).ring(Vector3(0, 0.02, 0), 0.265, 0.022, 20, 5).c(g.glow, 0.55).ball(Vector3(0, 0.05, 0), Vector3(0.1, 0.04, 0.1), 12, 5).pop()
		_:
			var q := (0.2 if id == "buckler" else 0.31) * r
			f.at(Vector3.ZERO, Vector3(90, 0, 0)).c(face).lathe([Vector2(0, -0.02), Vector2(q, -0.02), Vector2(q, 0.015), Vector2(q * 0.6, 0.05), Vector2(0, 0.065)], 18).c(g.trim).ring(Vector3(0, 0.005, 0), q, 0.027, 20, 5).c(g.metal).ball(Vector3(0, 0.055, 0), Vector3(q * 0.27, 0.05, q * 0.27), 10, 5)
			f.c(g.trim)
			for i in 8 if id != "buckler" else 0: f.ball(Vector3(sin(i * 0.785) * q * 0.78, 0.036, cos(i * 0.785) * q * 0.78), 0.017, 5, 3)
			f.pop()


# --- weapons -------------------------------------------------------------------------------------------------------

static func _grip(g: Figure, low: float, high: float) -> void:
	g.f.c(g.leather.darkened(0.15)).rod(Vector3(0, low, 0), Vector3(0, high, 0), 0.02, 0.02, 7).c(g.trim).ball(Vector3(0, low - 0.012, 0), 0.032, 7, 5)


## Blade from an outline of [half width right, half width left, height], with a raised, brighter middle.
static func _blade(g: Figure, pts: Array, k: Color, lit: float = 0.0, thick: float = 0.034) -> void:
	var f := g.f
	var rows: Array = []
	for p: Array in pts:
		var cx := (float(p[0]) - float(p[1])) * 0.5
		rows.append([Vector3(p[0], p[2], 0), Vector3(cx, p[2], thick * 0.5), Vector3(-float(p[1]), p[2], 0), Vector3(cx, p[2], -thick * 0.5)])
	for i in rows.size() - 1:
		for j in 4:
			f.c(k.lightened(0.2) if j in [1, 3] else k, lit)
			var a: Vector3 = rows[i][j]
			var b: Vector3 = rows[i][(j + 1) % 4]
			var d: Vector3 = rows[i + 1][(j + 1) % 4]
			var h: Vector3 = rows[i + 1][j]
			if d.distance_squared_to(h) < 1e-8: f.tri(b, a, h)
			else: f.quad(b, a, h, d)


static func _pole(g: Figure, low: float, high: float, k: Variant = null, r: float = 0.021) -> void:
	g.f.c(k if k != null else g.leather).rod(Vector3(0, low, 0), Vector3(0, high, 0), r, r * 0.92, 8)
	g.f.c(g.trim).ring(Vector3(0, 0.12, 0), r * 1.15, 0.009, 9, 4).ring(Vector3(0, -0.12, 0), r * 1.15, 0.009, 9, 4)


static func weapon(g: Figure, id: String) -> void:
	var f := g.f
	var m := g.metal
	var lit := 0.12 * maxi(0, g.e - 1)
	var z := 1.0 + 0.07 * g.e
	var edge := m.lerp(g.glow, 0.18 * g.e)
	match id:
		"sword":
			_grip(g, -0.12, 0.05)
			f.c(g.trim).sweep([Vector3(-0.12, 0.085, 0), Vector3(0, 0.055, 0), Vector3(0.12, 0.085, 0)], [0.016, 0.026, 0.016], 7, 1.0, 2)
			_blade(g, [[0.045, 0.045, 0.07], [0.042, 0.042, 0.55 * z], [0.03, 0.03, 0.7 * z], [0.0001, 0.0001, 0.82 * z]], edge, lit)
		"broadsword":
			_grip(g, -0.14, 0.05)
			f.c(g.trim).box(Vector3(0, 0.07, 0), Vector3(0.3, 0.042, 0.06)).ball(Vector3(-0.15, 0.07, 0), 0.034, 7, 5).ball(Vector3(0.15, 0.07, 0), 0.034, 7, 5)
			_blade(g, [[0.072, 0.072, 0.09], [0.082, 0.082, 0.5 * z], [0.066, 0.066, 0.72 * z], [0.0001, 0.0001, 0.9 * z]], edge, lit, 0.05)
			f.c(g.glow, 0.5).ball(Vector3(0, 0.07, 0.034), 0.024, 7, 5)
		"greatsword":
			_grip(g, -0.24, 0.07)
			f.c(g.trim).sweep([Vector3(-0.18, 0.05, 0), Vector3(0, 0.1, 0), Vector3(0.18, 0.05, 0)], [0.012, 0.036, 0.012], 7, 1.0, 2)
			_blade(g, [[0.06, 0.06, 0.1], [0.1, 0.1, 0.2], [0.088, 0.088, 0.3], [0.098, 0.098, 0.85 * z], [0.0001, 0.0001, 1.1 * z]], edge, lit, 0.055)
		"sabre":
			_grip(g, -0.11, 0.05)
			f.c(g.trim).sweep([Vector3(0.03, -0.12, 0.0), Vector3(0.085, -0.04, 0), Vector3(0.06, 0.06, 0), Vector3(-0.05, 0.07, 0)], [0.011, 0.013, 0.016], 6, 1.0, 2)
			_blade(g, [[0.035, 0.03, 0.07], [0.02, 0.055, 0.3], [-0.01, 0.1, 0.52 * z], [-0.075, 0.13, 0.68 * z], [-0.17, 0.1701, 0.8 * z]], edge, lit)
		"katana":
			_grip(g, -0.2, 0.05)
			f.c(g.trim).at(Vector3(0, 0.06, 0)).lathe([Vector2(0, -0.01), Vector2(0.06, -0.01), Vector2(0.06, 0.01), Vector2(0, 0.01)], 12, false).pop()
			_blade(g, [[0.028, 0.025, 0.07], [0.018, 0.034, 0.45 * z], [-0.008, 0.056, 0.75 * z], [-0.06, 0.0601, 0.92 * z]], edge, lit, 0.026)
		"rapier":
			_grip(g, -0.12, 0.03)
			f.c(g.trim).at(Vector3(0, 0.035, 0)).lathe([Vector2(0.074, -0.025), Vector2(0.066, 0.005), Vector2(0.026, 0.028), Vector2(0, 0.03)], 12).pop().sweep([Vector3(0.055, 0.02, 0), Vector3(0.075, -0.06, 0), Vector3(0.01, -0.125, 0)], [0.008, 0.008], 5, 1.0, 2).box(Vector3(0, 0.055, 0), Vector3(0.18, 0.018, 0.018))
			_blade(g, [[0.018, 0.018, 0.05], [0.013, 0.013, 0.7 * z], [0.0001, 0.0001, 0.96 * z]], edge, lit, 0.026)
		"leafblade":
			_grip(g, -0.12, 0.05)
			f.c(g.trim).at(Vector3(0, 0.06, 0), Vector3(0, 0, 74)).leaf(0.15, 0.07, 0.1, 3).pop().at(Vector3(0, 0.06, 0), Vector3(0, 0, -74)).leaf(0.15, 0.07, 0.1, 3).pop()
			_blade(g, [[0.026, 0.026, 0.06], [0.05, 0.05, 0.2], [0.088, 0.088, 0.44 * z], [0.06, 0.06, 0.66 * z], [0.0001, 0.0001, 0.86 * z]], edge, lit, 0.03)
			for i in 3: f.c(edge.darkened(0.22)).sweep([Vector3(0, 0.22 + 0.13 * i, 0.017), Vector3(0.05, 0.3 + 0.13 * i, 0.01)], [0.005, 0.002], 4).sweep([Vector3(0, 0.22 + 0.13 * i, 0.017), Vector3(-0.05, 0.3 + 0.13 * i, 0.01)], [0.005, 0.002], 4)
		"thornsword":
			_grip(g, -0.12, 0.05)
			f.c(g.leather).sweep([Vector3(-0.13, 0.12, 0), Vector3(-0.06, 0.06, 0), Vector3(0.06, 0.06, 0), Vector3(0.13, 0.12, 0)], [0.008, 0.024, 0.024, 0.008], 6, 1.0, 2)
			_blade(g, [[0.045, 0.045, 0.07], [0.055, 0.045, 0.3], [0.04, 0.055, 0.55 * z], [0.03, 0.03, 0.74 * z], [0.0001, 0.0001, 0.9 * z]], edge, lit, 0.036)
			for i in 5 + g.e:
				var q := 1 if i % 2 == 0 else -1
				f.c(edge.darkened(0.12)).at(Vector3(0.045 * q, 0.17 + 0.1 * i, 0), Vector3(0, 0, -58 * q)).lathe([Vector2(0.024, 0), Vector2(0.012, 0.045), Vector2(0, 0.105)], 5).pop()
		"dagger", "kris", "crescent":
			_grip(g, -0.09, 0.035)
			f.c(g.trim).box(Vector3(0, 0.05, 0), Vector3(0.13, 0.024, 0.036))
			if id == "dagger": _blade(g, [[0.036, 0.036, 0.06], [0.044, 0.044, 0.22], [0.0001, 0.0001, 0.44 * z]], edge, lit)
			elif id == "kris": _blade(g, [[0.034, 0.03, 0.06], [0.052, 0.014, 0.14], [0.012, 0.052, 0.23], [0.045, 0.01, 0.32], [0.0, 0.03, 0.41], [0.012, -0.0119, 0.52 * z]], edge, lit)
			else: _blade(g, [[0.03, 0.03, 0.06], [0.07, 0.0, 0.18], [0.12, -0.045, 0.34 * z], [0.1, -0.055, 0.47 * z], [0.02, -0.0199, 0.6 * z]], edge, lit)
		"axe", "great_axe":
			var l := 0.56 if id == "axe" else 0.72
			_grip(g, -0.2, -0.08)
			f.c(g.leather).sweep([Vector3(0, -0.2, 0), Vector3(0.012, 0.15, 0), Vector3(0, l, 0)], [0.022, 0.022, 0.028], 7, 1.0, 2)
			for q: int in [1] if id == "axe" else [1, -1]:
				f.at(Vector3(0, l - 0.08, 0), Vector3(0, 0 if q > 0 else 180, 0), z)
				_blade2(g, [[0.0, 0.075], [0.09, 0.1], [0.2, 0.19], [0.235, 0.0], [0.2, -0.16], [0.09, -0.07], [0.0, -0.06]], edge, lit)
				f.pop()
			f.c(g.trim).lathe([Vector2(0, l - 0.16), Vector2(0.04, l - 0.15), Vector2(0.042, l), Vector2(0, l + 0.05)], 8)
			if id == "axe": f.c(m).at(Vector3(-0.03, l - 0.08, 0), Vector3(0, 0, 90)).lathe([Vector2(0.035, 0), Vector2(0, 0.11)], 6).pop()
		"hammer", "maul":
			var l := 0.52 if id == "hammer" else 0.7
			var h := 1.0 if id == "hammer" else 1.4
			_grip(g, -0.2, -0.07)
			f.c(g.leather).rod(Vector3(0, -0.2, 0), Vector3(0, l, 0), 0.023, 0.026, 7)
			f.at(Vector3(0, l, 0), Vector3(0, 0, 90), h * z).c(m).lathe([Vector2(0, -0.17), Vector2(0.074, -0.17), Vector2(0.085, -0.15), Vector2(0.085, -0.08), Vector2(0.062, -0.06), Vector2(0.062, 0.06), Vector2(0.085, 0.08), Vector2(0.085, 0.15), Vector2(0.074, 0.17), Vector2(0, 0.17)], 8, false).c(g.trim).ring(Vector3(0, 0.115, 0), 0.084, 0.013, 12, 4).ring(Vector3(0, -0.115, 0), 0.084, 0.013, 12, 4).c(g.glow, 0.3 + 0.2 * g.e).ball(Vector3(0, 0, 0.062), Vector3(0.036, 0.036, 0.018), 7, 5).pop()
		"mace", "morningstar":
			_grip(g, -0.16, -0.04)
			f.c(g.leather).rod(Vector3(0, -0.16, 0), Vector3(0, 0.42, 0), 0.021, 0.024, 7).c(m).ball(Vector3(0, 0.49, 0), 0.098 * z, 10, 7)
			for i in 6:
				f.at(Vector3(0, 0.49, 0), Vector3(0, 60 * i, 0))
				if id == "mace": f.c(m.lightened(0.12)).at(Vector3(0, 0, 0.085)).plate([Vector2(-0.017, -0.11), Vector2(0.017, -0.11), Vector2(0.017, 0.11), Vector2(-0.017, 0.11)], 0.11 * z).pop()
				else: f.c(g.trim).at(Vector3(0, 0.03 if i % 2 == 0 else -0.03, 0.085), Vector3(90, 0, 0)).lathe([Vector2(0.027, 0), Vector2(0, 0.09 * z)], 6).pop()
				f.pop()
			f.c(g.trim).ball(Vector3(0, 0.6 * z - 0.02, 0), 0.032, 7, 5)
		"club":
			f.c(g.leather).sweep([Vector3(0, -0.14, 0), Vector3(0, 0.1, 0), Vector3(0.012, 0.34, 0), Vector3(0, 0.56, 0)], [0.026, 0.034, 0.078, 0.1 * z, 0.075], 9, 1.0, 2)
			for i in 5: f.c(g.leather.darkened(0.25)).ball(Vector3(sin(i * 2.4) * 0.082, 0.28 + 0.06 * i, cos(i * 2.4) * 0.082), Vector3(0.022, 0.026, 0.022), 6, 4)
			f.c("#86ad55").at(Vector3(0.05, 0.5, 0.05), Vector3(30, 0, -46)).leaf(0.2, 0.12, 0.2, 3).pop().at(Vector3(-0.05, 0.42, 0.05), Vector3(36, 0, 52)).leaf(0.16, 0.1, 0.2, 3).pop()
		"flail":
			_grip(g, -0.18, 0.2)
			f.c(g.leather).rod(Vector3(0, 0.1, 0), Vector3(0, 0.3, 0), 0.02, 0.024, 7).c(g.trim).ball(Vector3(0, 0.31, 0), 0.028, 6, 4)
			f.c(m)
			for i in 5: f.at(Vector3(0.02 + 0.035 * i, 0.33 + 0.02 * i - 0.014 * i * i, 0), Vector3(90 if i % 2 == 0 else 0, 0, 60)).ring(Vector3.ZERO, 0.024, 0.007, 7, 4).pop()
			f.ball(Vector3(0.24, 0.12, 0), 0.08 * z, 9, 6).c(g.trim)
			for i in 10: f.at(Vector3(0.24, 0.12, 0), Vector3(38 * (i % 4) - 60, 36 * i, 0)).at(Vector3(0, 0.07, 0)).lathe([Vector2(0.02, 0), Vector2(0, 0.062)], 5).pop().pop()
		"pick", "sickle":
			_grip(g, -0.18, -0.06)
			f.c(g.leather).rod(Vector3(0, -0.18, 0), Vector3(0, 0.44, 0), 0.022, 0.024, 7)
			f.c(edge, lit)
			if id == "pick": f.sweep([Vector3(-0.27, 0.34, 0), Vector3(-0.12, 0.44, 0), Vector3(0, 0.46, 0), Vector3(0.12, 0.44, 0), Vector3(0.27, 0.34, 0)], [0.004, 0.026, 0.036, 0.026, 0.004], 6, 1.0, 2).c(g.trim).box(Vector3(0, 0.45, 0), Vector3(0.07, 0.09, 0.07))
			else: f.sweep([Vector3(0, 0.42, 0), Vector3(-0.1, 0.56 * z, 0), Vector3(-0.27, 0.55 * z, 0), Vector3(-0.35, 0.38 * z, 0)], [0.026, 0.05, 0.045, 0.004], 6, 0.3, 3)
		"wrench":
			f.c(m).rod(Vector3(0, -0.14, 0), Vector3(0, 0.36, 0), 0.026, 0.03, 8).c(g.trim).ring(Vector3(0, -0.02, 0), 0.03, 0.01, 9, 4).c(m).at(Vector3(0, 0.44, 0), Vector3.ZERO, z).plate([Vector2(-0.05, -0.1), Vector2(0.05, -0.1), Vector2(0.115, -0.02), Vector2(0.115, 0.1), Vector2(0.045, 0.13), Vector2(0.045, 0.03), Vector2(-0.045, 0.03), Vector2(-0.045, 0.13), Vector2(-0.115, 0.1), Vector2(-0.115, -0.02)], 0.06).pop().c(m).at(Vector3(0, -0.17, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.04, 0.016, 10, 5).pop()
		"fan":
			for i in 7:
				var a := -54.0 + 18.0 * i
				f.at(Vector3.ZERO, Vector3(0, 0, a)).c(g.second if i % 2 == 0 else g.trim).plate([Vector2(-0.01, 0.05), Vector2(0.01, 0.05), Vector2(0.062, 0.34 * z), Vector2(0, 0.38 * z), Vector2(-0.062, 0.34 * z)], 0.012).c(m).rod(Vector3(0, -0.02, 0.01), Vector3(0, 0.38 * z, 0.01), 0.006, 0.004, 4).pop()
			f.c(g.trim).ball(Vector3.ZERO, 0.024, 7, 5)
		"chakram": f.at(Vector3(0, 0.17, 0), Vector3(90, 0, 0)).c(edge, lit).ring(Vector3.ZERO, 0.17 * z, 0.018, 20, 4).c(g.trim).ring(Vector3.ZERO, 0.135 * z, 0.012, 18, 4).pop()
		"wand": f.c(g.leather).rod(Vector3(0, -0.09, 0), Vector3(0, 0.26, 0), 0.016, 0.01, 7).c(g.trim).ring(Vector3(0, 0.02, 0), 0.018, 0.007, 8, 4).c(g.glow, 0.7).at(Vector3(0, 0.3, 0)).plate(Figure.star(0.075 * z, 0.032, 5), 0.028).pop()
		"quill": f.c("#fff8e8").at(Vector3(0, -0.02, 0.02), Vector3(-6, 0, 0)).leaf(0.38 * z, 0.09, 0.2, 5).pop().c(g.glow, 0.5).ball(Vector3(0, -0.03, 0.03), 0.014, 5, 4)
		"claws", "gauntlets", "fists":
			var k := m if id != "fists" else g.trim
			f.c(k).ball(Vector3(0, 0.0, 0.01), Vector3(0.078, 0.072, 0.082) * (1.0 if id != "gauntlets" else 1.35) * z, 10, 7)
			f.c(g.trim).ring(Vector3(0, -0.055, -0.02), 0.062, 0.016, 12, 5)
			if id == "claws":
				for i in 3: f.c(edge, lit).sweep([Vector3(-0.04 + 0.04 * i, 0.03, 0.06), Vector3(-0.046 + 0.046 * i, 0.12, 0.13), Vector3(-0.05 + 0.05 * i, 0.15, 0.26 * z)], [0.018, 0.017, 0.002], 6, 0.6, 2)
			elif id == "gauntlets":
				for i in 4: f.c(k.lightened(0.14)).box(Vector3(-0.057 + 0.038 * i, 0.045, 0.1), Vector3(0.032, 0.05, 0.05), 0.8)
				f.c(g.glow, 0.7).ball(Vector3(0, 0.09, 0.02), Vector3(0.036, 0.018, 0.036), 8, 4)
		# poles
		"spear", "lance":
			_pole(g, -0.72, 0.78)
			f.at(Vector3(0, 0.78, 0))
			_blade(g, [[0.018, 0.018, 0.0], [0.055, 0.055, 0.075], [0.04, 0.04, 0.18], [0.0001, 0.0001, 0.32 * z]], edge, lit, 0.045)
			f.pop().c(g.second)
			for i in 6: f.sweep([Vector3(0, 0.77, 0), Vector3(sin(i * 1.047) * 0.045, 0.72, cos(i * 1.047) * 0.045), Vector3(sin(i * 1.047) * 0.035, 0.6, cos(i * 1.047) * 0.035)], [0.012, 0.02, 0.004], 4)
		"trident":
			_pole(g, -0.72, 0.76)
			f.c(g.trim).sweep([Vector3(-0.115, 0.86, 0), Vector3(-0.08, 0.77, 0), Vector3(0.08, 0.77, 0), Vector3(0.115, 0.86, 0)], [0.02, 0.026, 0.026, 0.02], 7, 1.0, 2)
			for i in 3: f.at(Vector3(-0.115 + 0.115 * i, 0.82, 0)); _blade(g, [[0.016, 0.016, 0], [0.032, 0.032, 0.14], [0.0001, 0.0001, (0.31 if i == 1 else 0.24) * z]], edge, lit); f.pop()
		"halberd":
			_pole(g, -0.72, 0.84)
			f.at(Vector3(0, 0.68, 0), Vector3.ZERO, z)
			_blade2(g, [[0.0, 0.07], [0.09, 0.09], [0.2, 0.17], [0.23, 0.0], [0.2, -0.15], [0.09, -0.07], [0.0, -0.06]], edge, lit)
			f.c(m).at(Vector3(-0.02, 0, 0), Vector3(0, 0, 90)).lathe([Vector2(0.03, 0), Vector2(0, 0.15)], 5).pop().pop().at(Vector3(0, 0.82, 0))
			_blade(g, [[0.03, 0.03, 0], [0.0001, 0.0001, 0.26 * z]], edge, lit)
			f.pop()
		"glaive":
			_pole(g, -0.72, 0.62)
			f.at(Vector3(0, 0.62, 0))
			_blade(g, [[0.026, 0.026, 0], [0.09, 0.03, 0.1], [0.1, 0.0, 0.3 * z], [0.05, 0.02, 0.46 * z], [-0.03, 0.0301, 0.58 * z]], edge, lit, 0.032)
			f.pop().c(g.second).ball(Vector3(0, 0.6, 0), Vector3(0.036, 0.05, 0.036), 8, 5)
		"scythe":
			_pole(g, -0.72, 0.8)
			f.c(edge, lit).sweep([Vector3(0.02, 0.78, 0), Vector3(-0.16, 0.92, 0), Vector3(-0.38, 0.87, 0), Vector3(-0.56 * z, 0.64, 0)], [0.036, 0.07, 0.06, 0.004], 7, 0.26, 3).c(g.trim).ball(Vector3(0, 0.79, 0), 0.044, 8, 5)
		"banner":
			_pole(g, -0.72, 1.02)
			f.c(g.trim).ball(Vector3(0, 1.05, 0), 0.042, 8, 6).rod(Vector3(-0.02, 0.94, 0), Vector3(0.36, 0.94, 0), 0.014)
			f.on(P.SWAY, Vector3(0.18, 0.94, 0))
			var rows: Array = []
			for i in 6:
				var row := PackedVector3Array()
				for j in 5: row.append(Vector3(0.02 + 0.082 * j, 0.42 + 0.104 * i - (0.07 * absf(j - 2) * -1.0 + 0.1 if i == 0 else 0.0), 0.02 * sin(j * 1.7 + i * 0.9)))
				rows.append(row)
			f.c(g.second).surface(rows, false, true).at(Vector3(0.184, 0.72, 0.026)).c(g.trim, 0.2); g.emblem_shape(g.s("emblem", "star"), 0.1, 0.012); f.pop()
		# staffs
		"staff", "orb_staff":
			_pole(g, -0.74, 0.66)
			f.c(g.trim)
			for i in 4: f.sweep([Vector3(sin(i * 1.571) * 0.02, 0.64, cos(i * 1.571) * 0.02), Vector3(sin(i * 1.571) * 0.1, 0.74, cos(i * 1.571) * 0.1), Vector3(sin(i * 1.571) * 0.085, 0.85, cos(i * 1.571) * 0.085)], [0.016, 0.015, 0.004], 5, 1.0, 2)
			f.c(g.glow, 0.7).ball(Vector3(0, 0.78, 0), 0.082 * z, 12, 8).c(g.glow.lightened(0.5), 0.8).ball(Vector3(-0.02, 0.81, 0.07), 0.02, 6, 4)
		"crystal_staff":
			_pole(g, -0.74, 0.62)
			f.c(g.trim).lathe([Vector2(0, 0.58), Vector2(0.05, 0.62), Vector2(0.066, 0.68), Vector2(0, 0.69)], 9)
			f.c(g.glow, 0.5).crystal(Vector3(0, 0.66, 0), 0.32 * z, 0.065, Vector3.ZERO, 6)
			for i in 3 + g.e: f.crystal(Vector3(sin(i * 2.1) * 0.036, 0.66, cos(i * 2.1) * 0.036), 0.18, 0.034, Vector3(cos(i * 2.1) * 30, 0, -sin(i * 2.1) * 30), 5)
		"crook":
			_pole(g, -0.74, 0.6)
			f.c(g.leather).sweep([Vector3(0, 0.58, 0), Vector3(0.0, 0.8, 0), Vector3(-0.1, 0.94, 0), Vector3(-0.23, 0.86, 0), Vector3(-0.22, 0.72, 0), Vector3(-0.13, 0.72, 0)], [0.021, 0.024, 0.022, 0.018, 0.01], 7, 1.0, 3)
			for i in 4: f.c("#86b85c").at(Vector3(0.0, 0.3 + 0.11 * i, 0.01), Vector3(24, 0, -68 if i % 2 == 0 else 68)).leaf(0.16, 0.08, 0.2, 4).pop()
			f.c(g.glow, 0.75).ball(Vector3(-0.13, 0.72, 0), 0.038 * z, 8, 6)
		"lantern_staff":
			_pole(g, -0.74, 0.86)
			f.c(g.leather).sweep([Vector3(0, 0.84, 0), Vector3(0.0, 0.93, 0.06), Vector3(0, 0.88, 0.2)], [0.02, 0.018, 0.012], 6, 1.0, 2).at(Vector3(0, 0.86, 0.2))
			_held(g, "lantern")
			f.pop()
		"sun_staff":
			_pole(g, -0.74, 0.62)
			f.at(Vector3(0, 0.78, 0)).c(g.trim, 0.2).plate(Figure.star(0.2 * z, 0.115, 10), 0.03).at(Vector3.ZERO, Vector3(90, 0, 0)).c(g.glow, 0.6).lathe([Vector2(0, -0.035), Vector2(0.095, -0.02), Vector2(0.095, 0.02), Vector2(0, 0.035)], 14).pop().pop()
		"moon_staff":
			_pole(g, -0.74, 0.62)
			f.at(Vector3(0.03, 0.8, 0), Vector3(0, 0, 0), z).c(g.trim, 0.25)
			g.emblem_shape("moon", 0.17, 0.045)
			f.pop().c(g.glow, 0.8).ball(Vector3(0.09, 0.8, 0), 0.042, 9, 6)
		"bell_staff":
			_pole(g, -0.74, 0.72)
			f.c(g.trim).at(Vector3(0, 0.8, 0), Vector3(90, 0, 0)).ring(Vector3.ZERO, 0.115 * z, 0.014, 18, 5).pop()
			for i in 3: f.on(P.TAIL, Vector3(0, 0.8, 0)).at(Vector3(-0.09 + 0.09 * i, 0.7 if i != 1 else 0.68, 0.0)).c(g.trim.lightened(0.12)).lathe([Vector2(0.042, -0.05), Vector2(0.034, -0.01), Vector2(0.012, 0.022), Vector2(0, 0.024)], 9).pop()
		"branch_staff":
			f.c(g.leather).sweep([Vector3(0.01, -0.74, 0), Vector3(-0.02, -0.3, 0.0), Vector3(0.012, 0.2, 0.0), Vector3(0, 0.6, 0)], [0.03, 0.024, 0.026, 0.03], 7, 1.0, 3)
			for i in 4: f.sweep([Vector3(0, 0.58, 0), Vector3(sin(i * 1.571) * 0.12, 0.72, cos(i * 1.571) * 0.1), Vector3(sin(i * 1.571) * 0.09, 0.9 - 0.04 * (i % 2), cos(i * 1.571) * 0.07)], [0.022, 0.018, 0.004], 5, 1.0, 2)
			f.c(g.glow, 0.45).rock(Vector3(0, 0.74, 0), Vector3(0.07, 0.075, 0.07) * z, 0.12, 6)
			for i in 3: f.c("#86b85c").at(Vector3(sin(i * 2.1) * 0.09, 0.82, cos(i * 2.1) * 0.08), Vector3(cos(i * 2.1) * 50, 0, -sin(i * 2.1) * 50)).leaf(0.13, 0.075, 0.2, 3).pop()
		"gear_staff":
			_pole(g, -0.74, 0.62, g.metal)
			f.at(Vector3(0, 0.78, 0)).c(g.trim).plate(Figure.gear(0.16 * z, 10), 0.04).at(Vector3(0.12, 0.13, 0.01)).c(g.metal).plate(Figure.gear(0.085, 7), 0.036).pop().at(Vector3.ZERO, Vector3(90, 0, 0)).c(g.glow, 0.8).lathe([Vector2(0, -0.034), Vector2(0.065, -0.028), Vector2(0.065, 0.028), Vector2(0, 0.034)], 12).pop().pop()
		"snake_staff":
			_pole(g, -0.74, 0.8)
			var pts: Array = []
			for i in 12: pts.append(Vector3(sin(i * 1.15) * 0.044, -0.1 + 0.078 * i, cos(i * 1.15) * 0.044))
			f.c(g.second).sweep(pts, [0.006, 0.022, 0.026, 0.026], 6, 1.0, 1).ball(Vector3(-0.02, 0.82, 0.07), Vector3(0.044, 0.034, 0.06), 8, 5).c(g.glow, 0.8).ball(Vector3(0.016, 0.838, 0.105), 0.011, 5, 4).ball(Vector3(-0.056, 0.838, 0.105), 0.011, 5, 4)
		"broom":
			_pole(g, -0.4, 0.86, null, 0.019)
			for i in 12: f.c(Color("#dcb765").darkened(0.08 * (i % 3))).sweep([Vector3(0, -0.36, 0), Vector3(sin(i * 0.524) * 0.075, -0.52, cos(i * 0.524) * 0.075), Vector3(sin(i * 0.524) * 0.09, -0.74, cos(i * 0.524) * 0.09)], [0.02, 0.026, 0.006], 4)
			f.c(g.trim).ring(Vector3(0, -0.42, 0), 0.045, 0.014, 11, 4)
		"paintbrush":
			_pole(g, -0.72, 0.56)
			f.c(g.metal).lathe([Vector2(0.024, 0.54), Vector2(0.05, 0.6), Vector2(0.05, 0.68)], 10).c("#f2e2c4").lathe([Vector2(0.05, 0.67), Vector2(0.075, 0.76), Vector2(0.066, 0.82)], 10).c(g.glow, 0.45).lathe([Vector2(0.067, 0.82), Vector2(0.05, 0.9), Vector2(0, 1.02 * z)], 10)
		"oar", "rake":
			_pole(g, -0.72, 0.5)
			if id == "oar": f.at(Vector3(0, 0.48, 0)); _blade(g, [[0.024, 0.024, 0], [0.078, 0.078, 0.12], [0.088, 0.088, 0.36 * z], [0.045, 0.045, 0.44 * z]], g.trim.darkened(0.1), 0.0, 0.04); f.pop()
			else:
				f.c(m).rod(Vector3(-0.15, 0.52, 0), Vector3(0.15, 0.52, 0), 0.018)
				for i in 5: f.sweep([Vector3(-0.14 + 0.07 * i, 0.52, 0), Vector3(-0.14 + 0.07 * i, 0.55, 0.07), Vector3(-0.14 + 0.07 * i, 0.48, 0.13 * z)], [0.012, 0.012, 0.003], 5, 1.0, 2)
		"parasol":
			_pole(g, -0.3, 0.74, null, 0.014)
			f.at(Vector3(0, 0.74, 0)).c(g.second)
			for i in 10:
				var a0 := TAU * i / 10.0
				var a1 := TAU * (i + 1) / 10.0
				f.c(g.second if i % 2 == 0 else g.trim).surface([PackedVector3Array([Vector3(sin(a0) * 0.4, -0.13, cos(a0) * 0.4), Vector3(sin(a1) * 0.4, -0.13, cos(a1) * 0.4)]), PackedVector3Array([Vector3(sin(a0) * 0.24, -0.02, cos(a0) * 0.24), Vector3(sin(a1) * 0.24, -0.02, cos(a1) * 0.24)]), PackedVector3Array([Vector3(0, 0.06, 0), Vector3(0, 0.06, 0)])], false, true)
			f.c(g.trim).ball(Vector3(0, 0.075, 0), 0.026, 7, 5).pop()
		# ranged
		"bow", "longbow", "shortbow", "harp_bow":
			var h: float = {"bow": 0.46, "longbow": 0.62, "shortbow": 0.35, "harp_bow": 0.5}[id] * z
			var k := Color(g.s("wood", "#a8703c"))
			f.c(k).sweep([Vector3(0, -h, -0.17), Vector3(0, -h * 0.88, -0.07), Vector3(0, -h * 0.45, 0.055), Vector3(0, 0, 0.03), Vector3(0, h * 0.45, 0.055), Vector3(0, h * 0.88, -0.07), Vector3(0, h, -0.17)], [0.008, 0.02, 0.028, 0.03, 0.028, 0.02, 0.008], 7, 0.7, 3, Vector3.RIGHT)
			f.c(g.leather).rod(Vector3(0, -0.06, 0.03), Vector3(0, 0.06, 0.03), 0.034, 0.034, 8).c(g.trim)
			for q: int in [-1, 1]: f.ring(Vector3(0, 0.075 * q, 0.034), 0.033, 0.009, 9, 4).ball(Vector3(0, h * q, -0.17), 0.022, 6, 4)
			if id == "harp_bow":
				for i in 4: f.c(g.glow, 0.6).rod(Vector3(0, -h * (0.75 - 0.13 * i), -0.02 + 0.015 * i), Vector3(0, h * (0.75 - 0.13 * i), -0.02 + 0.015 * i), 0.004, 0.004, 4)
			elif g.e >= 1:
				for q: int in [-1, 1]: f.c(g.trim).at(Vector3(0, h * 0.6 * q, 0.04), Vector3(50 * q, 0, 0)).leaf(0.17, 0.07, 0.2, 3).pop()
			f.c("#f6eeda").rod(Vector3(0, h, -0.17), Vector3(0.0, 0.0, -0.26), 0.005, 0.005, 4).rod(Vector3(0, 0, -0.26), Vector3(0, -h, -0.17), 0.005, 0.005, 4)
			f.c("#e0cba0").rod(Vector3(0, 0.0, -0.27), Vector3(0, 0.0, 0.33), 0.0095, 0.0095, 6).c(m if g.e < 2 else g.glow, lit * 2.0).at(Vector3(0, 0, 0.33), Vector3(90, 0, 0)).lathe([Vector2(0.028, 0), Vector2(0.018, 0.03), Vector2(0, 0.095)], 6).pop()
			for a: float in [0.0, 120.0, 240.0]: f.c(g.second).at(Vector3(0, 0, -0.2), Vector3(0, 0, a)).at(Vector3(0, 0.008, 0), Vector3(-62, 0, 0)).leaf(0.09, 0.04, 0.0, 2).pop().pop()
		"crossbow", "repeater":
			var k := Color(g.s("wood", "#8d5f3a"))
			f.c(k).box(Vector3(0, -0.015, -0.03), Vector3(0.062, 0.075, 0.56)).box(Vector3(0, -0.055, -0.3), Vector3(0.052, 0.14, 0.14)).box(Vector3(0, -0.09, -0.06), Vector3(0.04, 0.12, 0.05))
			f.c(g.trim).box(Vector3(0, 0.03, 0.06), Vector3(0.04, 0.02, 0.4)).box(Vector3(0, 0.0, 0.25), Vector3(0.09, 0.075, 0.06))
			var sp := 0.32 * z
			for q: int in [-1, 1]:
				f.c(m).sweep([Vector3(0, 0.015, 0.26), Vector3(sp * 0.55 * q, 0.015, 0.29), Vector3(sp * q, 0.015, 0.16)], [0.028, 0.026, 0.012], 7, 0.7, 3, Vector3.UP)
				f.c("#f6eeda").rod(Vector3(sp * q, 0.02, 0.16), Vector3(0, 0.045, -0.06), 0.005, 0.005, 4).c(g.trim).ball(Vector3(sp * q, 0.015, 0.16), 0.02, 6, 4)
			f.c("#e0cba0").rod(Vector3(0, 0.048, -0.06), Vector3(0, 0.048, 0.32), 0.011, 0.011, 6).c(edge, lit).at(Vector3(0, 0.048, 0.32), Vector3(90, 0, 0)).lathe([Vector2(0.028, 0), Vector2(0, 0.09)], 6).pop()
			if id == "repeater" or g.e >= 2: f.c(k.lightened(0.1)).box(Vector3(0, 0.12, 0.05), Vector3(0.07, 0.12, 0.24)).c(g.trim).box(Vector3(0, 0.185, 0.05), Vector3(0.08, 0.018, 0.25))
		"cannon", "blunderbuss":
			var r := 0.098 if id == "cannon" else 0.055
			f.at(Vector3(0, 0.0, -0.22), Vector3(90, 0, 0), z).c(m.darkened(0.25)).lathe([Vector2(0, -0.12), Vector2(r * 0.7, -0.1), Vector2(r, -0.02), Vector2(r * 0.9, 0.4), Vector2(r * 1.3, 0.5), Vector2(r * 1.36, 0.54), Vector2(r * 0.98, 0.55), Vector2(r * 0.72, 0.42), Vector2(0, 0.42)], 14).c(g.trim).ring(Vector3(0, 0.02, 0), r * 1.02, 0.014, 14, 5).ring(Vector3(0, 0.3, 0), r * 0.98, 0.012, 14, 5).c(g.glow, 0.9).lathe([Vector2(r * 0.7, 0.44), Vector2(0, 0.45)], 10).pop()
			f.c(Color(g.s("wood", "#8d5f3a"))).box(Vector3(0, -0.09, -0.14), Vector3(0.05, 0.14, 0.09)).box(Vector3(0, -0.05, -0.34), Vector3(0.056, 0.11, 0.14))
			if id == "cannon": f.c(g.leather).sweep([Vector3(-0.05, 0.08, 0.1), Vector3(0.0, 0.14, 0.02), Vector3(0.05, 0.08, -0.06)], [0.016, 0.016], 5, 1.0, 2)
		"sling": f.c(g.leather).sweep([Vector3.ZERO, Vector3(0.1, 0.16, 0.02), Vector3(0.05, 0.36, 0.05), Vector3(-0.12, 0.4, 0.04)], [0.01, 0.009, 0.009], 5, 1.0, 3).c(g.leather.lightened(0.15)).ball(Vector3(-0.14, 0.39, 0.04), Vector3(0.055, 0.035, 0.045), 8, 5).c("#a49c8e").rock(Vector3(-0.14, 0.42, 0.04), Vector3(0.045, 0.045, 0.045) * z, 0.12, 6)
		"horn": f.c("#efe0bd").sweep([Vector3(-0.09, 0.06, -0.04), Vector3(0.0, 0.0, 0.06), Vector3(0.1, 0.02, 0.18), Vector3(0.14, 0.14, 0.28)], [0.014, 0.028, 0.05, 0.09 * z], 10, 1.0, 3).c(g.trim).ring(Vector3(0.0, 0.0, 0.06), 0.034, 0.01, 10, 4)
		"flute":
			f.c(g.trim).rod(Vector3(-0.12, 0.05, 0.0), Vector3(0.36, -0.06, 0.02), 0.017, 0.019, 8).c(g.dark)
			for i in 5: f.ball(Vector3(0.05 + 0.05 * i, 0.03 - 0.0115 * i, 0.012), 0.008, 5, 3)
		"book":
			for q: int in [-1, 1]:
				f.c(g.second).box(Vector3(0.105 * q, -0.012, 0), Vector3(0.215, 0.016, 0.29))
				var rows: Array = []
				for i in 2: rows.append(PackedVector3Array([Vector3(0.0, 0.018, 0.135 - 0.27 * i), Vector3(0.05, 0.045, 0.135 - 0.27 * i), Vector3(0.13, 0.034, 0.135 - 0.27 * i), Vector3(0.2, 0.008, 0.135 - 0.27 * i)]))
				f.at(Vector3.ZERO, Vector3.ZERO, Vector3(q, 1, 1)).c("#fdf6e4", 0.12)
				if q < 0: rows.reverse()
				f.surface(rows, false).pop()
				for i in 4: f.c(g.second.darkened(0.1)).box(Vector3(0.1 * q, 0.043, -0.08 + 0.05 * i), Vector3(0.11, 0.004, 0.012))
			f.c(g.glow, 0.7).at(Vector3(0, 0.13, 0), Vector3(40, 0, 0)); g.emblem_shape(g.s("emblem", "star"), 0.06 + 0.01 * g.e, 0.016); f.pop()
		"scroll":
			f.c("#f7ead0", 0.08).surface([PackedVector3Array([Vector3(-0.16, 0.0, 0.14), Vector3(0.16, 0.0, 0.14)]), PackedVector3Array([Vector3(-0.16, 0.03, 0.0), Vector3(0.16, 0.03, 0.0)]), PackedVector3Array([Vector3(-0.16, 0.0, -0.14), Vector3(0.16, 0.0, -0.14)])], false, true)
			for v: float in [-0.15, 0.15]: f.c("#f0dfba").rod(Vector3(-0.16, 0.012, v), Vector3(0.16, 0.012, v), 0.032, 0.032, 9).c(g.trim).rod(Vector3(-0.2, 0.012, v), Vector3(0.2, 0.012, v), 0.014, 0.014, 6).ball(Vector3(-0.2, 0.012, v), 0.022, 6, 4).ball(Vector3(0.2, 0.012, v), 0.022, 6, 4)
			f.c(g.glow, 0.7).at(Vector3(0, 0.12, 0.0), Vector3(30, 0, 0)); g.emblem_shape(g.s("emblem", "star"), 0.06 + 0.01 * g.e, 0.014); f.pop()
		_: push_warning("no weapon " + id)


## Axe head from an outline with a bevelled bright edge.
static func _blade2(g: Figure, pts: Array, k: Color, lit: float) -> void:
	var o: Array = pts.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]))
	g.f.c(k, lit).plate(o, 0.034)
	g.f.c(k.lightened(0.28), lit).plate([Vector2(0.19, 0.17) , Vector2(0.17, 0.0), Vector2(0.19, -0.145), Vector2(0.236, 0.0)] if false else [o[2] * 0.93, Vector2(0.17, 0.0), o[4] * 0.93, o[4], o[3], o[2]], 0.04)
