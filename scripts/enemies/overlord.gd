# Final boss: three stances, each beaten like an earlier fight. Every hit changes
# the stance. SHIELD: get behind it. CHARGE: parry a dash. SUMMON: kill his guard.
extends Dasher

const SHIELD := 0
const CHARGE := 1
const SUMMON := 2

@export var minion_scene: PackedScene
@export var minion_count := 4
## He changes stance by himself if you take longer than this.
@export var phase_time := 14.0
@export var shield_half_angle := 1.6
@export var turn_speed := 1.3
@export var stagger_time := 2.3
@export var open_time := 3.5
@export var guard_time := 1.5

var phase := SHIELD
var phase_left := 14.0
var volley := 1.0
var facing := Vector2.DOWN
var minions: Array = []
var exposed := false
var dashes := 0


func on_spawn(game) -> void:
	phase_left = phase_time
	facing = (game.player.position - position).normalized()
	_draw_shield()


func think(game, dt: float, _speed_up: float) -> void:
	if mode == "stagger":
		show_line(aim_dir, line_length, 0.0)
		if open_left <= 0.0:
			mode = "rest"
			timer = rest_time
	else:
		phase_left -= dt
		if phase_left <= 0.0 and not exposed:
			_next_phase(game)
		match phase:
			SHIELD:
				_think_shield(game, dt)
			CHARGE:
				_think_charge(game, dt)
			SUMMON:
				_think_summon(game, dt)
	_show_state()


func _think_shield(game, dt: float) -> void:
	show_line(aim_dir, line_length, 0.0)
	chase(game, dt, speed)
	var wanted: Vector2 = (game.player.position - position).normalized()
	facing = facing.rotated(clampf(facing.angle_to(wanted), -turn_speed * dt, turn_speed * dt))
	volley -= dt
	if volley <= 0.0:
		volley = 1.6
		game.ring_shot(position, 14, randf() * TAU, 210.0)


func _think_charge(game, dt: float) -> void:
	var before := mode
	dash_step(game, dt, speed)
	if before == "dash" and mode == "rest":
		game.ring_shot(position, 10, aim_dir.angle(), 230.0)
		dashes += 1
		if dashes % 3 != 0:
			mode = "wind"
			timer = 0.4


func _think_summon(game, dt: float) -> void:
	show_line(aim_dir, line_length, 0.0)
	chase(game, dt, speed * 0.5)
	volley -= dt
	if volley <= 0.0:
		volley = 2.6
		game.ring_shot(position, 8, randf() * TAU, 190.0)
	if exposed:
		if open_left <= 0.0:
			_summon(game)
	elif not _minions_alive():
		exposed = true
		open_left = open_time
		game.effects.text(position + Vector2(0, -90), "GUARD BROKEN", game.GOLD, 32)


func _next_phase(game) -> void:
	phase = (phase + 1) % 3
	phase_left = phase_time
	open_left = 0.0
	exposed = false
	dashes = 0
	volley = 1.0
	mode = "move"
	timer = 0.8
	var names := ["SHIELD: GET BEHIND", "CHARGE: PARRY HIM", "SUMMON: KILL HIS GUARD"]
	game.effects.text(position + Vector2(0, -110), names[phase], Color.WHITE, 30)
	if phase == SHIELD:
		facing = (game.player.position - position).normalized()
	elif phase == SUMMON:
		_summon(game)


func _summon(game) -> void:
	exposed = false
	open_left = 0.0
	minions.clear()
	for i in minion_count:
		var offset := Vector2.from_angle(TAU * i / minion_count) * 130.0
		var minion = game.add_enemy(minion_scene, game.inside(position + offset))
		minion.hit_id = game.throw_id
		minions.append(minion)


func _minions_alive() -> bool:
	for minion in minions:
		if is_instance_valid(minion) and not minion.dead:
			return true
	return false


func _draw_shield() -> void:
	var _points := PackedVector2Array()
	for i in 33:
		var angle := lerpf(-shield_half_angle, shield_half_angle, i / 32.0)
		_points.append(Vector2.from_angle(angle) * (radius + 22.0))
	var shield: Line2D = get_node("Shield")
	shield.points = _points
	shield.rotation = facing.angle()


func _is_open() -> bool:
	if guard > 0.0:
		return false
	match phase:
		SHIELD:
			return true
		CHARGE:
			return mode == "stagger"
		_:
			return exposed


func _show_state() -> void:
	_draw_shield()
	get_node("Shield").visible = phase == SHIELD and guard <= 0.0
	show_rings(_is_open())


func blocks_attack(toward_attacker: Vector2) -> bool:
	return phase == SHIELD and guard <= 0.0 and absf(facing.angle_to(toward_attacker)) < shield_half_angle


func blade_contact(game) -> String:
	if phase != CHARGE or mode != "dash" or guard > 0.0:
		return ""
	mode = "stagger"
	open_left = stagger_time
	game.iframes = maxf(game.iframes, 0.6)
	game.effects.text(position + Vector2(0, -90), "PARRIED! STRIKE NOW", game.GOLD, 32)
	game.effects.ring(position, 110.0, game.GOLD, 0.35)
	game.audio.play("block", 1.6)
	_show_state()
	return "counter"


func is_armored(_game) -> bool:
	return not _is_open()


func is_harmless() -> bool:
	return mode == "stagger" or guard > 0.0


func on_damaged(game) -> void:
	guard = guard_time
	_next_phase(game)
	_show_state()
