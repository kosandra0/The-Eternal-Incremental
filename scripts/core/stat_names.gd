class_name StatNames
extends RefCounted
## Player-facing names for modifier keys. One place, so tooltips always match the maths.

const FLAT := {"offline_cap": " h", "deploy": "", "extra_plot": "", "mining_workers": "", "expedition_teams": "", "expedition_size": "",
	"start_wave": " waves", "start_levels": " levels"}
const NAMES := {
	"dmg:all": "All damage", "hp:all": "Fighter health", "aspd:all": "Attack speed", "crit:all": "Critical chance",
	"critdmg:all": "Critical damage", "cdr:all": "Ability recharge", "range:all": "Range", "pen:all": "Armour ignored",
	"ability:all": "Ability power", "guard:all": "Damage reduction", "dmg:ranged": "Ranged damage", "dmg:elemental": "Elemental damage",
	"dmg_boss": "Damage to bosses", "dmg_opener": "Damage to healthy enemies", "dmg_finisher": "Damage to wounded enemies",
	"resist_pen": "Resistance ignored", "mark_power": "Mark bonus", "burn_power": "Burn and Poison", "chill_power": "Chill strength",
	"heal_power": "Healing", "buff_power": "Buff strength", "device_power": "Device power", "execute_power": "Execute bonus",
	"summon_power": "Summon power", "summon_life": "Summon duration", "companion_power": "Companion power", "debuff_power": "Debuff strength",
	"status_dur": "Status duration", "lane_dmg": "Lane damage", "synergy_power": "Formation bonuses", "hp:front": "Front-row health",
	"sdmg:all": "Structure damage", "srate:all": "Structure speed", "srange:all": "Structure range", "splash:structure": "Structure splash area",
	"tower_slow": "Frost Tower chill", "station_heal": "Healing Station output", "banner_power": "Banner bonus", "outpost_output": "Outpost output",
	"gate_hp": "Gate health", "gate_regen": "Gate regeneration", "gate_regen_pct": "Gate regeneration", "coin_gain": "Coins", "wave_bonus": "Wave bonus",
	"material_gain": "Materials", "drop_rate": "Item finds", "xp_gain": "Fighter XP", "mastery_gain": "Mastery gain", "research_speed": "Research speed",
	"research_cost": "Research cost", "offline_eff": "Offline efficiency", "offline_cap": "Offline limit", "offline_materials": "Offline materials",
	"offline_xp": "Offline Fighter XP", "expedition_reward": "Expedition rewards", "expedition_speed": "Expedition speed", "expedition_xp": "Expedition XP",
	"expedition_teams": "Expedition teams", "expedition_size": "Travellers per team", "expedition_safety": "Safety on expeditions", "expedition_finds": "Finds on expeditions", "mining_output": "Mining output", "mining_capacity": "Mining storage", "mining_workers": "Mining workers",
	"boss_reward": "Boss rewards", "endless_tokens": "Endless Tokens", "survival_reward": "Survival rewards", "challenge_reward": "Challenge rewards",
	"seed_gain": "Renewal Seeds", "sigil_gain": "Ancient Sigils", "eternal_gain": "Eternal Essence", "seed_power": "Strength of earned seeds",
	"item_power": "Item power", "relic_power": "Relic power", "echo_gain": "Echoes", "revive_speed": "Recovery speed", "deploy": "Deployment slots",
	"extra_plot": "Structure plots per lane", "start_wave": "Rebirth starting wave", "start_levels": "Rebirth starting level", "keep_upgrades": "Upgrade ranks kept",
	"dmg_power": "Damage exponent", "coin_power": "Coin exponent", "auto_upgrades": "Automatic upgrades", "auto_levels": "Automatic levelling",
	"auto_retry": "Automatic retry", "auto_expeditions": "Automatic expeditions", "auto_salvage": "Automatic salvage",
	"auto_build": "Automatic building", "auto_evolve": "Automatic evolution", "auto_forge": "Automatic gear improvement", "auto_research": "Automatic research",
	"auto_policy": "Separate reserves", "tower_dmg": "Structure damage", "crit_hit": "Critical hits", "plain_hit": "Hits that are not critical", "collection_power": "Damage per 25 fighters owned", "dmg_phase": "Damage to bosses below half health"}
const PREFIX := {"dmg": "damage", "hp": "health", "aspd": "attack speed", "crit": "critical chance", "critdmg": "critical damage",
	"cdr": "ability recharge", "pen": "armour ignored", "guard": "damage absorbed", "ability": "ability power", "splash": "splash area",
	"sdmg": "damage", "cost": "cost", "dmg_mode": "damage in"}
const REDUCES := ["cost", "research_cost"]


static func name_of(key: String) -> String:
	var k := key.trim_prefix("x:")
	if NAMES.has(k):
		return NAMES[k]
	var p := k.split(":")
	if p.size() == 2:
		if p[0] == "cost":
			return {"level": "Fighter level cost", "structure": "Structure cost", "recruit": "Recruit cost"}.get(p[1], p[1].capitalize() + " cost")
		if p[0] in ["dmg_mode", "trial_reward"]:
			return ("Damage in " if p[0] == "dmg_mode" else "Rewards from ") + str(Content.modes.get(p[1], {}).get("name", p[1].capitalize()))
		return "%s %s" % [p[1].replace("_", " ").capitalize(), PREFIX.get(p[0], p[0])]
	return k.capitalize()


static func is_reduction(key: String) -> bool:
	return key.begins_with("cost:") or key == "research_cost"


static func describe(key: String, value: float) -> String:
	var n := name_of(key)
	if key.begins_with("x:"):
		return "%s ×%s" % [n, NumberFormat.f(1.0 + value, 2)]
	if key.begins_with("auto_"):
		return n
	var k := key
	if FLAT.has(k):
		return "%s %s%s%s" % [n, "+" if value >= 0 else "−", NumberFormat.f(absf(value), 1), FLAT[k]]
	var s := "−" if (value < 0.0) != is_reduction(key) else "+"
	return "%s %s%s" % [n, s, NumberFormat.percent(absf(value))]
