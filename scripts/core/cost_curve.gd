class_name CostCurve
extends RefCounted
## Closed-form geometric cost maths. Never iterates per rank.

const MAX_SEARCH := 64


## Price of the next `count` ranks when `owned` are already bought: base * r^owned * (r^count - 1) / (r - 1)
static func total(base: BigNum, growth: float, owned: int, count: int) -> BigNum:
	if count <= 0:
		return BigNum.ZERO
	var first := base.mul(BigNum.powi(growth, owned))
	if count == 1:
		return first
	if growth <= 1.0:
		return first.mulf(count)
	return first.mul(BigNum.powi(growth, count).sub(BigNum.ONE)).mulf(1.0 / (growth - 1.0))


## Largest count (<= limit) whose total price is affordable. Closed form, then a bounded correction.
static func max_affordable(balance: BigNum, base: BigNum, growth: float, owned: int, limit: int) -> int:
	if limit <= 0 or balance.lt(total(base, growth, owned, 1)):
		return 0
	var n: int
	if growth <= 1.0:
		n = int(minf(balance.div(base).to_float(), float(limit)))
	else:
		var first := base.mul(BigNum.powi(growth, owned))
		var x := balance.mulf(growth - 1.0).div(first).add(BigNum.ONE)
		n = int(clampf(floorf(x.log10f() / (log(growth) / 2.302585092994046)), 1.0, float(limit)))
	var steps := 0
	while n > 1 and total(base, growth, owned, n).gt(balance) and steps < MAX_SEARCH:
		n -= 1
		steps += 1
	while n < limit and total(base, growth, owned, n + 1).lte(balance) and steps < MAX_SEARCH:
		n += 1
		steps += 1
	return n
