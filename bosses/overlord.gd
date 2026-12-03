## Final boss: the Overlord. He has three stances, each beaten like an earlier fight, and every hit changes the stance.
## [constant SHIELD]: get behind his shield. [constant CHARGE]: parry a dash. [constant SUMMON]: kill his guard.
extends Boss

## Stance in which a front shield blocks attacks. He can be hit from behind.
const SHIELD := 0
## Stance in which he dashes. Parrying a dash staggers him and opens him up.
const CHARGE := 1
## Stance in which he summons guards. Killing them all exposes him.
const SUMMON := 2

## Scene of the guards he summons.
@export var minion_scene: PackedScene
## Number of guards summoned in the [constant SUMMON] stance.
@export var minion_count := 4
## He changes stance by himself if you take longer than this.
@export var phase_time := 14.0
## How long he stays staggered after a parried dash, in seconds.
@export var stagger_time := 2.3
## How long he stays open after his guard is killed, in seconds.
@export var open_time := 3.5

## Current stance: [constant SHIELD], [constant CHARGE] or [constant SUMMON].
var phase := SHIELD
## Seconds left before he changes stance on his own.
var phase_left := 14.0
## Seconds until his next ring of bullets.
var volley := 1.0
## The guards he has summoned.
var minions := Squad.new()
## [code]true[/code] while his guard is dead and he is open in the [constant SUMMON] stance.
var exposed := false
## The [DashAttack] component used for the charge. Found in [method setup].
var dash: DashAttack
## The [FrontShield] component that blocks hits from the front. Found in [method setup].
var shield: FrontShield


## Finds the [DashAttack] and [FrontShield] child nodes.
func setup() -> void:
	super()
	dash = get_node("DashAttack")
	shield = get_node("FrontShield")


## Starts the stance timer and turns the shield toward the player.
func on_spawn() -> void:
	phase_left = phase_time
	shield.face(direction_to_player())
	shield.draw_arc_visual(self)


## While staggered he waits for the opening to end and then rests. Otherwise the stance timer runs, he changes stance when it ends (unless already exposed), and the current stance's behaviour runs.
func think(dt: float, _speed_up: float) -> void:
	if dash.state == "stagger":
		dash.hide_line(self)
		if open_left <= 0.0:
			dash.start("rest", dash.rest_time)
	else:
		phase_left -= dt
		if phase_left <= 0.0 and not exposed:
			_next_phase()
		match phase:
			SHIELD:
				_think_shield(dt)
			CHARGE:
				_think_charge(dt)
			SUMMON:
				_think_summon(dt)
	_show_state()


## [constant SHIELD] behaviour: chases the player, turns the shield toward them and fires a ring of 14 bullets every 1.6 seconds.
func _think_shield(dt: float) -> void:
	dash.hide_line(self)
	chase(dt, speed)
	shield.turn_toward(direction_to_player(), shield.turn_speed * dt)
	_volley(dt, 1.6, 14, 210.0)


## [constant CHARGE] behaviour: runs the dash. At the end of each dash he fires a ring of 10 bullets and chains up to 3 dashes with a 0.4 second windup.
func _think_charge(dt: float) -> void:
	if dash.step(self, dt, speed):
		Field.ring_shot(position, 10, dash.aim_dir.angle(), 230.0)
		dash.chain(3, 0.4)


## [constant SUMMON] behaviour: moves slowly and fires a ring of 8 bullets every 2.6 seconds. Becomes exposed once all guards are dead, and summons a new set when the opening ends.
func _think_summon(dt: float) -> void:
	dash.hide_line(self)
	chase(dt, speed * 0.5)
	_volley(dt, 2.6, 8, 190.0)
	if exposed:
		if open_left <= 0.0:
			_summon()
	elif not minions.any_alive():
		exposed = true
		open_left = open_time
		Field.effects.text(position + Vector2(0, -90), "GUARD BROKEN", Palette.GOLD, 32)


## The ring of bullets he fires while holding his shield or hiding behind his guard. Counts [member volley] down by [param dt] and fires [param count] bullets at [param bullet_speed_used] every [param wait] seconds.
func _volley(dt: float, wait: float, count: int, bullet_speed_used: float) -> void:
	volley -= dt
	if volley <= 0.0:
		volley = wait
		spray(count, bullet_speed_used)


## Moves to the next stance, resets its timers, shows the stance name and sets up the shield or the guards.
func _next_phase() -> void:
	phase = (phase + 1) % 3
	phase_left = phase_time
	open_left = 0.0
	exposed = false
	dash.chained = 0
	volley = 1.0
	dash.start("move", 0.8)
	var names := ["SHIELD: GET BEHIND", "CHARGE: PARRY HIM", "SUMMON: KILL HIS GUARD"]
	Field.effects.text(position + Vector2(0, -110), names[phase], Color.WHITE, 30)
	if phase == SHIELD:
		shield.face(direction_to_player())
	elif phase == SUMMON:
		_summon()


## Spawns [member minion_count] guards in a ring around him and closes the opening.
func _summon() -> void:
	exposed = false
	open_left = 0.0
	minions.forget()
	for i in minion_count:
		var offset := Vector2.from_angle(TAU * i / minion_count) * 130.0
		minions.spawn(minion_scene, Arena.inside(position + offset))


## Returns [code]true[/code] when he can be hurt: always in [constant SHIELD], while staggered in [constant CHARGE], and while [member exposed] in [constant SUMMON].
func is_open() -> bool:
	match phase:
		SHIELD:
			return true
		CHARGE:
			return dash.state == "stagger"
		_:
			return exposed


## Redraws the shield arc and updates the shield and ring visuals.
func _show_state() -> void:
	shield.draw_arc_visual(self)
	get_node("Shield").visible = phase == SHIELD and guard <= 0.0
	show_rings(is_vulnerable())


## Returns [code]true[/code] if the shield stops an attack coming from [param toward_attacker]. Only the [constant SHIELD] stance blocks, and not during the guard time.
func blocks_attack(toward_attacker: Vector2) -> bool:
	return phase == SHIELD and guard <= 0.0 and shield.blocks(toward_attacker)


## Handles the player's blade touching him. In the [constant CHARGE] stance a hit during a dash is a parry and returns [code]"counter"[/code]. Otherwise returns an empty string.
func blade_contact() -> String:
	if phase != CHARGE or not dash.try_parry(self, stagger_time, 90.0, 110.0):
		return ""
	_show_state()
	return "counter"


## Returns [code]true[/code] while touching him is safe: staggered or guarding.
func is_harmless() -> bool:
	return dash.state == "stagger" or guard > 0.0


## Starts the guard time and changes stance after every hit.
func on_damaged() -> void:
	guard = guard_time
	_next_phase()
	_show_state()
