class_name WaveDef
extends RefCounted
## A fully resolved encounter. Built by EncounterDirector, consumed by CombatSim.

var index := 1
var realm := 0
var spawns: Array = []			# [time, enemy id, lane]
var bosses: Array = []			# boss ids
var hp: BigNum
var dmg: BigNum
var coins: BigNum
var xp: BigNum
var clear_bonus: BigNum
var hp_scale := 1.0
var armour_add := 0.0
var speed_mult := 1.0
var modifiers: Dictionary = {}
# tactics: what a wave does beside being strong (data/waves/bands.json, "rules")
var ward := 0.0					# shield of every enemy as a share of its health
var attuned: Array = []			# [element shrugged off, element feared]
var frenzy := 0.0				# extra pace below half health
var regrowth := 0.0				# share of health that returns every second
var title: Dictionary = {}		# what the elites of this wave are called and can do
var led := 0.0					# damage kept off the others while an elite stands
