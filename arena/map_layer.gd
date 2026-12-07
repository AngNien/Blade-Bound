## The arena map modifier: mirror walls, pylons, thunderstorm, rift gates or the gold ring. The pylons, gates and ring are child nodes, so you can move them in the editor. Only the map in [member Run.map] is shown and active. Game calls [method tick] every frame of play.
extends Node2D

## Radius in pixels of a pylon. The blade stops this far from its centre, plus the player's radius.
@export var pylon_radius := 34.0
## Radius in pixels of a rift gate. Landing this close to its centre warps you.
@export var portal_radius := 46.0
## Radius in pixels of the gold ring.
@export var zone_radius := 140.0
## Speed of the gold ring in pixels per second.
@export var zone_speed := 70.0
## Seconds between two lightning strikes.
@export var storm_every := 3.0
## Seconds between a lightning warning and its strike.
@export var storm_warning := 1.1
## Radius in pixels of a lightning strike.
@export var storm_radius := 72.0

## Lightning warnings that have not struck yet. Each is [code]{"at": Vector2, "time": float}[/code].
var warnings: Array = []
## Seconds until the next lightning warnings appear.
var storm_timer := 2.0
## Direction the gold ring drifts in, as a unit vector.
var zone_dir := Vector2(0.8, 0.6).normalized()


## Switches the arena to the map [param id] (a key of [constant Data.MAPS]), resets its state and tints the arena grid.
func set_map(id: String) -> void:
	if not Data.MAPS.has(id):
		id = "grid"
	Run.map = id
	warnings.clear()
	storm_timer = 2.0
	$Pylons.visible = id == "pylons"
	$Portals.visible = id == "portals"
	$GoldZone.visible = id == "goldzone"
	$GoldZone.position = Arena.RECT.get_center()
	var arena: Node2D = get_parent().get_node("Arena")
	arena.modulate = Data.MAPS[id]["color"]
	queue_redraw()


## Returns a random map id that is not [param current] and not the plain grid.
func random_other(current: String) -> String:
	var options: Array = Data.MAP_ORDER.filter(func(id): return id != "grid" and id != current)
	return options[randi() % options.size()]


## Runs the map for [param dt] seconds of game time: the storm, the drifting gold ring, and pylons that push foes out and soak up shots.
func tick(dt: float) -> void:
	match Run.map:
		"storm":
			_tick_storm(dt)
		"goldzone":
			_tick_zone(dt)
		"pylons":
			_tick_pylons()
	queue_redraw()


## Thunderstorm: places two warnings (one close to the player) every [member storm_every] seconds and strikes them after [member storm_warning] seconds. A strike kills foes and hurts the player.
func _tick_storm(dt: float) -> void:
	if Field.enemies.is_empty() and warnings.is_empty():
		return
	storm_timer -= dt
	if storm_timer <= 0.0:
		storm_timer = storm_every
		var near: Vector2 = Field.player.position + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 160.0)
		var box := Arena.RECT.grow(-40.0)
		var far := Vector2(randf_range(box.position.x, box.end.x), randf_range(box.position.y, box.end.y))
		for at in [near, far]:
			warnings.append({"at": Arena.inside(at), "time": storm_warning})
	for i in range(warnings.size() - 1, -1, -1):
		warnings[i]["time"] -= dt
		if warnings[i]["time"] > 0.0:
			continue
		var at: Vector2 = warnings[i]["at"]
		warnings.remove_at(i)
		Field.effects.slash(at + Vector2(30, -400), at, Palette.CYAN, 9.0, 0.25)
		Field.effects.ring(at, storm_radius, Palette.CYAN, 0.3)
		Field.effects.burst(at, Palette.CYAN, 20, 400.0)
		Audio.play("boom", 1.3)
		Run.shake = maxf(Run.shake, 8.0)
		Run.attack_id += 1
		Combat.strike(at, storm_radius, Run.attack_id, false)
		if Run.iframes <= 0.0 and Field.player.position.distance_to(at) < storm_radius:
			Combat.hurt()


## Gold Rush: moves the gold ring and bounces it off the arena edges.
func _tick_zone(dt: float) -> void:
	var box := Arena.RECT.grow(-zone_radius)
	var pos: Vector2 = $GoldZone.position + zone_dir * zone_speed * dt
	if pos.x < box.position.x or pos.x > box.end.x:
		zone_dir.x = -zone_dir.x
	if pos.y < box.position.y or pos.y > box.end.y:
		zone_dir.y = -zone_dir.y
	$GoldZone.position = pos.clamp(box.position, box.end)


## Pylon Field: pushes enemies out of pylons and destroys enemy shots that touch one.
func _tick_pylons() -> void:
	for pylon in $Pylons.get_children():
		var at: Vector2 = pylon.position
		for e in Field.enemies:
			var gap: Vector2 = e.position - at
			var need: float = pylon_radius + e.radius
			if gap.length() < need:
				e.position = at + (gap.normalized() if gap.length() > 0.1 else Vector2.UP) * need
		for shot in Field.bullets:
			if not shot.dead and shot.position.distance_to(at) < pylon_radius + 6.0:
				shot.dead = true
				Field.effects.burst(shot.position, Palette.GOLD, 4, 140.0)


## Pylon Field: returns how far along the segment from [param from] to [param to] the blade first touches a pylon, in pixels, or [constant INF] if it doesn't. Used by [method Thrower.build_path], so the aim line stops there too.
func blocked_at(from: Vector2, to: Vector2) -> float:
	if Run.map != "pylons":
		return INF
	var length := from.distance_to(to)
	if length < 0.001:
		return INF
	var dir := (to - from) / length
	var best := INF
	for pylon in $Pylons.get_children():
		var reach: float = pylon_radius + Arena.PLAYER_R
		var rel: Vector2 = from - pylon.position
		# Solves |rel + dir * t| = reach for the first t in front of the blade.
		var b := rel.dot(dir)
		var c := rel.length_squared() - reach * reach
		if c < 0.0:
			continue  # Already touching it: let the blade leave.
		var disc := b * b - c
		if disc < 0.0:
			continue
		var t := -b - sqrt(disc)
		if t >= 0.0 and t <= length:
			best = minf(best, t)
	return best


## Rift Gates: if [param at] is inside a gate, returns the centre of the other gate, otherwise [code]null[/code].
func portal_exit(at: Vector2):
	if Run.map != "portals":
		return null
	var gates: Array = $Portals.get_children()
	for i in gates.size():
		if at.distance_to(gates[i].position) < portal_radius + Arena.PLAYER_R:
			return gates[(i + 1) % gates.size()].position
	return null


## Gold Rush: returns [code]true[/code] if [param at] is inside the gold ring.
func in_gold_zone(at: Vector2) -> bool:
	return Run.map == "goldzone" and at.distance_to($GoldZone.position) < zone_radius


## Draws the lightning warnings, which grow brighter as the strike gets closer.
func _draw() -> void:
	for warning in warnings:
		var left: float = clampf(warning["time"] / storm_warning, 0.0, 1.0)
		var color := Color(0.4, 0.8, 1.0, 0.25 + 0.5 * (1.0 - left))
		draw_circle(warning["at"], storm_radius, Color(color, 0.12 + 0.2 * (1.0 - left)))
		draw_arc(warning["at"], storm_radius, 0.0, TAU, 40, color, 3.0, true)
		draw_arc(warning["at"], storm_radius * left, 0.0, TAU, 40, color, 2.0, true)
