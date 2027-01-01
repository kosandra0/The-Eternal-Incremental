"""Builds the website: python build.py [path of the game project]. Texts about the game come from its own data, so they stay true.
src/ holds style, behaviour, films, pictures and letters; site.json the list of program files (made by release.py); the result is public/."""
import json,html,shutil,sys,os
from pathlib import Path
H=Path(__file__).resolve().parent; G=Path(sys.argv[1]) if len(sys.argv)>1 else H.parent/'The_Eternal_Incremental'; O=H/'public'
L=lambda p:json.load(open(G/p,encoding='utf8')); e=lambda s:html.escape(str(s),quote=True)
site=json.load(open(H/'site.json',encoding='utf8')); V=[v for v in site['versions'] if v.get('parts')]; new=V[0]; URL=site['url']
notes={x['version']:x for x in L('data/patch_notes/patch_notes.json')['entries']}; packs=L('data/packs/packs.json')['packs']
realms=L('data/realms/realms.json')['realms']; bosses={b['id']:b for b in L('data/bosses/bosses.json')['bosses']}; fest=L('data/world/festivals.json')
miles=L('data/waves/milestones.json')['milestones']; fighters=L('data/fighters/fighters.json')['fighters']; cat=L('data/fighters/catalogue.json')['fighters']
enemies=len(L('data/enemies/enemies.json')['enemies']); builds=len(L('data/realms/structures.json')['structures'])
mb=lambda n:f'{n/1e6:.0f} MB'; mb1=lambda n:f'{n/1e6:.1f} MB'; num=lambda n:f'{n:,}'
MON='January February March April May June July August September October November December'.split()
day=lambda s:f"{int(s[8:])} {MON[int(s[5:7])-1]} {s[:4]}"
assert list(notes)==[v['version'] for v in site['versions']],'site.json and the update log list different versions'
assert new['version'] in (G/'scripts/core/build_info.gd').read_text(encoding='utf8')

NAV=[('index.html#road','The road'),('expansions.html','Expansions'),('mods.html','Mods'),('updates.html','Updates'),('#contact','Contact')]
def page(name,title,desc,body,inner=True):
    nav=''.join(f'<a href="{h}"{" aria-current=page" if h==name else ""}>{t}</a>' for h,t in NAV)
    s=f'''<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{e(title)}</title><meta name="description" content="{e(desc)}">
<meta http-equiv="Content-Security-Policy" content="default-src 'self'; style-src 'self' 'unsafe-inline'; object-src 'none'; base-uri 'none'">
<meta property="og:title" content="{e(title)}"><meta property="og:description" content="{e(desc)}"><meta property="og:type" content="website"><meta property="og:image" content="{URL}media/hero.jpg"><link rel="canonical" href="{URL}{"" if name=="index.html" else name}"><meta name="theme-color" content="#17352b">
<link rel="icon" href="favicon.ico"><link rel="preload" href="fonts/alegreya.woff" as="font" type="font/woff" crossorigin><link rel="stylesheet" href="site.css"><script src="site.js" defer></script></head>
<body{' class="inner"' if inner else ''}><a class="skip" href="#main">Skip to the content</a>
<header class="top"><a class="home" href="index.html"><img src="media/icon.png" alt="" width="36" height="36">The Eternal-Incremental</a>
<button class="btn small menu" aria-expanded="false" aria-controls="nav">Menu</button><nav id="nav" aria-label="Main">{nav}<a class="btn coin small" href="download.html"{" aria-current=page" if name=="download.html" else ""}>Download</a></nav></header>
<main id="main">{body}</main>
<footer id="contact"><div class="cols"><div><h2>Say hello</h2><p>Something broke, confused you or made you laugh? Send a message. A bug report helps most with the version number and the wave you were on.</p></div>
<ul><li><a href="https://github.com/kosandra0" rel="me noopener">GitHub, kosandra0</a></li><li><a href="https://www.instagram.com/i.have.lost.it.all/" rel="me noopener">Instagram, i.have.lost.it.all</a></li><li><a href="https://t.me/i_am_the_last_passenger" rel="me noopener">Telegram, @i_am_the_last_passenger</a></li><li>Discord, <button class="copy" data-copy="3.11.17">3.11.17</button> (click to copy)</li></ul>
<ul><li><a href="download.html">Download {new["version"]}</a></li><li><a href="download.html#versions">Earlier versions</a></li><li><a href="updates.html">Update log</a></li><li><a href="expansions.html">Expansions</a></li><li><a href="mods.html">Mods</a></li></ul></div>
<p class="end">This website sets no cookies and counts nobody. Only your choice about animations is kept, in your own browser. The film and pictures were recorded in the game. Made with Godot Engine. Letters: Alegreya and Alegreya Sans by The Alegreya Project Authors, SIL Open Font License.</p><p style="margin-top:1rem"><button class="move" type="button">Turn animations off</button></p></footer></body></html>'''
    (O/name).write_text(s,encoding='utf8',newline='\n')

vid=lambda n:f'<video data-loop muted loop playsinline preload="none" poster="media/village_{n}.jpg" src="media/village_{n}.mp4" aria-hidden="true"></video>'
cloud=lambda w,y,t,d,x:f'<span class="cloud" aria-hidden="true" style="--w:{w}rem;--y:{y}%;--t:{t}s;--d:-{d}s;--x:{x}vw"></span>'
def deco(k,x,h,t=5.5,c='',side='left'): return f'<img class="deco sway {c}" src="media/cut_{k}.webp" alt="" aria-hidden="true" style="{side}:{x};--hh:{h};--t:{t}s;--d:-{t/3:.1f}s">'
def put(k,x,h,t=0,c=''): return f'<img class="{"sway" if t else ""} {c}" src="media/cut_{k}.webp" alt="" style="--x:{x}%;--hh:{h}%;--t:{t}s;--d:-{t/2}s">'
walk=lambda n,t,d,x:f'<div class="walk" style="--t:{t}s;--d:-{d}s;--x0:{x}%"><i style="background-image:url(media/walk_{n}.webp)"></i></div>'
STREET=f'''<div class="street" aria-hidden="true">{put("pine",1,66,6)}{put("cottage",9,54)}{put("round",23,70,5,"far2")}{put("stall",33,40)}<div class="flag" style="--x:48%"></div>{put("blossom",56,72,5.6)}{put("signpost",69,40)}{put("camp",76,26,0,"far2")}{put("round",91,66,6.4)}{walk("001",52,4,18)}{walk("017",52,7,26)}{walk("003",64,40,62)}</div>'''

# --- home
OPEN=["Your first fighters, the archer tower at wave 7, research at 10 and a smithy at 15. Every tenth wave brings a boss.",
"Expeditions leave from wave 22, relics turn up from 30, and at 40 you may begin again, stronger than before.",
"Boss Rush opens at 41. From wave 51 the sky joins in: ten kinds of weather, each with a rule of its own.",
"A third lane opens at wave 71, so somebody has to stand in it.",
"The scout post goes up at wave 90, and wave 95 makes room for one more fighter.",
"Veteran Contracts and Champion Hunts are posted at the gate, and four times speed can be bought.",
"The barricade gate arrives at wave 130, and wave 140 makes room for one more fighter.",
"After five rebirths, wave 160 opens Ascension, the second and deeper way to begin again.",
"Wave 170 makes room for one more fighter, and the resource silo opens at 180.",
"The tenth realm. The road does not end behind it."]
assert L('data/balance/balance.json')['lanes']['unlock_waves']==[1,31,71]
stops=''
for i,r in enumerate(realms):
    b=r['bosses'][1 if i in(2,5,6,7,9) else 0]; n=realms[i+1]['ground'] if i<9 else '#17352b'
    stops+=f'''<article class="stop" style="--g:{r['ground']};--n:{n}"><figure><img src="media/realm_{i+1}.webp" width="1200" height="675" loading="lazy" alt="Fighters and towers on the road through {e(r['name'])}"></figure>
<div class="sign"><h3>{e(r['name'])}</h3>{f'<p class="motto">{e(r["motto"])}</p>' if r['motto'] else '<p class="motto">Nobody has written a motto for it.</p>'}<p>{e(OPEN[i])}</p><div class="foe"><img src="media/boss_{int(b[4:]):02d}.webp" width="84" height="84" loading="lazy" alt=""><span>One of its bosses: <b>{e(bosses[b]['name'])}</b></span></div></div></article>'''
SH=[('formation','Formation','Drag fighters between three rows and three lanes. Who stands beside whom decides which of the 33 bonds wake up.','The formation page beside the battlefield'),
('fighters','Fighters','Level one, level the whole field, or let the game do it. Every fighter follows one of six paths of mastery.','The list of fighters with levels and strength'),
('buildings','Buildings','Nineteen structures stand beside the lanes. Drag one to another place, and good neighbours help each other. At level 10 you choose one of two crafts.','The buildings of three lanes'),
('research','Research','Ten branches that keep working while you are away.','The research page with a running project'),
('expeditions','Expeditions','Fighters without a place on the road travel instead. They meet people, and you decide what they answer.','Regions where a team can travel'),
('renewal','Renewal','When the road gets too steep, begin again. The page shows exactly what goes, what stays and what you gain.','What a rebirth resets and what it keeps'),
('codex','Codex','Everything you have met, what it does and what helps against it.','Enemies in the codex'),
('guide','Guide','Ask in your own words, spelling mistakes included. A hand points at the buttons, one after another.','The guide with its search field and topics'),
('themes','Themes','Eleven themes earned by playing. Some change the light on the battlefield too.','A list of colour themes')]
tabs=''.join(f'<button role="tab" aria-selected="{"true" if i==0 else "false"}" aria-controls="shot" data-text="{e(t)}" data-alt="{e(a)}">{n}</button>' for i,(k,n,t,a) in enumerate(SH))
imgs=''.join(f'<img src="media/screen_{k}.webp" width="1600" height="900" loading="lazy" alt="{e(a) if i==0 else ""}"{" class=on" if i==0 else ""}>' for i,(k,n,t,a) in enumerate(SH))
line=''.join(f'<button aria-pressed="false" data-name="{e(f["name"])}" data-role="{e(f["role"])}" data-ability="{e(f["abilities"][0]["name"])}" data-text="{e(f["abilities"][0]["text"])}"><img src="media/ftr_{i+1:02d}.webp" width="118" height="118" loading="lazy" alt="{e(f["name"])}"></button>' for i,f in enumerate(fighters))
fan=''.join(f'<button aria-expanded="false" style="--c:{p["colour"]}" data-film="media/world_{p["id"]}.mp4"><img class="still" src="media/world_{p["id"]}.jpg" width="960" height="540" loading="lazy" alt=""><span class="name">{e(p["name"])}</span><span class="t"><b>{e(p["name"])}</b><span>{e(p["text"])} {e(p["scenery_text"])}</span></span></button>' for p in packs)
far=''.join(f'<li><b>{num(m["wave"])}</b><span>{e(m["name"])}. {e(m["text"])}</span></li>' for m in miles if m['wave']>=250)
ev=e(json.dumps({'first':fest['first_day'],'slot':fest['slot'],'days':fest['days'],'list':[{'name':x['name'],'text':x['text']} for x in fest['festivals']]},ensure_ascii=False))
soon=''.join(f'<li><b>{e(x["name"])}</b>{e(x["text"])}</li>' for x in fest['soon'])
N=notes[new['version']]; news=''.join(f'<li>{e(x)}</li>' for x in list(N['sections'][0]['items'])[:3])
page('index.html','The Eternal-Incremental, a road defence game for Windows','Fighters hold an endless road by themselves. You recruit, arrange, build and begin again stronger. An incremental tower defence for Windows.',f'''
<section class="crest"><h1 class="unseen">The Eternal-Incremental</h1><div class="frame"><video data-loop muted loop playsinline preload="metadata" poster="media/logo.jpg" width="1600" height="900" aria-label="The logo: an old tree, three heroes on a golden road, and leaves in the wind"><source src="media/logo_small.mp4" type="video/mp4" media="(max-width:48rem)"><source src="media/logo.mp4" type="video/mp4"></video><button class="quiet" type="button" aria-label="Pause the moving logo"></button></div>
<div class="say"><p class="lead">Your fighters hold the road by themselves. You decide who stands where, what gets built, and when to begin again.</p><div class="row"><a class="btn coin" href="download.html">Download for Windows</a><button class="btn" data-film>Watch the film</button></div><small>Version {new["version"]}, {mb(new["size"])}. No account, no ads, nothing to buy.</small></div></section>
<section class="hero"><video data-loop muted loop playsinline preload="none" poster="media/hero.jpg" aria-hidden="true"><source src="media/hero_small.mp4" type="video/mp4" media="(max-width:48rem)"><source src="media/hero.mp4" type="video/mp4"></video><div class="veil"></div>
<div class="say"><h2>The road is never quiet</h2><p class="lead">Recorded in the game itself. Deer and hares run for cover when the monsters come.</p></div><button class="quiet" type="button" aria-label="Pause the background film"></button></section>
<section class="intro air">{cloud(20,8,95,10,8)}{cloud(13,26,70,45,60)}{cloud(24,46,120,80,36)}<h2>A small company, a long road, and numbers that never stop growing</h2><div><p class="lead">Waves come down the road. Archers, healers, bards and beast keepers stop them without being told. Every wave pays for the next one.</p><p>Close the game and the outpost keeps working for twelve hours, later for up to three days. When you come back, somebody has swept the yard and counted the coins.</p></div>{STREET}</section>
<section class="road" id="road" aria-label="The ten realms"><svg aria-hidden="true" preserveAspectRatio="none"><path class="edge"/><path class="dirt"/><path class="ruts"/></svg><div class="party" aria-hidden="true"><i style="background-image:url(media/walk_001.webp)"></i><i style="background-image:url(media/walk_017.webp)"></i><i style="background-image:url(media/walk_003.webp)"></i><i style="background-image:url(media/walk_011.webp)"></i></div><div class="wave" aria-hidden="true"><b>Wave 1</b></div>{stops}</section>
<section class="far night"><div class="cols"><div><h2>And then it goes on</h2><p>After the tenth realm the road turns back through all of them, changed. New places open far out, and every distance has something waiting.</p><p>The test robot has walked as far as wave 4,235 so far. The rest is built, but nobody has fought their way there yet. You could be first.</p></div><ol>{far}</ol></div></section>
<section class="look land"><div class="head"><h2>Look over the Commander’s shoulder</h2><p>These pictures come straight from the game. Nothing in them is painted over.</p></div><div class="tabs" role="tablist" aria-label="Pages of the game">{tabs}</div>
<div class="shot" id="shot" role="tabpanel"><div class="stage">{imgs}</div><div aria-live="polite"><h3 id="shot-title">{SH[0][1]}</h3><p id="shot-text">{e(SH[0][2])}</p></div></div></section>
<section class="beside air"><div><h2>Close the window, keep the battle</h2><p class="lead">The game can rest beside the clock of Windows. Your fighters go on, and a click on its icon opens a small card.</p><ul><li>The live battle, the wave, the enemies left and the health of the gate</li><li>Your Coins, how many you earn a minute, and everything found since you left</li><li>Pause, speed and sound, and one button that opens the game again</li></ul><p>While the card is closed nothing is drawn, so the computer has its hands free for your work.</p></div><img src="media/tray.webp" width="380" height="656" loading="lazy" alt="The small card: a battle at the top, below it enemies, gate, Coins and four buttons"></section>
<section class="company grove"><div class="head"><h2>The first company</h2><p>These 24 were here before anybody else. {num(len(cat))} more can be recruited along the road. They fight {enemies} kinds of enemy and {len(bosses)} bosses, beside {builds} kinds of structure.</p></div><div class="card" aria-live="polite"></div><div class="line">{line}</div></section>
<section class="worlds dusk"><div class="head"><h2>Six expansions, paid for with gems from the game</h2><p>Each one brings a new world for the road, six fighters, a story, a relic, a theme and music. Real money is never asked for.</p></div><div class="fan">{fan}</div><div class="row"><a class="btn" href="expansions.html">See what is inside</a></div></section>
<section class="now air" data-events="{ev}"><div><h2>An event every week</h2><p class="big" id="ev-name">{e(fest['festivals'][0]['name'])}</p><p class="lead" id="ev-text">{e(fest['festivals'][0]['text'])}</p><p id="ev-when"></p><p id="ev-next"></p></div><div><h3>In preparation</h3><ul>{soon}</ul></div></section>
<section class="news land">{deco("blossom","1.5rem","15rem",5,"far2","right")}<div class="cols board"><div><h2>New in {new["version"]}</h2><p>{day(N["date"])}. {e(N["summary"])}</p></div><div><ul>{news}</ul><p class="row" style="margin-top:1.4rem"><a class="btn" href="updates.html">Read the update log</a></p></div></div></section>
<section class="gate">{vid("gate")}<h2>The gate is open</h2><p class="lead">64-bit Windows 10 or later. One file, nothing to install, and your save stays on your computer.</p><div class="row"><a class="btn coin" href="download.html">Download for Windows</a></div></section>
<dialog id="film" aria-label="Film of the game"><form method="dialog"><span>The Eternal-Incremental, 62 seconds, with sound</span><button class="btn small">Close</button></form><video controls preload="none" poster="media/film.jpg" src="media/film.mp4"></video></dialog>''',False)

# --- download
def dl(v,big=False):
    d=e(json.dumps({'name':v['file'],'size':v['size'],'sha256':v['sha256'],'parts':v['parts']}))
    return f'''<div class="dl"><p class="row"><button class="btn {"coin" if big else "small"}" type="button" data-dl="{d}">Download {v["version"]}{" for Windows" if big else ""}</button><span>{mb(v["size"])}</span></p><div class="load" aria-live="polite"><div class="bar"><i></i></div><p></p></div><p class="sum" style="margin-top:.8rem">SHA-256 {v["sha256"]}</p></div>'''
def ver(v,i):
    n=notes[v['version']]
    return f'''<details class="ver"{" open" if i==0 else ""}><summary><b>{v["version"]}</b><span>{day(n["date"])}</span><span>{e(n["summary"])}</span></summary><div class="in">{dl(v)}<p class="row"><a href="updates.html#v{v["version"]}">What was new</a></p></div></details>'''
page('download.html','Download The Eternal-Incremental','Download the current version for Windows.',f'''<section class="scene">{vid("gate")}<h1>Download</h1><p class="lead">Version {new["version"]} from {day(notes[new["version"]]["date"])}. Unzip it anywhere and start TheEternalIncremental.exe. There is nothing to install.</p></section>
<div class="page land">{deco("round","-3rem","17rem",5.4)}{deco("pine","-1rem","19rem",6.2,"","right")}<div class="in"><div class="board main-dl"><div>{dl(new,True)}
<p class="note phone" hidden>This is a program for Windows. Open this page on your computer to download it.</p><noscript><p class="note">The download needs JavaScript, because it comes in parts that this page joins and checks.</p></noscript></div><img src="media/screen_formation.webp" width="1600" height="900" alt="The formation page beside the battlefield"></div>
<div class="two"><div class="board"><h2>What it needs</h2><p>64-bit Windows 10 or later and a graphics card with OpenGL 3.3, which means nearly every computer of the last ten years. It takes about 260 MB on the disk.</p></div>
<div class="board"><h2>Updating</h2><p>The game looks for a new version by itself and tells you. Under Settings, Updates you can also let it update itself. Your save stays as it is.</p></div></div>
<div class="board"><h2>Windows may ask twice</h2><p>The program carries no paid signature, so Windows can show “Windows protected your PC” at the first start. Choose “More info”, then “Run anyway”. This page has already compared the file with its checksum.</p></div>
<div class="board" id="versions"><h2>Versions</h2><p>An earlier version does not know newer content, so before you open a save in one, export it in the game under System, Account.</p><div style="margin-top:1.2rem">{"".join(ver(v,i) for i,v in enumerate(V))}</div></div></div></div>''')

# --- updates
def log(v,i):
    n=notes[v]; s=''.join(f'<h3>{e(x["title"])}</h3><ul>{"".join(f"<li>{e(y)}</li>" for y in x["items"])}</ul>' for x in n['sections'])
    return f'<details class="ver" id="v{v}"{" open" if i==0 else ""}><summary><b>{v}</b><span>{day(n["date"])}</span><span>{e(n["summary"])}</span></summary><div class="in">{s}</div></details>'
page('updates.html','Update log, The Eternal-Incremental','What changed in every version of The Eternal-Incremental.',f'''<section class="scene">{vid("road")}<h1>Update log</h1><p class="lead">The same notes that the game shows under System, Update log.</p></section>
<div class="page land">{deco("blossom","-3rem","17rem",5.2)}{deco("round","-2rem","18rem",6,"","right")}<div class="in"><div class="board">{"".join(log(v,i) for i,v in enumerate(notes))}</div>
<div class="board"><h2>Still to come</h2><p>Mods to download, a leaderboard for everybody, and saves that follow you to another computer. The last two need an online service that does not exist yet.</p></div></div></div>''')

# --- expansions
STAT={'dmg:all':'all damage','coin_gain':'coins','heal_power':'healing'}
def pack(p):
    return f'''<section class="pack" id="{p["id"]}" style="--c:{p["colour"]}"><div class="film"><video data-loop muted loop playsinline preload="none" poster="media/world_{p["id"]}.jpg" src="media/world_{p["id"]}.mp4" aria-label="{e(p["scenery"])}"></video></div><div class="txt"><h2>{e(p["name"])}</h2><p class="lead">{e(p["text"])}</p>
<dl><dt>Opens</dt><dd>after wave {num(p["wave"])}</dd><dt>Price</dt><dd>{num(p["price"]["gems"])} gems or {num(p["price2"]["festival_ribbons"])} event ribbons, both earned by playing</dd><dt>World</dt><dd>{e(p["scenery"])}</dd><dt>Fighters</dt><dd>{e(", ".join(p["fighters"]))}</dd><dt>Story</dt><dd>{e(p["tale"])}, five battles</dd><dt>Relic</dt><dd>{e(p["relic"])}</dd><dt>Battle plan</dt><dd>{e(p["plan"])}</dd><dt>Theme</dt><dd>{e(p["theme"])}, with {e(p["button"])} buttons</dd><dt>Music</dt><dd>{e(p["track"])}</dd></dl>
<p class="row"><a class="btn small" href="packs/{e(p["file"])}" download>Download the file</a><span>{mb1(p["size"])}</span></p><p class="sum" style="margin-top:.8rem">SHA-256 {p["sha256"]}</p></div></section>'''
page('expansions.html','Expansions for The Eternal-Incremental','Six expansions with new worlds, fighters and stories, unlocked with gems from the game.',f'''<section class="scene"><div class="worldsfade" aria-hidden="true">{"".join(f'<img src="media/world_{p["id"]}.jpg" alt="" style="--d:{k*6-1}s">' for k,p in enumerate(packs))}</div><h1>Expansions</h1><p class="lead">Six new worlds for the road. Unlock one in the game under System, Expansions, with gems or event ribbons. Then add its file.</p></section>
<div class="page land">{deco("blossom","-2rem","15rem",5.2)}{deco("pine","-1rem","17rem",6,"","right")}<div class="in"><ol class="three"><li class="board"><h3>Unlock</h3><p>Open System, Expansions in the game and pay with gems or ribbons. Real money is never asked for.</p></li><li class="board"><h3>Get the file</h3><p>Let the game load it, or download it here. No file is larger than 50 MB.</p></li><li class="board"><h3>Go there</h3><p>Drop the file on the game window. The game checks it and opens the new world.</p></li></ol></div></div><div class="packs">{"".join(pack(p) for p in packs)}</div>''')

# --- mods
page('mods.html','Mods for The Eternal-Incremental','Mods are coming. How to add them, and how to make one.',f'''<section class="scene">{vid("hill")}<h1>Mods</h1><p class="lead">Mods are coming. The game is ready for them, and this market is where they will be.</p></section>
<div class="page land">{deco("round","-3rem","18rem",5.4)}{deco("blossom","-2rem","17rem",6.1,"","right")}<div class="in">
<div class="two"><div class="board"><h2>On the market</h2><div id="mods"><div class="stallbox"><img src="media/cut_stall.webp" width="440" height="315" alt=""><p>The stall is still empty. When the first mod is ready it appears here, and in the game under System, Mods.</p></div></div></div>
<div class="board"><h2>What a mod may do</h2><p>Change names, texts and numbers, add themes, button styles and music, and replace pictures.</p><p>It holds only data. The game never runs a program from a mod, and refuses files that try to bring one. A save that was played with changed numbers remembers it, so that a later leaderboard stays fair.</p></div></div>
<div class="board"><h2>Try it here</h2><p>Four small mods, switched on and off as in the game. Without them everything is exactly as before.</p><div class="try"><div class="switches">
<label><span>Plum theme<small>new colours</small></span><input type="checkbox" role="switch" value="plum"></label><label><span>Round buttons<small>a button style</small></span><input type="checkbox" role="switch" value="round"></label><label><span>Village names<small>changed texts</small></span><input type="checkbox" role="switch" value="name"></label><label><span>Three times the health<small>changed numbers</small></span><input type="checkbox" role="switch" value="strong"></label></div>
<div class="mock" data-name="{e(fighters[0]["name"])}"><img src="media/ftr_01.webp" width="112" height="112" alt=""><b>{e(fighters[0]["name"])}</b><span class="hp">Health 1.40K</span><span class="bar"><i></i></span><div class="do" aria-hidden="true"><span>Level +1</span><span>Withdraw</span></div></div></div></div>
<ol class="three" style="margin-top:1.4rem"><li class="board"><h3>Get a mod</h3><p>It is one file that ends in .teimod or .zip.</p></li><li class="board"><h3>Drop it</h3><p>Drop it on the game window, or choose it under System, Mods.</p></li><li class="board"><h3>Switch it on</h3><p>You can switch it off again at any time.</p></li></ol>
<div class="board"><h2>Make one</h2><p>Zip these files together. Only mod.json is required.</p><pre>mod.json              {{"format": 1, "id": "my_mod", "name": "My mod", "version": "1.0", "author": "You"}}
changes/names.json    {{"fighters": {{"FTR-001": {{"name": "Uncle Moss", "hp": 3.1}}}}}}
themes/plum.json      {{"name": "Plum", "dark": true, "colours": {{ … }}}}
buttons/round.json    {{"name": "Round", "radius": [18, 18, 18, 18], "border": 2, "bottom": 3}}
pictures/icons/coins.png
music/evening.ogg</pre><p style="margin-top:1rem">A number can become a twentieth or twenty times of what it was. If the game cannot use a file, the Mods page says which part is wrong.</p></div></div></div>''')

# --- files
for f in ['site.css','site.js','favicon.ico']: shutil.copy(H/'src'/f,O/f)
for d in ['media','fonts']: shutil.copytree(H/'src'/d,O/d,dirs_exist_ok=True)
(O/'packs').mkdir(exist_ok=True); (O/'mods').mkdir(exist_ok=True); (O/'downloads').mkdir(exist_ok=True)
for p in packs: shutil.copy(G/'build/windows/packs'/p['file'],O/'packs'/p['file'])
if not (O/'mods/index.json').exists(): (O/'mods/index.json').write_text('{"version": 1, "mods": []}\n',encoding='utf8')
for v in V:
    for p in v['parts']: assert (O/p['url']).stat().st_size==p['size'],p['url']
# the list that the game reads when it looks for updates
N=notes[new['version']]; w={k:new[k] for k in ['size','sha256','exe_size','exe_sha256','parts']}
(O/'updates.json').write_text(json.dumps({'version':1,'latest':{'version':new['version'],'date':N['date'],'summary':N['summary'],'items':[x for s in N['sections'] for x in s['items']][:6],'windows':w}},ensure_ascii=False,indent=1)+'\n',encoding='utf8')
(O/'.nojekyll').write_text('')
print('built',len(list(O.rglob('*'))),'files')
