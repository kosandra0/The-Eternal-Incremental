class_name NumberFormat
extends RefCounted
## Display-only conversion of BigNum and native values. Never mutates its input.
## Values are truncated, not rounded up, so a label can never claim more than is owned.

enum Notation { NORMAL, SHORT, FULL, SCIENTIFIC, ENGINEERING, LAYERED }

static var notation: int = Notation.SHORT
static var decimals: int = 2
static var separator: String = ","

const _SMALL := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No"]
const _UNITS := ["", "U", "D", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No"]
const _TENS := ["", "Dc", "Vg", "Tg", "Qg", "Qq", "Sg", "St", "Og", "Ng"]
const _NAME_SMALL := ["", "thousand", "million", "billion", "trillion", "quadrillion", "quintillion",
	"sextillion", "septillion", "octillion", "nonillion"]
const _NAME_UNITS := ["", "un", "duo", "tre", "quattuor", "quin", "sex", "septen", "octo", "novem"]
const _NAME_TENS := ["", "decillion", "vigintillion", "trigintillion", "quadragintillion", "quinquagintillion",
	"sexagintillion", "septuagintillion", "octogintillion", "nonagintillion"]


static func fmt(v: BigNum, places: int = -1, mode: int = -1) -> String:
	if v == null:
		return "0"
	if v.signum() < 0:
		return "-" + fmt(v.neg(), places, mode)
	var n := notation if mode < 0 else mode
	var d := decimals if places < 0 else places
	if v.t >= 2:
		return _layered(v, d)
	if v.t == 0 and v.m < 1000.0:
		return _plain(v.m, d)
	match n:
		Notation.NORMAL:
			if v.t == 0:
				return group(int(v.m))
			if v.e < 33:
				return _group_text(_digits(v))
			return _sci(v, d)
		Notation.SHORT:
			return _suffix(v, d)
		Notation.FULL:
			return _named(v, d)
		Notation.ENGINEERING:
			var ex := _exp(v)
			var r := ex % 3
			return "%se%s" % [_trunc(_mant(v) * [1.0, 10.0, 100.0][r], d), group(ex - r)]
		Notation.LAYERED:
			var l := v.log10f()
			return "10^" + (_trunc(l, maxi(d, 2)) if l < 1.0e6 else fmt(BigNum.of(l), d, Notation.SCIENTIFIC))
		_:
			return _sci(v, d)


static func f(value: float, places: int = -1) -> String:
	return fmt(BigNum.of(value), places)


## Whole-number counters (waves, levels): always grouped digits.
static func group(value: int) -> String:
	return _group_text(str(value))


static func percent(value: float, places: int = 1) -> String:
	if absf(value) >= 10.0:
		return "%s%%" % fmt(BigNum.of(value * 100.0), places)
	return "%s%%" % String.num(value * 100.0, places).trim_suffix(".0")


static func mult(v: BigNum) -> String:
	return "×" + fmt(v, 2)


static func duration(seconds: float) -> String:
	var s := int(maxf(0.0, seconds))
	if s < 60:
		return "%ds" % s
	if s < 3600:
		return "%dm %02ds" % [s / 60, s % 60] if s % 60 > 0 else "%dm" % (s / 60)
	if s < 86400:
		return "%dh %02dm" % [s / 3600, (s % 3600) / 60] if s % 3600 >= 60 else "%dh" % (s / 3600)
	return "%dd %dh" % [s / 86400, (s % 86400) / 3600]


static func clock(seconds: float) -> String:
	var s := int(maxf(0.0, seconds))
	return "%d:%02d" % [s / 60, s % 60]


# --- internals ----------------------------------------------------------------

static func _exp(v: BigNum) -> int:
	if v.t == 1:
		return v.e
	var k := int(floorf(log(v.m) / 2.302585092994046 + 1.0e-12))
	if v.m < BigNum._p10[k]:
		k -= 1
	return k


static func _mant(v: BigNum) -> float:
	return v.m if v.t == 1 else v.m / BigNum._p10[_exp(v)]


static func _trunc(x: float, d: int) -> String:
	var p := BigNum._p10[clampi(d, 0, 6)]
	return ("%." + str(clampi(d, 0, 6)) + "f") % (floorf(x * p + 1.0e-7) / p)


static func _plain(x: float, d: int) -> String:
	if x == floorf(x):
		return str(int(x))
	if x < 0.01 and d <= 2 and x > 0.0:
		return "<0.01"
	return _trunc(x, clampi(d, 1, 6) if x < 100.0 else mini(d, 1))


static func _group_text(digits: String) -> String:
	if separator.is_empty():
		return digits
	var neg := digits.begins_with("-")
	if neg:
		digits = digits.substr(1)
	var out := ""
	var c := digits.length()
	for i in c:
		if i > 0 and (c - i) % 3 == 0:
			out += separator
		out += digits[i]
	return ("-" + out) if neg else out


static func _digits(v: BigNum) -> String:
	var sig := String.num(v.m, 15).replace(".", "").substr(0, 16)
	return sig + "0".repeat(maxi(0, v.e + 1 - sig.length()))


static func _sci(v: BigNum, d: int) -> String:
	var ex := _exp(v)
	return "%se%s" % [_trunc(_mant(v), d), str(ex) if ex < 100000 else group(ex)]


static func _suffix(v: BigNum, d: int) -> String:
	var ex := _exp(v)
	var g := ex / 3
	var s := suffix_for(g)
	if s.is_empty():
		return _sci(v, d)
	return _trunc(_mant(v) * [1.0, 10.0, 100.0][ex % 3], d) + s


## Documented extended suffix convention (Conway-Guy short scale abbreviations) up to 10^302.
static func suffix_for(thousands_group: int) -> String:
	if thousands_group < _SMALL.size():
		return _SMALL[thousands_group]
	var n := thousands_group - 1
	if n < 100:
		return _UNITS[n % 10] + _TENS[n / 10]
	return ""


static func name_for(thousands_group: int) -> String:
	if thousands_group < _NAME_SMALL.size():
		return _NAME_SMALL[thousands_group]
	var n := thousands_group - 1
	if n < 100:
		return _NAME_UNITS[n % 10] + _NAME_TENS[n / 10]
	return ""


static func _named(v: BigNum, d: int) -> String:
	var ex := _exp(v)
	var s := name_for(ex / 3)
	if s.is_empty():
		return _sci(v, d)
	return "%s %s" % [_trunc(_mant(v) * [1.0, 10.0, 100.0][ex % 3], d), s]


static func _layered(v: BigNum, d: int) -> String:
	var inner := BigNum.of(v.m)
	if v.t <= 5:
		return "10^".repeat(v.t - 1) + _sci(inner, d) if v.m >= 1000.0 else "10^".repeat(v.t - 1) + _trunc(v.m, d)
	return "10^^%d (%s)" % [v.t - 1, _sci(inner, d) if v.m >= 1000.0 else _trunc(v.m, d)]
