"""Writes the content of the six expansion packs: packs/<id>/pack.json (inside the download) and data/packs/packs.json (the
shelf inside the game). Fighters come from the rules of make_catalogue.py. IDs are permanent: append, never renumber.
Run from the project folder: python tools/content/make_packs.py. Sizes and checksums are filled in by tools/build/packs.py."""
import json, os, random, sys
sys.path.insert(0, os.path.dirname(__file__))
import make_catalogue as mc
from make_catalogue import L, F, ROLES, RAR, FIXEL, SHOTEL, attacks, passives, abilities, look, dps_index, u, ADJ, EVOLVE, WNAME, QUIRKS, SLOTS, SH

CK = "paper card deep ink soft line brown green terra gold blue red green_b terra_b good warm".split()
def colours(s): return dict(zip(CK, ("#" + x for x in s.split())))

PACKS = [
dict(id="deep", name="Tides of the Deep", tag="The road runs along the sea bed now. Please keep breathing.", colour="#2f7f8c", colour2="#f0a08a", wave=30, gems=300, ribbons=30, emblem="drop",
  mods={"x:dmg:all": .10, "x:coin_gain": .15, "x:heal_power": .15},
  theme=dict(name="Undertow", text="Deep green water and a little coral.", dark=True, colours=colours("16303a 1d3b46 10252e eaf6f2 a9c9c6 3f6d76 8fc9c0 7fd6a4 f2a08a f0cf7e 86c8f0 f28c86 2f7d63 a8543f 1f4a40 43433a"), field=dict(sun="#a8e4e0", sun_e=.72, amb="#6fb4c4", amb_e=.95, fog="#3f8593")),
  button=dict(name="Pebble", text="Round as something the sea gave back.", radius=[20, 20, 20, 20], border=2, bottom=4),
  scenery=dict(name="The Sunken Road", text="Coral gardens, kelp forests and a ship that took the short way.", kit="reef", weather="motes", ambience="coast", ground="#4f8f8a", ground2="#6aa79a", path="#d8c49a", edge="#a8936a", rock="#6d8a90", foliage=["#3f8a6a", "#5aa87a", "#2f6f6a"], accent=["#f0907c", "#f4c06a", "#c88ad0"], sun="#cdf2ec", sun_e=.95, amb="#7fc0c8", amb_e=.72, fog="#6fb3b8", life="coast"),
  track=dict(name="Slow Water", bpm=70, prog=["Dm", "A#", "F", "C", "Gm", "Dm", "A#", "C"], scale=[0, 3, 5, 7, 10], seed=101, style="calm"),
  origin=dict(name="Tidebound", text="They walked into the sea one day and simply kept walking.", el="Ice Wind Support Nature", races="human otterkin frogkin moonfolk lizardkin", outfits="scale coat tunic robe", hats="shell circlet bandana none", sh="shell crystal none", back="shell short_cape cape none", emblem="drop", aura="motes", pets="fish turtle snail none", pals=["#2f7f8c #f0a08a #e8dcb8 #a8c0c0 #4a5a60 #9ff0e0", "#3f6fa0 #f4c06a #dff0ea #90a8b0 #40505f #a0e0ff", "#4a9a7a #c88ad0 #f4e6c8 #a0b8a8 #4a4a50 #d0ffd8"], homes=["keeps an oyster bed below the harbour", "was a lighthouse keeper until the light went under", "navigates by the taste of the water"]),
  people=[("Orla Brinehand", "Vanguard"), ("Tam Undertow", "Lancer"), ("Pearl Fathom", "Healer"), ("Kelpie Joss", "Frost Adept"), ("Captain Wrackline", "Artillerist"), ("The Drowned Bell", "Oracle")],
  bond=dict(name="Spring Tide", mods={"cdr:all": .06}),
  relic=dict(name="Nautilus Horn", text="Calling a helper or a device makes the caller 40% stronger for 4 seconds. Coins \u221210%.", mods={"coin_gain": -.1, "summon_power": .25}, rule=dict(type="calling", amount=.4, cap=1.2)),
  plan=dict(name="The Tide Table", icon="festival_ribbons", text="Twelve seconds in, twelve seconds out. The sea has never been late.", who="Fighter", dmg=1.35, others=1.0, mods={"cdr:all": .08}, price={"aspd:all": -.05}, rule=dict(type="tide", every=12.0, push=2.4, secs=.5), rule_text="Every 12 seconds a wave rolls down the road, pushes enemies back and hits all of them for half a second of the squad's strength."),
  tale=dict(name="The Bell Below", text="A bell rings under the water. Somebody has to be ringing it.", chapters=[("Ankle deep", "Enemies walk faster with the current.", {"enemy_speed": 1.3}), ("The kelp gate", "Enemies carry 30 more armour.", {"enemy_armour": 30}), ("No air", "Healing works at half strength.", {"healing": .5}), ("The wreck", "Far more enemies, a little weaker.", {"budget": 1.8, "enemy_hp": .85}), ("Whoever rings", "Fallen fighters stay down and enemies hit harder.", {"no_revive": 1, "enemy_dmg": 1.25})], bonus={"x:coin_gain": .06})),
dict(id="clockwork", name="Clockwork Carnival", tag="The fair that winds itself up every morning. Nobody has met the owner.", colour="#b0762c", colour2="#7a2f3a", wave=80, gems=600, ribbons=50, emblem="gear",
  mods={"x:tower_dmg": .5, "x:dmg:all": .10, "device_power": .15},
  theme=dict(name="Brasswork", text="Polished brass, oiled wood and one red curtain.", dark=False, colours=colours("efe2c6 f9f0da dccaa2 33241a 6a5340 b08a4c 7c4a1e 4d6e3a a03a2e 8f5d10 3a6a86 a02c28 4d6e3a a03a2e dbe3c2 f4dca0"), field=dict(sun="#ffdca0", sun_e=1.05, amb="#d8c0a0", amb_e=.95, fog="#e6cf9e")),
  button=dict(name="Plate", text="Cut corners, two rivets short of a machine.", radius=[8, 8, 8, 8], detail=1, border=3, bottom=5),
  scenery=dict(name="The Fairground", text="Striped tents, a wheel that never stops and prizes nobody can win.", kit="carnival", weather="petals", ambience="meadow", ground="#8f9a56", ground2="#a8ac62", path="#d2ab74", edge="#9a7448", rock="#9a8c78", foliage=["#7a8a44", "#95a050", "#66763c"], accent=["#c8443a", "#f0c050", "#3f7f94"], sun="#ffe6b4", sun_e=1.08, amb="#c8b89c", amb_e=.64, fog="#e6d3a4", life="meadow"),
  track=dict(name="The Winding Waltz", bpm=112, prog=["G", "D", "Em", "C", "G", "B", "C", "D"], scale=[0, 2, 4, 7, 9], seed=212, style="field"),
  origin=dict(name="The Winders", text="Fairground engineers. Every one of them carries a key and none will say for what.", el="Mechanical Physical Lightning Fire", races="human automaton mousekin catkin", outfits="machine coat leather tunic", hats="top_hat goggles antenna cap", sh="gear epaulette none", back="gear clock backpack tanks", emblem="gear", aura="gears", pets="drone cat beetle none", pals=["#b0762c #7a2f3a #f0dcae #c8b088 #5a3c28 #ffd070", "#3f7f94 #c8443a #f4e2b8 #b89868 #4a3830 #ffc060", "#7a2f3a #d8a040 #efe0c0 #a89878 #403030 #ffe08a"], homes=["sold tickets to a ride that was never built", "repairs carousels and holds grudges", "was wound up in spring and is still going"]),
  people=[("Barker Tock", "Bard"), ("Madame Escapement", "Chronomancer"), ("Rivet the Strong", "Brawler"), ("Penny Mainspring", "Engineer"), ("The Ticket Taker", "Gunslinger"), ("Old Automaton Nine", "Shieldbearer")],
  bond=dict(name="In Good Order", mods={"device_power": .12}),
  relic=dict(name="Brass Ticket", text="16% of hits land twice. Range \u22125%.", mods={"range:all": -.05, "device_power": .2}, rule=dict(type="twin", amount=.16, cap=.4)),
  plan=dict(name="Overwound", icon="nav_buildings", text="If it rattles, it works. If it hums, stand back.", who="Fighter", dmg=.9, others=.9, mods={"x:tower_dmg": 3.0, "device_power": .3}, price={}, rule=dict(type="overwind", secs=.7), rule_text="Every ability a fighter uses winds all attacking structures 0.7 seconds forward."),
  tale=dict(name="The Owner of the Fair", text="The fair has an owner. The owner has a list. You are on it.", chapters=[("Ticket booth", "At most six fighters may take part.", {"max_fighters": 6}), ("House of mirrors", "Many enemies, thin ones.", {"budget": 1.9, "enemy_hp": .75}), ("The strength test", "Few enemies, enormous ones.", {"budget": .5, "enemy_hp": 2.4}), ("Out of order", "Structures stay cold.", {"no_structures": 1}), ("Closing time", "Everything hurries.", {"enemy_speed": 1.5, "window": .6})], bonus={"x:tower_dmg": .25})),
dict(id="frostlight", name="Frostlight Vale", tag="It has been evening there for eleven years. Everybody likes it.", colour="#5a7fc0", colour2="#8fe0c8", wave=150, gems=1200, ribbons=80, emblem="star",
  mods={"x:hp:all": .20, "x:dmg:all": .10, "chill_power": .15},
  theme=dict(name="Aurora", text="Blue dusk with green light above the ridge.", dark=True, colours=colours("1e2640 283250 161c32 eef4ff b0bfdc 4f628e a0c0f0 86e0b8 f0a890 f0d88a 90c0ff f490a0 2f7a62 8a4a6a 234a4c 444058"), field=dict(sun="#c4d4f4", sun_e=.74, amb="#94a6cc", amb_e=.92, fog="#5a78b0")),
  button=dict(name="Shard", text="Leans forward, like someone walking into the wind.", radius=[3, 3, 3, 3], border=2, bottom=3, skew=.14),
  scenery=dict(name="The Long Evening", text="Snow lanterns, ice arches and pines that hum.", kit="aurora", weather="snow", ambience="frost", ground="#9fb4d0", ground2="#c0d2e4", path="#98948c", edge="#747480", rock="#7f8cab", foliage=["#3f6a80", "#4f8088", "#355a78"], accent=["#8fe0c8", "#a8b8ff", "#f0a8d0"], sun="#d4e0fa", sun_e=.86, amb="#9cacd0", amb_e=.78, fog="#8ea6d4", life="highlands"),
  track=dict(name="Eleven Years of Evening", bpm=66, prog=["Em", "C", "G", "D", "Am", "Em", "C", "B"], scale=[0, 2, 3, 7, 10], seed=307, style="calm"),
  origin=dict(name="Vale Wardens", text="They keep the lamps lit so that the evening has something to look at.", el="Ice Light Arcane", races="human elf harekin wolfkin moonfolk", outfits="fur mantle coat robe", hats="hood nightcap beast_hood circlet none", sh="fur crystal none", back="mantle lantern_pole crystals cape", emblem="star", aura="shards", pets="hare owl wolf none", pals=["#5a7fc0 #8fe0c8 #f0f4ff #b0c0d8 #40486a #c0f0ff", "#7a6ac0 #f0a8d0 #e8f0ff #a8b0d0 #3a3a5a #d8d0ff", "#3f7a90 #f4e0b0 #eef6fa #a0b8c8 #384860 #b0ffe8"], homes=["lights four hundred lamps before supper", "knows which ice will hold", "has not seen a morning since childhood"]),
  people=[("Ingrid Lamplight", "Priest"), ("Halvard Coldhand", "Warden"), ("Siv of the Ridge", "Marksman"), ("Snowe Hollis", "Duelist"), ("Aurora Vantage", "Mage"), ("The Eleventh Winter", "Celestial Knight")],
  bond=dict(name="Lamps in the Snow", mods={"hp:all": .10}),
  relic=dict(name="Evening Lamp", text="Burning or poisoned enemies are 14% slower. Critical damage \u221210%.", mods={"critdmg:all": -.1, "chill_power": .3}, rule=dict(type="moth", amount=.14, cap=.4)),
  plan=dict(name="First Frost", icon="g_shield", text="The road is slippery. We put a sign up. They cannot read.", who="Fighter", dmg=1.3, others=1.0, mods={"chill_power": .2}, price={"x:coin_gain": -.1}, rule=dict(type="frost_in", power=.35, dur=7.0, hold=1.2), rule_text="Every enemy steps onto the road frozen for 1.2 seconds and stays chilled for 7. Bosses are only chilled."),
  tale=dict(name="The Night Post", text="A letter has to cross the vale. It is addressed to the sun.", chapters=[("Black ice", "Enemies arrive close together.", {"window": .5}), ("Thin blood", "Healing works at half strength and enemies hit harder.", {"healing": .5, "enemy_dmg": 1.2}), ("The hollow pines", "Abilities do not recharge.", {"silence": 1}), ("Whiteout", "Enemies carry 60 more armour.", {"enemy_armour": 60}), ("To the sun", "Fallen fighters stay down.", {"no_revive": 1, "enemy_hp": 1.2})], bonus={"x:hp:all": .08})),
dict(id="ashen", name="The Ashen Crown", tag="A kingdom under a volcano. The rent was very reasonable.", colour="#a83a24", colour2="#f0a040", wave=400, gems=2500, ribbons=120, emblem="flame",
  mods={"x:dmg:all": .20, "x:burn_power": .25, "x:boss_reward": .20},
  theme=dict(name="Obsidian", text="Black glass with fire behind it.", dark=True, colours=colours("241c1e 30262a 191214 fbeade cfb2a4 74504a e0a070 b0cc78 ff9058 f6c054 98b8e8 ff7a68 566f30 a83a24 3c4430 56332a"), field=dict(sun="#ffb080", sun_e=.8, amb="#c08078", amb_e=.8, fog="#6a3a34")),
  button=dict(name="Brand", text="Two corners burnt off, on purpose.", radius=[16, 2, 16, 2], border=2, bottom=5),
  scenery=dict(name="Under the Mountain", text="Black rock, slow lava and the ribs of something old.", kit="ash", weather="embers", ambience="emberfen", ground="#5a4a4a", ground2="#6e5850", path="#94786a", edge="#4a3432", rock="#4c4044", foliage=["#6a4a40", "#80563c", "#544044"], accent=["#ff8a3c", "#ffc054", "#d8483c"], sun="#ffc090", sun_e=.96, amb="#a87870", amb_e=.68, fog="#8a5248", life="emberfen"),
  track=dict(name="The Mountain Turns Over", bpm=96, prog=["Dm", "Dm", "A#", "C", "Dm", "Gm", "A", "A"], scale=[0, 2, 3, 7, 8], seed=419, style="field"),
  origin=dict(name="Crown of Ash", text="Heirs of a kingdom nobody else wanted. They have excellent posture.", el="Fire Earth Shadow Physical", races="human lizardkin ramkin golem", outfits="plate leather scale mantle", hats="crown horned_helm helm hood none", sh="spikes plates bone", back="torn_cape cape swords none", emblem="flame", aura="motes", pets="dragon boar none none", pals=["#a83a24 #f0a040 #3a2c30 #8a7a78 #2a2024 #ffb050", "#5a2a34 #e06030 #e8c8a0 #706068 #302028 #ff9040", "#40343a #c84030 #f0c060 #988078 #281c20 #ffd070"], homes=["was crowned at noon and evacuated at one", "irons shirts on the kitchen floor", "polishes a throne that is still warm"]),
  people=[("Queen Cinder Vael", "Pyromancer"), ("Sir Basalt", "Paladin"), ("Ember Roe", "Berserker"), ("The Coal Page", "Assassin"), ("Mother Caldera", "Geomancer"), ("Ash That Was King", "Reaper")],
  bond=dict(name="House of Embers", mods={"dmg:all": .10}),
  relic=dict(name="Cinder Crown", text="Bosses arrive with 12% less health. Fighter health \u221210%.", mods={"hp:all": -.1, "burn_power": .3}, rule=dict(type="crown", amount=.12, cap=.35)),
  plan=dict(name="The Pyre", icon="g_flame", text="Warmth, light, and an end to the discussion.", who="Fighter", dmg=1.25, others=1.0, mods={"burn_power": .3}, price={"x:hp:all": -.15}, rule=dict(type="pyre", count=2, radius=3.6, power=.5, dur=4.0), rule_text="An enemy that falls sets the two nearest ones on fire for 4 seconds."),
  tale=dict(name="The Empty Throne", text="Somebody has to sit on it before the mountain does.", chapters=[("The warm stairs", "Enemies hit much harder.", {"enemy_dmg": 1.5}), ("Honour guard", "Few enemies, enormous ones.", {"budget": .5, "enemy_hp": 2.5}), ("One banner", "Only fighters who share the first fighter's element.", {"one_element": 1}), ("Lava lamp", "Fallen fighters stay down.", {"no_revive": 1, "enemy_dmg": 1.2}), ("Coronation", "At most five fighters may take part.", {"max_fighters": 5})], bonus={"x:dmg:all": .06})),
dict(id="masquerade", name="Moonlit Masquerade", tag="Dress code: anyone else.", colour="#6a4a9a", colour2="#e8c0f0", wave=1000, gems=6000, ribbons=160, emblem="moon",
  mods={"x:dmg:all": .20, "x:crit_hit": .15, "x:summon_power": .30},
  theme=dict(name="Moonsilk", text="Violet silk, silver thread and very little light.", dark=True, colours=colours("261f38 322848 1b152a f8f0ff c6b6dc 655488 d0b0f0 98d8a8 f0a0c0 f2d48a a0b8ff ff8ca0 47754e 8a3f78 344a48 52405c"), field=dict(sun="#d4c8f4", sun_e=.78, amb="#9a8cc8", amb_e=.88, fog="#4c3c78")),
  button=dict(name="Halo", text="A thin line and a glow. Very mysterious.", radius=[12, 12, 12, 12], border=1, bottom=1, glow=7),
  scenery=dict(name="The Midnight Garden", text="Moon gates, tall mushrooms and hedges with opinions.", kit="moon", weather="motes", ambience="mystic", ground="#5c6488", ground2="#707a9c", path="#b4a8c0", edge="#6a5a94", rock="#7a74a4", foliage=["#4a5a94", "#6050a0", "#3f6a8c"], accent=["#e8b0f0", "#b0e0ff", "#ffe0a0"], sun="#dcd4fa", sun_e=.86, amb="#9c90cc", amb_e=.8, fog="#7466b0", life="quiet"),
  track=dict(name="Everyone Else's Face", bpm=100, prog=["Am", "Em", "F", "C", "Dm", "Am", "B", "Em"], scale=[0, 2, 3, 5, 7, 8, 11], seed=523, style="field"),
  origin=dict(name="The Uninvited", text="They come to every ball. Nobody remembers sending the letters.", el="Shadow Arcane Light", races="human elf moonfolk crowkin catkin foxkin", outfits="dress coat robe mantle", hats="mask_half veil top_hat feathers tricorn", sh="feather epaulette flower none", back="cape wings short_cape fairy", emblem="moon", aura="runes", pets="moth cat ghost none", pals=["#6a4a9a #e8c0f0 #f4ecff #b8a8d0 #3a2c50 #f0b0ff", "#3a4a8a #f0d080 #ece8ff #a0a0c8 #2c2c48 #c0d0ff", "#8a3f78 #a8c8f0 #fff0f8 #c0a0b8 #402840 #ffc0e8"], homes=["has danced with every host and thanked none", "wears a mask under the mask", "arrives at midnight and leaves before it"]),
  people=[("Lady Nocturne", "Dancer"), ("The Second Guest", "Shadow Dancer"), ("Harlequin Vesper", "Puppeteer"), ("Count Lantern", "Spellblade"), ("Mira Halfmoon", "Rune Scribe"), ("Nobody in Particular", "Summoner")],
  bond=dict(name="The Last Dance", mods={"critdmg:all": .25}),
  relic=dict(name="Porcelain Smile", text="Every tenth enemy defeated in a lane makes that lane 35% faster for 3 seconds. Healing \u221210%.", mods={"heal_power": -.1, "critdmg:all": .2}, rule=dict(type="drum", amount=.35, cap=.8)),
  plan=dict(name="The Masked Ball", icon="g_moon", text="Every guest who falls gets up again, on our side.", who="Fighter", dmg=1.2, others=1.0, mods={"x:summon_power": .5}, price={"x:hp:all": -.1}, rule=dict(type="masque", every=6, coef=1.1, life=9.0), rule_text="Every sixth enemy that falls rises as a ghost and fights 9 seconds for whoever defeated it."),
  tale=dict(name="The Host", text="Everybody at the ball is a guest. That is the problem.", chapters=[("The cloakroom", "At most five fighters may take part.", {"max_fighters": 5}), ("Quadrille", "Enemies walk much faster.", {"enemy_speed": 1.6}), ("Whispers", "Abilities do not recharge.", {"silence": 1}), ("Unmasking", "Twice as many enemies.", {"budget": 2.0, "enemy_hp": .9}), ("Midnight, again", "Fallen fighters stay down and structures stay cold.", {"no_revive": 1, "no_structures": 1})], bonus={"x:crit_hit": .06})),
dict(id="lostsun", name="Dunes of the Lost Sun", tag="They buried the sun here once. It did not help.", colour="#c08a2c", colour2="#2f8f88", wave=2500, gems=15000, ribbons=240, emblem="sun",
  mods={"x:dmg:all": .30, "x:xp_gain": .30, "x:material_gain": .30},
  theme=dict(name="Sunstone", text="Sand, turquoise and old gold.", dark=False, colours=colours("f6e8c8 fef7e2 e6d2a0 3a2a14 705a36 c8a050 8a5a14 2a7a70 b0501e 8c6008 2a6a9a a83420 2a7a70 b0501e d4e6d0 fae0a0"), field=dict(sun="#fff0b0", sun_e=.96, amb="#d8c8b0", amb_e=.92, fog="#f4dca0")),
  button=dict(name="Tablet", text="Carved, not printed.", radius=[2, 2, 2, 2], border=3, bottom=6, step=True),
  scenery=dict(name="The Buried Sun", text="Dunes, broken pyramids and a door in the sand.", kit="dune", weather="petals", ambience="highlands", ground="#c4a672", ground2="#d0b684", path="#b08a62", edge="#8f6a44", rock="#c09058", foliage=["#6a8a4a", "#86a052", "#507848"], accent=["#2f9f94", "#f0c040", "#c8563a"], sun="#fff0d0", sun_e=.98, amb="#d0c4b0", amb_e=.6, fog="#f0d8a0", life="coast"),
  track=dict(name="A Door in the Sand", bpm=88, prog=["Em", "F", "Em", "Dm", "Em", "F", "G", "Em"], scale=[0, 1, 4, 5, 7, 8, 10], seed=631, style="field"),
  origin=dict(name="Keepers of Noon", text="They dig, they measure, and they apologise to the sun every morning.", el="Light Earth Fire Wind", races="human catkin lizardkin golem crowkin", outfits="gi_open robe leather mantle", hats="turban circlet crown veil none", sh="one plates feather none", back="sun_disc cape scarf scrolls", emblem="sun", aura="motes", pets="cat beetle hawk none", pals=["#c08a2c #2f8f88 #f8ecc8 #d0b888 #6a4a28 #ffe890", "#2f7f88 #e0a838 #fff4d8 #c8a878 #5a4030 #fff0a0", "#a8502c #f0c858 #f4e4c0 #c0a070 #583820 #ffd878"], homes=["dug for eleven summers and found the door", "sets the hour by a shadow", "keeps a pocket of sand from every tomb"]),
  people=[("Amun-Set the Early", "Swordsman"), ("Nefri Sandglass", "Alchemist"), ("Scarab Ten", "Beast Keeper"), ("The Long Shadow", "Archer"), ("High Noon", "Monk"), ("She Who Counts the Days", "Shaman")],
  bond=dict(name="Under One Sun", mods={"dmg:all": .08, "xp_gain": .10}),
  relic=dict(name="Shadowless Dial", text="Every wave begins with abilities 60% nearer to ready. Attack speed \u22125%.", mods={"aspd:all": -.05, "cdr:all": .08}, rule=dict(type="early", amount=.6, cap=1.0)),
  plan=dict(name="The Sandglass", icon="g_clock", text="Turn it over. Everybody holds still. Everybody else does not.", who="Fighter", dmg=1.3, others=1.0, mods={"aspd:all": .08}, price={"x:coin_gain": -.15}, rule=dict(type="sandglass", every=14.0, hold=1.8), rule_text="Every 14 seconds time stops for the enemies for 1.8 seconds. Bosses are only slowed."),
  tale=dict(name="The Door in the Sand", text="It is not locked. It was never locked. That is what worries them.", chapters=[("Shifting ground", "Enemies arrive close together and fast.", {"enemy_speed": 1.4, "window": .6}), ("The water line", "Healing works at half strength.", {"healing": .5, "enemy_dmg": 1.3}), ("Sealed hands", "Enemies carry 80 more armour.", {"enemy_armour": 80}), ("The weighing", "Only fighters who share the first fighter's element.", {"one_element": 1}), ("Noon below", "Few enemies, colossal ones.", {"budget": .5, "enemy_hp": 3.0})], bonus={"x:xp_gain": .10})),
]

RARITY = [0, 1, 2, 3, 3, 4]
SPREAD = [1.0, 1.35, 1.9, 2.8, 4.5, 8.0]		# where the six join, as a multiple of the wave the pack opens at

def fighter(n, i, p):
    name, rn = p["people"][i]; ro = ROLES[rn]; ro["name"] = rn; o = p["origin"]; ri = RARITY[i]; rar, rm = RAR[ri]
    fid = "pack_" + p["id"]; F[fid] = dict(o, start=1)
    used = p.setdefault("_used", [])
    for att in range(3000):
        r = random.Random(f"packs:{p['id']}:{i}:{att}"); el = FIXEL.get(rn) or r.choice(L(o["el"]))
        weapon, off, melee = r.choice(ro["wp"]), r.choice(ro["off"]), ro["row"] == "front"
        ad, atx, aw, ag = (at := attacks(r, el, melee, ro["iv"] > 1.5))[(ak := r.choice(ro["atk"]))]
        ps = passives(r, el, r); pks = [k for k, v in ps.items() if set(v[3].split()) & set(ro["ptag"]) and not (k == "pen" and el not in ("Physical", "Earth", "Mechanical", "Nature"))]
        pk = r.choice(pks); pd, ptx, pf, _ = ps[pk]
        ab = abilities(r, el, melee); aks = [k for k, v in ab.items() if set(v[4].split()) & set(ro["atag"]) and not k.startswith("consume")]
        a1 = r.choice([k for k in aks if ro["atag"][0] in ab[k][4].split()] or aks); a2 = r.choice([k for k in aks if k.split("_")[0] != a1.split("_")[0]])
        lk = look(r, fid, ro, el, weapon, off)
        sig = {ak, pk, a1, a2}; vec = mc.lookvec(lk)
        if any(len(sig & s) > 1 or mc.lookdist(vec, v) < 7 for s, v in used): continue
        used.append((sig, vec)); break
    else: raise SystemExit("no room for " + name)
    w = p["wave"] * SPREAD[i]; w = int(round(w / 10) * 10) if w < 1000 else int(round(w / 50) * 50)
    if "bat" == lk.get("pet"): lk["pet"] = "moth"
    d = dict(id=f"FTR-9{n + 1}{i + 1:02d}", name=name, role=rn, families=ro["fam"], faction=fid, element=el, rarity=rar, row=ro["row"], wave=max(w, p["wave"]), pack=p["id"], catalogue=True)
    d["hp"] = round(ro["hp"] * r.uniform(.95, 1.1) * (1 + (rm - 1) * .7), 2); d["interval"] = round(ro["iv"] * r.uniform(.85, 1.2), 2); d["range"] = round(ro["rg"] * r.uniform(.95, 1.1), 1)
    d["armour"] = round(ro["arm"] * r.uniform(.85, 1.2)); d["crit"] = round(ro["crit"] * r.uniform(.85, 1.25), 2)
    d["shot"] = "melee" if melee else (SHOTEL.get(el, ro["shot"]) if ro["shot"] in ("orb", "rune", "leaf", "spark") else ro["shot"])
    if "splash" in ad: d["splash"] = ad["splash"]
    elif "chain" in ad: d["chain"] = ad["chain"]
    elif ad: d["attack"] = ad
    d["policy"] = r.choice(ro["pol"])
    if "healer" in ro["fam"]: d["heal"] = u(r, 1.2, 2.0, .1)
    elif {"heal_one", "heal_team", "revive"} & {a1, a2}: d["heal"] = u(r, .8, 1.2, .1)
    if rn == "Beast Keeper": d["companion"] = dict(coef=u(r, .6, 1.0, .1), interval=u(r, .7, 1.1, .1)); lk["pet"] = "beetle"; lk.setdefault("pet_col", lk["pal"][0]); lk.setdefault("pet_col2", "#f6ead4")
    d["passive"] = dict(text=(atx + " " if atx else "") + ptx, **pd)
    adj = r.sample(ADJ[el], 2); d["abilities"] = []
    for q, k in enumerate((a1, a2)):
        nn, cd, fx, tx, _ = ab[k]; no = r.choice(nn)
        if no == adj[q]: no = nn[(nn.index(no) + 1) % len(nn)]
        d["abilities"].append(dict(name=adj[q] + " " + no.replace("~", " "), cd=cd, text=tx, fx=fx))
    d["atk"] = round(ro["dps"] * rm * r.uniform(.98, 1.06) / (dps_index(d) * pf ** .8 * (1 + (ag - 1) * .45)), 3)
    h = o["homes"][i % 3]; q = r.choice(QUIRKS)
    for k, vv in SLOTS.items(): q = q.replace("{" + k + "}", r.choice(vv))
    d["lore"] = h[0].upper() + h[1:] + ". " + q; d["evolution"] = r.choice(EVOLVE).replace("{w}", WNAME(weapon)); d["look"] = lk
    return d

def main():
    path = "data/packs/packs.json"; old = {}; old_source = ""
    if os.path.exists(path): was = json.load(open(path, encoding="utf-8")); old_source = was["source"]; old = {x["id"]: x for x in was["packs"]}
    shelf = []
    for n, p in enumerate(PACKS):
        o = p["origin"]; fid = "pack_" + p["id"]
        data = dict(id=p["id"], format=1, mods=p["mods"],
            theme=dict(p["theme"], id="pack_" + p["id"], unlock={"pack": p["id"]}), button=dict(p["button"], id="pack_" + p["id"]),
            scenery=dict(p["scenery"], id="pack_" + p["id"]), track={**p["track"], "id": "pack_" + p["id"]},
            faction=dict(id=fid, name=o["name"], text=o["text"], emblem=o["emblem"], pack=p["id"]),
            fighters=[fighter(n, i, p) for i in range(6)],
            synergy=dict(id=f"SYN-P{n + 1}", name=p["bond"]["name"], text=f"3 fighters from the same origin: {o['name']}", cond=dict(faction=fid, n=3), mods=p["bond"]["mods"]),
            relic=dict(p["relic"], id=f"REL-P{n + 1}", wave=p["wave"], pack=p["id"]),
            plan=dict(p["plan"], id="pack_" + p["id"], wave=p["wave"], pack=p["id"], **{"for": {}}),
            tale=dict(name=p["tale"]["name"], text=p["tale"]["text"], bonus=p["tale"]["bonus"], chapters=[dict(id=f"{p['id']}{k + 1}", name=c[0], text=c[1], rules=c[2], waves=5 + (k == 4), pay=0, ease=[1.0, .9, .85, .8, .75][k] * (2.2 if "max_fighters" in c[2] or "one_element" in c[2] else 1.3 if "silence" in c[2] else 1.0)) for k, c in enumerate(p["tale"]["chapters"])]))
        os.makedirs(f"packs/{p['id']}", exist_ok=True)
        json.dump(data, open(f"packs/{p['id']}/pack.json", "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
        shelf.append(dict(id=p["id"], name=p["name"], text=p["tag"], colour=p["colour"], colour2=p["colour2"], wave=p["wave"], price=dict(gems=p["gems"]), price2=dict(festival_ribbons=p["ribbons"]), mods=p["mods"],
            theme=p["theme"]["name"], button=p["button"]["name"], scenery=p["scenery"]["name"], scenery_text=p["scenery"]["text"], track=p["track"]["name"], origin=o["name"], fighters=[x[0] for x in p["people"]], relic=p["relic"]["name"], plan=p["plan"]["name"], tale=p["tale"]["name"],
            file=f"eternal_{p['id']}.pcz", size=old.get(p["id"], {}).get("size", 0), sha256=old.get(p["id"], {}).get("sha256", "")))
        print(p["name"], "|", ", ".join(f"{f['name']} {f['role']} {f['element']} w{f['wave']} atk {f['atk']}" for f in data["fighters"]))
    os.makedirs("data/packs", exist_ok=True)
    json.dump(dict(version=1, note="Made by tools/content/make_packs.py; sizes and checksums by tools/build/packs.py. Only files with exactly this checksum are ever opened.", source=old_source, limit=50000000, packs=shelf), open(path, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
main()
