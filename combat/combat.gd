## Hits, kills, rewards and damage to the player. Everything here is a static function, so any script can call [code]Combat.damage(...)[/code]. The run's numbers live in [Run], and the things on screen live in [Field].
class_name Combat


## Applies one point of damage from the attack [param id] to enemy [param e]. Handles blade-only enemies, armor, multi-HP enemies and, on a kill, score, gold, XP, combo, perks and effects. An enemy already hit by the same [param id] is skipped by callers, not here.
static func damage(e, id: int) -> void:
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
		e.on_damaged()
		open_deep_cut(e, id)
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
	var gained: int = e.points * Run.multiplier()
	Run.score += gained
	if Save.score_numbers:
		Field.effects.text(e.position, "+%d" % gained, Color.WHITE, 24)
	var reward := float(e.gold_value)
	if e.is_boss:
		reward *= 1.0 + 0.1 * Run.talent("bounty")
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
	if randf() < 0.03 * Run.perk("volatile"):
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
	if Run.perk("nova") > 0:
		Run.nova_kills += 1
		if Run.nova_kills >= 24 - Run.perk("nova"):
			Run.nova_kills = 0
			Run.attack_id += 1
			var reach := 150.0 + 8.0 * Run.perk("nova")
			Field.effects.ring(Field.player.position, reach, Palette.VIOLET, 0.4)
			strike(Field.player.position, reach, Run.attack_id, false)


## Circular attack at [param at] with the given [param radius]: the landing shockwave and explosions. Damages each enemy in range once per [param id] and erases bullets inside the circle. If [param respect_shields] is [code]true[/code], enemies whose shield blocks the direction of the blast are spared.
static func strike(at: Vector2, radius: float, id: int, respect_shields: bool) -> void:
	for e in Field.enemies:
		if e.dead or e.hit_id == id:
			continue
		if e.position.distance_to(at) > radius + e.radius:
			continue
		if (respect_shields or e.only_blade()) and e.blocks_attack((at - e.position).normalized()):
			continue
		damage(e, id)
	for shot in Field.bullets:
		if shot.position.distance_to(at) <= radius:
			shot.dead = true


## Deep Cut perk: a tough foe that survives a hit loses 1 more health a little later. Bosses and blade-only enemies are immune, and the delayed damage (attack [param id] equal to [code]Run.deep_cut_attack[/code]) never opens a new cut by itself. Starts the timer on enemy [param e].
static func open_deep_cut(e, id: int) -> void:
	if Run.perk("critical") == 0 or e.is_boss or e.only_blade() or id == Run.deep_cut_attack or e.deep_cut > 0.0:
		return
	e.deep_cut = 4.3 - 0.35 * Run.perk("critical")  # 3.95 s down to 0.8 s
	Field.effects.text(e.position + Vector2(0, -112), "CUT", Palette.PINK, 24)


## Counts down pending Deep Cut timers and deals the delayed damage when one expires; an armored enemy postpones it by 0.1 s. [param dt] is the frame time in seconds.
static func update_deep_cuts(dt: float) -> void:
	for e in Field.enemies:
		if e.dead or e.deep_cut <= 0.0:
			continue
		e.deep_cut -= dt
		if e.deep_cut > 0.0:
			continue
		if e.is_armored():
			e.deep_cut = 0.1  # waits until the foe can be hurt
			continue
		e.deep_cut = 0.0
		Run.attack_id += 1
		Run.deep_cut_attack = Run.attack_id
		Field.effects.text(e.position + Vector2(0, -112), "DEEP CUT", Palette.PINK, 28)
		damage(e, Run.deep_cut_attack)


## Lightning arc: damages the nearest living non-blade-only enemy within 260 px of [param from], if any, and draws a slash effect to it.
static func zap(from: Vector2) -> void:
	var target = null
	var closest := 260.0
	for e in Field.enemies:
		if not e.dead and not e.only_blade() and e.position.distance_to(from) < closest:
			closest = e.position.distance_to(from)
			target = e
	if target != null:
		Field.effects.slash(from, target.position, Palette.GOLD, 5.0, 0.25)
		Run.attack_id += 1
		damage(target, Run.attack_id)


## Damages the player. Does nothing outside the [code]play[/code] state, after the mode has finished, or with the debug invincibility option. Consumes a shield or 1 HP and grants invincibility frames; at the last HP it uses a revive, lets the mode intercept the fatal hit, or ends the run.
static func hurt() -> void:
	if Run.state != "play" or Run.mode.finished or (TestOptions.invincible and OS.is_debug_build()):
		return
	if Run.shields > 0 or Run.hp > 1:
		var lost := "SHIELD BROKEN"
		if Run.shields > 0:
			Run.shields -= 1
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
