## The run in progress: its state, and the numbers that depend on it. Anything can read it, like [code]Run.hp[/code] or [code]Run.perk("orbit")[/code]. The blade stats are in [Stats], the things on screen are in [Field], and the rules of the current mode are [member mode]. Autoload.
extends Node

## Game listens to these, so scripts here never need to know about screens.
## Asks Game to switch to the screen or state [param next].
signal state_requested(next: String)
## Asks Game to end the run, won if [param victory] is [code]true[/code]. Emitted by [method finish].
signal finish_requested(victory: bool)
## Asks the UI to show a pop-up notice with [param title] and [param detail].
signal notice(title: String, detail: String)

## The current screen or state, such as [code]"title"[/code], [code]"play"[/code], [code]"pause"[/code], [code]"perk"[/code] or [code]"over"[/code].
var state := "title"
## Real seconds spent in the current [member state].
var state_time := 0.0
## Real seconds since the game started, used for animation.
var clock := 0.0
## [code]true[/code] if this run uses editor test options. Such runs are not saved, sent online or counted for achievements.
var debug_run := false
## The rules of the current run. See modes/.
var mode = EndlessMode.new()
## Throws in this run that hit nothing and counted as misses.
var run_misses := 0
## Throws in this run that killed two or more enemies.
var run_multis := 0
## The highest combo reached in this run.
var run_best_combo := 0
## Seconds of invulnerability left after a throw or a hit.
var iframes := 0.0
## Seconds left before the next throw is allowed.
var cooldown := 0.0
## The length of the current cooldown in seconds, used to show how much of it is done.
var cooldown_max := 0.1
## Hits the player can take before losing health.
var shields := 0
## Kills counted toward the next shield from the Vampiric Edge perk.
var vamp_kills := 0
## Kills counted toward the next burst from the Blade Nova perk.
var nova_kills := 0
## The player's current health.
var hp := 1
## The player's maximum health, raised by the Vitality upgrade.
var max_hp := 1
## Seconds counted toward the next heal from the Regeneration upgrade.
var regen_timer := 0.0
## Throws in a row that hit nothing. It makes the recharge after a miss longer.
var miss_streak := 0
## Throws in a row that hit nothing during a boss fight.
var boss_dodges := 0
## Seconds left of the speed and range boost on the blade.
var boost := 0.0
## How many more shields the blade can pass through in this throw (Phantom blade).
var phase_left := 0
## Slow-motion energy from 0.0 to 1.0. It drains while aiming and refills otherwise.
var focus := 1.0
## [code]true[/code] while the player is dragging to aim.
var aiming := false
## Screen position where the current drag started.
var aim_start := Vector2.ZERO
## Current screen position of the drag.
var aim_now := Vector2.ZERO
## [code]true[/code] once the drag is longer than [member Tuning.aim_lock_drag], so turning is measured from then on.
var aim_locked := false
## The drag angle in radians when the lock distance was reached.
var aim_anchor := 0.0  # drag angle when the lock distance was reached
## The drag angle in radians at the last aim update.
var aim_last := 0.0
## How far the finger has turned since the lock distance was reached, in radians.
var aim_turned := 0.0  # how far the finger has turned since then
## A throw (drag vector) waiting for the blade to land or the cooldown to end. [constant Vector2.ZERO] if none.
var queued := Vector2.ZERO
## [code]true[/code] while the blade is in flight.
var flying := false
## The points the blade flies through in the current throw.
var path: Array = []
## Index in [member path] of the point the blade is flying toward.
var path_index := 0
## The blade's current direction as a unit vector.
var blade_dir := Vector2.UP
## The attack id of the current throw, used to hit each enemy once per throw.
var throw_id := 0
## Enemies killed by the current throw.
var throw_kills := 0
## A counter that gives every attack a new id, so one attack hurts an enemy only once.
var attack_id := 0
## The enemy marked by Hunter's Mark, or [code]null[/code] when no foe is marked.
var mark_target = null
## Seconds until Hunter's Mark picks a new foe.
var mark_timer := 0.0
## Static Charge from 0.0 to 1.0. When full, the next landing calls lightning.
var static_charge := 0.0
## Kills counted toward the next Stopwatch time stop.
var chrono_kills := 0
## Seconds left of a time stop: enemies, their shots and spawns are frozen.
var time_stop := 0.0
## [code]true[/code] if the blade bounced off a wall since its last shield pass (Spectral Ricochet).
var bounced_since_phase := false
## The map modifier of this run's arena, a key of [constant Data.MAPS].
var map := "grid"
## The curse score bonus added when the run was banked.
var curse_bonus := 0
## Seconds left before each orbiting dagger is ready again. 0.0 means it is ready.
var orbit_ready: Array = [0.0, 0.0, 0.0]
## The current wave number.
var wave := 0
## Points scored in this run.
var score := 0
## Gold earned in this run, paid out by [method bank].
var run_gold := 0.0
## [code]true[/code] once the run's gold and records have been saved, so that it happens only once.
var banked := true
## [code]true[/code] if the finished run beat the saved best score of its mode.
var new_best := false
## Enemies killed in this run.
var kills := 0
## Kills in a row without the combo timer running out.
var combo := 0
## Seconds left before the combo ends.
var combo_timer := 0.0
## XP collected toward the next level of this run.
var xp := 0
## The fractional part of XP gained that has not yet added up to a whole point.
var xp_fraction := 0.0
## The player's level in this run. Each new level gives a perk choice.
var level := 1
## Levels gained that have not been spent on a perk yet.
var pending_levels := 0
## The perk levels taken in this run since each perk's last fusion: perk id to level. See [method perk] for the level that counts.
var perks := {}
## The fusions made in this run, in order.
var fusions: Array = []
## For each perk id, how many fusions made in this run use it.
var fused_count := {}
## Fusions the player chose not to make yet. They are not offered again until one of their perks levels up.
var declined: Array = []
## How many shields the blade can still slip through on its next throws (the "ghost" proc).
var phase_bank := 0
## [code]true[/code] in the Perk Lab, a practice run where you cannot die and nothing is saved.
var lab := false
## The weapon chosen in the Perk Lab, or an empty string to use the equipped one.
var lab_blade := ""
## [code]true[/code] once the "aim" trigger fired for the coming throw, so tapping can't farm it.
var aim_fired := false
## The wave the "wave" trigger last fired for.
var proc_wave := 0
## The perk ids offered on the perk screen.
var choices: Array = []
## Total XP earned in this run. It counts toward the rank when the run is banked.
var run_xp := 0.0
## Ranks gained when this run was banked.
var ranks_gained := 0
## Bonus gold paid for the ranks gained.
var rank_gold := 0
## Perk rerolls left in this run.
var rerolls := 0
## Revives left in this run.
var revives := 0
## Blade landings in this run, used for the Detonator's every third landing.
var landings := 0
## Seconds until the Falling Stars perk strikes next.
var meteor_timer := 0.0
## Seconds until the Auto Barrier perk restores a shield.
var barrier_timer := 0.0
## Screen shake strength in pixels. It fades over time.
var shake := 0.0
## Seconds left of the brief freeze after a hit.
var hitstop := 0.0
## Strength of the screen flash from 0.0 upward. It fades over time.
var flash := 0.0
## The text of the banner shown on screen.
var banner := ""
## The smaller tip text shown under the banner.
var banner_tip := ""
## Seconds left to show the banner.
var banner_time := 0.0
## The text and color of the big boss alert. See [method show_boss_warning].
var boss_warning := {}
## Seconds left to show the boss alert.
var boss_warning_time := 0.0
## Seconds of play in this run. Pauses and perk screens do not count.
var play_time := 0.0


## Sets every per-run value to its starting value for a new run, using the talents and upgrades that apply.
func reset() -> void:
	var testing := OS.is_debug_build()
	iframes = 1.0
	cooldown = 0.0
	shields = (1 if perk("aegis") > 0 else 0) + talent("ward")
	run_xp = 0.0
	ranks_gained = 0
	rank_gold = 0
	rerolls = talent("reroll")
	revives = talent("revive")
	landings = 0
	meteor_timer = 5.0
	barrier_timer = 20.0
	vamp_kills = 0
	nova_kills = 0
	mark_target = null
	mark_timer = 6.0
	static_charge = 0.0
	chrono_kills = 0
	phase_bank = 0
	lab_blade = ""
	aim_fired = false
	proc_wave = 0
	time_stop = 0.0
	bounced_since_phase = false
	curse_bonus = 0
	max_hp = 1 + upgrade("vitality") / 5
	if mode.has_mod("glass"):
		max_hp = 1
		shields = 0
		revives = 0
	hp = max_hp
	regen_timer = 0.0
	miss_streak = 0
	boss_dodges = 0
	boost = 0.0
	run_gold = 0.0
	banked = false
	new_best = false
	focus = 1.0
	flying = false
	orbit_ready = [0.0, 0.0, 0.0]
	wave = TestOptions.start_wave - 1 if testing and mode.id == "endless" else 0
	score = 0
	kills = 0
	combo = 0
	combo_timer = 0.0
	xp = 0
	xp_fraction = 0.0
	level = 1
	pending_levels = talent("headstart")
	run_misses = 0
	run_multis = 0
	run_best_combo = 0
	banner = ""
	banner_tip = ""
	shake = 0.0
	hitstop = 0.0
	flash = 0.0
	banner_time = 0.0
	boss_warning_time = 0.0
	play_time = 0.0


## Asks Game to end the run by emitting [signal finish_requested] with [param victory].
func finish(victory: bool) -> void:
	finish_requested.emit(victory)


## Returns the level of the perk [param id] that counts in this run: the levels taken plus [constant Data.FUSE_BONUS] for every fusion that used it, up to [constant Data.MAX_PERK]. 0 if never taken.
func perk(id: String) -> int:
	return mini(Data.MAX_PERK, perks.get(id, 0) + Data.FUSE_BONUS * fused_count.get(id, 0))


## Returns the levels of the perk [param id] taken since its last fusion. This is what fusing needs, and it takes a slot while above 0.
func taken(id: String) -> int:
	return perks.get(id, 0)


## Returns [code]true[/code] if the fusion [param id] was made in this run.
func fused(id: String) -> bool:
	return fusions.has(id)


## Returns how many perk slots are in use: perks with levels taken since their last fusion.
func slots_used() -> int:
	var count := 0
	for id in perks:
		if perks[id] > 0:
			count += 1
	return count


## Returns [code]true[/code] if the fusion [param id] can be made now: not made yet, and both perks have [constant Data.FUSE_LEVEL] levels taken.
func can_fuse(id: String) -> bool:
	if fusions.has(id):
		return false
	for perk_id in Data.fusions[id]["perks"]:
		if taken(perk_id) < Data.FUSE_LEVEL:
			return false
	return true


## Returns the fusions that can be made now, leaving out declined ones if [param include_declined] is [code]false[/code].
func open_fusions(include_declined := true) -> Array:
	var result: Array = []
	for perk_id in perks:
		if perks[perk_id] < Data.FUSE_LEVEL:
			continue
		for id in Data.fusions_of(perk_id):
			if not result.has(id) and can_fuse(id) and (include_declined or not declined.has(id)):
				result.append(id)
	return result


## Makes the fusion [param id] without using up any perk levels. Used by the Perk Lab.
func force_fuse(id: String) -> void:
	if fusions.has(id):
		return
	fusions.append(id)
	for perk_id in Data.fusions[id]["perks"]:
		fused_count[perk_id] = fused_count.get(perk_id, 0) + 1
	Procs.rebuild()


## Undoes the fusion [param id], giving its perks their fusion levels back to nothing. Used by the Perk Lab.
func unfuse(id: String) -> void:
	if not fusions.has(id):
		return
	fusions.erase(id)
	for perk_id in Data.fusions[id]["perks"]:
		fused_count[perk_id] = fused_count.get(perk_id, 1) - 1
		if fused_count[perk_id] <= 0:
			fused_count.erase(perk_id)
	Procs.rebuild()


## Makes the fusion [param id]: both perks lose their taken levels and free their slots, but keep [constant Data.FUSE_BONUS] levels each through the fusion.
func fuse(id: String) -> void:
	fusions.append(id)
	declined.erase(id)
	for perk_id in Data.fusions[id]["perks"]:
		perks.erase(perk_id)
		fused_count[perk_id] = fused_count.get(perk_id, 0) + 1
	Procs.rebuild()


## Returns the level of the permanent upgrade [param id], or 0 if the mode is fair.
func upgrade(id: String) -> int:
	return 0 if mode.fair else Save.level_of(id)


## Returns the level of the talent [param id], or 0 if the mode is fair.
func talent(id: String) -> int:
	return 0 if mode.fair else Save.talent(id)


## Returns the score multiplier: 1 plus 1 for every 5 combo, with the combo counted up to 40.
func multiplier() -> int:
	return 1 + mini(combo, 40) / 5


## Returns how many seconds a combo lasts, from the Flow State perk and the Flow Memory talent.
func combo_time() -> float:
	return Tuning.base_combo_time + 0.15 * perk("flow") + 0.2 * talent("chain")


## Returns the XP needed to pass the current [member level].
func xp_needed() -> int:
	return 8 + level * 4


## Adds [param amount] to [member run_gold], raised by the "rich" mod, the Treasure Sense upgrade and the Greed perk.
func gain_gold(amount: float) -> void:
	if mode.has_mod("rich"):
		amount *= 2.0
	amount *= mode.gold_bonus()
	run_gold += amount * (1.0 + 0.05 * upgrade("gold") + 0.06 * perk("greed"))


## Adds [param amount] to the run's XP, raised by the "frenzy" mod, upgrades, perks and talents. Levels up as often as needed, adding to [member pending_levels].
func gain_xp(amount: float) -> void:
	var gained: float = amount * (1.0 + 0.03 * upgrade("xp") + 0.05 * perk("scholar") + 0.04 * talent("wisdom"))
	if mode.has_mod("frenzy"):
		gained *= 2.0
	run_xp += gained
	xp_fraction += gained
	var whole := int(xp_fraction)
	xp_fraction -= whole
	xp += whole
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		pending_levels += 1
		stat_max("best_level", level)


## Pays any achievements that were reached and shows a notice for each. Does nothing in a debug run.
func check_achievements() -> void:
	if debug_run:
		return
	for entry in Save.collect_achievements():
		notice.emit("ACHIEVEMENT: %s" % entry["name"], "+%d gold" % entry["gold"])
		Audio.play("level", 1.5)


## Records [param value] for the stat [param id] in the save if it is a new best. Does nothing in a debug run.
func stat_max(id: String, value: int) -> void:
	if not debug_run:
		Save.stat_max(id, value)


## Saves the run's gold, records, XP and rank rewards. Gold and records are saved exactly once per run, and debug runs are not saved or sent online.
func bank() -> void:
	if banked:
		return
	banked = true
	run_gold = floorf(run_gold)
	new_best = false
	# Curses pay off at the end, so the leaderboard gets the cursed score.
	curse_bonus = int(score * (mode.score_bonus() - 1.0))
	score += curse_bonus
	if debug_run:
		return
	Save.gold += int(run_gold)
	mode.bank()
	# Test runs returned earlier, so they are never sent.
	Online.submit(mode.online_entry())
	# XP is permanent: it raises your rank.
	var old_rank: int = Save.rank()
	Save.lifetime_xp += int(run_xp)
	ranks_gained = Save.rank() - old_rank
	for i in ranks_gained:
		rank_gold += 40 + 10 * (old_rank + i)
	Save.gold += rank_gold
	Save.stat_add("runs", 1)
	Save.stat_add("gold_earned", int(run_gold))
	check_achievements()
	Save.write()


## Shows the big alert for a boss wave. [param boss] is a temporary copy used for its text, and [param cycle] is how many times the bosses have come round.
func show_boss_warning(boss, cycle: int) -> void:
	boss_warning = {"label": mode.boss_label(), "name": boss.display_name, "description": boss.boss_description,
		"tip": boss.intro_tip, "color": boss.burst_color, "cycle": cycle}
	boss_warning_time = Tuning.boss_warning_duration
	banner_time = 0.0
	flash = 0.7
	shake = maxf(shake, 12.0)
	Audio.play("warning")
	Audio.set_boss_music(true)
