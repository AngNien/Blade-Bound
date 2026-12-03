## Aiming, throwing and the flight of the blade, including what happens where it lands. The aim and flight state is stored in [Run].
class_name Thrower


## Handles the finger going down at [param at]. With the Aether blade in flight it recalls the blade; otherwise it starts a new aim drag. Ignored outside the [code]play[/code] state.
static func press(at: Vector2) -> void:
	if Run.state != "play":
		return
	if Run.flying and Stats.blade_id() == "aether":
		land(Field.blade.position)
		Field.effects.text(Field.player.position + Vector2(0, -40), "RECALL", Palette.CYAN, 22)
		return
	Run.aiming = true
	Run.aim_start = at
	Run.aim_now = at
	Run.aim_locked = false


## Handles the finger lifting at [param at]. Ends the aim and throws the blade, queues the throw if the blade is flying or almost recharged, or shows a recharging hint. Drags shorter than [code]Tuning.min_drag[/code] are ignored.
static func release(at: Vector2) -> void:
	if Run.state != "play" or not Run.aiming:
		return
	Run.aim_now = at
	track_aim()
	Run.aiming = false
	var drag := aim_drag()
	if drag.length() < Tuning.min_drag:
		return
	if not Run.flying and Run.cooldown <= 0.0:
		throw(drag)
	elif Run.flying or Run.cooldown <= 0.25:
		Run.queued = drag
	else:
		Field.effects.text(Field.player.position + Vector2(0, -45), "RECHARGING", Color(1, 1, 1, 0.8), 22)


## Counts how far the finger turns around the point where the drag started, storing the result in [Run]. Once the drag is long enough the aim locks; returning near the start unlocks it so the next drag aims exactly again.
static func track_aim() -> void:
	var drag := Run.aim_start - Run.aim_now
	if drag.length() < Tuning.min_drag:
		# Back at the start: the next drag aims exactly again.
		Run.aim_locked = false
		return
	var angle := drag.angle()
	if Run.aim_locked:
		# Added up step by step, so full turns never make the aim jump.
		Run.aim_turned += angle_difference(Run.aim_last, angle)
		Run.aim_last = angle
	elif drag.length() >= Tuning.aim_lock_drag:
		Run.aim_locked = true
		Run.aim_anchor = angle
		Run.aim_last = angle
		Run.aim_turned = 0.0


## Returns the drag vector (start minus current) with rotation sensitivity applied once the aim is locked. Its length never changes.
static func aim_drag() -> Vector2:
	var drag := Run.aim_start - Run.aim_now
	if not Run.aim_locked:
		return drag
	return Vector2.from_angle(Run.aim_anchor + Run.aim_turned * Save.aim_rotation) * drag.length()


## Builds the polyline the blade follows, starting at [param from] in direction [param dir] for a total length of [param dist], bouncing off the arena walls at most [param wall_bounces] times. Returns the list of [Vector2] points. The aim preview and the real throw share this, so the preview never lies.
static func build_path(from: Vector2, dir: Vector2, dist: float, wall_bounces: int) -> Array:
	var box := Arena.RECT.grow(-Arena.PLAYER_R)
	var points: Array = [from]
	var pos := from
	var d := dir.normalized()
	var left := dist
	while left > 0.5:
		var tx := INF
		var ty := INF
		if d.x > 0.0001:
			tx = (box.end.x - pos.x) / d.x
		elif d.x < -0.0001:
			tx = (box.position.x - pos.x) / d.x
		if d.y > 0.0001:
			ty = (box.end.y - pos.y) / d.y
		elif d.y < -0.0001:
			ty = (box.position.y - pos.y) / d.y
		var wall := maxf(0.0, minf(tx, ty))
		if wall >= left:
			points.append(pos + d * left)
			break
		pos += d * wall
		left -= wall
		points.append(pos)
		if wall_bounces <= 0:
			break
		wall_bounces -= 1
		if tx <= ty:
			d.x = -d.x
		if ty <= tx:
			d.y = -d.y
	return points


## Launches the blade along [param drag]: builds the path, resets the throw state, starts a new attack id and, for the Twin Fangs blade, also fires two side cuts.
static func throw(drag: Vector2) -> void:
	Run.path = build_path(Field.player.position, drag, Stats.range_for(drag), Stats.bounces())
	if Run.path.size() < 2:
		return
	Run.flying = true
	Run.path_index = 1
	Run.blade_dir = drag.normalized()
	Field.blade.position = Field.player.position
	Field.blade.rotation = Run.blade_dir.angle()
	Field.blade.modulate = Color.WHITE.lerp(Stats.blade_color(), 0.35)
	Field.blade.show()
	Run.attack_id += 1
	Run.throw_id = Run.attack_id
	Run.throw_kills = 0
	Run.phase_left = 2 if Stats.blade_id() == "phantom" else 0
	Audio.play("throw", randf_range(0.92, 1.1))
	if Stats.blade_id() == "twin":
		for angle in [-0.32, 0.32]:
			side_cut(drag.rotated(angle), Stats.range_for(drag) * 0.7)


## Twin Fangs: an instant straight cut from the player in direction [param dir] over [param reach] pixels. Front shields stop it from killing.
static func side_cut(dir: Vector2, reach: float) -> void:
	var line := build_path(Field.player.position, dir, reach, 0)
	if line.size() < 2:
		return
	var from: Vector2 = line[0]
	var to: Vector2 = line[1]
	Field.effects.slash(from, to, Stats.blade_color(), 6.0, 0.25)
	for e in Field.enemies:
		if e.dead or e.hit_id == Run.throw_id or e.blocks_attack(-dir.normalized()):
			continue
		var near := Geometry2D.get_closest_point_to_segment(e.position, from, to)
		if near.distance_to(e.position) <= e.radius + Stats.blade_width() * 0.7:
			Combat.damage(e, Run.throw_id)


## Moves the flying blade along its path by speed times [param dt], sweeping for hits each step and landing it at the end of the path or when something stops it.
static func update_blade(dt: float) -> void:
	var travel: float = Stats.blade_speed() * dt
	while travel > 0.0 and Run.flying:
		var target: Vector2 = Run.path[Run.path_index]
		var from: Vector2 = Field.blade.position
		var gap := from.distance_to(target)
		var step := minf(travel, gap)
		var to := from.move_toward(target, step)
		Field.blade.position = to
		travel -= step
		if gap > 0.01:
			Run.blade_dir = (target - from).normalized()
			Field.blade.rotation = Run.blade_dir.angle()
		if sweep_blade(from, to):
			return
		if to.distance_to(target) < 0.01:
			Run.path_index += 1
			if Run.path_index >= Run.path.size():
				land(to)


## Cuts everything between [param from] and [param to]: leaves poison trails, checks guard interceptions, damages enemies in order of distance (handling shield blocks and phasing) and destroys bullets. Returns [code]true[/code] if something stopped the blade, in which case it has already landed.
static func sweep_blade(from: Vector2, to: Vector2) -> bool:
	Field.effects.slash(from, to, Stats.blade_color(), 9.0, 0.22)
	if Stats.blade_id() == "viper" or Run.perk("venom") > 0:
		var trail = Field.TrailScene.instantiate()
		Field.trail_layer.add_child(trail)
		trail.setup(from, to)
		if Stats.blade_id() != "viper":
			trail.life = 0.4 + 0.15 * Run.perk("venom")
		elif Run.perk("venom") > 0:
			trail.life += 0.15 * Run.perk("venom")
		Field.trails.append(trail)
	for guard in Field.enemies:
		if not guard.dead:
			var caught = guard.intercept(from, to)
			if caught != null:
				var point: Vector2 = caught
				Field.effects.slash(guard.position, point, Color.WHITE, 6.0, 0.3)
				Field.effects.text(point, "INTERCEPTED", Color.WHITE, 26)
				Audio.play("block", 1.3)
				land(Arena.inside(point))
				return true
	var hits: Array = []
	for e in Field.enemies:
		if e.dead or e.hit_id == Run.throw_id:
			continue
		var near := Geometry2D.get_closest_point_to_segment(e.position, from, to)
		if near.distance_to(e.position) <= e.radius + Stats.blade_width():
			hits.append({"e": e, "d": from.distance_to(near)})
	hits.sort_custom(func(a, b): return a.d < b.d)
	for hit in hits:
		var target = hit.e
		if target.blocks_attack(-Run.blade_dir):
			if Run.phase_left > 0 and not target.only_blade():
				Run.phase_left -= 1
			else:
				var stop: Vector2 = Arena.inside(target.position - Run.blade_dir * (target.radius + Arena.PLAYER_R + 14.0))
				Audio.play("block")
				Field.effects.burst(stop, Color.WHITE, 10, 260.0)
				Field.effects.text(target.position + Vector2(0, -50), "BLOCKED", Color.WHITE, 26)
				land(stop)
				return true
		Combat.damage(target, Run.throw_id)
	for shot in Field.bullets:
		var closest := Geometry2D.get_closest_point_to_segment(shot.position, from, to)
		if shot.position.distance_to(closest) <= Stats.blade_width() + 8.0:
			shot.dead = true
			Field.effects.burst(shot.position, Palette.PINK, 4, 160.0)
	return false


## Ends the flight: teleports the player to [param at], creates the landing shockwave and blade-specific and perk-specific area effects, then sets the recharge and invincibility depending on whether the throw hit anything, and awards multi-kill bonuses.
static func land(at: Vector2) -> void:
	Run.flying = false
	Field.blade.hide()
	var origin: Vector2 = Field.player.position
	Field.player.position = at
	Field.effects.slash(origin, at, Color.WHITE, 3.0, 0.14)
	Field.effects.burst(origin, Stats.blade_color(), 8, 150.0)
	Field.effects.burst(at, Stats.blade_color(), 14, 300.0)
	Audio.play("land", randf_range(0.9, 1.15))
	Run.shake = maxf(Run.shake, 4.0)

	var radius := Stats.shock_radius()
	if origin.distance_to(at) > 450.0:
		radius *= 1.0 + 0.08 * Run.perk("longshot")
	if Stats.blade_id() == "gravity":
		for e in Field.enemies:
			if not e.dead and e.pushable and e.position.distance_to(at) < 230.0:
				e.position = e.position.move_toward(at, 100.0)
		Field.effects.ring(at, 230.0, Stats.blade_color(), 0.35)
	Combat.strike(at, radius, Run.throw_id, true)
	Field.effects.ring(at, radius, Stats.blade_color(), 0.25)
	Run.landings += 1
	if Stats.blade_id() == "detonator" and Run.landings % 3 == 0:
		Field.effects.ring(at, 180.0, Palette.ORANGE, 0.4)
		Field.effects.burst(at, Palette.ORANGE, 40, 600.0)
		Audio.play("boom")
		Run.shake = maxf(Run.shake, 14.0)
		Combat.strike(at, 180.0, Run.throw_id, false)
	if Stats.blade_id() == "frost":
		Field.effects.ring(at, radius + 130.0, Stats.blade_color(), 0.3)
		for e in Field.enemies:
			if e.position.distance_to(at) < radius + 130.0:
				if e.only_blade():
					e.slow_time = maxf(e.slow_time, 1.0)
				else:
					e.stun = maxf(e.stun, 1.1)
	if Run.perk("ward") > 0:
		for shot in Field.bullets:
			if shot.position.distance_to(at) < radius + 18.0 * Run.perk("ward"):
				shot.dead = true
	if randf() < 0.05 * Run.perk("echo"):
		Field.add_bomb(at, 0.35, radius, true)

	if Stats.blade_id() == "sunburst":
		var flare := radius + 150.0
		Field.effects.ring(at, flare, Palette.GOLD, 0.3)
		for shot in Field.bullets:
			if shot.position.distance_to(at) < flare:
				shot.dead = true
		for e in Field.enemies:
			if not e.only_blade() and e.position.distance_to(at) < flare:
				e.stun = maxf(e.stun, 0.6)
	if Run.perk("frost") > 0:
		for e in Field.enemies:
			if e.position.distance_to(at) < radius + 110.0:
				e.slow_time = 0.6 + 0.18 * Run.perk("frost")
	if Run.perk("clone") > 0 and origin.distance_to(at) > 120.0:
		Field.add_bomb(origin, 0.5, 42.0 + 7.0 * Run.perk("clone"), true)

	# A throw that hits nothing costs a long recharge and gives almost no safety.
	if Run.throw_kills > 0 or (Field.enemies.is_empty() and Field.bombs.is_empty()):
		Run.miss_streak = 0
		Run.boss_dodges = 0
		Run.cooldown = Tuning.throw_cooldown
		if Run.throw_kills > 0:
			Run.iframes = maxf(Run.iframes, Tuning.iframe_kill + 0.025 * Run.perk("ghost"))
		Run.stat_max("best_multi", Run.throw_kills)
	elif Field.boss_alive() and Run.boss_dodges < Tuning.boss_free_dodges:
		# A free dodge: short recharge, not counted as a miss. After these,
		# the normal miss rules below apply until you hit something.
		Run.boss_dodges += 1
		Run.miss_streak = 0
		Run.cooldown = Tuning.boss_dodge_recharge * (1.8 if Run.mode.has_mod("heavy") else 1.0)
		Run.iframes = maxf(Run.iframes, Tuning.iframe_miss)
	else:
		Run.miss_streak += 1
		Run.run_misses += 1
		Run.cooldown = Stats.miss_time()
		Run.iframes = maxf(Run.iframes, Tuning.iframe_miss)
		Run.queued = Vector2.ZERO
	Run.cooldown_max = Run.cooldown

	if Run.throw_kills >= 2:
		Run.run_multis += 1
		Run.mode.on_multi_kill(Run.throw_kills)
		var names := ["", "", "DOUBLE", "TRIPLE", "QUAD", "RAMPAGE"]
		var title: String = names[mini(Run.throw_kills, 5)]
		var bonus := 25 * Run.throw_kills * Run.throw_kills
		Run.score += bonus
		Run.gain_gold(float(Run.throw_kills))
		Field.effects.text(at + Vector2(0, -70), "%s  +%d" % [title, bonus], Palette.GOLD, 40)
		Audio.play("level", 1.0 + 0.12 * Run.throw_kills)
