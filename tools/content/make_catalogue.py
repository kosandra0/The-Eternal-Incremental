"""Builds data/fighters/catalogue.json: 1,008 fighters (FTR-1001 ... FTR-2008) with their own rules, look and story.
Deterministic. Entries are rejected and drawn again when they are too close to an earlier one, in play or in looks.
Run from the project folder:  python tools/content/make_catalogue.py"""
import json, random, colorsys, itertools, sys, os
sys.path.insert(0, os.path.dirname(__file__))
from catalogue_words import F, GIVEN, QUIRKS, SLOTS, EVOLVE, TAIL

SEED = 20261231
N = 1008
R = random.Random(SEED)
L = lambda s: s.split()

ADJ = dict(Physical=L("Steel Plain Hard Level Sharp Honest Heavy Quick Clean Iron"), Nature=L("Green Thorn Wild Root Sap Leaf Bramble Verdant Mossy Seed"), Fire=L("Cinder Flame Scorch Ember Blaze Kiln Smoulder Red Spark Furnace"),
 Ice=L("Frost Rime Hoar Winter Pale Glacial Icicle Snow Cold Crystal"), Lightning=L("Storm Thunder Volt Crackle Bright Static Fork Flash Charged Sky"), Wind=L("Gale Gust Swift Zephyr Feather Whistle Drift Breeze Whirl High"),
 Earth=L("Stone Clay Quake Boulder Deep Granite Dust Ridge Slab Gravel"), Shadow=L("Dusk Gloom Black Silent Veil Hollow Midnight Umbral Creeping Smoke"), Light=L("Dawn Sun Radiant Golden Halo Bright Vigil Gleam Noon Candle"),
 Arcane=L("Rune Astral Sigil Prism Mystic Star Aether Violet Cipher Echo"), Support=L("Hearth Kind Steady Warm Rally Hopeful Gentle Choir Friendly Common"), Mechanical=L("Cog Brass Piston Spring Rivet Clock Gear Steam Copper Ratchet"))
STATUS = dict(Physical=["armour_break", "mark"], Nature=["poison", "root"], Fire=["burn", "burn"], Ice=["chill", "freeze"], Lightning=["shock", "shock"], Wind=["chill", "mark"], Earth=["armour_break", "root"],
 Shadow=["weaken", "poison"], Light=["mark", "vulnerability"], Arcane=["vulnerability", "silence"], Support=["weaken", "mark"], Mechanical=["armour_break", "shock"])
SNAME = dict(burn="Burn", chill="Chill", freeze="Freeze", shock="Shock", poison="Poison", mark="Mark", armour_break="Armour Break", weaken="Weaken", vulnerability="Vulnerability", root="Root", silence="Silence")
SPOW = dict(burn=(.35, .7), poison=(.3, .6), chill=(.25, .45), freeze=(1, 1), shock=(.1, .18), mark=(.15, .3), armour_break=(.3, .55), weaken=(.2, .4), vulnerability=(.12, .24), root=(1, 1), silence=(1, 1))
SDUR = dict(freeze=(1.0, 1.8), root=(1.6, 2.8), silence=(3, 6))
FAMTEXT = dict(burning="burning", poisoned="poisoned", slowed="slowed, rooted or frozen", shocked="shocked", broken="weakened")
pc = lambda x: "%d%%" % round(x * 100)
def u(r, a, b, q=.05): return round(round(r.uniform(a, b) / q) * q, 3)
def one(x): return ("%.1f" % x).rstrip("0").rstrip(".")
def stat(r, el, i=None):
    s = STATUS[el][r.randrange(2) if i is None else i]
    p = u(r, *SPOW[s]) if SPOW[s][0] < 1 else 1
    d = round(r.uniform(*SDUR.get(s, (4, 8))), 1 if s in SDUR else 0)
    return s, p, d

# ---- attacks: kind -> (data, text, worth against one enemy, group value)
def attacks(r, el, melee, slow):
    w = {}
    n = r.randint(2, 3); c = u(r, .4, .65); w["cleave"] = (dict(kind="cleave", n=n, coef=c), f"Each blow also hits up to {n} enemies beside the target for {pc(c)}.", 1, 1 + n * c * .45)
    n = r.randint(2, 4); c = u(r, .45, .7); w["pierce"] = (dict(kind="pierce", n=n, coef=c), f"Attacks pass through up to {n} more enemies for {pc(c)}.", 1, 1 + n * c * .35)
    n = r.randint(1, 3); c = u(r, .4, .65); w["multi"] = (dict(kind="multi", n=n, coef=c), f"Attacks {n} more enem{'y' if n == 1 else 'ies'} in range at once for {pc(c)}.", 1, 1 + n * c * .6)
    n = r.randint(2, 5); c = round(1.12 / n, 3); w["burst"] = (dict(kind="burst", n=n, coef=c), f"Strikes {n} times in quick succession.", 1.12, 1.12)
    st = u(r, .05, .12, .01); m = u(r, .5, 1.1); w["ramp"] = (dict(kind="ramp", step=st, max=m), f"Every hit on the same enemy adds {pc(st)} damage, up to {pc(m)}.", 1 + m * .7, 1 + m * .4)
    e = r.randint(3, 6); c = u(r, 1.8, 3.4, .1); d = dict(kind="heavy", every=e, coef=c); t = f"Every {['', '', '', 'third', 'fourth', 'fifth', 'sixth'][e]} attack hits for {pc(c)}"
    if r.random() < .65:
        s, p, dd = stat(r, el); dd = max(1.0, round(dd * .6, 1)); d.update(id=s, power=p, dur=dd); t += f" and applies {SNAME[s]}"
    elif melee: d["knock"] = 1.5; t += " and pushes the enemy back"
    w["heavy"] = (d, t + ".", 1 + (c - 1) / e, 1 + (c - 1) / e)
    e = r.randint(3, 5); rad = u(r, 1.6, 2.6, .2); dd = r.randint(3, 5); c = u(r, .2, .45); w["field"] = (dict(kind="field", every=e, radius=rad, dur=dd, coef=c), f"Every {['', '', '', 'third', 'fourth', 'fifth'][e]} attack leaves {dict(Fire='burning ground', Ice='a sheet of ice', Nature='a patch of thorns', Lightning='a charged patch', Shadow='a pool of dusk', Earth='broken ground').get(el, 'a glowing circle')} for {dd} seconds.", 1 + c * dd / e, 1 + 2 * c * dd / e)
    sh = u(r, .01, .025, .005); w["drain"] = (dict(kind="drain", share=sh), f"Every attack restores {one(sh * 100)}% of own health.", 1, 1)
    c = u(r, .35, .6); w["bounce"] = (dict(kind="bounce", coef=c), f"Attacks bounce to a second enemy and back for {pc(c)} each time.", 1 + c, 1 + 2 * c)
    n = r.randint(1, 4); w["chain"] = (dict(chain=n), f"Attacks leap to {n} more enem{'y' if n == 1 else 'ies'}.", 1, 1 + n * .3)
    rad = u(r, 1.2, 2.8, .2); w["splash"] = (dict(splash=rad), f"Attacks burst over {one(rad)} metres.", 1, 1 + rad * .35)
    w["plain"] = (dict(), "", 1, 1)
    return w

# ---- passives: kind -> (data, text, average damage factor, tags)
def passives(r, el, role_rng):
    o = {}; g = lambda a, b: u(r, a, b, .01)
    def when(k, c, lo, hi, text, up, lim=None, tags="dps"):
        a = g(lo, hi); row = [c, a] + ([lim] if lim else [0]); o[k] = (dict(when=[row]), text.format(a=pc(a), m=pc(lim or 0)), 1 + (a * up if not lim else lim * up), tags)
    when("w_slowed", "slowed", .25, .45, "Deals {a} more damage to slowed, rooted or frozen enemies.", .4)
    when("w_burning", "burning", .25, .45, "Deals {a} more damage to burning enemies.", .35)
    when("w_poisoned", "poisoned", .25, .45, "Deals {a} more damage to poisoned enemies.", .35)
    when("w_shocked", "shocked", .25, .45, "Deals {a} more damage to shocked enemies.", .3)
    when("w_broken", "broken", .25, .45, "Deals {a} more damage to enemies with broken armour or Vulnerability.", .35)
    when("w_air", "air", .5, .9, "Deals {a} more damage to flying enemies.", .2)
    when("w_armoured", "armoured", .3, .6, "Deals {a} more damage to armoured enemies.", .3)
    when("w_support", "support", .5, .9, "Deals {a} more damage to enemies that help others.", .15)
    when("w_fresh", "fresh", .3, .6, "Deals {a} more damage to enemies above 80% health.", .3)
    when("w_wounded", "wounded", .4, .8, "Deals {a} more damage to enemies below 35% health.", .33)
    when("w_crowded", "crowded", .06, .12, "{a} more damage for every enemy near the target, up to {m}.", .4, u(r, .3, .5))
    when("w_lonely", "lonely", .3, .5, "Deals {a} more damage to an enemy that stands alone.", .35)
    when("w_far", "far", .02, .045, "{a} more damage for every metre of distance, up to {m}.", .65, u(r, .3, .5), "ranged")
    when("w_hurt", "hurt", .4, .8, "Below half health, deals {a} more damage.", .25, None, "front")
    when("w_healthy", "healthy", .15, .28, "Above 90% health, deals {a} more damage.", .7)
    when("w_alone", "alone", .3, .5, "With at most one comrade in the lane, deals {a} more damage.", .35)
    when("w_company", "company", .04, .08, "{a} more damage for every comrade in the lane, up to {m}.", .6, u(r, .24, .4))
    when("w_kin", "kin", .06, .12, "{a} more damage for every other %s fighter on the field, up to {m}." % el, .45, u(r, .3, .5))
    when("w_elements", "elements", .03, .06, "{a} more damage for every different element on the field, up to {m}.", .6, u(r, .24, .36))
    when("w_early", "early", .35, .6, "Deals {a} more damage in the first 12 seconds of a wave.", .5)
    when("w_late", "late", .06, .12, "{a} more damage for every 10 seconds of a wave, up to {m}.", .4, u(r, .4, .7))
    when("w_streak", "streak", .04, .08, "{a} more damage for every defeated enemy this wave, up to {m}.", .55, u(r, .3, .6))
    when("w_shielded", "shielded", .3, .5, "While shielded, deals {a} more damage.", .4, None, "shield")
    def ev(k, slot, t, text, f, tags="dps"): o[k] = ({slot: t}, text, f, tags)
    a = g(.25, .5); d = r.randint(3, 5); ev("k_haste", "on_kill", dict(type="haste", amount=a, dur=d), f"After a kill, attacks {pc(a)} faster for {d} seconds.", 1 + a * .4)
    a = g(.25, .5); d = r.randint(3, 5); ev("k_damage", "on_kill", dict(type="damage", amount=a, dur=d), f"After a kill, deals {pc(a)} more damage for {d} seconds.", 1 + a * .4)
    a = u(r, .5, 1.1, .1); rad = u(r, 1.8, 2.8, .2); ev("k_burst", "on_kill", dict(type="burst", amount=a, radius=rad), f"Defeated enemies burst for {pc(a)} damage around them.", 1.12)
    a = u(r, .5, 1.2, .1); ev("k_ready", "on_kill", dict(type="ready", amount=a), f"Every kill readies both abilities {one(a)} seconds sooner.", 1.08)
    a = g(.04, .09); ev("k_heal", "on_kill", dict(type="heal", amount=a), f"Every kill restores {pc(a)} of own health.", 1, "front")
    s, p, dd = stat(r, el); ev("k_spread", "on_kill", dict(type="status", id=s, amount=p, dur=dd, radius=3), f"Defeated enemies pass {SNAME[s]} to those near them.", 1.05)
    s, p, dd = stat(r, el, 0); ev("c_status", "on_crit", dict(type="status", id=s, amount=p, dur=dd, radius=.6), f"Critical hits apply {SNAME[s]}.", 1.06)
    a = u(r, .4, .9, .1); ev("c_ready", "on_crit", dict(type="ready", amount=a), f"Critical hits ready both abilities {one(a)} seconds sooner.", 1.06)
    a = g(.3, .6); d = r.randint(2, 4); ev("a_haste", "on_cast", dict(type="haste", amount=a, dur=d), f"After an ability, attacks {pc(a)} faster for {d} seconds.", 1 + a * .4)
    a = g(.08, .16); ev("a_shield", "on_cast", dict(type="shield", amount=a, dur=5), f"Every ability also gives a shield of {pc(a)} of own health.", 1, "front shield")
    a = g(.02, .035); ev("a_heal", "on_cast", dict(type="heal_team", amount=a), f"Every ability heals the squad by {one(a * 100)}% of their health.", 1, "support")
    a = g(.15, .3); ev("s_shield", "start", dict(type="shield_team", amount=a, dur=12), f"Starts every wave by shielding the squad for {pc(a)} of own health.", 1, "support front")
    a = u(r, 2, 5, 1); ev("s_ready", "start", dict(type="ready_team", amount=a), f"At the start of a wave, the squad's abilities are ready {one(a)} seconds sooner.", 1, "support")
    a = r.randint(2, 4); ev("s_ward", "start", dict(type="ward", amount=a), f"The first {a} blows of every wave do nothing.", 1, "front")
    a = u(r, 2, 4, .5); ev("d_burst", "on_down", dict(type="burst", amount=a, radius=3.4), f"When falling, bursts for {pc(a)} damage.", 1.03, "front")
    a = g(.1, .2); ev("d_heal", "on_down", dict(type="heal_team", amount=a), f"When falling, heals the squad by {pc(a)}.", 1, "support")
    def pl(k, d, text, f=1.0, tags="dps"): o[k] = (d, text, f, tags)
    a = g(.25, .5); pl("last_stand", dict(last_stand=a), f"Once per wave, a deadly blow leaves {pc(a)} health instead.", 1, "front")
    a = g(.008, .02); a = round(r.uniform(.008, .02), 3); pl("regen", dict(regen=a), f"Recovers {one(a * 100)}% of own health every second.", 1, "front")
    a = g(.2, .45); pl("thorns", dict(thorns=a), f"Strikes back at attackers for {pc(a)} damage.", 1.05, "front")
    a = g(.08, .16); pl("guard", dict(guard=a), f"Takes {pc(a)} less damage.", 1, "front")
    a = g(.03, .06); pl("gate_guard", dict(gate_guard=a), f"The gate takes {pc(a)} less damage.", 1, "front support")
    a = g(.04, .09); pl("aura_dmg", dict(aura_dmg=a), f"The lane deals {pc(a)} more damage.", 1, "support")
    a = g(.03, .07); pl("aura_guard", dict(aura_guard=a), f"The lane takes {pc(a)} less damage.", 1, "support front")
    a = g(.03, .07); pl("aura_cdr", dict(aura_cdr=a), f"Abilities in the lane recharge {pc(a)} faster.", 1, "support")
    a = g(.05, .12); pl("gate_hp", dict(gate_hp=a), f"The gate has {pc(a)} more health.", 1, "support front")
    a = round(r.uniform(.002, .005), 3); pl("gate_regen", dict(gate_regen=a), f"Repairs {one(a * 100)}% of the gate every second.", 1, "support")
    a = g(.15, .35); pl("pen", dict(pen=a), f"Ignores {pc(a)} of armour.", 1.05, "phys")
    a = g(.12, .28); pl("vs_boss", dict(vs_boss=a), f"Deals {pc(a)} more damage to bosses and elites.", 1 + a * .3)
    a = g(.15, .3); pl("vs_mark", dict(vs_mark=a), f"Deals {pc(a)} more damage to marked enemies.", 1 + a * .4)
    a = g(.25, .55); pl("critdmg", dict(critdmg=a), f"Critical hits deal {pc(a)} more damage.", 1.04)
    a = g(.12, .25); pl("ability", dict(ability=a), f"Abilities deal {pc(a)} more damage.", 1.06)
    a = g(.15, .4); pl("summon_life", dict(summon_life=a), f"Summoned helpers stay {pc(a)} longer.", 1, "summon")
    for i in (0, 1):
        s, p, dd = stat(r, el, i)
        if s in ("freeze", "root", "silence"): continue
        p = round(p * .55, 2); dd = r.randint(2, 4); pl("hit_" + s, dict(on_hit=dict(id=s, power=p, dur=dd)), f"Attacks apply {SNAME[s]} for {dd} seconds.", 1.0)
    return o

# ---- abilities: kind -> (nouns, recharge, effects, text, tags)
def abilities(r, el, melee):
    o = {}
    s0, p0, d0 = stat(r, el, 0); s1, p1, d1 = stat(r, el, 1)
    def ab(k, nouns, cd, fx, text, tags="dps"): o[k] = (L(nouns.replace("_", "~")), cd, fx, text, tags)
    ri = r.randint
    n = ri(2, 6); c = u(r, 2.6, 4.2, .1); ab("hits", "Flurry Barrage Combo Drumroll Rush Staccato", ri(6, 10), [dict(type="hit", coef=round(c / n, 2), count=n)], f"{n} quick strikes for {pc(c)} damage in all.")
    c = u(r, 2.6, 4.4, .1); ab("big_hit", "Blow Verdict Hammer Smash Crash Strike", ri(8, 12), [dict(type="hit", coef=c, count=1)], f"One mighty strike for {pc(c)} damage.")
    c = u(r, 1.8, 3.0, .1); ab("hit_status", "Brand Mark Touch Sting Bite Seal", ri(7, 11), [dict(type="hit", coef=c, count=1), dict(type="status", id=s0, power=p0, dur=d0)], f"A strike for {pc(c)} damage that applies {SNAME[s0]} for {one(d0)} seconds.")
    m = ri(3, 7); c = u(r, 1.5, 2.6, .1); ab("line", "Lance Ray Furrow Skewer Path Beam", ri(7, 11), [dict(type="line", coef=c, max=m)], f"Pierces up to {m} enemies in a line for {pc(c)} damage.")
    m = ri(5, 12); rad = u(r, 2.4, 4.0, .2); c = u(r, 1.4, 2.6, .1); ab("aoe", "Burst Bloom Quake Nova Ring Clap", ri(7, 12), [dict(type="aoe", coef=c, radius=rad, max=m)], f"Bursts over {one(rad)} metres for {pc(c)} damage.")
    rad = u(r, 2.4, 3.6, .2); c = u(r, .8, 1.5, .1); ab("aoe_status", "Cloud Wave Tide Veil Haze Bloom", ri(9, 13), [dict(type="aoe", coef=c, radius=rad, max=8), dict(type="status", id=s0, power=p0, dur=d0, radius=rad, max=8)], f"Bursts for {pc(c)} damage and applies {SNAME[s0]} to everyone hit.")
    j = ri(3, 7); c = u(r, 1.4, 2.3, .1); ab("chain", "Arc Leap Relay Skip Thread Web", ri(7, 11), [dict(type="chain", coef=c, jumps=j, falloff=.85)], f"Leaps between up to {j + 1} enemies, starting at {pc(c)} damage.")
    th = u(r, .25, .4); b = u(r, 1.5, 3.5, .5); c = u(r, 1.4, 2.0, .1); ab("execute", "Finale Sentence Harvest Close Curtain Reckoning", ri(8, 11), [dict(type="execute", coef=c, threshold=th, bonus=b)], f"Strikes for {pc(c)} damage, and {pc(1 + b)} of that below {pc(th)} health.")
    n = ri(4, 9); c = u(r, .45, .8); ab("volley", "Volley Shower Scatter Hail Swarm Salvo", ri(8, 12), [dict(type="volley", coef=c, count=n)], f"{n} shots at random enemies for {pc(c)} damage each.")
    n = ri(3, 6); rad = u(r, 1.4, 2.2, .2); c = u(r, .5, .9); ab("rain", "Rain Barrage Downpour Meteor Storm Cascade", ri(11, 16), [dict(type="rain", coef=c, count=n, radius=rad, spread=2.6)], f"{n} impacts fall around the target for {pc(c)} damage each.")
    rad = u(r, 2.0, 3.2, .2); d = ri(4, 7); c = u(r, .45, .8); ab("field", "Garden Pool Circle Ground Hearth Patch", ri(10, 15), [dict(type="field", radius=rad, dur=d, coef=c)], f"Marks the ground for {d} seconds: {pc(c)} damage every second to all inside.")
    ab("field_status", "Snare Mire Maze Trap Net Tangle", ri(11, 15), [dict(type="field", radius=3.0, dur=d, coef=.2, id=s1 if s1 != "freeze" else "chill", power=p1 if p1 < 1 else .5 if s1 == "freeze" else 1)], f"Ground that keeps {SNAME[s1 if s1 != 'freeze' else 'chill']} on every enemy inside for {d} seconds.")
    c = u(r, 1.2, 1.9, .1); ab("boomerang", "Return Crescent Boomerang Orbit Loop Swing", ri(8, 12), [dict(type="boomerang", coef=c)], f"Flies through the whole line and back, for {pc(c)} damage each way.")
    pk = r.choice(["strongest", "weakest", "last", "support", "armoured", "boss"]); c = u(r, 2.4, 3.8, .1); ab("snipe_" + pk, "Aim Shot Focus Sight Pick Needle", ri(8, 12), [dict(type="snipe", pick=pk, coef=c)], f"A long shot at the {dict(strongest='strongest enemy', weakest='weakest enemy', last='rearmost enemy', support='nearest helper', armoured='most armoured enemy', boss='boss, if there is one,')[pk]} for {pc(c)} damage.", "ranged")
    c = u(r, 1.2, 2.0, .1); ea = u(r, .5, .9, .1); ab("judge", "Judgement Tally Account Ledger Toll Audit", ri(9, 13), [dict(type="judge", coef=c, each=ea)], f"{pc(c)} damage, plus {pc(ea)} for every ailment on the target.")
    if s0 in ("burn", "poison", "shock", "chill"):
        c = u(r, 1.8, 3.0, .1); ab("consume_" + s0, "Detonation Payoff Release Shatter Feast Collapse", ri(10, 14), [dict(type="consume", id=s0, coef=c, max=6)], f"Uses up {SNAME[s0]} on up to 6 enemies, {pc(c)} damage each.", "dps combo")
    rad = u(r, 3.0, 4.4, .2); ab("spread", "Contagion Gossip Rumour Spillover Outbreak Drift", ri(10, 14), [dict(type="hit", coef=1.4, count=1), dict(type="spread", radius=rad, max=6)], f"Strikes and copies every ailment of the target to enemies within {one(rad)} metres.")
    sh = u(r, .08, .16, .01); c = u(r, 2.0, 3.0, .1); ab("lifestrike", "Drain Sip Feast Leech Thirst Tithe", ri(8, 12), [dict(type="lifestrike", coef=c, share=sh)], f"{pc(c)} damage and restores {pc(sh)} of own health.", "front")
    sh = u(r, .08, .15, .01); c = u(r, 2.2, 3.4, .1); ab("sacrifice", "Gambit Price Wager Offering Bargain Abandon", ri(9, 12), [dict(type="sacrifice", coef=c, share=sh, radius=3.2, max=8)], f"Gives {pc(sh)} of own health to hit everyone near for {pc(c)} damage.", "front")
    c = u(r, 1.2, 2.2, .1); d = ri(3, 5); ab("riposte", "Answer Parry Counter Reply Rebuke Mirror", ri(12, 16), [dict(type="riposte", coef=c, dur=d)], f"For {d} seconds, answers every blow with {pc(c)} damage.", "front")
    met = u(r, 2.0, 4.0, .5); ab("knock", "Shove Gust Slam Repulse Wave Sweep", ri(12, 16), [dict(type="aoe", coef=1.0, radius=3.2, max=6), dict(type="knock", radius=3.2, max=6, metres=met)], f"Hits a group and throws it back {one(met)} metres. Bosses barely move.", "control")
    ab("status_big", "Curse Hex Spell Omen Decree Whisper", ri(9, 13), [dict(type="status", id=s0, power=p0, dur=d0, radius=5, max=12)], f"Applies {SNAME[s0]} to up to 12 enemies for {one(d0)} seconds.", "control support")
    a, b_ = r.sample(["weaken", "vulnerability", "armour_break", "mark", "chill", "shock"], 2); pa, pb = u(r, *SPOW[a]), u(r, *SPOW[b_]); ab(f"double_{min(a, b_)}_{max(a, b_)}", "Ruin Undoing Burden Weight Riddle Doom", ri(11, 15), [dict(type="status", id=a, power=pa, dur=7, pick="strongest"), dict(type="status", id=b_, power=pb, dur=7, pick="strongest")], f"The strongest enemy suffers {SNAME[a]} and {SNAME[b_]} for 7 seconds.", "control support")
    if s1 in ("root", "freeze", "silence"): ab("hold_" + s1, "Prison Stillness Grasp Hush Lock Pause", ri(13, 18), [dict(type="status", id=s1, power=1, dur=d1, radius=3.4, max=7)], f"Applies {SNAME[s1]} to up to 7 enemies for {one(d1)} seconds.", "control")
    a = u(r, .4, .8); d = ri(4, 6); ab("haste_self", "Tempo Overdrive Frenzy Sprint Rhythm Pace", ri(13, 17), [dict(type="haste", amount=a, dur=d, scope="self")], f"Attacks {pc(a)} faster for {d} seconds.")
    a = u(r, .35, .7); d = ri(4, 6); ab("dmg_self", "Focus Resolve Fury Vow Edge Courage", ri(13, 17), [dict(type="dmgbuff", amount=a, dur=d, scope="self")], f"Deals {pc(a)} more damage for {d} seconds.")
    a = u(r, .2, .4); d = ri(4, 6); ab("crit_self", "Eye Precision Insight Aim Instinct Clarity", ri(12, 16), [dict(type="critbuff", amount=a, dur=d, scope="self")], f"Critical chance +{pc(a)} for {d} seconds.")
    a = u(r, .15, .3); d = ri(5, 7); sc = r.choice(["lane", "team"]); wh = "The lane" if sc == "lane" else "The squad"; a2 = a if sc == "team" else a + .1
    ab("haste_" + sc, "March Anthem Jig Beat Call Cadence", ri(15, 20), [dict(type="haste", amount=round(a2, 2), dur=d, scope=sc)], f"{wh} attacks {pc(a2)} faster for {d} seconds.", "support")
    ab("dmg_" + sc, "Banner Oath Speech Hymn Toast Order", ri(15, 20), [dict(type="dmgbuff", amount=round(a2, 2), dur=d, scope=sc)], f"{wh} deals {pc(a2)} more damage for {d} seconds.", "support")
    sc = r.choice(["lane", "team", "front"]); wh = dict(lane="the lane", team="the squad", front="the front row")[sc]
    c = u(r, .14, .3, .02) + (.08 if sc == "front" else 0); ab("shield_" + sc, "Aegis Shelter Roof Ward Bubble Mantle", ri(14, 19), [dict(type="shield", coef=round(c, 2), dur=7, scope=sc)], f"Shields {wh} for {pc(c)} of own health.", "support front")
    a = u(r, .2, .38); sc = r.choice(["lane", "team", "front"]); wh = dict(lane="The lane", team="The squad", front="The front row")[sc]; ab("guard_" + sc, "Bulwark Stance Wall Bastion Brace Phalanx", ri(14, 18), [dict(type="guard", amount=a, dur=6, scope=sc)], f"{wh} takes {pc(a)} less damage for 6 seconds.", "support front")
    c = u(r, 4.5, 8.0, .5); ab("heal_one", "Balm Mend Remedy Cure Broth Bandage", ri(7, 10), [dict(type="heal", coef=c, scope="lowest")], f"Heals the most wounded fighter for {pc(c)} of healing power.", "heal")
    c = u(r, 2.0, 3.6, .2); ab("heal_team", "Spring Rainfall Feast Chorus Tea Blessing", ri(13, 17), [dict(type="heal", coef=c, scope="team")], f"Heals the whole squad for {pc(c)} of healing power.", "heal")
    sh = u(r, .06, .12, .01); ab("cleanse", "Rinse Absolution Breeze Purge Bath Fresh_Start", ri(12, 16), [dict(type="cleanse", scope="team", share=sh)], f"Frees the squad from slows, roots and weakness and heals {pc(sh)}.", "heal support")
    n = ri(1, 3); sc = r.choice(["lane", "front"]); ab("ward_" + sc, "Charm Talisman Blessing Glyph Promise Keepsake", ri(15, 20), [dict(type="ward", scope=sc, count=n)], f"The next {n if n > 1 else ''} blow{'s' if n > 1 else ''} against {'the lane' if sc == 'lane' else 'the front row'} do{'' if n > 1 else 'es'} nothing.".replace("  ", " "), "support front")
    sh = u(r, .4, .8); ab("revive", "Return Second_Wind Encore Recall Wake Comeback", ri(20, 28), [dict(type="revive", share=sh), dict(type="heal", coef=2.0, scope="lowest")], f"Brings back one fallen fighter with {pc(sh)} health.", "heal")
    s = ri(1, 3); ab("refund", "Rewind Tick Encore Signal Prompt Shortcut", ri(15, 20), [dict(type="refund", seconds=s)], f"Every other fighter's abilities are ready {s} second{'s' if s > 1 else ''} sooner.", "support")
    c = u(r, .4, .7); ab("echo", "Echo Reprise Copy Refrain Memory Mimic", ri(13, 18), [dict(type="echo", coef=c)], f"Repeats the squad's last ability at {pc(c)} strength.", "support")
    a = u(r, .02, .05, .01); ab("repair", "Repairs Mortar Patchwork Toolbox Nails Scaffold", ri(16, 21), [dict(type="repair", amount=a)], f"Restores {pc(a)} of the gate.", "support craft")
    k = dict(Mechanical="turret").get(el) or r.choice(["wolf", "fox", "owl", "sprite", "beetle", "frog", "bear", "bee", "ghost", "dragon"]); cap = ri(1, 4); life = ri(9, 15); iv = u(r, .7, 1.3, .1); c = round(u(r, 1.3, 2.0, .1) / cap ** .55 * iv, 2)
    ab("summon_" + k, "Company Pack Friends Nest Litter Crew", ri(8, 13), [dict(type="summon", kind=k, coef=c, interval=iv, life=life, cap=cap, range=round(u(r, 6, 10, 1)))], f"Calls a {dict(turret='small turret', bee='giant bee', ghost='shy ghost', dragon='young dragon', sprite='light sprite').get(k, k)} for {life} seconds. Up to {cap} at once.", "summon")
    a = u(r, .4, .7); ab("summonbuff", "Whistle Treat Command Roll_Call Encouragement Signal", ri(13, 17), [dict(type="summonbuff", amount=a, dur=6)], f"All summoned helpers become {pc(a * .5)} stronger and stay 2 seconds longer.", "summonbuff")
    c = u(r, 2.4, 3.8, .1); ab("pounce", "Pounce Fetch Charge Chase Tumble Ambush", ri(7, 10), [dict(type="pounce", coef=c)], f"The companion leaps at the target for {pc(c)} damage.", "beast")
    return o

# ---- roles: families, row, hp, damage class, interval, range, armour, crit, weapons, off-hand, attack kinds, tags of passives and abilities, policies, builds
def role(fam, row, hp, dps, iv, rg, arm, crit, wp, off, atk, ptag, atag, pol, build, shot=None): return dict(fam=L(fam), row=row, hp=hp, dps=dps, iv=iv, rg=rg, arm=arm, crit=crit, wp=L(wp), off=L(off), atk=L(atk), ptag=L(ptag), atag=L(atag), pol=L(pol), build=L(build), shot=shot)
SH = "round kite tower door buckler leaf_shield bark_shield gear_shield crystal_shield shell_shield sun_shield moon_shield hex_shield"
ROLES = {
"Vanguard": role("vanguard guardian", "front", 2.7, 1.1, 1.05, 2.6, 20, .05, "club hammer mace broadsword axe spear morningstar", SH, "plain cleave heavy drain", "front dps phys", "front support dps", "nearest first strongest", "stout broad hulk standard"),
"Swordsman": role("swordsman", "front", 1.7, 2.3, .85, 2.6, 10, .09, "sword broadsword greatsword sabre katana leafblade thornsword", "buckler hip none none", "cleave burst ramp heavy bounce plain", "dps front phys", "dps front", "nearest strongest weakest", "standard tall slim broad"),
"Duelist": role("duelist", "front", 1.5, 2.7, .7, 2.7, 9, .16, "rapier sabre katana dagger sword", "hip kris buckler none", "ramp burst heavy bounce", "dps front phys", "dps front", "strongest boss weakest", "slim tall standard"),
"Warden": role("warden guardian", "front", 2.9, 1.3, 1.2, 2.8, 26, .05, "hammer halberd axe maul crook great_axe", SH, "heavy cleave plain drain", "front dps support", "front control support", "strongest armoured nearest", "broad stout hulk"),
"Celestial Knight": role("celestial guardian", "front", 2.6, 1.8, 1.0, 3.0, 22, .08, "broadsword glaive spear sun_staff mace trident", "sun_shield moon_shield kite crystal_shield", "cleave heavy field plain", "front support dps", "front support dps", "nearest boss strongest", "broad tall standard"),
"Lancer": role("vanguard lancer", "front", 2.0, 2.0, 1.1, 4.2, 14, .08, "lance spear trident glaive halberd", "round kite none buckler", "pierce heavy ramp", "front dps phys", "dps front control", "first nearest strongest", "tall standard broad"),
"Berserker": role("swordsman berserker", "front", 2.0, 2.6, .8, 2.6, 4, .12, "great_axe axe greatsword maul claws flail", "same none none", "cleave ramp drain burst", "dps front", "front dps", "nearest weakest first", "hulk broad stout"),
"Monk": role("duelist monk", "front", 1.8, 2.2, .6, 2.4, 8, .12, "fists claws gauntlets staff bell_staff", "none same", "burst ramp heavy drain", "dps front", "front dps heal", "nearest strongest weakest", "standard slim round tall"),
"Shieldbearer": role("guardian vanguard", "front", 3.2, .8, 1.25, 2.4, 32, .03, "mace club hammer gauntlets pick", SH, "plain heavy drain", "front shield support", "front support", "nearest first", "stout broad hulk round"),
"Reaper": role("assassin reaper", "front", 1.5, 2.5, 1.05, 3.2, 6, .14, "scythe glaive sickle great_axe", "same skull none", "cleave drain heavy field", "dps front", "dps front", "weakest first nearest", "tall slim standard"),
"Paladin": role("celestial guardian paladin", "front", 2.4, 1.4, 1.1, 2.7, 20, .06, "hammer mace broadsword morningstar", "kite sun_shield tower round", "heavy cleave plain", "front support shield", "front heal support", "nearest boss strongest", "broad standard stout"),
"Brawler": role("vanguard brawler", "front", 2.3, 2.0, .7, 2.3, 10, .1, "fists gauntlets wrench club oar", "none same cup", "burst drain heavy ramp", "dps front", "front dps", "nearest strongest", "hulk stout round broad"),
"Crossbow Adept": role("crossbow ranged", "mid", 1.1, 2.6, 2.2, 12, 6, .1, "crossbow repeater", "none", "pierce heavy burst multi", "dps ranged phys", "dps ranged", "strongest armoured first", "broad standard stout", "bolt"),
"Ranger": role("ranger ranged", "mid", 1.1, 2.2, .75, 11, 5, .13, "shortbow bow sling chakram", "none hip", "multi burst bounce plain", "dps ranged", "dps ranged control", "strongest first last", "slim standard small", "arrow"),
"Frost Adept": role("frost ranged", "mid", .95, 1.8, 1.2, 10, 3, .05, "crystal_staff wand orb fan staff", "bell orb_off mirror none", "splash field chain heavy", "dps ranged support", "dps control", "first nearest last", "small slim standard tall", "shard"),
"Healer": role("healer", "mid", 1.2, .7, 1.4, 9, 4, .05, "crook staff wand branch_staff bell_staff", "seedling cup lantern vial wave", "plain chain", "support", "heal support", "nearest first", "standard small round slim", "leaf"),
"Bard": role("bard", "mid", 1.1, .9, 1.0, 9, 4, .06, "lute drum harp flute horn harp_bow", "none", "plain chain multi", "support", "support control", "nearest first", "standard slim round tall", "note"),
"Engineer": role("engineer ranged", "mid", 1.2, 1.4, 1.1, 9, 7, .06, "wrench gear_staff hammer pick blunderbuss", "hip map bomb lantern", "heavy field plain splash", "support dps summon", "summon craft support dps", "nearest armoured", "small stout standard round", "bolt"),
"Assassin": role("assassin", "mid", 1.0, 2.7, .65, 7, 4, .2, "dagger kris crescent claws quill", "same kris hip", "burst ramp bounce drain", "dps", "dps", "weakest support strongest", "slim small standard", "dagger"),
"Beast Keeper": role("beast_keeper", "mid", 1.3, 1.6, 1.1, 8, 6, .08, "flute horn crook sling spear", "lantern none torch", "plain burst heavy", "dps summon", "beast dps summon summonbuff", "strongest nearest first", "standard broad small round", "arrow"),
"Alchemist": role("alchemist ranged", "mid", 1.0, 1.9, 1.3, 9, 3, .06, "vials sling wand", "vial none bomb", "splash field chain", "dps ranged support", "dps control combo", "first strongest nearest", "tall small round slim", "vial"),
"Shadow Dancer": role("shadow_dancer assassin", "mid", 1.1, 2.6, .6, 7, 5, .18, "crescent fan dagger chakram", "same fan kris wave", "bounce multi burst drain", "dps", "dps control", "strongest weakest marked", "slim tall small", "dagger"),
"Geomancer": role("geomancer guardian ranged", "mid", 1.6, 1.5, 1.6, 10, 12, .05, "branch_staff gauntlets staff pick", "wave none orb_off", "splash field heavy", "front support dps", "control support craft dps", "nearest first armoured", "stout hulk standard", "stone"),
"Trapper": role("ranger trapper ranged", "mid", 1.2, 1.7, 1.2, 10, 6, .09, "blunderbuss crossbow sickle rake", "bomb hip lantern map", "field heavy plain", "dps ranged", "control dps", "last first nearest", "small standard broad", "stone"),
"Dancer": role("bard dancer", "mid", 1.2, 1.5, .7, 8, 5, .12, "fan parasol crescent chakram bell_staff", "same wave fan", "bounce multi burst", "support dps", "support dps", "nearest marked weakest", "slim standard tall", "dagger"),
"Druid": role("healer druid geomancer", "mid", 1.5, 1.3, 1.3, 9, 8, .05, "branch_staff crook sickle", "seedling none skull", "chain field drain", "support dps", "heal control summon", "first nearest", "standard tall stout", "leaf"),
"Puppeteer": role("summoner puppeteer", "mid", 1.0, 1.3, 1.2, 9, 3, .07, "loom cards fan", "none", "multi bounce chain", "summon dps support", "summon summonbuff control dps", "first weakest strongest", "tall slim small", "rune"),
"Gunslinger": role("crossbow gunslinger ranged", "mid", 1.1, 2.6, .8, 10, 5, .15, "blunderbuss repeater cannon", "none", "burst ramp multi", "dps ranged phys", "dps ranged", "strongest nearest boss", "standard tall broad slim", "bolt"),
"Spellblade": role("mage duelist spellblade", "mid", 1.4, 2.3, .9, 5, 8, .1, "katana sword sabre crescent rapier", "orb_off book_closed wave flip", "heavy chain field bounce", "dps", "dps combo", "strongest first weakest", "standard tall slim", "rune"),
"Archer": role("archer ranged", "back", .9, 2.3, 1.0, 13, 2, .11, "longbow bow harp_bow shortbow", "none hip", "pierce multi burst ramp plain", "dps ranged", "dps ranged", "first last strongest", "slim tall standard", "arrow"),
"Mage": role("mage ranged", "back", .8, 2.1, 1.4, 11, 0, .06, "book staff orb wand scroll", "quill orb_off book_closed wave", "splash chain bounce field", "dps ranged", "dps control combo", "first strongest nearest", "standard tall slim small", "orb"),
"Pyromancer": role("pyromancer ranged", "back", .85, 2.2, 1.3, 10, 0, .05, "lantern_staff flame wand censer_staff", "torch lantern none", "splash field multi", "dps ranged", "dps combo control", "first nearest strongest", "slim standard small", "ember"),
"Stormcaller": role("stormcaller ranged", "back", .85, 2.0, 1.3, 11, 0, .08, "orb_staff staff wand bell_staff", "wave orb_off none", "chain bounce multi", "dps ranged", "dps control combo", "first strongest last", "tall standard slim", "spark"),
"Artillerist": role("artillerist ranged", "back", 1.1, 2.2, 2.7, 14, 6, .06, "cannon blunderbuss gauntlets", "none", "splash heavy field", "dps ranged", "dps ranged", "strongest first last", "stout hulk broad", "stone"),
"Summoner": role("summoner", "back", .95, 1.3, 1.4, 10, 2, .05, "branch_staff scroll orb cards", "seedling skull lantern", "plain chain splash", "summon support dps", "summon summonbuff support", "first nearest", "small standard slim", "leaf"),
"Chronomancer": role("chronomancer mage ranged", "back", 1.0, 1.6, 1.2, 11, 2, .08, "orb staff gear_staff scroll", "hourglass mirror none", "chain bounce ramp", "support ranged", "support control dps", "first strongest", "tall slim standard", "orb"),
"Rune Scribe": role("rune_scribe mage ranged", "back", 1.0, 1.9, 1.3, 12, 2, .08, "quill scroll paintbrush loom", "book_closed none map", "heavy splash bounce", "support dps ranged", "support dps combo", "first marked strongest", "slim small standard", "rune"),
"Marksman": role("archer crossbow marksman ranged", "back", .85, 2.6, 2.0, 15, 2, .18, "longbow crossbow repeater", "none", "ramp heavy pierce", "dps ranged phys", "ranged dps", "strongest support boss last", "slim tall standard", "arrow"),
"Oracle": role("chronomancer oracle ranged", "back", 1.0, 1.2, 1.3, 11, 2, .06, "cards orb moon_staff scroll", "mirror eye_off hourglass", "chain multi bounce", "support dps", "support control heal", "marked first strongest", "tall standard small", "orb"),
"Shaman": role("stormcaller healer shaman", "back", 1.2, 1.4, 1.2, 10, 4, .05, "drum snake_staff staff bell_staff", "skull torch none", "chain field plain", "support dps", "heal control dps summon", "nearest first", "round stout standard", "spark"),
"Priest": role("healer priest", "back", 1.1, .9, 1.4, 10, 3, .05, "sun_staff book bell_staff staff", "censer lantern cup", "plain chain splash", "support", "heal support dps", "nearest boss", "standard tall round", "orb"),
"Bonecaller": role("summoner bonecaller ranged", "back", .95, 1.7, 1.3, 10, 2, .07, "scythe staff sickle", "skull lantern none", "drain chain field", "dps summon", "summon dps combo", "weakest first", "tall slim small", "rune"),
}
FIXEL = {"Frost Adept": "Ice", "Pyromancer": "Fire", "Stormcaller": "Lightning"}
SHOTEL = dict(Fire="ember", Ice="shard", Lightning="spark", Nature="leaf", Earth="stone", Arcane="rune", Shadow="orb", Light="orb", Support="note")
RAR = [("Common", 1.0), ("Uncommon", 1.06), ("Rare", 1.14), ("Epic", 1.24), ("Legendary", 1.36)]

WNAME = lambda w: w.replace("_", " ").replace("leafblade", "leaf blade").replace("thornsword", "thorn sword")

def waves():
    seg = [(3, 100, 20), (101, 500, 28), (501, 1000, 44), (1001, 4000, 89), (4001, 10000, 135), (10001, 25000, 190), (25001, 60000, 270), (60001, 100000, 232)]
    out = []
    for a, b, n in seg:
        for i in range(n):
            w = a + (b - a) * (i + .5) / n if a > 1000 else a * (b / a) ** ((i + .5) / n)
            q = 1 if w <= 500 else 10 if w <= 1000 else 50 if w <= 10000 else 250
            out.append(min(b, max(a, int(round(w / q) * q) + (1 if q > 1 else 0))))
    return sorted(out)

def dps_index(d):
    cm = 1 + d["crit"] * (.6 + d["passive"].get("critdmg", 0)); a = d.get("attack", {}); k = a.get("kind")
    wo = {"burst": lambda: a["n"] * a["coef"], "ramp": lambda: 1 + a["max"] * .7, "heavy": lambda: 1 + (a["coef"] - 1) / a["every"], "field": lambda: 1 + a["coef"] * a["dur"] / a["every"], "bounce": lambda: 1 + a["coef"]}.get(k, lambda: 1)()
    x = cm / d["interval"] * wo; e = 0; ab = 1 + d["passive"].get("ability", 0)
    for A in d["abilities"]:
        cd = A["cd"]
        for f in A["fx"]:
            t = f["type"]; c = f.get("coef", 0)
            if t in ("hit", "line", "aoe", "execute", "chain", "pounce"): e += c * f.get("count", 1) * ab * cm / cd
            elif t in ("volley", "rain"): e += c * f["count"] * ab * cm / cd
            elif t in ("consume", "lifestrike", "sacrifice", "snipe"): e += c * ab * cm / cd
            elif t == "boomerang": e += 2 * c * ab * cm / cd
            elif t == "judge": e += (c + 2 * f["each"]) * ab * cm / cd
            elif t == "field": e += c * f["dur"] * ab * cm / cd
            elif t == "summon": e += c / f["interval"] * min(f["cap"], f["life"] * (1 + d["passive"].get("summon_life", 0)) / cd)
            elif t == "status" and f["id"] in ("burn", "poison"): e += f["power"] * min(1, f["dur"] / cd)
    h = d["passive"].get("on_hit", {})
    if h.get("id") in ("burn", "poison"): e += h["power"]
    if "companion" in d: e += d["companion"]["coef"] / d["companion"]["interval"] * cm
    return x + e

def shift(hexs, r, amt):
    out = []
    dh = r.uniform(-amt, amt); ds = r.uniform(.8, 1.18); dv = r.uniform(.88, 1.1)
    for i, h in enumerate(hexs.split()):
        c = [int(h[j:j + 2], 16) / 255 for j in (1, 3, 5)]; H, S, V = colorsys.rgb_to_hsv(*c)
        if i in (0, 1, 2): H = (H + dh * (1 if i == 0 else .6 if i == 1 else .25)) % 1; S = min(.78, S * ds); V = min(.97, max(.2, V * dv))
        out.append("#%02x%02x%02x" % tuple(int(x * 255 + .5) for x in colorsys.hsv_to_rgb(H, S, V)))
    return out

HAIRC = L("#3a2a22 #5a3a26 #7a4a2a #a8652f #c98a44 #e2b45a #ead8a8 #b2492f #2b2430 #6f6a6a #e4e0da #8a3a3a")
FUR = dict(foxkin=L("#d97a3c #b85f34 #e0a060 #8a8f9c"), catkin=L("#6a5a50 #d9a060 #8a8478 #e8dcc8 #4a4656"), bearkin=L("#7a5238 #4a3a34 #a87a50 #e8e0d4"), harekin=L("#c8b090 #e8dcc8 #9a7a5c #8a8690"), wolfkin=L("#7a7f8a #4f545f #a8a298 #d8d8d8"), otterkin=L("#7a5a40 #5f4636 #a07a54"),
 ramkin=L("#e4d8c0 #8a7058 #5a4c44 #c8b498"), stagkin=L("#a8754a #8a6040 #c89a68"), mousekin=L("#b8a898 #8a7a70 #d8c8b0 #6a6468"), owlkin=L("#a88a60 #d8c8a8 #7a6a5a #e8e4dc"), crowkin=L("#33333f #4a4458 #6a6070 #e0dcd8"), frogkin=L("#7aa84a #4f8a5a #c49a3c #5a9a9a #b86a4a"), lizardkin=L("#6a9a5a #c08a4a #4a7a8a #a85a4a #8a7ab0"),
 golem=L("#9b9384 #7a7f88 #a8785a #5f6a6a #c8bca8"), automaton=L("#c08a4a #a8acb0 #8a5a44 #d8c088 #5a6a74"), wisp=L("#a8d8f0 #e0b8f8 #ffe0a0 #b0f0d0 #ffb8a0"), mushroom=L("#f0e0c8 #e0c8a8 #d8d0c8 #c8b0a0"), scarecrow=L("#dcbf86 #c8a870 #e8d0a0"), bloomkin=L("#c9d89a #a8c88a #e0c8d8 #d8d0a0"), moonfolk=L("#d6e2ea #c0c8e0 #e8dcec #a8b8d0"))
NOHAIR = set("foxkin catkin bearkin harekin wolfkin otterkin ramkin stagkin mousekin owlkin crowkin frogkin lizardkin golem automaton wisp mushroom scarecrow".split())
LAZY_OUT = dict(plate="armour", scale="armour", machine="armour")

def look(r, fid, ro, el, weapon, off):
    fa = F[fid]; o = {}
    race = r.choice(L(fa["races"])); b = r.choice(ro["build"])
    o["build"] = b
    if race != "human": o["race"] = race
    pal = shift(r.choice(fa["pals"]), r, .055); o["pal"] = pal
    if race in FUR: o["skin"] = r.choice(FUR[race])
    else: o["skin"] = r.randrange(6)
    outs = L(fa["outfits"])
    if ro["row"] == "front": outs = [x for x in outs if x not in ("dress", "robe")] * 2 + ["plate", "scale", "leather", "gi_open"] + outs[:1]
    elif ro["row"] == "back": outs = outs + ["robe", "mantle", "coat"]
    else: outs = outs + ["leather", "tunic"]
    o["outfit"] = r.choice(outs)
    if o["outfit"] == "machine" and race not in ("automaton", "human", "mousekin", "owlkin"): o["outfit"] = "coat"
    if o["outfit"] == "stone" and race not in ("golem", "human", "ramkin"): o["outfit"] = "fur"
    o["legs"] = LAZY_OUT.get(o["outfit"]) or r.choice(["fitted", "fitted", "baggy", "bare"]); o["leg_col"] = shift(pal[4] + " " + pal[4] + " " + pal[4], r, .04)[0] if r.random() < .5 else pal[1]
    o["boots"] = "sabatons" if o["legs"] == "armour" else r.choice(L("boots tall wraps sandals shoes fur"))
    hats = L(fa["hats"]) + (["helm", "crest_helm", "none"] if ro["row"] == "front" else [])
    hat = r.choice(hats)
    if race in ("mushroom",): hat = "none"
    if race in ("harekin", "stagkin", "ramkin") and hat in ("helm", "winged_helm", "horned_helm", "crest_helm", "greathelm", "hood", "beast_hood", "top_hat", "wizard", "miter", "bucket", "pumpkin", "shell"): hat = r.choice(["none", "bandana", "flowers", "circlet"])
    if hat != "none": o["hat"] = hat; o["hat_col"] = r.choice([pal[0], pal[1], pal[2]])
    if race in NOHAIR: o["hair_front"] = "none"; o["hair_back"] = "none"; o["hair_col"] = o["skin"] if isinstance(o["skin"], str) else "#3a2a22"
    else:
        o["hair_front"] = r.choice(L("side swept spiky straight curtain curls peak one_eye")); o["hair_back"] = r.choice(L("short spikes bob long wavy ponytail twintails braid braids bun buns mohawk undercut afro wild dreads topknot"))
        o["hair_col"] = r.choice(HAIRC) if race in ("human", "elf") else shift(pal[2] + " " + pal[0] + " " + pal[1], r, .08)[r.randrange(3)]
        if r.random() < .3: o["hair_tip"] = pal[r.choice([2, 5])]
        if race == "human" and b in ("stout", "broad", "hulk", "tall", "round", "standard") and r.random() < .3: o["beard"] = r.choice(L("full long braided short goatee"))
    if race == "mushroom": o["cap_col"] = shift(pal[0] + " " + pal[1] + " " + pal[2], r, .1)[r.randrange(3)]
    if race in ("foxkin", "catkin", "wolfkin", "bearkin", "otterkin", "owlkin", "crowkin", "mousekin", "harekin"): o["fur2"] = r.choice(["#fff1dc", "#f4e4c8", "#e8e4e0", "#c8c0b8"])
    o["eye_col"] = r.choice(L("#6b8f3a #4d8a8a #8a5a2c #5a7ab8 #8a5ab0 #b8842c #3f8f6a #b04a4a #5a9ac0 #c4632a")); o["mood"] = r.choice(["fierce", "calm", "bright", "bright"]) if ro["dps"] < 2 else r.choice(["fierce", "fierce", "calm", "bright"])
    if o["mood"] == "bright": del o["mood"]
    o["mouth"] = r.choice(L("smile firm grin open smile firm"))
    sl = "armour" if o["outfit"] in ("plate", "scale", "machine") else "bell" if o["outfit"] in ("robe", "mantle") else "puff" if o["outfit"] == "dress" else r.choice(L("fitted bare rolled puff wraps fitted")); o["sleeve"] = sl
    if r.random() < .55: o["gloves"] = "on"
    sh = r.choice(L(fa["sh"]) + (["plates"] if ro["row"] == "front" else ["none"]))
    if sh != "none": o["shoulders"] = sh
    if sh == "fur": o["fur_col"] = r.choice(["#ffffff", "#c8b090", "#7a6a5c", "#e8dcc8"])
    bk = r.choice(L(fa["back"]))
    if ro["shot"] == "arrow" and r.random() < .55: bk = "quiver"
    if bk == "flag": bk = "banner"
    if bk in ("wings",) and race in ("owlkin", "crowkin"): bk = "cape"
    if bk != "none": o["back"] = bk; o["back_col"] = r.choice([pal[1], pal[2], pal[0]])
    o["weapon"] = "lantern_staff" if weapon == "censer_staff" else weapon
    if off not in ("none", "flip", "eye_off"): o["off"] = off
    if off in SH.split(): o["shield_col"] = r.choice([pal[0], pal[1], pal[3]])
    pet = r.choice(L(fa["pets"])) if "Beast" not in ro["name"] else r.choice([x for x in L(fa["pets"]) if x != "none"])
    if "bat" == pet: pet = "moth"
    if "horse" == pet: pet = "none"
    if pet != "none": o["pet"] = pet; o["pet_col"] = r.choice([pal[0], pal[2], "#d98a4a", "#8a7a6a", "#c8b090", "#7fa8b8"]); o["pet_col2"] = "#f6ead4"
    if r.random() < .4: o["belt"] = "pouches"
    o["emblem"] = fa["emblem"]; o["aura"] = fa["aura"]
    if r.random() < .2 and race in ("human", "elf"): o["extra"] = [r.choice(["freckles", "scar", "paint"])]
    return o

def hue(h):
    c = [int(h[j:j + 2], 16) / 255 for j in (1, 3, 5)]; H, S, V = colorsys.rgb_to_hsv(*c)
    return -1 if S < .16 else int(H * 12)
LW = dict(race=2.0, build=1.5, outfit=2.0, hat=2.0, hair=1.0, weapon=2.0, off=1.0, back=1.5, shoulders=1.0, pet=1.5, hue=1.0, hue2=.5)
def lookvec(o):
    return dict(race=o.get("race", "human"), build=o["build"], outfit=o["outfit"], hat=o.get("hat", "-"), hair=o["hair_front"] + o["hair_back"], weapon=o["weapon"], off=o.get("off", "-"), back=o.get("back", "-"), shoulders=o.get("shoulders", "-"), pet=o.get("pet", "-"), hue=hue(o["pal"][0]), hue2=hue(o["pal"][1]))
def lookdist(a, b): return sum(w for k, w in LW.items() if a[k] != b[k])

def main():
    ws = waves(); fids = list(F); count = {f: 0 for f in fids}; quota = N // len(fids)
    rcount = {r: 0 for r in ROLES}; used = set(); lores = set(); out = []; vecs = []; sigs = []; rej = dict(play=0, looks=0, name=0)
    orig = json.load(open("data/fighters/fighters.json", encoding="utf-8"))["fighters"]
    used |= {f["name"] for f in orig}
    for n in ROLES: ROLES[n]["name"] = n
    for i, w in enumerate(ws):
        open_ = [f for f in fids if F[f]["start"] <= w and count[f] < quota] or [min((f for f in fids if count[f] < quota), key=lambda f: F[f]["start"])]
        left = lambda f: count[f] / quota
        lo = min(left(f) for f in open_); fid = R.choice([f for f in open_ if left(f) <= lo + .06]); fa = F[fid]; count[fid] += 1
        rmin = min(rcount.values()); rn = R.choice([r for r in ROLES if rcount[r] <= rmin + 1 and (r not in FIXEL or FIXEL[r] in L(fa["el"]) or rcount[r] <= rmin)]); ro = ROLES[rn]; rcount[rn] += 1
        ri = min(4, max(0, int(R.triangular(0, 5, .8 + 2.2 * min(1, i / 700))))); rar, rm = RAR[ri]
        for att in range(400):
            r = random.Random(f"{SEED}:{i}:{att}")
            el = FIXEL.get(rn) or r.choice(L(fa["el"]))
            weapon = r.choice(ro["wp"]); off = r.choice(ro["off"])
            melee = ro["row"] == "front"
            at = attacks(r, el, melee, ro["iv"] > 1.5); ak = r.choice(ro["atk"]); ad, atx, aw, ag = at[ak]
            ps = passives(r, el, r); pks = [k for k, v in ps.items() if set(v[3].split()) & set(ro["ptag"]) and not (k == "pen" and el not in ("Physical", "Earth", "Mechanical", "Nature"))]
            pk = r.choice(pks); pd, ptx, pf, _ = ps[pk]
            abs_ = abilities(r, el, melee); aks = [k for k, v in abs_.items() if set(v[4].split()) & set(ro["atag"])]
            first = [k for k in aks if ro["atag"][0] in abs_[k][4].split()]
            a1 = r.choice(first or aks); a2 = r.choice([k for k in aks if k != a1 and k.split("_")[0] != a1.split("_")[0]])
            if a1.startswith("consume") or a2.startswith("consume"):		# a payoff needs its setup
                s = (a1 if a1.startswith("consume") else a2).split("_")[1]
                if "hit_" + s not in ps: continue
                pk = "hit_" + s; pd, ptx, pf, _ = ps[pk]
            sig = (ak, pk, a1, a2, rn, el)
            bad = False
            for q in sigs:
                same = (q[0] == ak) + (q[1] == pk) + (q[2] == a1 or q[3] == a1) + (q[3] == a2 or q[2] == a2)
                if same >= 4 or (same == 3 and (q[4] == rn or q[5] == el)): bad = True; break
            if bad: rej["play"] += 1; continue
            lk = look(r, fid, ro, el, weapon, off); v = lookvec(lk); need = 6.5 if att < 250 else 5.5
            if any(lookdist(v, q) < need for q in vecs): rej["looks"] += 1; continue
            nm = None
            for t in range(60):
                rt = r.choice(L(fa["roots"])); tl = r.choice(L(TAIL[rn.replace(" ", "_")])); 
                if rt.lower().endswith(tl[0]) or rt.lower() == tl or rt.lower()[-3:] == tl[-3:]: continue
                comp = rt + tl; x = comp if r.random() < .42 and comp not in used else r.choice(GIVEN) + " " + comp
                if x not in used and len(x) <= 21: nm = x; break
            if nm is None: rej["name"] += 1; continue
            break
        else: raise SystemExit(f"no room for entry {i} ({rn}, {fid})")
        used.add(nm); used.add(nm.split()[-1]) if " " not in nm else None
        sigs.append(sig); vecs.append(v)
        d = dict(id=f"FTR-{1001 + i}", name=nm, role=rn, families=ro["fam"], faction=fid, element=el, rarity=rar, row=ro["row"], wave=w)
        d["hp"] = round(ro["hp"] * r.uniform(.9, 1.12) * (1 + (rm - 1) * .7), 2); d["interval"] = round(ro["iv"] * r.uniform(.82, 1.22), 2); d["range"] = round(ro["rg"] * r.uniform(.92, 1.1), 1)
        d["armour"] = round(ro["arm"] * r.uniform(.8, 1.25)); d["crit"] = round(ro["crit"] * r.uniform(.8, 1.3), 2)
        d["shot"] = "melee" if melee else (SHOTEL.get(el, ro["shot"]) if ro["shot"] in ("orb", "rune", "leaf", "spark") else ro["shot"])
        if "splash" in ad: d["splash"] = ad["splash"]
        elif "chain" in ad: d["chain"] = ad["chain"]
        elif ad: d["attack"] = ad
        d["policy"] = r.choice(ro["pol"])
        if any(x in ro["fam"] for x in ("healer",)): d["heal"] = u(r, 1.2, 2.0, .1)
        elif {"heal_one", "heal_team", "revive"} & {a1, a2}: d["heal"] = u(r, .8, 1.2, .1)
        if rn == "Beast Keeper": d["companion"] = dict(coef=u(r, .6, 1.0, .1), interval=u(r, .7, 1.1, .1)); lk.setdefault("pet", "fox")
        d["passive"] = dict(text=(atx + " " if atx else "") + ptx, **pd)
        aa = []
        adj = r.sample(ADJ[el], 2)
        for q, k in enumerate((a1, a2)):
            nn, cd, fx, tx, _ = abs_[k]; no = r.choice(nn)
            if no == adj[q]: no = nn[(nn.index(no) + 1) % len(nn)]
            aa.append(dict(name=adj[q] + " " + no.replace("~", " "), cd=cd, text=tx, fx=fx))
        d["abilities"] = aa
        idx = dps_index(d); group = 1 + (ag - 1) * .45
        d["atk"] = round(ro["dps"] * rm * r.uniform(.94, 1.06) / (idx * pf ** .8 * group / aw ** 0), 3)
        for t in range(80):
            lore = r.choice(fa["homes"]).replace("{n}", str(r.randint(3, 499))); q = r.choice(QUIRKS)
            for k, vv in SLOTS.items():
                if "{" + k + "}" in q: q = q.replace("{" + k + "}", r.choice(vv))
            lore = lore[0].upper() + lore[1:] + ". " + q
            if lore not in lores: break
        lores.add(lore); d["lore"] = lore
        d["evolution"] = r.choice(EVOLVE).replace("{w}", WNAME(weapon))
        src = None
        if w > 110 and i % 6 == 0:
            opts = [("contracts", "contract_seals", 100, 25)] + ([("rift", "rift_shards", 500, 40)] if w > 520 else []) + ([("citadel", "chronal_marks", 10000, 30)] if w > 10100 else []) + ([("gauntlet", "eternal_sigils", 60000, 25)] if w > 60100 else [])
            m = opts[-1] if r.random() < .6 else r.choice(opts); src = dict(mode=m[0], currency=m[1], amount=int(m[3] * rm * (1 + ri * .5)))
        if src: d["source"] = src
        d["look"] = lk
        out.append(d)
    json.dump(dict(version=1, note="Made by tools/content/make_catalogue.py. IDs are permanent: append, never renumber.", factions=[dict(id=k, name=v["name"], text=v["text"], emblem=v["emblem"]) for k, v in F.items()], fighters=out), open("data/fighters/catalogue.json", "w", encoding="utf-8", newline="\n"), ensure_ascii=False, separators=(",", ":"))
    three = sum(1 for a, b in itertools.combinations(sigs, 2) if sum((a[0] == b[0], a[1] == b[1], a[2] in b[2:4], a[3] in b[2:4])) >= 3)
    md = min(lookdist(a, b) for a, b in itertools.combinations(vecs, 2))
    print(len(out), "fighters; rejected", rej, "| pairs that share 3 of 4 rules (always another role and element):", three, "| smallest look distance", md)
    print("roles", min(rcount.values()), max(rcount.values()), "| rarities", {x[0]: sum(1 for o in out if o["rarity"] == x[0]) for x in RAR}, "| elements", {e: sum(1 for o in out if o["element"] == e) for e in ADJ})
    print("atk", min(o["atk"] for o in out), max(o["atk"] for o in out), "| abilities", len({k for s in sigs for k in s[2:4]}), "passives", len({s[1] for s in sigs}), "attacks", len({s[0] for s in sigs}), "| from modes", sum("source" in o for o in out))
    tot = lambda W: sum(1 for x in ws if x <= W) + sum(1 for f in orig if f["wave"] <= W)
    print("by wave", {W: tot(W) for W in (100, 500, 1000, 4000, 10000, 25000, 60000, 100000)})
    for d in orig: print(d["name"], round(dps_index(d) * d["atk"], 2), end="; ")
if __name__ == "__main__": main()
