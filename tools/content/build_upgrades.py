"""Builds data/upgrades/catalogue.json from Appendix A of the implementation specification.

Usage: python -I tools/content/build_upgrades.py <spec.md> <out.json>

The 4800 seed rows are the product of 50 families x 8 branches x 12 ranks. This tool verifies that claim row by
row, keeps every stable ID derivable (UPG-<FAM>-B<branch>-T<rank>), and joins the seeds to the gameplay mapping
below. Combinations the game cannot give a real effect are rejected here and listed in the output.
"""
import json, re, sys, collections

RX = re.compile(r"- \*\*(UPG-(\w+)-B(\d+)-T(\d+)) — (.+?): (.+?) — Rank (\d+)\.\*\* Scope=`(.+?)`; effect=`(.+?)`; effect variant=`(.+?)`; family curve=`(.+?)`; branch curve=`(.+?)`; rank rule: cost multiplier ([\d.]+)×([\d.]+)\^(\d+); example effect coefficient ([\d.]+) .*?Prerequisite=`(.+?)`; branch gate=`(.+?)`; synergy=`(.+?)` plus `(.+?)`\. Design intent: (.+?) Validation:")

F = "fighter"; S = "structure"; Q = "squad"; A = "account"; M = "mode"; P = "prestige"
# family: (category, currency, base cost, primary stat, primary/rank, secondary stat, secondary/rank, combat?, unlock, synergy condition)
MAP = {
 "ARC": (F,"coins",25,"dmg:archer",.07,"crit:archer",.008,1,{"fighter":"FTR-003"},{"row":"back","n":3}),
 "CRB": (F,"coins",4e2,"dmg:crossbow",.07,"pen:crossbow",.02,1,{"fighter":"FTR-004"},{"family":"vanguard","n":1}),
 "RNG": (F,"coins",2.5e3,"mark_power",.05,"dmg:ranger",.06,1,{"fighter":"FTR-005"},{"family":"assassin","n":1}),
 "VAN": (F,"coins",15,"dmg:vanguard",.07,"hp:vanguard",.06,1,{"wave":1},{"row":"front","n":2}),
 "SWD": (F,"coins",1e2,"dmg:swordsman",.07,"aspd:swordsman",.02,1,{"fighter":"FTR-002"},{"row":"front","n":2}),
 "GRD": (F,"coins",6e2,"guard:guardian",.02,"hp:guardian",.07,1,{"wave":15},{"family":"healer","n":1}),
 "MAG": (F,"coins",60,"dmg:mage",.07,"ability:mage",.04,1,{"fighter":"FTR-006"},{"element":"Arcane","n":2}),
 "PYR": (F,"coins",1.5e3,"burn_power",.08,"dmg:pyromancer",.06,1,{"fighter":"FTR-007"},{"family":"alchemist","n":1}),
 "FRO": (F,"coins",9e2,"chill_power",.03,"dmg:frost",.07,1,{"fighter":"FTR-008"},{"family":"stormcaller","n":1}),
 "STM": (F,"coins",1e4,"dmg:stormcaller",.07,"aspd:stormcaller",.02,1,{"fighter":"FTR-009"},{"family":"frost","n":1}),
 "HIL": (F,"coins",1.5e2,"heal_power",.08,"hp:healer",.07,1,{"fighter":"FTR-010"},{"row":"front","n":2}),
 "BRD": (F,"coins",2e4,"buff_power",.04,"cdr:bard",.015,1,{"fighter":"FTR-011"},{"deployed":6}),
 "ENG": (F,"coins",5e3,"device_power",.08,"dmg:engineer",.07,1,{"fighter":"FTR-012"},{"structures":2}),
 "ART": (F,"coins",6e4,"dmg:artillerist",.07,"splash:artillerist",.03,1,{"fighter":"FTR-013"},{"family":"frost","n":1}),
 "ASN": (F,"coins",1.5e5,"execute_power",.08,"crit:assassin",.01,1,{"fighter":"FTR-014"},{"family":"ranger","n":1}),
 "DUE": (F,"coins",5e5,"dmg:duelist",.07,"critdmg:duelist",.04,1,{"fighter":"FTR-015"},{"family":"warden","n":1}),
 "SUM": (F,"coins",5e6,"summon_power",.08,"summon_life",.03,1,{"fighter":"FTR-016"},{"element":"Nature","n":3}),
 "BST": (F,"coins",2e7,"companion_power",.08,"dmg:beast_keeper",.06,1,{"fighter":"FTR-017"},{"element":"Nature","n":3}),
 "ALC": (F,"coins",1.5e6,"debuff_power",.04,"dmg:alchemist",.07,1,{"fighter":"FTR-018"},{"family":"pyromancer","n":1}),
 "WRD": (F,"coins",1e8,"dmg_boss",.06,"dmg:warden",.07,1,{"fighter":"FTR-019"},{"family":"duelist","n":1}),
 "TWR": (S,"timber",20,"sdmg:archer_tower",.08,"srate:all",.015,1,{"structure":"archer_tower"},{"structures":3}),
 "BAL": (S,"iron",30,"sdmg:ballista",.08,"srange:all",.015,1,{"structure":"ballista"},{"structure":"banner_post"}),
 "CAN": (S,"stone",40,"sdmg:cannon_tower",.08,"splash:structure",.03,1,{"structure":"cannon_tower"},{"structure":"frost_tower"}),
 "ARC2":(S,"arcane_dust",12,"sdmg:arcane_tower",.08,"srate:all",.015,1,{"structure":"arcane_tower"},{"element":"Arcane","n":2}),
 "ICE": (S,"stone",35,"tower_slow",.03,"sdmg:frost_tower",.08,1,{"structure":"frost_tower"},{"structure":"arcane_tower"}),
 "MED": (S,"timber",45,"station_heal",.08,"gate_regen",.05,1,{"structure":"healing_station"},{"family":"healer","n":1}),
 "BAN": (S,"timber",40,"banner_power",.04,"srange:all",.015,1,{"structure":"banner_post"},{"deployed":5}),
 "TRP": (S,"iron",25,"sdmg:trap_workshop",.08,"gate_hp",.05,1,{"structure":"trap_workshop"},{"structure":"frost_tower"}),
 "ECO": (S,"timber",30,"outpost_output",.08,"material_gain",.03,0,{"structure":"resource_outpost"},{"hq":["mining_workshop",3]}),
 "LAN": (Q,"coins",3e3,"lane_dmg",.05,"hp:all",.04,1,{"lanes":2},{"lanes_manned":2}),
 "FOR": (Q,"coins",8e2,"synergy_power",.03,"hp:all",.04,1,{"hq":["formation_hall",1]},{"synergies":2}),
 "ELE": (Q,"arcane_dust",20,"dmg:elemental",.05,"resist_pen",.015,1,{"wave":25},{"elements":4}),
 "CRI": (A,"coins",2e2,"critdmg:all",.05,"crit:all",.006,1,{"wave":8},{"family":"assassin","n":1}),
 "SPD": (A,"coins",3e2,"aspd:all",.02,"cdr:all",.01,1,{"wave":11},{"family":"bard","n":1}),
 "RNG2":(A,"coins",5e2,"range:all",.015,"dmg:ranged",.04,1,{"wave":18},{"row":"back","n":3}),
 "XP1": (A,"fighter_xp",40,"xp_gain",.07,"mastery_gain",.05,0,{"hq":["training_grounds",1]},{"deployed":5}),
 "CIN": (A,"coins",50,"coin_gain",.06,"wave_bonus",.06,0,{"wave":3},{"structure":"resource_outpost"}),
 "MAT": (A,"stone",25,"material_gain",.06,"drop_rate",.03,0,{"wave":14},{"hq":["smithy",2]}),
 "RES": (A,"arcane_dust",15,"research_speed",.06,"research_cost",.015,0,{"hq":["research_lodge",1]},{"hq":["observatory",1]}),
 "OFF": (A,"essence",10,"offline_eff",.02,"offline_materials",.04,0,{"wave":22},{"structure":"resource_outpost"}),
 "DUR": (A,"essence",15,"offline_cap",.5,"offline_eff",.01,0,{"wave":35},{"hq":["resource_garden",3]}),
 "EXP": (M,"arcane_dust",18,"expedition_reward",.07,"expedition_speed",.02,0,{"hq":["expedition_gate",1]},{"hq":["expedition_gate",5]}),
 "MIN": (M,"iron",20,"mining_output",.08,"mining_capacity",.08,0,{"hq":["mining_workshop",1]},{"family":"engineer","n":1}),
 "BOS": (M,"boss_sigils",2,"boss_reward",.06,"dmg_boss",.03,0,{"wave":11},{"family":"warden","n":1}),
 "END": (M,"endless_tokens",5,"endless_tokens",.07,"dmg_mode:endless",.06,0,{"mode":"endless"},{"deployed":6}),
 "SUR": (M,"survival_marks",5,"survival_reward",.07,"dmg_mode:survival",.06,0,{"mode":"survival"},{"family":"healer","n":1}),
 "CHL": (M,"challenge_tokens",2,"challenge_reward",.07,"dmg_mode:challenge",.06,0,{"mode":"challenge"},{"elements":4}),
 "PRE": (P,"renewal_seeds",2,"seed_gain",.06,"coin_gain",.06,0,{"rebirths":1},{"rebirths":5}),
 "ASC": (P,"ancient_sigils",1,"sigil_gain",.06,"dmg:all",.08,0,{"ascensions":1},{"ascensions":3}),
 "TRN": (P,"eternal_essence",1,"eternal_gain",.06,"dmg:all",.12,0,{"transcendences":1},{"transcendences":2}),
}
NAMES = {"ARC2": "ARC2"}
# Families added in 1.1.0. They are not part of the seed list; the long road opens them.
# id: (name, scope, effect, curve, synergy name, intent) + a MAP row
EXTRA = {
 "COL": ("Company Roll", "Squad:Collection", "collection_power", "bounded", "Full Table", "Every recruited fighter adds to the damage of those on the field.",
         (Q,"essence",30,"collection_power",.04,"hp:all",.04,1,{"wave":101},{"deployed":8})),
 "PHS": ("Phase Breaking", "Squad:Bosses", "phase_damage", "bounded", "Boss Mastery", "Hit bosses harder once they fall below half health.",
         (Q,"boss_sigils",4,"dmg_phase",.05,"dmg_boss",.04,1,{"wave":251},{"family":"duelist","n":1})),
 "RST": ("Restorer's Craft", "Structure:All", "structure_damage", "linear_soft", "Mended Works", "Carry what the restoration teaches into every structure.",
         (S,"stone",900,"sdmg:all",.06,"gate_hp",.05,1,{"wave":4001},{"structures":4})),
 "CNV": ("Long Road Ledger", "Account:Waves", "wave_income", "income_curve", "Reward Loop", "Turn cleared waves into larger bonuses and faster mastery.",
         (A,"coins",1e6,"wave_bonus",.06,"mastery_gain",.05,0,{"wave":1001},{"structure":"resource_outpost"})),
 "VET": ("Veteran Terms", "Mode:Contracts", "contract_reward", "bounded", "Kept Word", "Better pay from contracts and hunts.",
         (M,"contract_seals",3,"trial_reward:contracts",.05,"dmg_mode:contracts",.06,0,{"mode":"contracts"},{"elements":4})),
 "RFT": ("Rift Warding", "Mode:Rift Defense", "rift_reward", "bounded", "Three Roads", "Hold rifts longer and carry more shards home.",
         (M,"rift_shards",4,"trial_reward:rift",.05,"dmg_mode:rift",.06,0,{"mode":"rift"},{"lanes_manned":3})),
 "DLV": ("Delve Lore", "Mode:Relic Delves", "delve_reward", "bounded", "Torch and Rope", "Read the old rooms before they read you.",
         (M,"relic_fragments",8,"trial_reward:delve",.05,"dmg_mode:delve",.06,0,{"mode":"delve"},{"family":"assassin","n":1})),
 "CHR": ("Chronal Practice", "Mode:Chrono Citadel", "citadel_reward", "bounded", "Borrowed Hour", "Climb higher before the hour runs out.",
         (M,"chronal_marks",4,"trial_reward:citadel",.05,"dmg_mode:citadel",.06,0,{"mode":"citadel"},{"family":"chronomancer","n":1})),
 "CEL": ("Celestial Charts", "Mode:Celestial Expedition", "celestial_reward", "linear_soft", "Clear Night", "Chart the constellations and bring some of their light back.",
         (M,"star_charts",4,"expedition_reward",.07,"dmg:celestial",.07,0,{"wave":25001},{"family":"celestial","n":1})),
 "GNT": ("Gauntlet Oath", "Mode:Eternal Gauntlet", "gauntlet_reward", "bounded", "No Pause", "Swear to the count, and the count pays more.",
         (M,"eternal_sigils",2,"trial_reward:gauntlet",.05,"dmg_mode:gauntlet",.06,0,{"mode":"gauntlet"},{"family":"warden","n":1})),
}


def main(spec, out):
    lines = open(spec, encoding="utf8").read().split("\n")
    fam, br, n = collections.OrderedDict(), collections.OrderedDict(), 0
    seen = set()
    for l in lines:
        if not l.startswith("- **UPG-"):
            continue
        m = RX.match(l)
        assert m, l[:120]
        uid, f, b, t, title, bname, rank, scope, eff, var, fcurve, bcurve, c0, g, ex, coef, pre, gate, syn, syn2, intent = m.groups()
        assert uid not in seen; seen.add(uid)
        assert int(t) == int(rank) == int(ex) + 1
        assert abs(float(coef) - (1 + .07 * int(rank))) < 1e-9
        assert int(t) == 1 or pre == f"UPG-{f}-B{b}-T{int(t)-1:02d}", uid
        n += 1
        fam.setdefault(f, dict(id=f, name=title, scope=scope, effect=eff, curve=fcurve, synergy_name=syn,
                               intent=intent.split(". ")[0] + "."))
        br.setdefault(int(b), dict(id=int(b), name=bname, variant=var, curve=bcurve, gate=gate, tag=syn2,
                                   intent=intent.split(". ", 1)[1]))
        br[int(b)].setdefault("growth", {})[int(rank)] = float(g)
    assert n == 4800 and len(fam) == 50 and len(br) == 8, (n, len(fam), len(br))
    assert set(fam) == set(MAP)
    for k, (name, scope, eff, curve, syn, intent, row) in EXTRA.items():
        assert k not in fam
        fam[k] = dict(id=k, name=name, scope=scope, effect=eff, curve=curve, synergy_name=syn, intent=intent)
        MAP[k] = row
    for k, v in fam.items():
        cat, cur, base, p, pr, s, sr, combat, unlock, cond = MAP[k]
        v.update(category=cat, currency=cur, base=base, primary=p, primary_rank=pr, secondary=s, secondary_rank=sr,
                 combat=bool(combat), unlock=unlock, synergy=cond)
    growth = [br[1]["growth"][i] for i in range(1, 13)]
    for b in br.values():
        assert [b["growth"][i] for i in range(1, 13)] == growth
        del b["growth"]
    # Compatibility rule: a mode bonus needs a combat statistic; economy, mode and prestige families have none.
    rejected = [{"node": f"UPG-{k}-B06", "reason": "Mode bonus requires a combat statistic"} for k in fam if not MAP[k][7]]
    json.dump(dict(version=1, seed_rows=n, rank_growth=growth, families=list(fam.values()), branches=list(br.values()),
                   rejected=rejected), open(out, "w", encoding="utf8", newline="\n"), ensure_ascii=False, indent=1)
    print(f"{n} seed rows verified; {len(fam)*8 - len(rejected)} nodes accepted, {len(rejected)} rejected")


main(*sys.argv[1:3])
