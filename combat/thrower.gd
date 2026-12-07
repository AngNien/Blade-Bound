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
	if not Run.aim_fired:
		Run.aim_fired = true
		Procs.fire("aim", Field.player.position)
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


## Builds the polyline the blade follows, starting at [param from] in direction [param dir] for a total length of [param dist], bouncing off the arena walls at most [param wall_bounces] times and stopping in front of pylons. Returns the list of [Vector2] points. The aim preview and the real throw share this, so the preview never lies.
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
		# Pylons (map modifier) stop the blade just before them.
		var blocked: float = Field.map.blocked_at(pos, pos + d * minf(wall, left))
		if blocked < INF:
			points.append(pos + d * maxf(blocked - 1.0, 0.0))
			break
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
	Field.blade.modulate = Color.WHITE.lerp(Stats.trail_color(), 0.35)
	Field.blade.show()
	Run.attack_id += 1
	Run.throw_id = Run.attack_id
	Run.throw_kills = 0
	Run.phase_left = 2 if Stats.blade_id() == "phantom" else 0
	Run.bounced_since_phase = false
	Run.aim_fired = false
	Audio.play("throw", randf_range(0.92, 1.1))
	Procs.fire("throw", Field.player.position)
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
	Field.effects.slash(from, to, Stats.trail_color(), 6.0, 0.25)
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
			else:
				# Every point between the first and the last is a wall bounce.
				Run.bounced_since_phase = true
				Procs.fire("bounce", to)


## Cuts everything between [param from] and [param to]: leaves poison trails, checks guard interceptions, damages enemies in order of distance (handling shield blocks and phasing) and destroys bullets. Returns [code]true[/code] if something stopped the blade, in which case it has already landed.
static func sweep_blade(from: Vector2, to: Vector2) -> bool:
	Field.effects.slash(from, to, Stats.trail_color(), 9.0, 0.22)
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
			if caught != null and _phases(guard):
				Field.effects.text(guard.position + Vector2(0, -50), "PHASED", Palette.VIOLET, 24)
				caught = null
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
			elif _phases(target):
				Field.effects.text(target.position + Vector2(0, -50), "PHASED", Palette.VIOLET, 24)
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


## Phase Step: returns [code]true[/code] if the blade slips through the shield or interception of [param e]. Never works on bosses. With Spectral Ricochet the first shield after a wall bounce always lets it through.
static func _phases(e) -> bool:
	if e.is_boss:
		return false
	if Run.phase_bank > 0:
		Run.phase_bank -= 1
		return true
	if Run.perk("ghost") == 0:
		return false
	if Run.bounced_since_phase and Run.fused("spectral"):
		Run.bounced_since_phase = false
		return true
	return randf() < Stats.phase_chance()


## Ends the flight: teleports the player to [param at], creates the landing shockwave and blade-specific and perk-specific area effects, then sets the recharge and invincibility depending on whether the throw hit anything, and awards multi-kill bonuses.
static func land(at: Vector2) -> void:
	Run.flying = false
	Field.blade.hide()
	var origin: Vector2 = Field.player.position
	Field.player.position = at
	Field.effects.slash(origin, at, Color.WHITE, 3.0, 0.14)
	Field.effects.burst(origin, Stats.trail_color(), 8, 150.0)
	Field.effects.burst(at, Stats.trail_color(), 14, 300.0)
	Audio.play("land", randf_range(0.9, 1.15))
	Run.shake = maxf(Run.shake, 4.0)

	var radius := Stats.shock_radius()
	var long_blink: bool = origin.distance_to(at) > 450.0
	if long_blink:
		radius *= 1.0 + 0.08 * Run.perk("longshot")
	if Run.perk("magnet") > 0:
		_pull(at)
	if Stats.blade_id() == "gravity":
		for e in Field.enemies:
			if not e.dead and e.pushable and e.position.distance_to(at) < 230.0:
				e.position = e.position.move_toward(at, 100.0)
		Field.effects.ring(at, 230.0, Stats.blade_color(), 0.35)
	Combat.strike(at, radius, Run.throw_id, true)
	Field.effects.ring(at, radius, Stats.trail_color(), 0.25)
	var exit = Field.map.portal_exit(at)
	if exit != null:
		# Warp: the shockwave goes off at both ends.
		Field.effects.slash(at, exit, Palette.VIOLET, 4.0, 0.2)
		at = exit
		Field.player.position = at
		Field.effects.ring(at, radius + 30.0, Palette.VIOLET, 0.3)
		Audio.play("land", 0.7)
		Combat.strike(at, radius + 30.0, Run.throw_id, true)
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
		if Run.fused("thunder_echo"):
			Combat.zap(at)
			Combat.zap(at)
	if Run.perk("shards") > 0:
		_shards(at)
	if Run.perk("boomerang") > 0:
		_return_blade(at)
	if Run.perk("static") > 0:
		Combat.add_static(1.0 if long_blink and Run.fused("supercell") else 0.12 + 0.02 * Run.perk("static"))
		Combat.release_static(at)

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
	var missed := false
	if Run.throw_kills > 0 or (Field.enemies.is_empty() and Field.bombs.is_empty()):
		Run.miss_streak = 0
		Run.boss_dodges = 0
		Run.cooldown = Tuning.throw_cooldown
		if Run.throw_kills > 0:
			Run.iframes = maxf(Run.iframes, Tuning.iframe_kill)
		Run.stat_max("best_multi", Run.throw_kills)
	elif Run.time_stop > 0.0 and Run.fused("time_fracture"):
		# Time Fracture: a miss while time is stopped is free.
		Run.cooldown = Tuning.throw_cooldown
		Run.iframes = maxf(Run.iframes, Tuning.iframe_miss)
	elif Field.boss_alive() and Run.boss_dodges < Tuning.boss_free_dodges:
		# A free dodge: short recharge, not counted as a miss. After these,
		# the normal miss rules below apply until you hit something.
		Run.boss_dodges += 1
		Run.miss_streak = 0
		Run.cooldown = Tuning.boss_dodge_recharge * (1.8 if Run.mode.has_mod("heavy") else 1.0)
		Run.iframes = maxf(Run.iframes, Tuning.iframe_miss)
	else:
		missed = true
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
	_land_procs(at, long_blink, missed)


## Fires the proc triggers of a landing at [param at]: land, long blink, multi-kill, miss and graze (a living foe or shot close by).
static func _land_procs(at: Vector2, long_blink: bool, missed: bool) -> void:
	Procs.fire("land", at)
	if long_blink:
		Procs.fire("long", at)
	if Run.throw_kills >= 2:
		Procs.fire("multi", at)
	if missed:
		Procs.fire("miss", at)
	for e in Field.enemies:
		if not e.dead and e.position.distance_to(at) < e.radius + 90.0:
			Procs.fire("graze", at)
			return
	for shot in Field.bullets:
		if not shot.dead and shot.position.distance_to(at) < 80.0:
			Procs.fire("graze", at)
			return


## Gravity Well: pulls the pushable foes within [method Stats.pull_radius] of [param at] toward it, before the shockwave goes off. Bosses are too heavy.
static func _pull(at: Vector2) -> void:
	var reach: float = Stats.pull_radius()
	var strength: float = (55.0 + 9.0 * Run.perk("magnet")) * (2.0 if Run.fused("singularity") else 1.0)
	for e in Field.enemies:
		if e.dead or e.is_boss or not e.pushable:
			continue
		var gap: float = e.position.distance_to(at)
		if gap < reach:
			e.position = e.position.move_toward(at, minf(strength, maxf(gap - 8.0, 0.0)))
	Field.effects.ring(at, reach, Palette.VIOLET, 0.3)


## Split Shot: fires [method Stats.shard_count] shards from [param at] in even directions. Each is an instant straight cut that kills weak foes; Razor Bloom lets them bounce off a wall once. Shields stop them.
static func _shards(at: Vector2) -> void:
	var count: int = Stats.shard_count()
	var offset := randf() * TAU
	var bounces := 1 if Run.fused("razor_bloom") else 0
	for i in count:
		var dir := Vector2.from_angle(offset + TAU * i / count)
		var line := build_path(at, dir, 260.0 + 10.0 * Run.perk("shards"), bounces)
		for k in range(1, line.size()):
			var from: Vector2 = line[k - 1]
			var to: Vector2 = line[k]
			Field.effects.slash(from, to, Stats.trail_color(), 4.0, 0.2)
			for e in Field.enemies:
				if e.dead or e.hit_id == Run.throw_id or e.hp > 1 or e.only_blade():
					continue
				if e.blocks_attack(-(to - from).normalized()):
					continue
				var near := Geometry2D.get_closest_point_to_segment(e.position, from, to)
				if near.distance_to(e.position) <= e.radius + 8.0:
					Combat.damage(e, Run.throw_id)


## Returning Edge: a ghost blade flies back from [param at] along the path just thrown, cutting weak foes it passes. Its kills don't save a miss. With Return to Sender it also erases shots, and each one zaps a foe (up to 4).
static func _return_blade(at: Vector2) -> void:
	var points: Array = [at]
	for i in range(mini(Run.path_index, Run.path.size()) - 1, -1, -1):
		points.append(Run.path[i])
	Run.attack_id += 1
	var id := Run.attack_id
	var reach: float = Stats.blade_width() * 0.6 + 3.0 * Run.perk("boomerang")
	var sender: bool = Run.fused("return_sender")
	var zaps := 0
	for k in range(1, points.size()):
		var from: Vector2 = points[k - 1]
		var to: Vector2 = points[k]
		Field.effects.slash(from, to, Color(1, 1, 1, 0.5), 5.0, 0.3)
		for e in Field.enemies:
			if e.dead or e.hit_id == id or e.hp > 1 or e.only_blade():
				continue
			var near := Geometry2D.get_closest_point_to_segment(e.position, from, to)
			if near.distance_to(e.position) <= e.radius + reach:
				Combat.damage(e, id)
		if sender:
			for shot in Field.bullets:
				if shot.dead:
					continue
				var close := Geometry2D.get_closest_point_to_segment(shot.position, from, to)
				if shot.position.distance_to(close) <= reach + 10.0:
					shot.dead = true
					if zaps < 4:
						zaps += 1
						Combat.zap(shot.position)


## Blind Aim curse: returns the first [param fraction] (0.0 to 1.0) of the polyline [param points], measured by length.
static func cut_path(points: Array, fraction: float) -> Array:
	var total := 0.0
	for i in range(1, points.size()):
		total += (points[i] as Vector2).distance_to(points[i - 1])
	var left := total * fraction
	var result: Array = [points[0]] if not points.is_empty() else []
	for i in range(1, points.size()):
		var from: Vector2 = points[i - 1]
		var to: Vector2 = points[i]
		var step := from.distance_to(to)
		if step >= left:
			result.append(from.move_toward(to, left))
			break
		left -= step
		result.append(to)
	return result
