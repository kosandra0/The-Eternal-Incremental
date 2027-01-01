class_name Pages
extends RefCounted
## Every page of the side panel, sorted into six groups. A page is a screen script plus the view it starts with.

## group id -> [name, icon, page ids]
const GROUPS := {
	"battle": ["Battle", "grp_battle", ["battle", "lanes", "plans", "orders"]],
	"army": ["Army", "grp_army", ["fighters", "formation", "items", "synergies", "recruit"]],
	"growth": ["Growth", "grp_growth", ["upgrades", "research", "buildings", "headquarters", "automation"]],
	"world": ["World", "grp_world", ["events", "wayside", "realms", "modes", "expeditions", "mining", "restoration"]],
	"progress": ["Progress", "grp_progress", ["profile", "statistics", "prestige", "journal", "codex", "achievements"]],
	"system": ["System", "grp_system", ["help", "settings", "themes", "packs", "mods", "practice", "updates", "account"]]}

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
	"help": ["Guide", "guide_screen", {}]}

## page id -> [icon, one line that says what the page is for]
const INFO := {
	"battle": ["pg_battle", "The fight in numbers: damage, threats and every lane at a glance."],
	"lanes": ["pg_lanes", "Three roads lead to the gate. See who holds which, and how well."],
	"formation": ["pg_formation", "Place your fighters by click or drag. The front row meets the enemy first."],
	"plans": ["pg_plans", "Each plan gives something and costs something."],
	"orders": ["pg_orders", "Say once what shall happen, and it happens without you."],
	"events": ["pg_events", "Festivals with goals and a stall of their own. Take part, and your play counts."],
	"wayside": ["pg_wayside", "Travellers stop at the gate and offer something. The battle goes on meanwhile."],
	"fighters": ["nav_fighters", "Level, evolve and equip your fighters, and hire new ones."],
	"recruit": ["pg_recruit", "Blow the horn and see who answers. Echoes of known fighters raise their rank."],
	"items": ["nav_items", "Everything your fighters wear, the workshop and the relics."],
	"synergies": ["pg_synergies", "Fighters who stand together give bonuses. See which ones work now."],
	"upgrades": ["nav_upgrades", "Permanent training, bought with Coins. It counts for every fighter, now and later."],
	"research": ["nav_research", "Studies go on while you fight and while you are away."],
	"buildings": ["nav_buildings", "Structures beside the road fight and help. Move them like your fighters."],
	"headquarters": ["nav_headquarters", "The houses behind the gate. Each opens or strengthens a part of the game."],
	"automation": ["pg_automation", "Let the outpost do the routine work."],
	"realms": ["pg_realms", "The lands along the road, and what each of them asks of you."],
	"modes": ["nav_modes", "Other battles with rules and prizes of their own."],
	"expeditions": ["pg_expeditions", "Fighters from the reserve travel and bring back what they find."],
	"mining": ["pg_mining", "Claims in the hills that give materials by the hour."],
	"restoration": ["pg_restoration", "Rebuild the world with what you earned. It stays through every reset."],
	"prestige": ["nav_prestige", "Begin again with permanent strength. See what you keep before you decide."],
	"journal": ["nav_journal", "The story of your road, turning point by turning point."],
	"codex": ["pg_codex", "Every enemy, boss, fighter and realm you have met."],
	"achievements": ["pg_achievements", "Goals with a prize each."],
	"profile": ["pg_profile", "Your commander: name, rank, title and banner."],
	"statistics": ["pg_statistics", "Every number of your journey, with charts."],
	"settings": ["nav_settings", "Picture, sound, controls and comfort."],
	"themes": ["pg_themes", "Colours and button styles of the interface."],
	"packs": ["pg_packs", "Free expansions: new fighters, realms and relics."],
	"mods": ["pg_mods", "Changes made by players, switched on and off here."],
	"practice": ["pg_practice", "Try anything without touching your real save."],
	"updates": ["pg_updates", "What changed in every version."],
	"account": ["pg_account", "Your save: backups, export and import."],
	"help": ["pg_help", "Ask anything. The hand shows you where it is and how it is done."]}


static func group_of(page: String) -> String:
	for g: String in GROUPS:
		if page in GROUPS[g][2]: return g
	return ""


static func make(page: String, arg: Variant = null) -> Screen:
	var p: Array = ALL[page]
	var sc: Screen = (load("res://scripts/ui/screens/%s.gd" % p[1]) as GDScript).new()
	sc.arg = arg
	for k: String in p[2]: sc.set(k, p[2][k])
	sc.icon_id = INFO[page][0]
	sc.about = INFO[page][1]
	return sc
