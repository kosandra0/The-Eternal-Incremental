# The Eternal-Incremental

A 3D low-poly incremental tower defense. Your fighters hold the road by themselves; you recruit, arrange, upgrade, build and,
when progress slows, begin again stronger. No accounts, no advertising, no purchases, no tracking. Saves stay on your computer.

## Download and play

**[Open the website of The Eternal-Incremental](https://kosandra0.github.io/The-Eternal-Incremental/)**

The game is downloaded only there. This page holds the source and the news; it has no releases.

Current version: **2.3.0** for 64-bit Windows 10 or later, with a graphics card that knows OpenGL 3.3. An Android version is planned.
From version 2.3.0 on, the game tells you about a new version and can update itself.

## What is in it

- Ten realms and a road that goes on to wave 100,000 and beyond
- 24 fighters at the start, more than a thousand to recruit, 34 kinds of enemy, 18 bosses, 19 kinds of structure
- Three lanes, formations, battle plans, standing orders, contracts, rifts, expeditions, relics, old vaults and Rebirth
- Weekly events, weather, a codex, statistics, and themes for the whole interface
- Six expansions, unlocked with gems or ribbons from the game, never with money
- Practice games and a test book that never touch your own save
- Support for mods

## Versions

<!-- versions -->

### 2.3.0 (2027-01-01)

Wind: trees, bushes, grass and flags move with the breeze.

- A soft wind blows over the title page and every road. Flags ripple, treetops and bushes sway, and waves of light run through the grass. It rests when Reduced motion is on.
- Updates can arrive in several parts, which the game joins and checks.
- Flags never moved, and at the graphics setting Low the wind did not blow at all.

### 2.2.0 (2027-01-01)

The game can update itself, and practice games with a test book let you try everything without touching your save.

- Updates: Settings has a new page with the button Check for updates. The game also looks by itself and tells you when a new version is here.
- Update by itself: switch it on, and a new version is loaded while you play and starts with the next start of the game. Every download is checked before it replaces anything, and your save is never touched.
- Practice: six ready-made games, from the first evening to wave 2,716, on a new page under System and on the title page. Each has a save of its own; your real game rests meanwhile.
- Test book: thirty things to try, each with steps and with what should happen. Say whether it works, add a note, and copy or save the report.
- The Expeditions page has a button to the Outpost while the Expedition Gate is missing.
- Far along the road, wide numbers pushed the menu button off the right edge of the screen.

### 2.1.0 (2027-01-01)

The game is ready for mods.

- Mods: a new page under System. Drop a mod file on the window or choose it, switch it on or off, and set the order.
- Mods can change names, texts and numbers, add themes, button styles and music, and replace pictures. They hold only data, never a program, and the game checks every value.
- Without mods everything is exactly as before. A save that was played with changed numbers remembers it, so that a later leaderboard stays fair.
- The list of mods on the website will show up on the same page once the website is online. Mods are coming.
- The heading picture of the Expansions page could hardly be seen on light themes.

### 2.0.0 (2027-01-01)

Six expansions, unlocked with what you earn by playing.

### 1.9.0 (2027-01-01)

Events every week, and statistics that you can shape yourself.

### 1.8.0 (2027-01-01)

New faces on the road: fourteen enemies, six bosses, titled elites, and notes about all of them.

### 1.7.0 (2027-01-01)

Expeditions become journeys: choose a pace, decide on the way, bring home odd things.

### 1.6.0 (2026-12-31)

Standing orders: say once what shall happen, and it happens.

### 1.5.0 (2026-12-31)

Master crafts for your structures, and no more standstill near wave 80.

### 1.4.0 (2026-12-31)

Weather over the road, and relics that change the fight.

### 1.3.0 (2026-12-31)

Battle plans, and people along the road.

### 1.2.0 (2026-12-31)

Tactics on the road, and a Rebirth that is worth it.

### 1.1.0 (2026-12-31)

The long road: from wave 200 to wave 100,000 and beyond, with a thousand new faces on the way.

### 1.0.0 (2026-12-31)

The first complete version. Hold the road, ring the bell, begin again.

<!-- /versions -->

## Keys

| Key | Action |
| --- | --- |
| Drag, wheel | Move and zoom the camera |
| Space | Pause |
| 1 to 4 | Game speed |
| Z, X, C | Work on a lane |
| H | Hide or show the interface |
| Esc | Close the panel, or open the menu |

All keys can be changed in Settings, Controls.

## Source

Made with Godot 4.8 (typed GDScript, Compatibility renderer). Content lives in `data/` (JSON), rules in `scripts/`, and the tools that
generate every model, icon and sound in `tools/`. The website is in `website/`.

    godot --headless --import
    godot --headless res://tools/bake/bake.tscn -- --profile=bake --pack=deep,clockwork,frostlight,ashen,masquerade,lostsun
    python tools/build/packs.py
    godot --headless --audio-driver Dummy res://tests/run_tests.tscn -- --profile=test

Tests and tools always take a `--profile` name, so they never touch a real save. Licences of included work are in `LICENSES.md`.
