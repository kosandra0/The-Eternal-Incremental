class_name BigNum
extends RefCounted
## Immutable arbitrary-magnitude decimal number.
##
## Canonical forms (every value has exactly one):
##   tier 0  value = m                      |m| < 1e15 (integers in this range are exact)
##   tier 1  value = m * 10^e               1 <= |m| < 10, 15 <= e < 9e15
##   tier 2  value = sign * 10^m            9e15 <= m < 1e300        (sign kept in e)
##   tier n  value = sign * 10^10^..^m      300 <= m < 1e300, n-1 stacked powers of ten
##
## Values are never mutated after construction, so they can be shared freely.

const TIER0_LIMIT := 1.0e15
const EXP_LIMIT := 9000000000000000
const STACK_LIMIT := 1.0e300
const MAX_TIER := 64

var t: int = 0
var m: float = 0.0
var e: int = 0

static var ZERO: BigNum = BigNum.new()
static var ONE: BigNum = BigNum.of(1.0)
static var _p10: PackedFloat64Array = _build_pow10()


static func _build_pow10() -> PackedFloat64Array:
	var a := PackedFloat64Array()
	a.resize(309)
	for i in 309:
		a[i] = ("1e%d" % i).to_float()
	return a


# --- construction -----------------------------------------------------------

## Builds from a native number. NaN and infinity are rejected (reported, returns zero).
static func of(value: float) -> BigNum:
	var r := BigNum.new()
	if is_nan(value) or is_inf(value):
		push_warning("BigNum rejected a non-finite value")
		return r
	if absf(value) < TIER0_LIMIT:
		r.m = value
		return r
	return _norm(value, 0)


## mantissa * 10^exponent
static func sci(mantissa: float, exponent: int) -> BigNum:
	if is_nan(mantissa) or is_inf(mantissa):
		push_warning("BigNum rejected a non-finite mantissa")
		return BigNum.new()
	return _norm(mantissa, exponent)


## 10^x for a native x of any size.
static func from_log10(x: float) -> BigNum:
	var r := BigNum.new()
	if is_nan(x):
		push_warning("BigNum rejected a NaN exponent")
		return r
	if x < 15.0:
		if x > -300.0:
			r.m = pow(10.0, x)
			if r.m >= TIER0_LIMIT:
				return _norm(r.m, 0)
		return r
	if x < float(EXP_LIMIT):
		var f := floorf(x)
		return _norm(pow(10.0, x - f), int(f))
	return _stack(2, x, 1)


static func _norm(mant: float, exponent: int) -> BigNum:
	var r := BigNum.new()
	if mant == 0.0:
		return r
	var a := absf(mant)
	if a >= 10.0 or a < 1.0:
		var k := int(floorf(log(a) / 2.302585092994046))
		if k > 0:
			mant /= _p10[mini(k, 308)]
		elif k < 0:
			if k < -300:
				return r
			mant *= _p10[-k]
		exponent += k
		a = absf(mant)
		if a >= 10.0:
			mant /= 10.0
			exponent += 1
		elif a < 1.0:
			mant *= 10.0
			exponent -= 1
	if exponent < 15:
		if exponent >= 0:
			r.m = mant * _p10[exponent]
			if absf(r.m) < TIER0_LIMIT:
				return r
			r.m = signf(mant)
			r.t = 1
			r.e = 15
			return r
		if exponent > -300:
			r.m = mant / _p10[-exponent]
		return r
	if exponent >= EXP_LIMIT:
		return _stack(2, float(exponent) + log(absf(mant)) / 2.302585092994046, 1 if mant > 0.0 else -1)
	r.t = 1
	r.m = mant
	r.e = exponent
	return r


static func _stack(tier: int, mag: float, sgn: int) -> BigNum:
	# Bring a stacked magnitude into canonical range.
	while mag >= STACK_LIMIT and tier < MAX_TIER:
		mag = log(mag) / 2.302585092994046
		tier += 1
	while tier > 2 and mag < 300.0:
		mag = pow(10.0, mag)
		tier -= 1
	if tier == 2 and mag < float(EXP_LIMIT):
		var v := from_log10(mag)
		return v.neg() if sgn < 0 else v
	var r := BigNum.new()
	r.t = tier
	r.m = mag
	r.e = sgn
	return r


# --- queries ----------------------------------------------------------------

func signum() -> int:
	if t >= 2:
		return e
	return 0 if m == 0.0 else (1 if m > 0.0 else -1)


func is_zero() -> bool:
	return t == 0 and m == 0.0


## log10(|value|) as a native float; saturates at 1e300 for tier 3 and above.
func log10f() -> float:
	if t == 0:
		return -INF if m == 0.0 else log(absf(m)) / 2.302585092994046
	if t == 1:
		return float(e) + log(absf(m)) / 2.302585092994046
	return m if t == 2 else STACK_LIMIT


## log10(|value|) as a BigNum, valid for every tier.
func log10b() -> BigNum:
	if t <= 1:
		return BigNum.of(log10f())
	if t == 2:
		return BigNum.of(m)
	return _stack(t - 1, m, 1)


static func pow10b(x: BigNum) -> BigNum:
	if x.t <= 1 and x.log10f() < 300.0:
		return from_log10(x.to_float())
	if x.signum() < 0:
		return BigNum.new()
	if x.t <= 1:
		return _stack(3, x.log10f(), 1)
	return _stack(x.t + 1, x.m, 1)


## Native float; saturates at +-1e308 instead of returning infinity.
func to_float() -> float:
	if t == 0:
		return m
	if t == 1 and e < 308:
		return m * _p10[e]
	return 1.0e308 * float(signum())


func cmp(o: BigNum) -> int:
	if t == 0 and o.t == 0:
		return 0 if m == o.m else (1 if m > o.m else -1)
	var sa := signum()
	var sb := o.signum()
	if sa != sb:
		return 1 if sa > sb else -1
	var c := 0
	if t != o.t:
		c = 1 if t > o.t else -1
	elif t == 1:
		if e != o.e:
			c = 1 if e > o.e else -1
		else:
			return 0 if m == o.m else (1 if m > o.m else -1)
	elif m != o.m:
		c = 1 if m > o.m else -1
	return c * sa


func eq(o: BigNum) -> bool: return cmp(o) == 0
func gt(o: BigNum) -> bool: return cmp(o) > 0
func gte(o: BigNum) -> bool: return cmp(o) >= 0
func lt(o: BigNum) -> bool: return cmp(o) < 0
func lte(o: BigNum) -> bool: return cmp(o) <= 0


static func maxb(a: BigNum, b: BigNum) -> BigNum: return a if a.cmp(b) >= 0 else b
static func minb(a: BigNum, b: BigNum) -> BigNum: return a if a.cmp(b) <= 0 else b


func clampb(lo: BigNum, hi: BigNum) -> BigNum:
	return BigNum.maxb(lo, BigNum.minb(hi, self))


# --- arithmetic -------------------------------------------------------------

func neg() -> BigNum:
	var r := BigNum.new()
	r.t = t
	r.m = -m if t <= 1 else m
	r.e = e if t <= 1 else -e
	return r


func absb() -> BigNum:
	return neg() if signum() < 0 else self


func add(o: BigNum) -> BigNum:
	if t == 0 and o.t == 0:
		var s := m + o.m
		if absf(s) < TIER0_LIMIT:
			var r := BigNum.new()
			r.m = s
			return r
		return _norm(s, 0)
	if t >= 2 or o.t >= 2:
		var c := absb().cmp(o.absb())
		if c == 0:
			return self if signum() == o.signum() else BigNum.new()
		return self if c > 0 else o
	var d := e - o.e
	if d > 18 and t == 1 and (o.t == 1 or d > 33):
		return self
	if d < -18 and o.t == 1 and (t == 1 or d < -33):
		return o
	if d >= 0:
		return _norm(m + o.m / _p10[mini(d, 308)], e)
	return _norm(m / _p10[mini(-d, 308)] + o.m, o.e)


func sub(o: BigNum) -> BigNum:
	if t == 0 and o.t == 0:
		var s := m - o.m
		if absf(s) < TIER0_LIMIT:
			var r := BigNum.new()
			r.m = s
			return r
	return add(o.neg())


func mul(o: BigNum) -> BigNum:
	if t <= 1 and o.t <= 1:
		var p := m * o.m
		if t == 0 and o.t == 0 and absf(p) < TIER0_LIMIT:
			var r := BigNum.new()
			r.m = p
			return r
		return _norm(p, e + o.e)
	var s := signum() * o.signum()
	if s == 0:
		return BigNum.new()
	var v := BigNum.pow10b(log10b().add(o.log10b()))
	return v if s > 0 else v.neg()


func mulf(f: float) -> BigNum:
	if t <= 1:
		var p := m * f
		if t == 0 and absf(p) < TIER0_LIMIT:
			var r := BigNum.new()
			r.m = p
			return r
		if is_nan(p) or is_inf(p):
			return mul(BigNum.of(f))
		return _norm(p, e)
	return mul(BigNum.of(f))


## Division by zero is reported and returns zero.
func div(o: BigNum) -> BigNum:
	if o.is_zero():
		push_warning("BigNum division by zero")
		return BigNum.new()
	if t <= 1 and o.t <= 1:
		return _norm(m / o.m, e - o.e)
	if is_zero():
		return BigNum.new()
	var v := BigNum.pow10b(log10b().sub(o.log10b()))
	return v if signum() * o.signum() > 0 else v.neg()


## Native ratio self/o, clamped to the float range. Used for bars and percentages.
func ratio(o: BigNum) -> float:
	if o.is_zero():
		return 0.0
	if t == 0 and o.t == 0:
		return m / o.m
	return div(o).to_float()


## self^p for a non-negative base.
func powf(p: float) -> BigNum:
	if p == 0.0:
		return BigNum.of(1.0)
	if is_zero():
		return BigNum.new()
	if signum() < 0:
		push_warning("BigNum power of a negative base")
		return BigNum.new()
	if p == 1.0:
		return self
	if t == 0:
		var direct := pow(m, p)
		if direct < TIER0_LIMIT and direct > 1.0e-290:
			return BigNum.of(direct)
	if t <= 1:
		var l := log10f() * p
		if not is_inf(l):
			return from_log10(l)
	return BigNum.pow10b(log10b().mulf(p))


## base^exp for native inputs, without overflow.
static func powi(base: float, exponent: float) -> BigNum:
	if exponent == 0.0:
		return BigNum.of(1.0)
	return BigNum.of(base).powf(exponent)


func floorb() -> BigNum:
	return BigNum.of(floorf(m)) if t == 0 else self


func ceilb() -> BigNum:
	return BigNum.of(ceilf(m)) if t == 0 else self


func roundb() -> BigNum:
	return BigNum.of(roundf(m)) if t == 0 else self


# --- persistence ------------------------------------------------------------

## Exact, versioned text form: "1:<tier>:<mantissa bits>:<exponent>".
func to_save() -> String:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_double(0, m)
	return "1:%d:%s:%d" % [t, b.hex_encode(), e]


static func parse_save(s: Variant) -> BigNum:
	if s is float or s is int:
		return BigNum.of(float(s))
	var parts := str(s).split(":")
	if parts.size() != 4 or parts[0] != "1" or parts[2].length() != 16:
		return null
	var b := parts[2].hex_decode()
	if b.size() != 8:
		return null
	var mant := b.decode_double(0)
	if is_nan(mant) or is_inf(mant):
		return null
	var tier := int(parts[1])
	if tier < 0 or tier > MAX_TIER:
		return null
	if tier == 0:
		return BigNum.of(mant)
	if tier == 1:
		return _norm(mant, int(parts[3]))
	return _stack(tier, absf(mant), -1 if int(parts[3]) < 0 else 1)


## Stable hash of the canonical value.
func stable_hash() -> int:
	return to_save().hash()


## Exact canonical text for copying (never rounded for display).
func exact_text() -> String:
	if t == 0:
		return String.num_int64(int(m)) if m == floorf(m) else String.num(m, 14)
	if t == 1:
		return "%se%d" % [String.num(m, 15), e]
	return "%s%s%s" % ["-" if e < 0 else "", "10^".repeat(t - 1), String.num(m, 6)]


func _to_string() -> String:
	return exact_text()
