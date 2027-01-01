class_name Tutorial
extends RefCounted
## Short, skippable goals that react to what the player actually did. Afterwards the same card shows the next unlock.

const STEPS := [
	["Hold the road", "Mossguard fights without orders. Fallen enemies drop Coins.", "", "", "fallen"],
	["Make Mossguard stronger", "Open Fighters and buy a few levels with your Coins.", "fighters", "levels", 2],
	["Move forward", "Clear the wave, then press Next wave. Farther waves pay more.", "", "wave", 2],
	["Hire a second fighter", "Pinewatch Archer is looking for work. Recruit from the Fighters screen.", "fighters", "fighters", 2],
	["Use a commander skill", "Falling Star strikes the thickest crowd. Try it during a wave.", "", "skills", 1],
	["Train the whole squad", "Upgrades improve every fighter of a kind, now and later.", "upgrades", "upgrades", 1],
	["Let the outpost run", "Switch on Auto so the squad advances by itself. It stops after a defeat.", "", "auto", 1],
	["Build beside the road", "Structures fight too. Select an open plot, or open Buildings.", "buildings", "built", 1],
	["Ring the first bell", "A boss waits on wave 10. A circle on the ground warns of a big hit.", "", "bosses", 1]]


static func value(key: String) -> int:
	var s := Game.state
	match key:
		"wave": return maxi(s.wave, s.best_wave)
		"fighters": return s.fighters.size()
		"auto": return 1 if Settings.get_value("game.auto_wave") or s.best_wave >= 9 else 0
		"": return s.stat_int("kills")
	return s.stat_int(key)


## Moves past every completed step. Returns true when the shown card changed.
static func advance() -> bool:
	var s := Game.state
	if s.tutorial_done:
		return false
	var before := s.tutorial
	while s.tutorial < STEPS.size():
		var st: Array = STEPS[s.tutorial]
		var need: int = 3 if st[4] is String else int(st[4])
		if value(st[3]) < need:
			break
		s.tutorial += 1
	if s.tutorial >= STEPS.size():
		s.tutorial_done = true
	return s.tutorial != before or s.tutorial_done


static func skip() -> void:
	Game.state.tutorial_done = true


## {title, text, screen}: the current lesson, or the next thing worth reaching.
static func card() -> Dictionary:
	var s := Game.state
	if not s.tutorial_done and Settings.get_value("general.tutorial_hints") and s.tutorial < STEPS.size():
		var st: Array = STEPS[s.tutorial]
		if st[3] == "built" and Game.build.plots_open() == 0:
			return {"title": "Grow, then build", "text": "The first building plot opens at wave %d. Until then, spend your Coins on levels." % int(Content.structure_data.plot_waves[0]), "screen": "fighters", "lesson": s.tutorial + 1}
		return {"title": st[0], "text": st[1], "screen": st[2], "lesson": s.tutorial + 1}
	var guest := Game.wayside.offer()
	if not guest.is_empty(): return {"title": "Someone at the gate", "text": "%s has something to offer. The battle goes on meanwhile." % guest.name, "screen": "wayside"}
	if Game.trips.waiting() > 0 and not s.automation.expeditions:
		return {"title": "A team asks", "text": "An expedition met something on the way and wants to know what to do.", "screen": "expeditions"}
	if Game.prestige.missing("rebirth").is_empty() and s.rebirths_total == 0:
		return {"title": "Rebirth is ready", "text": "Begin again with permanent strength. See what you keep before you decide.", "screen": "prestige"}
	if Game.prestige.worth_it():
		return {"title": "A Rebirth would help", "text": "No new best for a while. Beginning again now makes every fighter ×%s stronger." % NumberFormat.fmt(BigNum.of(Game.prestige.stronger("rebirth"))), "screen": "prestige"}
	if not Game.research.open() and Game.build.hq_unlocked("research_lodge"):
		return {"title": "Build the Research Lodge", "text": "Studies make every fighter stronger. Keep %s for it before you build anything else." % EconomyService.cost_text(Game.build.hq_cost("research_lodge")), "screen": "headquarters"}
	if Game.research.open() and s.research.is_empty() and s.research_queue.is_empty():
		return {"title": "Choose a first study", "text": "The Research Lodge stands empty. A study goes on while you fight and while you are away.", "screen": "research"}
	if Game.trips.teams() > 0 and s.expeditions.is_empty() and s.stat_int("expeditions") == 0 and Game.fighters.reserve().size() > 0:
		return {"title": "Send a first expedition", "text": "Fighters without a place on the field can travel. They bring back materials, and now and then something odd.", "screen": "expeditions"}
	if Game.plans.any_known() and s.plan.is_empty() and s.plans.is_empty():
		return {"title": "Make a battle plan", "text": "A plan changes how the outpost fights. Each gives something and costs something.", "screen": "plans"}
	if Game.orders.open() and s.orders.is_empty() and s.stat_int("orders") == 0:
		return {"title": "Give a standing order", "text": "Say once what shall happen on boss waves or after defeats, and it happens without you.", "screen": "orders"}
	var best := 1 << 40
	var what := ""
	var screen := ""
	var reach := s.best_wave_ever + 1
	for w: int in Content.fighters_at:
		if w > reach and w < best:
			best = w
			what = "%s can be recruited" % Content.fighters[Content.fighters_at[w][0]].name if Content.fighters_at[w].size() == 1 else "%d new fighters" % Content.fighters_at[w].size()
			screen = "fighters"
	for pair: Array in [[Content.structures, "unlock", "buildings", "%s can be built"],
			[Content.hq, "unlock", "headquarters", "%s can be built"], [Content.modes, "unlock", "modes", "%s opens"]]:
		for id: String in pair[0]:
			var w := int(pair[0][id][pair[1]])
			if w > reach and w < best:
				best = w
				what = pair[3] % pair[0][id].name
				screen = pair[2]
	var slot := Game.fighters.next_slot_wave()
	if slot > 0 and slot < best:
		best = slot
		what = "Another deployment slot opens"
		screen = "formation"
	var nm := Game.milestones.next()
	if not nm.is_empty() and int(nm.wave) < best:
		best = int(nm.wave)
		what = str(nm.name)
		screen = "journal"
	if best < 1 << 40:
		return {"title": "Next: wave %s" % NumberFormat.group(best), "text": what + ".", "screen": screen}
	return {"title": "Go farther", "text": "Best wave so far: %d." % s.best_wave_ever, "screen": "prestige"}
