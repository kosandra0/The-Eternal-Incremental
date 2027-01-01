class_name Targeting
extends RefCounted
## Target policies. Strongest and Weakest compare current health.

enum { FIRST, LAST, STRONGEST, WEAKEST, NEAREST, BOSS, ARMOURED, SUPPORT, MARKED }
const NAMES := ["First", "Last", "Strongest", "Weakest", "Nearest", "Boss", "Armoured", "Support", "Marked"]
const HELP := ["Furthest along the route", "Nearest the entrance", "Most current health", "Least current health", "Closest to this fighter",
	"Bosses and elites first", "Highest armour first", "Healers, callers and disruptors first", "Your manual mark first"]


static func from_name(n: String) -> int:
	return maxi(0, NAMES.find(n.capitalize()))
