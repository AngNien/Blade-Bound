## Per-frame arena simulation: enemies, orbiting daggers, poison trails, bombs, bullets and the timed perks.
## Every function is static and is meant to be called once per frame with the frame time [param dt].
class_name Battle


## Ticks every living enemy (speeding them up with the wave number and the [code]haste[/code] mod), keeps them inside the arena, hurts the player on contact and pushes solid enemies apart. [param dt] is the frame time in seconds.
static func update_enemies(dt: float) -> void:
	var speed_up := 1.0 + minf(0.55, Run.wave * 0.025)
	if Run.mode.has_mod("haste"):
		speed_up *= 1.25
	# Nothing here adds to or removes from "enemies"; newborns join afterwards.
	for e in Field.enemies:
		if e.dead:
			continue
		e.tick(dt, speed_up)
		if e.dead:
			continue
		var box := Arena.RECT.grow(-e.radius)
		e.position = e.position.clamp(box.position, box.end)
		# No safety while the blade flies: only invincibility frames protect you.
		if Run.iframes <= 0.0 and e.age > 0.35 and not e.is_harmless() and e.position.distance_to(Field.player.position) < e.radius + Arena.PLAYER_R * 0.7:
			Combat.hurt()
	# Push enemies apart so they never hide inside each other.
	for i in Field.enemies.size():
		for j in range(i + 1, Field.enemies.size()):
			var a = Field.enemies[i]
			var b = Field.enemies[j]
			if not a.solid or not b.solid:
				continue
			var apart: Vector2 = b.position - a.position
			var overlap: float = a.radius + b.radius - apart.length()
			if overlap > 0.0:
				var push := apart.normalized() * overlap * 0.5
				if a.pushable:
					a.position -= push
				if b.pushable:
					b.position += push


## Advances the orbiting daggers' cooldowns and lets each ready dagger kill a 1-HP enemy it touches; the dagger then breaks and needs several seconds to recover. [param dt] is the frame time in seconds.
static func update_orbit(dt: float) -> void:
	for i in Stats.orbit_count():
		Run.orbit_ready[i] = maxf(0.0, Run.orbit_ready[i] - dt)
		if Run.orbit_ready[i] > 0.0:
			continue
		var at: Vector2 = Field.player.position + Stats.orbit_offset(i)
		for e in Field.enemies:
			if not e.dead and not e.only_blade() and e.hp == 1 and e.position.distance_to(at) < e.radius + 10.0:
				Run.attack_id += 1
				Combat.damage(e, Run.attack_id)
				Run.orbit_ready[i] = (7.0 - 0.4 * Run.perk("orbit")) / (3.0 if Stats.blade_storm() else 1.0)
				break


## Ticks the poison trails and damages poisonable non-boss enemies with 1 HP or less that stand near a live trail segment. With Black Ice the poison also slows, and kills slowed foes with 2 HP. [param dt] is the frame time in seconds.
static func update_trails(dt: float) -> void:
	var black_ice: bool = Run.synergy("black_ice")
	for trail in Field.trails:
		trail.tick(dt)
		if trail.life <= 0.0:
			continue
		for e in Field.enemies:
			if e.dead or e.is_boss or not e.poisonable:
				continue
			var near := Geometry2D.get_closest_point_to_segment(e.position, trail.start, trail.finish)
			if near.distance_to(e.position) >= e.radius + 8.0:
				continue
			if black_ice and not e.only_blade():
				var was_slowed: bool = e.slow_time > 0.0
				e.slow_time = maxf(e.slow_time, 0.8)
				if e.hp == 2 and was_slowed:
					Run.attack_id += 1
					Combat.damage(e, Run.attack_id)
			if e.hp <= 1:
				Run.attack_id += 1
				Combat.damage(e, Run.attack_id)


## Counts down all bombs (only yours if [param frozen], during a time stop) and detonates those that reach zero: effects, an area [method Combat.strike], blast reactions on enemies and, for hostile bombs, damage to the player. [param dt] is the frame time in seconds.
static func update_bombs(dt: float, frozen := false) -> void:
	var exploding: Array = []
	for i in range(Field.bombs.size() - 1, -1, -1):
		if frozen and not Field.bombs[i].friendly:
			continue  # Enemy bombs wait out a time stop.
		Field.bombs[i].time_left -= dt
		if Field.bombs[i].time_left <= 0.0:
			exploding.append(Field.bombs[i])
			Field.bombs.remove_at(i)
	for bomb in exploding:
		Audio.play("boom", randf_range(0.9, 1.15))
		Run.shake = maxf(Run.shake, 15.0)
		var color: Color = Palette.CYAN if bomb.friendly else Palette.ORANGE
		Field.effects.burst(bomb.position, color, 36, 560.0)
		Field.effects.ring(bomb.position, bomb.radius, color, 0.35)
		Run.attack_id += 1
		Combat.strike(bomb.position, bomb.radius, Run.attack_id, false, bomb.friendly)
		if not bomb.friendly:
			for e in Field.enemies:
				if not e.dead and e.position.distance_to(bomb.position) < bomb.radius + e.radius * 0.5:
					e.on_enemy_blast()
		if not bomb.friendly and Run.iframes <= 0.0 and Field.player.position.distance_to(bomb.position) < bomb.radius:
			Combat.hurt()
		bomb.queue_free()


## Moves enemy bullets, removes those that expire or leave the arena, and hurts the player when an armed bullet's path crosses them. [param dt] is the frame time in seconds.
static func update_bullets(dt: float) -> void:
	for shot in Field.bullets:
		if shot.dead:
			continue
		var from: Vector2 = shot.position
		shot.tick(dt)
		if shot.life <= 0.0 or not Arena.RECT.has_point(shot.position):
			shot.dead = true
		elif Run.iframes <= 0.0 and shot.arm <= 0.0:
			var near := Geometry2D.get_closest_point_to_segment(Field.player.position, from, shot.position)
			if near.distance_to(Field.player.position) < Arena.PLAYER_R * 0.7 + 5.0:
				shot.dead = true
				Combat.hurt()


## Falling Stars: a star strikes a random enemy, killing what is within 70 px. Does nothing if there are no enemies.
static func falling_star() -> void:
	if Field.enemies.is_empty():
		return
	var victim = Field.enemies[randi() % Field.enemies.size()]
	var at: Vector2 = victim.position
	Field.effects.slash(at + Vector2(90, -260), at, Palette.GOLD, 8.0, 0.3)
	Field.effects.ring(at, 70.0, Palette.GOLD, 0.3)
	Run.attack_id += 1
	Combat.strike(at, 70.0, Run.attack_id, false)


## Runs the perks that trigger on a timer: [code]meteor[/code] strikes a random enemy and [code]barrier[/code] restores the player's shield when none is held. [param dt] is the frame time in seconds.
static func update_timed_perks(dt: float) -> void:
	if Run.perk("meteor") > 0:
		Run.meteor_timer -= dt
		if Run.meteor_timer <= 0.0 and not Field.enemies.is_empty():
			Run.meteor_timer = 12.0 - 0.8 * Run.perk("meteor")
			falling_star()
	if Run.perk("barrier") > 0 and Run.shields < 1:
		Run.barrier_timer -= dt
		if Run.barrier_timer <= 0.0:
			Run.barrier_timer = 50.0 - 3.0 * Run.perk("barrier")
			Run.shields = 1
			Field.effects.text(Field.player.position + Vector2(0, -50), "BARRIER", Palette.GOLD, 24)
