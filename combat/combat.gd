## Hits, kills, rewards and damage to the player. Everything here is a static function, so any script can call [code]Combat.damage(...)[/code]. The run's numbers live in [Run], and the things on screen live in [Field].
class_name Combat


## Applies one point of damage from the attack [param id] to enemy [param e]. [param friendly_blast] is [code]true[/code] when one of your bombs dealt it (Chain Reaction). Handles blade-only enemies, armor, multi-HP enemies and, on a kill, score, gold, XP, combo, perks and effects. An enemy already hit by the same [param id] is skipped by callers, not here.
static func damage(e, id: int, friendly_blast := false) -> void:
	if e.dead:
		return
	if e.only_blade() and id != Run.throw_id:
		return
	e.hit_id = id
	if e.only_blade():
		var outcome: String = e.blade_contact()
		if outcome == "counter":
			Run.throw_kills += 1  # counts as a hit
			Run.hitstop = 0.1
			Run.shake = maxf(Run.shake, 9.0)
		if outcome != "":
			return
	if e.is_armored():
		Field.effects.text(e.position + Vector2(0, -80), "ARMORED", Color.WHITE, 24)
		Field.effects.burst(e.position, Color.WHITE, 6, 200.0)
		Audio.play("block", 0.8)
		return
	e.hp -= 1
	if e.hp > 0:
		Run.hitstop = 0.07
		Run.shake = maxf(Run.shake, 11.0)
		e.stun = 0.25
		Field.effects.burst(e.position, Color.WHITE, 18, 380.0)
		Field.effects.text(e.position + Vector2(0, -80), "%d HP" % e.hp, Palette.PINK, 30)
		Audio.play("block", 0.6)
		if id == Run.throw_id:
			Run.throw_kills += 1  # damaging a tough enemy counts as a hit
		e.was_tough = true
		e.on_damaged()
		if e.is_boss:
			Procs.fire("boss_hit", e.position)
		return

	e.dead = true
	Run.kills += 1
	if id == Run.throw_id:
		Run.throw_kills += 1
		if Stats.blade_id() == "executioner":
			Run.boost = 2.0
			Run.focus = minf(1.0, Run.focus + 0.12)
	Run.combo += 1
	Run.run_best_combo = maxi(Run.run_best_combo, Run.combo)
	Run.combo_timer = Run.combo_time()
	var zone: bool = Field.map.in_gold_zone(e.position)
	var gained: int = e.points * Run.multiplier() * (2 if zone else 1)
	Run.score += gained
	if Save.score_numbers:
		Field.effects.text(e.position, "+%d" % gained, Color.WHITE, 24)
	var reward := float(e.gold_value)
	if e.is_boss:
		reward *= 1.0 + 0.1 * Run.talent("bounty")
	if zone:
		reward *= 2.0
	Run.gain_gold(reward)
	Run.focus = minf(1.0, Run.focus + Tuning.focus_per_kill * (1.0 + 0.12 * Run.perk("siphon")))
	if not Run.debug_run:
		Save.stat_add("kills", 1)
		if e.is_boss:
			Save.stat_add("boss_kills", 1)
	Run.stat_max("best_combo", Run.combo)
	Run.check_achievements()
	Run.mode.on_kill(e)
	if Stats.blade_id() == "storm" and id == Run.throw_id and randf() < 0.5:
		zap(e.position)
	if randf() < 0.03 * Run.perk("volatile") or (friendly_blast and Run.fused("chain_reaction")):
		Field.add_bomb(e.position, 0.25, 60.0 + 3.0 * Run.perk("volatile"), true)
	Run.hitstop = maxf(Run.hitstop, 0.035)
	Run.shake = maxf(Run.shake, 7.0)
	Field.effects.burst(e.position, e.burst_color, 18, 420.0)
	var cut: Vector2 = Vector2.from_angle(randf() * TAU) * (e.radius * 2.2)
	Field.effects.slash(e.position - cut, e.position + cut, Color.WHITE, 5.0, 0.18)
	Audio.play("kill", minf(1.9, 0.9 + 0.06 * Run.combo))
	Run.gain_xp(float(e.xp_value))

	if Run.perk("aegis") > 0:
		Run.vamp_kills += 1
		if Run.vamp_kills >= 48 - 3 * Run.perk("aegis"):
			Run.vamp_kills = 0
			if Run.shields < 1 + Run.perk("aegis") / 5:
				Run.shields += 1
				Field.effects.text(Field.player.position + Vector2(0, -50), "SHIELD READY", Palette.GOLD, 26)

	e.on_death(id)
	if e.is_boss:
		Run.hitstop = 0.25
		Run.shake = 24.0
		Run.flash = 0.6
		Audio.play("boom", 0.7)
		Field.effects.text(e.position, "%s DOWN" % e.display_name, Palette.GOLD, 40)

	if Run.perk("chain") > 0 and randf() < 0.05 * Run.perk("chain"):
		zap(e.position)
	if e == Run.mark_target:
		_claim_mark(e)
	if Run.perk("chrono") > 0 and not e.is_boss:
		Run.chrono_kills += 1
		if Run.chrono_kills >= Stats.chrono_needed():
			Run.chrono_kills = 0
			stop_time(Stats.time_stop_length())
	if Run.perk("nova") > 0:
		Run.nova_kills += 1
		if Run.nova_kills >= 24 - Run.perk("nova"):
			Run.nova_kills = 0
			Run.attack_id += 1
			var reach := 150.0 + 8.0 * Run.perk("nova")
			Field.effects.ring(Field.player.position, reach, Palette.VIOLET, 0.4)
			strike(Field.player.position, reach, Run.attack_id, false)
			if Run.fused("starfall"):
				for i in 3:
					Battle.falling_star()
	_kill_procs(e, id)


## Fires the proc triggers of a kill of [param e] by the attack [param id]: kill, first kill of a throw, boss or tough foe, every 10 combo and clearing the arena.
static func _kill_procs(e, id: int) -> void:
	var at: Vector2 = e.position
	if id == Run.throw_id and Run.throw_kills == 1:
		Procs.fire("first", at)
	Procs.fire("kill", at)
	if e.is_boss:
		Procs.fire("boss_hit", at)
	elif e.was_tough or e.max_hp >= 2:
		Procs.fire("elite", at)
	if Run.combo > 0 and Run.combo % 10 == 0:
		Procs.fire("combo10", at)
	for other in Field.enemies:
		if not other.dead:
			return
	Procs.fire("clear", Field.player.position)


## Circular attack at [param at] with the given [param radius]: the landing shockwave and explosions. Damages each enemy in range once per [param id] and erases bullets inside the circle. If [param respect_shields] is [code]true[/code], enemies whose shield blocks the direction of the blast are spared. [param friendly_blast] marks the blast of one of your bombs.
static func strike(at: Vector2, radius: float, id: int, respect_shields: bool, friendly_blast := false) -> void:
	for e in Field.enemies:
		if e.dead or e.hit_id == id:
			continue
		if e.position.distance_to(at) > radius + e.radius:
			continue
		if (respect_shields or e.only_blade()) and e.blocks_attack((at - e.position).normalized()):
			continue
		damage(e, id, friendly_blast)
	for shot in Field.bullets:
		if shot.position.distance_to(at) <= radius:
			shot.dead = true


## Hunter's Mark: the marked foe [param e] died. Refunds the throw, refills focus and pays gold (triple gold and some XP with Bounty Hunter), then waits before marking the next foe.
static func _claim_mark(e) -> void:
	var hunter: bool = Run.fused("bounty_hunter")
	Run.mark_target = null
	Run.mark_timer = (9.0 - 0.5 * Run.perk("critical")) * (0.5 if hunter else 1.0)
	Run.cooldown = 0.0
	Run.miss_streak = 0
	Run.focus = 1.0
	var gold := 6.0 + 2.0 * Run.perk("critical")
	if hunter:
		gold *= 3.0
		Run.gain_xp(3.0 * float(e.xp_value) + 4.0)
	Run.gain_gold(gold)
	Field.effects.ring(e.position, 90.0, Palette.GOLD, 0.35)
	Field.effects.text(e.position + Vector2(0, -96), "MARK CLAIMED", Palette.GOLD, 28)
	Audio.play("level", 1.6)


## Hunter's Mark: counts down [param dt] seconds and marks a random living foe when the time is up. Bosses and foes that can only be hit by the blade are never marked.
static func update_mark(dt: float) -> void:
	if Run.perk("critical") == 0:
		return
	if Run.mark_target != null and (not is_instance_valid(Run.mark_target) or Run.mark_target.dead):
		Run.mark_target = null
	if Run.mark_target != null:
		return
	Run.mark_timer -= dt
	if Run.mark_timer > 0.0:
		return
	var options: Array = []
	for e in Field.enemies:
		if not e.dead and not e.is_boss and not e.only_blade():
			options.append(e)
	if options.is_empty():
		return
	Run.mark_target = options[randi() % options.size()]
	Field.effects.text(Run.mark_target.position + Vector2(0, -80), "MARKED", Palette.GOLD, 24)


## Static Charge: adds [param amount] (0.0 to 1.0) of charge. Nothing happens until the next landing.
static func add_static(amount: float) -> void:
	if Run.perk("static") > 0:
		Run.static_charge = minf(1.0, Run.static_charge + amount)


## Static Charge: if the charge is full, calls lightning on the nearest foes to [param at] (3, or 5 with Supercell) and empties it.
static func release_static(at: Vector2) -> void:
	if Run.static_charge < 1.0:
		return
	Run.static_charge = 0.0
	var targets: Array = []
	for e in Field.enemies:
		if not e.dead and not e.only_blade():
			targets.append(e)
	targets.sort_custom(func(a, b): return a.position.distance_to(at) < b.position.distance_to(at))
	var count := 5 if Run.fused("supercell") else 3
	for e in targets.slice(0, count):
		Field.effects.slash(e.position + Vector2(-40, -320), e.position, Palette.CYAN, 7.0, 0.3)
		Field.effects.ring(e.position, 46.0, Palette.CYAN, 0.25)
		Run.attack_id += 1
		damage(e, Run.attack_id)
	Field.effects.text(at + Vector2(0, -60), "STATIC!", Palette.CYAN, 30)
	Audio.play("boom", 1.4)


## Stops time for [param seconds]: enemies, their shots and spawns freeze. A longer stop already running is kept.
static func stop_time(seconds: float) -> void:
	Run.time_stop = maxf(Run.time_stop, seconds)
	Run.flash = maxf(Run.flash, 0.3)
	Field.effects.ring(Field.player.position, 420.0, Palette.CYAN, 0.5)
	Field.effects.text(Field.player.position + Vector2(0, -70), "TIME STOP", Palette.CYAN, 34)
	Audio.play("warning", 1.6)


## Lightning arc: damages the nearest living non-blade-only enemy within 260 px of [param from], if any, and draws a slash effect to it. With Thunder Echo the arc jumps on to one more foe; [param jumps] is how many jumps are left.
static func zap(from: Vector2, jumps := -1) -> void:
	if jumps < 0:
		jumps = 1 if Run.fused("thunder_echo") else 0
	var target = null
	var closest := 260.0
	for e in Field.enemies:
		if not e.dead and not e.only_blade() and e.position.distance_to(from) < closest:
			closest = e.position.distance_to(from)
			target = e
	if target != null:
		Field.effects.slash(from, target.position, Palette.GOLD, 5.0, 0.25)
		Run.attack_id += 1
		var at: Vector2 = target.position
		damage(target, Run.attack_id)
		if jumps > 0:
			zap(at, jumps - 1)


## Damages the player. Does nothing outside the [code]play[/code] state, after the mode has finished, or with the debug invincibility option. Consumes a shield or 1 HP and grants invincibility frames; at the last HP it uses a revive, lets the mode intercept the fatal hit, or ends the run.
static func hurt() -> void:
	if Run.state != "play" or Run.mode.finished or (TestOptions.invincible and OS.is_debug_build()) or Run.lab:
		return
	if Run.shields > 0 or Run.hp > 1:
		var lost := "SHIELD BROKEN"
		if Run.shields > 0:
			Run.shields -= 1
			if Run.fused("last_stand"):
				_last_stand()
			Procs.fire("shield", Field.player.position)
		else:
			Run.hp -= 1
			lost = "-1 HEALTH"
		Run.iframes = 1.3
		Run.hitstop = 0.12
		Run.shake = 18.0
		Run.flash = 0.4
		for shot in Field.bullets:
			if shot.position.distance_to(Field.player.position) < 200.0:
				shot.dead = true
		Field.effects.ring(Field.player.position, 200.0, Palette.GOLD, 0.4)
		Field.effects.text(Field.player.position + Vector2(0, -50), lost, Palette.GOLD, 28)
		Audio.play("block", 0.5)
		return
	if Run.revives > 0:
		Run.revives -= 1
		Run.hp = Run.max_hp
		Run.iframes = 2.5
		Run.flash = 0.8
		Run.shake = 20.0
		for shot in Field.bullets:
			shot.dead = true
		Field.effects.ring(Field.player.position, 320.0, Palette.ORANGE, 0.6)
		Field.effects.text(Field.player.position + Vector2(0, -60), "PHOENIX!", Palette.ORANGE, 44)
		Audio.play("level", 0.7)
		return
	if Run.mode.on_fatal():
		return
	Run.hp = 0
	Run.flying = false
	Field.blade.hide()
	Run.shake = 26.0
	Run.flash = 0.8
	Field.effects.burst(Field.player.position, Palette.CYAN, 60, 520.0)
	Audio.play("die")
	Audio.set_intensity(0.0)
	Audio.set_boss_music(false)
	Run.bank()
	Run.state_requested.emit("over")


## Last Stand: a shield broke. A big blast around the player and a short time stop.
static func _last_stand() -> void:
	var at: Vector2 = Field.player.position
	Run.attack_id += 1
	Field.effects.ring(at, 300.0, Palette.GOLD, 0.5)
	Field.effects.burst(at, Palette.GOLD, 50, 700.0)
	strike(at, 300.0, Run.attack_id, false)
	stop_time(1.5)
	Field.effects.text(at + Vector2(0, -110), "LAST STAND", Palette.GOLD, 36)


## A hit that costs something other than the run (Time Attack): grants invincibility frames, clears nearby bullets and shows [param message] over the player.
static func survive_hit(message: String) -> void:
	Run.iframes = 1.6
	Run.hitstop = 0.12
	Run.shake = 18.0
	Run.flash = 0.5
	for shot in Field.bullets:
		if shot.position.distance_to(Field.player.position) < 220.0:
			shot.dead = true
	Field.effects.ring(Field.player.position, 220.0, Palette.PINK, 0.4)
	Field.effects.text(Field.player.position + Vector2(0, -50), message, Palette.PINK, 30)
	Audio.play("block", 0.5)
