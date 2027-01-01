# The Eternal-Incremental

A 3D low-poly incremental tower defense. Your fighters hold the road by themselves; you recruit, arrange, upgrade, build and,
when progress slows, begin again stronger. No accounts, no advertising, no purchases, no tracking. Saves stay on your computer.

## Download and play

**[Open the website of The Eternal-Incremental](https://kosandra0.github.io/The-Eternal-Incremental/)**

The game is downloaded only there. This page holds the source and the news; it has no releases.

Current version: **2.4.0** for 64-bit Windows 10 or later, with a graphics card that knows OpenGL 3.3. An Android version is planned.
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

### 2.4.0 (2027-01-01)

A tidier interface, buildings you arrange like an army, living forests, and a battle that goes on beside the clock.

- Keep playing in the system tray: close the window and the battle goes on beside the clock. A click on the icon opens a small card with the live battle, the wave, the gate, your Coins and what you earn a minute.
- Forests grow in every realm, with undergrowth, ferns, thickets and tall grass, and 23 kinds of animals live there. They run from monsters. Settings, Graphics turns them off.
- Buildings stand on a board like your fighters. Drag a building to another plot or lane, swap two, or press Arrange. Moving is free.
- Twelve neighbour bonds: two buildings that suit each other help their lane when they stand side by side. Up to three layouts can be saved.
- Guide: ask a question in your own words, and a hand points at the buttons one after another. Spelling mistakes are forgiven.
- Enemies and bosses visibly strike, shoot and cast at your fighters and at the gate.
- The gate cracks, loses its planks and falls to ruins as its health goes down. A palace stands behind it.
- Hero skills have effects of their own for each kind of ability, and there are many more effects for damage.
- Figures of straw in the Training Arena, which wobble when they are hit.
- Ten more things to try in the test book.
- Icons come alive when you point at them: the gear turns, the bell rings, the globe spins, the swords strike.
- The whole interface is arranged anew: larger buttons, clearer icons, shorter lines, and everything that belongs together stands together.
- After a change of resolution or window mode the game asks whether to keep it, and goes back by itself after 15 seconds.
- The resolution now also works on the full screen.
- Weekly events open at wave 8, and a closed event says what is missing.
- The window has rounder corners, and the program has a new icon.
- The report after an absence appears from 20 seconds on.
- Starting the game a second time brings the running one forward, so two games never write the same save.
- The guiding hand is smaller and moves calmly.
- The worlds of the six expansions have new forests too. Load their files once more under System, Expansions.
- Goals of a weekly event stayed at 0 when nobody had pressed Take part, and nothing said so.
- Space paused the game and also pressed the last used button, for example Mend.
- Turning the wheel at the end of a menu zoomed the battlefield.

### 2.3.1 (2027-01-01)

Updates from the website arrive reliably.

- An update could stop near the end with “The download did not arrive”, because the website sent a part in a form that was a little larger than announced.

### 2.3.0 (2027-01-01)

Wind: trees, bushes, grass and flags move with the breeze.

- A soft wind blows over the title page and every road. Flags ripple, treetops and bushes sway, and waves of light run through the grass. It rests when Reduced motion is on.
- Updates can arrive in several parts, which the game joins and checks.
- Flags never moved, and at the graphics setting Low the wind did not blow at all.

### 2.2.0 (2027-01-01)

The game can update itself, and practice games with a test book let you try everything without touching your save.

### 2.1.0 (2027-01-01)

The game is ready for mods.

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
