# Changelog

## 2.4.0 (2027-01-01)

### Added
- `BuildService.move/arrange/bonds/save_yard/load_yard/build_missing`, twelve bonds in `data/realms/structures.json`, saved field `yards`, `PlotBoard` with drag and drop. Plots and awake bonds are marked on the field while the page is open.
- `GuideBook` (written topics in `data/guide/guide.json` plus every page, resource, fighter, structure and setting), a search that forgives spelling mistakes, and `GuideHand`.
- Simulation events `STRIKE`, `CAST` and `SKILL`; `battle_fx.gd` shows them. Four looks of the gate, the palace, straw figures.
- `Tray`: the game's own window becomes a card of 380 × 656 above the tray icon, or rests minimised without drawing. The button on the taskbar shows the progress of the wave. Settings `general.on_close`, `general.tray_icon`, `general.tray_sound`.
- `OnlyOne`: a second start calls the first game forward.
- `Flora` and `Fauna` in the forge, groves and undergrowth in all ten realms and six expansions, `Critters` with a setting `graphics.animals`.
- `LiveIcon`: films of nine menu models in `assets/icons/live`, and fitting movements for all other signs. Still under Reduced motion.
- `Switch`, `UI.toggle`, a question after a change of the display settings, `WindowSettings.top_scale()`.
- `tools/bake/app_icon.py` makes the program icon from the logo.
- Suites `yard`, `guide`, `controls`, `blows`, `wild`, `tray`, `live`; ten more tests in the test book.
### Changed
- Every page, the bars and the title page are arranged anew. Formation moved to the group Army.
- Weekly events open at wave 8 instead of 20. The report after an absence appears from 20 seconds on.
### Fixed
- An expansion file from an earlier version beside the program no longer hides the new one in the player's folder.
- The guide sometimes went two steps further after one click and then spoke of a button on another page.
- The guide pointed at Buy everything affordable when it meant Buy.
- The pause key no longer presses the button that has the focus.
- The wheel zooms only while no control is under the pointer.
- The resolution setting had no effect outside windowed mode.

## 2.3.1 (2027-01-01)

### Fixed
- `Updater` asks for the parts of a version uncompressed: a host that sends them with gzip made incompressible parts a little larger than `size`, and the size limit refused them. New check in the suite `updates` with a small local server that behaves the same way.

## 2.3.0 (2027-01-01)

### Added
- Wind in `env.gdshader` (gusts that wander along the road, bending by height), in `ground.gdshader` (bands of light over the grass) and for cloth: new model part `CLOTH`, used by `Mason.pennant`, in `env.gdshader` and `unit.gdshader`. Gate, structures and scenery of the ten realms baked again.
- New suite `wind`; `tests/perf.gd --cases=nowind`.

### Changed
- `updates.json` may list `windows.parts` in place of `windows.url`; `Updater.join` puts them together before the checksum is compared.

### Fixed
- The wind moved only points above a pivot, so cloth that hangs below it stood still.
- The wind was switched off at the graphics preset `low`.

## 2.2.0 (2027-01-01)

### Added
- Updates (`scripts/core/updater.gd`, Settings > Updates): button to look for a new version, a look at the start and every four hours (`updates.check`, on), a sheet with the news, and replacement of the program, on request or by itself (`updates.auto`, off). Reads `updates.json` on the website; the ZIP and the program in it must have the listed sizes and SHA-256 checksums. The old program is kept until the new one has started.
- `--website=http://127.0.0.1:PORT/` after `--` uses a local copy of the website, for tests.
- New suite `updates`.
- Practice games (`scripts/save/practice_games.gd`, `data/practice/`, page System > Practice, title page): six prepared games in slots of their own under `practice/`. `Game.open_practice`, `go_practice`, `go_home`. `Settings.hold` keeps the looks of the real game in the settings file meanwhile. Practice saves carry the flag `practice`.
- Test book with thirty tests, answers in `test_book.json` beside the settings, and a report without personal data.
- `tests/make_practice.gd` packs checkpoints of the robot, `tests/practice_walk.gd` walks through all games and pages by their buttons, `tests/balance_bot.gd --packs` buys expansions.
- New suite `practice`, which carries out the steps the test book asks for.

### Fixed
- The top bar hides what the resource drawer also shows when the numbers need the room (`Hud._fit_top`).

## 2.1.0 (2027-01-01)

### Added
- Mods (`scripts/mods/mod_files.gd`, page System > Mods): ZIP files with JSON, PNG and OGG, read as data and never mounted or run. Changes of words and numbers in eleven tables, themes, button styles, pictures and music. Format in `docs/ARCHITECTURE.md`.
- Every mod is checked before use: file types, names, sizes before and after unpacking, table, key, type and range of each value, contrast of theme colours.
- `scripts/mods/web_list.gd`: list and download of mods from the website, each file checked against its SHA-256. The address stands in `data/settings/links.json` and is empty for now. Expansions use the same address.
- The save flag `modded` is set when a mod changes numbers.
- New suite `mods`.

### Fixed
- White heading glyphs on the pages Expansions and Mods are tinted.

## 2.0.0 (2027-01-01)

### Added
- Six expansion packs (`packs/<id>/`, `PackFiles`, `PackService`, page System > Expansions). Each is one `.pcz` file, 9 to 19 MB, made by `tools/build/packs.py`. The game opens a file only when its size and SHA-256 checksum are the ones in `data/packs/packs.json`.
- Packs are unlocked in the save with gems or Festival Ribbons. Each brings lasting bonuses, an origin with six fighters, a synergy, a relic, a battle plan with a new rule, a tale of five battles, scenery on all three road layouts, a theme, a button style and a music track.
- Six plan rules: `tide`, `overwind`, `frost_in`, `pyre`, `masque`, `sandglass`.
- Button styles (`data/settings/buttons.json`), scenery and music can be chosen in Themes.
- Content of a pack whose file is missing is put aside in the save and returns with the file.
- `tools/content/make_packs.py` (content), `tools/forge/env_packs.gd` (scenery), `bake.gd --pack=`, `portraits.gd --part=pack`, `synth.py packs`.
- New suite `packs`.

### Changed
- Event battles follow the best wave of the current run instead of the best wave ever, so they can be won soon after a Renewal.

## 1.9.0 (2027-01-01)

### Added
- Events: a calendar that never ends. Every week one of eight events runs for six days, with an effect on the main road, four goals and a battle of its own. After the last one the round begins again, so nothing is gone for good.
- Festival Ribbons and the Ribbon Stall, six lasting bonuses, and a keepsake from every event that grows each time you earn it.
- The calendar shows what comes next, with a reminder if you want one, and four larger events that are still in preparation.
- Statistics in four groups: Now, History, Totals and Tools.
- An overview with the figures you choose, for this session, today, a week, a month, this run or all time.
- Totals per day as a chart, sources and uses of every resource, your run beside your best run, and what stopped you.
- Sources: every bonus of the game and where it comes from.
- You decide what is recorded, how long it is kept, can delete any part and export everything as a table. All of it stays on your computer.

## 1.8.0 (2027-01-01)

- Fourteen new enemies (ENM-021 to ENM-034, four of them elites) and six new bosses (BOS-013 to BOS-018), from wave 205 to wave 5,010. Waves 1 to 200 are exactly as before.
- New enemy abilities: march, lob, blot, raise, shell; getting up once, facets, shelter for others, a cold burst, weakening bites, turning back time, learning the last element.
- New boss mechanics in `BossBrain`: `cross` (changes lane), `feast` (eats its helpers), `oath` (a promise that enough damage breaks). A new boss comes in person at the first gate after its wave.
- Elites carry titles from wave 220 on (`titles` in `data/waves/bands.json`): twelve, shown in the preview; titled elites leave double materials.
- Field notes (`BestiaryService`, page Progress > Codex): defeats teach up to five lasting notes for each kind, each worth more damage against it. Four achievements.
- The Codex is sorted by the wave where a kind first walks, and names the lands where it lives.
- Trials draw only bosses that a player can have met.
- Models of the newcomers in `tools/forge/cast_far.gd`; `--ids=` bakes single models and portraits.
- New suite `bestiary`.

## 1.7.0 (2027-01-01)

- Expeditions are journeys now (`data/world/journeys.json`, `ExpeditionService`, page World > Expeditions). Three paces, one to four of 26 encounters on the way with two or three answers each, chances that depend on pace, strength, charts and the fighters in the team. What happens is fixed when a team leaves, so loading a save changes nothing. A team without an answer decides for itself.
- Tired travellers rest from journeys, not from battle. Regions are charted in five steps. Teams grow to six.
- A cabinet of 36 finds, two for each region, with two bonuses for each of six lands. Every find has its own small model (`tools/forge/cast_finds.gd`).
- Five new regions at waves 170, 2,001, 4,001, 7,501 and 10,001; three new studies; six achievements.
- Travellers have at least 35% of the average level of the squad, so newcomers can go too. The dangers of all regions are measured anew (`tests/journey_power.tscn`).
- Fixed: far along the road the upgrades of expeditions multiplied rare currencies by billions, while materials were worth nothing next to the mines. Materials follow the material bonus now, rare currencies grow slowly past double.
- Teams on the road stay visible after an Ascension takes the Expedition Gate.
- New suite `journeys`.

## 1.6.0 (2026-12-31)

- Standing orders (`data/world/orders.json`, `OrderService`, page Battle > Orders): ten conditions, six actions, up to eight orders read from the top. Plans, formations, speed, falling back and Rebirth are decided before a wave, commander abilities during it. What the player had chosen is kept in the save and returns when an order no longer holds.
- Automation raises village buildings (`village`).
- A lane that opens is manned at once by its share of the squad (`FighterService.man_lane`).
- Crafts compared with `tests/craft_power.tscn` and retuned; a volley without a second target hits the first again; traps lie `range` metres up the road.
- Fixed: the Barricade Gate had no `element`, so its craft Spiked Portcullis failed with a script error. Gear drops followed every tenth wave instead of the bosses.
- `hardening` falls from wave 2,300 to about 4,200 instead of rising.
- New suite `orders`.

## 1.5.0 (2026-12-31)

- Early stall fixed. Games without a Research Lodge stopped near wave 80 until a Rebirth: it is cheap, but other purchases kept using up its Timber and Stone. A building with a `gift` wave (`headquarters.json`) is now raised for free when that wave is cleared without it, and the goal card points to the lodge and to a first study.
- Master crafts (`crafts` in `data/realms/structures.json`): two for each of the 19 structures, one in use at a time, open at level 10 and mastered at level 30. Their numbers act in `CombatSim`, `StatService` and `BuildService`.
- Attacking structures can be told whom to shoot at first, with the same nine choices as fighters.
- A standard beside a structure shows its craft (`craft_a`, `craft_b`, each with a mastered form).
- Balance robot: `--fails` prints every defeat, `--lodge` tests the cause of the stall.

## 1.4.0 (2026-12-31)

- Skies (`data/world/skies.json`, `SkyService`): ten kinds of weather over stretches of ten waves from wave 51 on. Each favours some elements and most play a rule in the simulation (gusts, rime, lightning, falling stars). Which sky lies over a wave is fixed, so the Battle page announces the next one. Light, haze and falling rain, leaves, snow or stars follow the sky.
- Twelve new relics (REL-13 to REL-24) that change a rule of the battle, opened by wave from 120 to 3,000. Rules grow with the relic's level up to a limit.
- Twelve relic bonds: two relics that know each other wake a further effect when both are worn. More relic slots at waves 500, 2,000 and 10,000.
- The relic page shows worn relics, bonds and what a level really does. It said that levels strengthen both sides of a relic; only the good side ever grew.
- The Relic Vault plan counts the first three relics worn, because more can be worn now.
- New suites `skies` and `relics`.

## 1.3.0 (2026-12-31)

- Battle plans (`data/world/plans.json`, `PlanService`): ten ways to fight, each with a rule in the simulation, a gain that grows with five ranks and a price that does not. A plan counts from the next wave; boss waves may have their own; saved formations keep both.
- Visitors (`data/world/wayside.json`, `WaysideService`): twelve people with three choices each, bonds that last a number of waves and end with a Rebirth, an optional automatic answer, and a figure at the gate that can be clicked.
- Structures draw on at least 0.1% (`structure_share`) of everything the strongest fighter does. Before, only plain hits counted, and towers dealt 0.0% of all damage near wave 1,900.
- `tests/plan_power.tscn` compares the plans from a checkpoint of the balance robot. New suites `plans` and `wayside`.

## 1.2.0 (2026-12-31)

- Seven wave tactics (`warded`, `attuned`, `menders`, `frenzy`, `spearhead`, `led`, `regrowth`) as data in `data/waves/bands.json`; the wave preview applies wave rules.
- Seeds, sigils and essence strengthen by what was earned since the last higher reset, spent or not.
- Enemy strength from wave 80 to 200 rises by a fixed step per wave instead of an ever larger one; enemy damage rises more slowly there.
- Damage families: at most 1.5 orders of magnitude behind the best trained family, a second family adds at most one order.
- Known road: up to ten waves per clear below the record, never past a boss or the record; no stride while a wave is held.
- Structure training (levels times upgrades) counts in full up to x3, then adds x0.75 per further order of magnitude (`structure_full`, `structure_step`). Towers had dealt nearly all damage after some Rebirths and past wave 800.
- The automatic formation weighs what a fighter can reach with the Coins at hand. The Renewal page shows the gain of a Rebirth.
- The balance robot plays from checkpoints (`--save`, `--load`), so the far road is measured with squads that were really played.

## 1.1.0 (2026-12-31)

- Waves past 200: eleven bands, thirteen wave rules, nine boss affixes, sixteen milestones. Enemy strength is continuous; growth past
  wave 200 (upgrade tiers, fighter power, Rebirth reward) follows enemy strength instead of the wave number.
- 1,008 generated fighters beside the 24 original ones, which were remodelled. Models are modular and built in the game.
- Seven long-road activities, 19 structures, village restoration, ten new upgrade families (60), eight gear sets, six mastery paths.
- Battle speeds to 12x bought with Coins, second-tier automation with reserves, three working lanes.
- Player profile, live statistics with charts, eleven themes, hide-interface button (H).
- Own title bar in windowed mode (themed; minimise, maximise, close, drag, resize), can be switched off in Settings > Graphics.
- Save schema 2 with a backup before migration. Saves of 1.0.0 load unchanged.
- Statistics show where Coins came from and what they were spent on.
- Hair stays inside helmets, hoods and veils; frogs look out from under their hats; the wheel behind evolved mechanics is open.
- The road past wave 200 is balanced anew: later upgrade ranks open one by one, enemies grow a little tougher than their pay, one clear counts for fewer waves,
  and of several damage families the strongest counts in full while every other adds at most six orders of magnitude.
- Fixed: closing the game while the report of the time away was open lost its rewards.
- Fixed: far-road bonuses could leave the range of a float and pay nothing; Transcendence power perks no longer run away.

## 1.0.0 (2026-12-31)

First complete version: ten realms, 24 fighters, 20 enemies, 12 bosses, 11 structures, 12 outpost buildings, 50 upgrade families,
research, gear, relics, seven side activities, three prestige layers, offline rewards, saves with backups, lessons, codex and settings.

Known limits: English only, no cloud sync, Windows 64-bit only.
