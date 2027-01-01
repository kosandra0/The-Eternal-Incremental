class_name Pages
extends RefCounted
## Every page of the side panel, sorted into six groups. A page is a screen script plus the view it starts with.

## group id -> [name, icon, page ids]
const GROUPS := {
	"battle": ["Battle", "nav_formation", ["battle", "lanes", "formation", "plans", "orders"]],
	"army": ["Army", "nav_fighters", ["fighters", "recruit", "items", "synergies"]],
	"growth": ["Growth", "nav_upgrades", ["upgrades", "research", "buildings", "headquarters", "automation"]],
	"world": ["World", "nav_modes", ["events", "wayside", "realms", "modes", "expeditions", "mining", "restoration"]],
	"progress": ["Progress", "nav_journal", ["profile", "statistics", "prestige", "journal", "codex", "achievements"]],
	"system": ["System", "nav_settings", ["settings", "themes", "packs", "mods", "practice", "updates", "account", "help"]]}

## page id -> [label, screen script, {member: value} set before the first build]
const ALL := {
	"battle": ["Battlefield", "battle_screen", {}],
	"lanes": ["Lanes", "lanes_screen", {}],
	"formation": ["Formation", "formation_screen", {}],
	"plans": ["Plans", "plans_screen", {}],
	"orders": ["Orders", "orders_screen", {}],
	"events": ["Events", "events_screen", {}],
	"wayside": ["Visitors", "wayside_screen", {}],
	"fighters": ["Fighters", "fighters_screen", {}],
	"recruit": ["Calls", "recruit_screen", {}],
	"items": ["Gear", "items_screen", {}],
	"synergies": ["Synergies", "synergies_screen", {}],
	"upgrades": ["Upgrades", "upgrades_screen", {}],
	"research": ["Research", "research_screen", {}],
	"buildings": ["Buildings", "buildings_screen", {}],
	"headquarters": ["Outpost", "headquarters_screen", {}],
	"automation": ["Automation", "upgrades_screen", {"only": "Automation"}],
	"realms": ["Realms", "realms_screen", {}],
	"modes": ["Modes", "modes_screen", {}],
	"expeditions": ["Expeditions", "expeditions_screen", {}],
	"mining": ["Mining", "modes_screen", {"only": "Mining"}],
	"restoration": ["Restoration", "restoration_screen", {}],
	"prestige": ["Renewal", "prestige_screen", {}],
	"journal": ["Journal", "journal_screen", {"only": "Journal"}],
	"codex": ["Codex", "journal_screen", {"only": "Codex"}],
	"achievements": ["Achievements", "journal_screen", {"only": "Goals"}],
	"profile": ["Profile", "profile_screen", {}],
	"statistics": ["Statistics", "statistics_screen", {}],
	"settings": ["Settings", "settings_screen", {}],
	"themes": ["Themes", "themes_screen", {}],
	"packs": ["Expansions", "packs_screen", {}],
	"mods": ["Mods", "mods_screen", {}],
	"practice": ["Practice", "practice_screen", {}],
	"updates": ["Update log", "updates_screen", {}],
	"account": ["Account", "settings_screen", {"only": "Save"}],
	"help": ["Help", "journal_screen", {"only": "Help"}]}


static func group_of(page: String) -> String:
	for g: String in GROUPS:
		if page in GROUPS[g][2]: return g
	return ""


static func make(page: String, arg: Variant = null) -> Screen:
	var p: Array = ALL[page]
	var sc: Screen = (load("res://scripts/ui/screens/%s.gd" % p[1]) as GDScript).new()
	sc.arg = arg
	for k: String in p[2]: sc.set(k, p[2][k])
	return sc
