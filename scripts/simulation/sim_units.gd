class_name SimUnits
extends RefCounted
## Plain state records used by CombatSim. No scene nodes, no signals.

## Status slots shared by enemies and fighters.
enum St { BURN, CHILL, FREEZE, SHOCK, POISON, MARK, ARMOUR_BREAK, WEAKEN, VULN, ROOT, SILENCE, COUNT }
const ST_NAMES := ["burn", "chill", "freeze", "shock", "poison", "mark", "armour_break", "weaken", "vulnerability", "root", "silence"]


static func st_index(id: String) -> int:
	return ST_NAMES.find(id)


class Fighter:
	extends RefCounted
	var id := ""
	var st: FighterStats
	var lane := 0
	var slot := 0
	var pos := Vector2.ZERO
	var path_s := 0.0
	var front := false
	var ranged := true
	var hp: BigNum
	var max_hp: BigNum
	var alive := true
	var revive := 0.0
	var cd := 0.0
	var ab: PackedFloat32Array = [0.0, 0.0]
	var target: Enemy = null
	var retarget := 0.0
	var blocking := 0
	var haste_t := 0.0
	var haste_a := 0.0
	var dmgbuff_t := 0.0
	var dmgbuff_a := 0.0
	var crit_t := 0.0
	var crit_a := 0.0
	var guard_t := 0.0
	var guard_a := 0.0
	var shield: BigNum = BigNum.ZERO
	var shield_t := 0.0
	var riposte_t := 0.0
	var riposte_c := 0.0
	var riposte_cd := 0.0
	var chill_t := 0.0
	var chill_a := 0.0
	var root_t := 0.0
	var weaken_t := 0.0
	var weaken_a := 0.0
	var comp_cd := 0.0
	var dealt: BigNum = BigNum.ZERO
	var taken: BigNum = BigNum.ZERO
	var healed: BigNum = BigNum.ZERO
	var kills := 0
	var aura_dmg := 0.0
	var aura_guard := 0.0
	var aura_cdr := 0.0
	var kin := 0				# comrades of the same element
	var company := 0			# comrades in the lane
	var streak := 0.0			# kills this wave
	var ramp := 0.0
	var last_hit := 0
	var swings := 0
	var crit_cd := 0.0
	var ward := 0				# blows that will do nothing
	var saved := false			# last stand used this wave
	var view_id := 0


class Enemy:
	extends RefCounted
	var uid := 0
	var id := ""
	var def: Dictionary
	var boss := false
	var elite := false
	var air := false
	var support := false
	var dummy := false
	var lane := 0
	var s := 0.0
	var lat := 0.0
	var pos := Vector2.ZERO
	var prev := Vector2.ZERO
	var hp: BigNum
	var max_hp: BigNum
	var frac := 1.0
	var dmg: BigNum
	var speed := 1.0
	var interval := 1.0
	var armour := 0.0
	var resist: Dictionary
	var shield: BigNum = BigNum.ZERO
	var shield_max: BigNum = BigNum.ZERO
	var st_t: PackedFloat32Array = []
	var st_p: PackedFloat32Array = []
	var burn_dps: BigNum = BigNum.ZERO
	var poison_dps: BigNum = BigNum.ZERO
	var dot_src: Fighter = null
	var blocker: Fighter = null
	var at_gate := false
	var cd := 0.0
	var ab_cd := 0.0
	var tell := 0.0
	var special_t := 0.0		# reflect / evade / burrow window
	var haste := 0.0
	var haste_t := 0.0
	var alive := true
	var moving := true
	var reward := 1.0
	var minion := false
	var children := 0
	var parent: Enemy = null
	var brain: BossBrain = null
	# what later kinds and titled elites can do; copied from their data when they enter
	var title := ""
	var lore := 1.0				# damage of fighters against this kind, from field notes
	var rise := 0.0				# share of health it gets up with, once
	var risen := false
	var facet := 0.0			# most of its health one hit of a fighter may take
	var cover: Dictionary = {}	# damage kept off others near it
	var burst := 0.0
	var leech := 0.0
	var steady := false
	var adapt := 0.0
	var adapt_to := ""
	var scale := 1.0

	func targetable() -> bool:
		return alive and not (special_t > 0.0 and def.has("ability") and def.ability.type == "burrow")

	func has(st: int) -> bool:
		return st_t[st] > 0.0


class Structure:
	extends RefCounted
	var key := ""
	var def: Dictionary
	var level := 1
	var lane := 0
	var plot := 0
	var pos := Vector2.ZERO
	var dmg: BigNum = BigNum.ZERO
	var interval := 1.0
	var range := 10.0
	var splash := 0.0
	var fx: Dictionary = {}				# numbers of its master craft
	var power := 1.0
	var policy := 0
	var cd := 0.0
	var slow_t := 0.0
	var slow_a := 0.0
	var target: Enemy = null
	var dealt: BigNum = BigNum.ZERO


class Summon:
	extends RefCounted
	var uid := 0
	var kind := ""
	var owner: Fighter
	var home: Structure			# set instead of owner when a structure called it
	var pos := Vector2.ZERO
	var coef := 1.0
	var interval := 1.0
	var range := 7.0
	var life := 10.0
	var cd := 0.3


class Zone:
	extends RefCounted
	var uid := 0
	var pos := Vector2.ZERO
	var radius := 3.0
	var life := 4.0
	var dps: BigNum
	var tick := 0.0


class Pending:
	extends RefCounted
	var t := 0.0
	var fn: Callable
