extends Node2D


func set_tint(color: Color) -> void:
	$Visual.modulate = color


func refresh(game) -> void:
	var blinking: bool = game.iframes > 0.0 and fmod(game.clock, 0.12) < 0.06
	$Visual.modulate.a = 0.45 if blinking else 1.0

	for i in $Shields.get_child_count():
		var ring: Node2D = $Shields.get_child(i)
		ring.visible = i < game.shields
		ring.rotation = game.clock * 2.0

	for i in $Orbit.get_child_count():
		var dagger: Node2D = $Orbit.get_child(i)
		dagger.visible = i < game.orbit_count() and game.orbit_ready[i] <= 0.0
		if dagger.visible:
			dagger.position = game.orbit_offset(i)
			dagger.rotation = game.clock * 9.0

	# Miss recharge: a red ring that fills back up around you.
	var recharging: bool = game.cooldown > game.throw_cooldown
	$RechargeBack.visible = recharging
	$RechargeFill.visible = recharging
	if recharging:
		var done: float = 1.0 - game.cooldown / game.cooldown_max
		var points := PackedVector2Array()
		for i in 41:
			points.append(Vector2.from_angle(-PI / 2.0 + TAU * done * i / 40.0) * 34.0)
		$RechargeFill.points = points
