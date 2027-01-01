extends Node
## Typed notification bus. Presentation listens here; economic invariants stay inside services.

signal currency_changed(id: String)
signal modifiers_changed
signal fighter_changed(id: String)
signal fighter_recruited(id: String)
signal fighter_evolved(id: String)
signal formation_changed
signal milestone_reached(id: String)
signal run_choice(options: Array)
signal world_changed
signal lane_selected(lane: int)
signal speed_changed
signal structures_changed
signal headquarters_changed(id: String)
signal upgrade_purchased(id: String, ranks: int)
signal research_changed
signal research_completed(id: String)
signal inventory_changed
signal wave_started(wave: int)
signal wave_completed(wave: int)
signal wave_failed(wave: int)
signal boss_phase_changed(boss_id: String, phase: int)
signal boss_defeated(boss_id: String, first: bool)
signal realm_changed(realm_index: int)
signal mode_changed(mode: String)
signal run_finished(report: Dictionary)
signal achievement_unlocked(id: String)
signal unlock_reached(text: String, icon: String)
signal prestige_committed(layer: String)
signal offline_report_ready(report: Dictionary)
signal save_written(ok: bool, message: String)
signal settings_changed(key: String)
signal toast(text: String, kind: String)
signal open_screen(id: String, arg: Variant)
signal plan_changed
signal wayside_changed
signal sky_changed
signal packs_changed
signal mods_changed
signal festival_changed
signal battlefield_rebuild
