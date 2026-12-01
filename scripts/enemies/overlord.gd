# Final boss: three stances, each beaten like an earlier fight. Every hit changes
# the stance. SHIELD: get behind it. CHARGE: parry a dash. SUMMON: kill his guard.
extends Boss

const SHIELD := 0
const CHARGE := 1
const SUMMON := 2

@export var minion_scene: PackedScene
@export var minion_count := 4
## He changes stance by himself if you take longer than this.
@export var phase_time := 14.0
@export var stagger_time := 2.3
@export var open_time := 3.5

var phase := SHIELD
var phase_left := 14.0
var volley := 1.0
var minions := Squad.new()
var exposed := false
var dash: DashAttack
var shield: FrontShield


func setup(game) -> void:
	super(game)
	dash = get_node("DashAttack")
	shield = get_node("FrontShield")


func on_spawn(game) -> void:
	phase_left = phase_time
	shield.face(direction_to_player(game))
	shield.draw_arc_visual(self)


func think(game, dt: float, _speed_up: float) -> void:
	if dash.state == "stagger":
		dash.hide_line(self)
		if open_left <= 0.0:
			dash.start("rest", dash.rest_time)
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
	dash.hide_line(self)
	chase(game, dt, speed)
	shield.turn_toward(direction_to_player(game), shield.turn_speed * dt)
	_volley(game, dt, 1.6, 14, 210.0)


func _think_charge(game, dt: float) -> void:
	if dash.step(self, game, dt, speed):
		game.ring_shot(position, 10, dash.aim_dir.angle(), 230.0)
		dash.chain(3, 0.4)


func _think_summon(game, dt: float) -> void:
	dash.hide_line(self)
	chase(game, dt, speed * 0.5)
	_volley(game, dt, 2.6, 8, 190.0)
	if exposed:
		if open_left <= 0.0:
			_summon(game)
	elif not minions.any_alive():
		exposed = true
		open_left = open_time
		game.effects.text(position + Vector2(0, -90), "GUARD BROKEN", game.GOLD, 32)


# The ring of bullets he fires while holding his shield or hiding behind his guard.
func _volley(game, dt: float, wait: float, count: int, bullet_speed_used: float) -> void:
	volley -= dt
	if volley <= 0.0:
		volley = wait
		spray(game, count, bullet_speed_used)


func _next_phase(game) -> void:
	phase = (phase + 1) % 3
	phase_left = phase_time
	open_left = 0.0
	exposed = false
	dash.chained = 0
	volley = 1.0
	dash.start("move", 0.8)
	var names := ["SHIELD: GET BEHIND", "CHARGE: PARRY HIM", "SUMMON: KILL HIS GUARD"]
	game.effects.text(position + Vector2(0, -110), names[phase], Color.WHITE, 30)
	if phase == SHIELD:
		shield.face(direction_to_player(game))
	elif phase == SUMMON:
		_summon(game)


func _summon(game) -> void:
	exposed = false
	open_left = 0.0
	minions.forget()
	for i in minion_count:
		var offset := Vector2.from_angle(TAU * i / minion_count) * 130.0
		minions.spawn(game, minion_scene, game.inside(position + offset))


func is_open() -> bool:
	match phase:
		SHIELD:
			return true
		CHARGE:
			return dash.state == "stagger"
		_:
			return exposed


func _show_state() -> void:
	shield.draw_arc_visual(self)
	get_node("Shield").visible = phase == SHIELD and guard <= 0.0
	show_rings(is_vulnerable())


func blocks_attack(toward_attacker: Vector2) -> bool:
	return phase == SHIELD and guard <= 0.0 and shield.blocks(toward_attacker)


func blade_contact(game) -> String:
	if phase != CHARGE or not dash.try_parry(self, game, stagger_time, 90.0, 110.0):
		return ""
	_show_state()
	return "counter"


func is_harmless() -> bool:
	return dash.state == "stagger" or guard > 0.0


func on_damaged(game) -> void:
	guard = guard_time
	_next_phase(game)
	_show_state()
