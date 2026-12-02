# The run in progress: its state, and the numbers that depend on it. Anything can
# read it, like Run.hp or Run.perk("orbit"). The blade stats are in Stats, the
# things on screen are in Field, and the rules of the current mode are Run.mode.
extends Node

## Game listens to these, so scripts here never need to know about screens.
signal state_requested(next: String)
signal finish_requested(victory: bool)
signal notice(title: String, detail: String)

var state := "title"
var state_time := 0.0
var clock := 0.0
var debug_run := false
# The rules of the current run. See scripts/modes.
var mode = EndlessMode.new()
var run_misses := 0
var run_multis := 0
var run_best_combo := 0
var iframes := 0.0
var cooldown := 0.0
var cooldown_max := 0.1
var shields := 0
var vamp_kills := 0
var nova_kills := 0
var hp := 1
var max_hp := 1
var regen_timer := 0.0
var miss_streak := 0
# Throws in a row that hit nothing during a boss fight.
var boss_dodges := 0
var boost := 0.0
var phase_left := 0
var focus := 1.0
var aiming := false
var aim_start := Vector2.ZERO
var aim_now := Vector2.ZERO
var aim_locked := false
var aim_anchor := 0.0  # drag angle when the lock distance was reached
var aim_last := 0.0
var aim_turned := 0.0  # how far the finger has turned since then
var queued := Vector2.ZERO
var flying := false
var path: Array = []
var path_index := 0
var blade_dir := Vector2.UP
var throw_id := 0
var throw_kills := 0
var attack_id := 0
var deep_cut_attack := -1
var orbit_ready: Array = [0.0, 0.0, 0.0]
var wave := 0
var score := 0
var run_gold := 0.0
var banked := true
var new_best := false
var kills := 0
var combo := 0
var combo_timer := 0.0
var xp := 0
var xp_fraction := 0.0
var level := 1
var pending_levels := 0
var perks := {}
var choices: Array = []
var run_xp := 0.0
var ranks_gained := 0
var rank_gold := 0
var rerolls := 0
var revives := 0
var landings := 0
var meteor_timer := 0.0
var barrier_timer := 0.0
var shake := 0.0
var hitstop := 0.0
var flash := 0.0
var banner := ""
var banner_tip := ""
var banner_time := 0.0
var boss_warning := {}
var boss_warning_time := 0.0
var play_time := 0.0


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
	max_hp = 1 + upgrade("vitality") / 5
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


func finish(victory: bool) -> void:
	finish_requested.emit(victory)


func perk(id: String) -> int:
	return perks.get(id, 0)


func upgrade(id: String) -> int:
	return 0 if mode.fair else Save.level_of(id)


func talent(id: String) -> int:
	return 0 if mode.fair else Save.talent(id)


func multiplier() -> int:
	return 1 + mini(combo, 40) / 5


func combo_time() -> float:
	return Tuning.base_combo_time + 0.15 * perk("flow") + 0.2 * talent("chain")


func xp_needed() -> int:
	return 8 + level * 4


func gain_gold(amount: float) -> void:
	if mode.has_mod("rich"):
		amount *= 2.0
	run_gold += amount * (1.0 + 0.05 * upgrade("gold") + 0.06 * perk("greed"))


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


func check_achievements() -> void:
	if debug_run:
		return
	for entry in Save.collect_achievements():
		notice.emit("ACHIEVEMENT: %s" % entry["name"], "+%d gold" % entry["gold"])
		Audio.play("level", 1.5)


func stat_max(id: String, value: int) -> void:
	if not debug_run:
		Save.stat_max(id, value)


# Gold and records are saved exactly once per run.
func bank() -> void:
	if banked:
		return
	banked = true
	run_gold = floorf(run_gold)
	new_best = false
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


# The big alert for a boss wave. "boss" is a temporary copy used for its text.
func show_boss_warning(boss, cycle: int) -> void:
	boss_warning = {"label": mode.boss_label(), "name": boss.display_name, "description": boss.boss_description,
		"tip": boss.intro_tip, "color": boss.burst_color, "cycle": cycle}
	boss_warning_time = Tuning.boss_warning_duration
	banner_time = 0.0
	flash = 0.7
	shake = maxf(shake, 12.0)
	Audio.play("warning")
	Audio.set_boss_music(true)
