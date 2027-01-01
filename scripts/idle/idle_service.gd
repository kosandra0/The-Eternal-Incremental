class_name IdleService
extends RefCounted
## Offline rewards from a snapshot and a formula. No fast-forwarded combat. Reports can be claimed once.

var game: Node
var state: PlayerState
var _coins_ps: BigNum = BigNum.ZERO
var _xp_ps: BigNum = BigNum.ZERO
var _samples := 0


func _init(g: Node) -> void:
	game = g
	state = g.state
	if state.snapshot.get("coins_ps") is BigNum:
		_coins_ps = state.snapshot.coins_ps
		_xp_ps = state.snapshot.xp_ps
		_samples = 3


## Feed one finished main-mode wave: rewards earned and simulation seconds spent.
func record_wave(coins: BigNum, xp: BigNum, seconds: float) -> void:
	if seconds <= 0.5:
		return
	var c := coins.mulf(1.0 / seconds)
	var x := xp.mulf(1.0 / seconds)
	var k := 1.0 / minf(5.0, _samples + 1.0)
	_coins_ps = _coins_ps.mulf(1.0 - k).add(c.mulf(k))
	_xp_ps = _xp_ps.mulf(1.0 - k).add(x.mulf(k))
	_samples += 1


func reset_rates() -> void:
	_coins_ps = BigNum.ZERO
	_xp_ps = BigNum.ZERO
	_samples = 0


func coins_per_second() -> BigNum:
	return _coins_ps


func efficiency() -> float:
	var o: Dictionary = Content.balance.offline
	return minf(o.max_efficiency, float(o.base_efficiency) + game.stats.mods.sum("offline_eff"))


func cap_hours() -> float:
	var o: Dictionary = Content.balance.offline
	return minf(o.max_cap_hours, float(o.base_cap_hours) + game.stats.mods.sum("offline_cap"))


func take_snapshot(now: int = -1) -> void:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	state.snapshot = {"id": "%s-%d-%d" % [state.save_id, now, state.stat_int("offline_claims")], "time": now, "coins_ps": _coins_ps, "xp_ps": _xp_ps, "wave": state.wave,
		"version": int(Content.balance.offline.version), "balance": int(Content.balance.balance_version)}


## Pure calculation. `elapsed` in seconds of real time.
func calculate(elapsed: float) -> Dictionary:
	var cap := cap_hours() * 3600.0
	var used := clampf(elapsed, 0.0, cap)
	var eff := efficiency()
	var m: ModifierSet = game.stats.mods
	var r := {"elapsed": elapsed, "used": used, "capped": elapsed > cap, "efficiency": eff, "cap_hours": cap_hours(), "rewards": {}, "research": [], "expeditions": 0}
	var snap := state.snapshot
	var cps: BigNum = snap.get("coins_ps", BigNum.ZERO)
	var xps: BigNum = snap.get("xp_ps", BigNum.ZERO)
	r.rewards["coins"] = cps.mulf(used * eff).floorb()
	r.rewards["fighter_xp"] = xps.mulf(used * eff * float(Content.balance.offline.xp_share) * (1.0 + m.sum("offline_xp"))).floorb()
	var mats: Dictionary = game.build.outpost_per_minute()
	for k: String in mats:
		r.rewards[k] = BigNum.of(mats[k] * used / 60.0 * m.totalf("offline_materials")).floorb()
	for k: String in r.rewards.keys():
		if (r.rewards[k] as BigNum).is_zero():
			r.rewards.erase(k)
	return r


## Builds the report for the time since the last snapshot, or {} when there is nothing to report.
## Seconds away that are worth a report.
const SHORTEST := 20.0

func prepare(now: int = -1) -> Dictionary:
	if now < 0:
		now = int(Time.get_unix_time_from_system())
	var snap := state.snapshot
	if snap.is_empty() or snap.id in state.claimed_snapshots:
		return {}
	var elapsed := float(now - int(snap.time))
	if elapsed < 0.0:
		# The clock moved backwards. Keep progress, grant nothing, start again from now.
		if -elapsed > float(Content.balance.offline.max_future_skew):
			state.bump("clock_anomalies")
		take_snapshot(now)
		return {}
	if elapsed < SHORTEST:
		return {}
	var r := calculate(elapsed)
	r["id"] = snap.id
	return r


## Grants a prepared report exactly once.
func claim(report: Dictionary) -> bool:
	if report.is_empty() or report.id in state.claimed_snapshots:
		return false
	state.claimed_snapshots.append(report.id)
	while state.claimed_snapshots.size() > 20:
		state.claimed_snapshots.pop_front()
	for k: String in report.rewards:
		game.economy.grant(k, report.rewards[k], "offline")
	state.bump("offline_claims")
	game.tracker.restart()
	state.stats["offline_seconds"] = float(state.stats.get("offline_seconds", 0.0)) + float(report.used)
	take_snapshot()
	return true
