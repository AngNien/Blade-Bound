## The player character's visuals: tint, hit blink, shield rings, orbiting daggers and the throw recharge ring. State comes from [code]Run[/code] and [code]Stats[/code].
extends Node2D


## Colors the player's body with [param color].
func set_tint(color: Color) -> void:
	$Visual.modulate = color


## Updates every visual from the current run state. Call once per frame.
func refresh() -> void:
	var blinking: bool = Run.iframes > 0.0 and fmod(Run.clock, 0.12) < 0.06
	$Visual.modulate = Stats.trail_color()
	$Visual.modulate.a = 0.45 if blinking else 1.0

	for i in $Shields.get_child_count():
		var ring: Node2D = $Shields.get_child(i)
		ring.visible = i < Run.shields
		ring.rotation = Run.clock * 2.0

	for i in $Orbit.get_child_count():
		var dagger: Node2D = $Orbit.get_child(i)
		dagger.visible = i < Stats.orbit_count() and Run.orbit_ready[i] <= 0.0
		if dagger.visible:
			dagger.position = Stats.orbit_offset(i)
			dagger.rotation = Run.clock * 9.0

	# Miss recharge: a red ring that fills back up around you.
	var recharging: bool = Run.cooldown > Tuning.throw_cooldown
	$RechargeBack.visible = recharging
	$RechargeFill.visible = recharging
	if recharging:
		var done: float = 1.0 - Run.cooldown / Run.cooldown_max
		var points := PackedVector2Array()
		for i in 41:
			points.append(Vector2.from_angle(-PI / 2.0 + TAU * done * i / 40.0) * 34.0)
		$RechargeFill.points = points
