class_name RecruitService
extends RefCounted
## Recruitment calls: a chance to welcome someone new for less than the direct price.
## Only fighters who are open to the player and not yet recruited can answer, so there are no duplicates.
## Odds are computed from the present list and shown as they are. Every tenth call brings at least an Epic, if one is waiting.

const WEIGHT := {"Common": 40.0, "Uncommon": 28.0, "Rare": 18.0, "Epic": 10.0, "Legendary": 4.0}
const POOLS := ["coins", "contract_seals", "rift_shards", "chronal_marks", "eternal_sigils"]
const PITY := 10
const SHOWN := 12
const PRICE := 0.7

var game: Node


func _init(g: Node) -> void:
	game = g


## The newest open fighters of a pool, at most twelve.
func candidates(pool: String) -> Array:
	var all: Array = game.fighters.offers().filter(func(id: String) -> bool:
		return str(Content.fighters[id].get("source", {}).get("currency", "coins")) == pool)
	return all.slice(maxi(0, all.size() - SHOWN))


func odds(pool: String, list: Array = []) -> Dictionary:
	if list.is_empty(): list = candidates(pool)
	var sure := calls_until_sure(pool) <= 1 and list.any(func(id: String) -> bool: return Content.fighters[id].rarity in ["Epic", "Legendary"])
	var out := {}
	var sum := 0.0
	for id: String in list:
		var r: String = Content.fighters[id].rarity
		var w: float = 0.0 if sure and not r in ["Epic", "Legendary"] else WEIGHT[r]
		out[id] = w
		sum += w
	for id: String in out: out[id] = out[id] / sum
	return out


func calls_until_sure(pool: String) -> int:
	return PITY - game.state.stat_int("call_" + pool) % PITY


## 70% of the average direct price of those who may answer, by their odds.
func price(pool: String) -> Dictionary:
	var o := odds(pool)
	var sum := BigNum.ZERO
	for id: String in o: sum = sum.add((game.fighters.recruit_cost(id)[pool] as BigNum).mulf(o[id]))
	return {pool: BigNum.maxb(BigNum.ONE, sum.mulf(PRICE)).ceilb()}


## Returns the id of the fighter who came, or "".
func call_out(pool: String) -> String:
	var o := odds(pool)
	if o.size() < 2 or not game.economy.spend(price(pool), "recruit"): return ""
	var n: int = game.state.stat_int("call_" + pool)
	var roll := (absi(hash("%d:%s:%d:%d" % [game.state.created_at, pool, n, game.state.fighters.size()])) % 100000) / 100000.0
	var got: String = o.keys()[-1]
	for id: String in o:
		roll -= o[id]
		if roll < 0.0 and o[id] > 0.0:
			got = id
			break
	if o[got] <= 0.0:
		for id: String in o: if o[id] > 0.0: got = id
	game.state.bump("call_" + pool)
	game.fighters.add_fighter(got)
	return got
