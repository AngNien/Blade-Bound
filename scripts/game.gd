# Game rules. Visuals live in the scenes; select a node to edit how it looks.
extends Node2D

const Data = preload("res://scripts/data.gd")
const Save = preload("res://scripts/save.gd")
const BulletScene = preload("res://scenes/projectiles/bullet.tscn")
const MineScene = preload("res://scenes/projectiles/mine.tscn")
const BombScene = preload("res://scenes/projectiles/bomb.tscn")
const TrailScene = preload("res://scenes/projectiles/poison_trail.tscn")

const ARENA := Rect2(24, 130, 672, 1120)
const PLAYER_R := 18.0

const CYAN := Color(0.2, 0.9, 1.0)
const PINK := Color(1.0, 0.2, 0.55)
const ORANGE := Color(1.0, 0.55, 0.15)
const VIOLET := Color(0.65, 0.35, 1.0)
const GOLD := Color(1.0, 0.85, 0.3)

# Editable in the Inspector (select Main). Also editable while the game runs,
# through the Remote scene tree.
@export_group("Feel - throwing")
@export var blade_radius := 14.0
@export var min_drag := 24.0
@export var max_drag := 240.0
@export var min_range := 160.0
@export var base_max_range := 700.0
@export var base_blade_speed := 2400.0
@export var throw_cooldown := 0.12
@export_group("Feel - safety and miss penalty")
@export var iframe_kill := 0.50
@export var iframe_miss := 0.12
@export var miss_recharge := 1.1
@export var miss_stack := 0.35
@export var max_miss_stack := 3
@export_group("Feel - focus and combo")
@export var slowmo := 0.30
@export var focus_drain := 0.60
@export var focus_regen := 0.25
@export var focus_per_kill := 0.14
@export var base_combo_time := 2.4
@export_group("Feel - blasts")
@export var base_shock_radius := 55.0
@export var bomb_radius := 135.0
@export var bomb_fuse := 0.9

# Only used when run from the editor. A run with any of these set is NOT saved.
@export_group("Debug (editor testing)")
@export var skip_menu := false
@export var invincible := false
@export_range(1, 100) var start_wave := 1
## Drag an enemy or boss scene here to fight only that.
@export var sandbox_enemy: PackedScene
@export_range(1, 20) var sandbox_count := 3
@export_enum("saved", "aether", "viper", "phantom", "sunburst", "executioner") var test_blade := "saved"
## Example: add key "orbit" (String) with value 5 (int). Keys are in data.gd.
@export var test_perk_levels: Dictionary = {}

@onready var world = $World
@onready var player = $World/Player
@onready var blade = $World/Blade
@onready var aim_preview = $World/AimPreview
@onready var enemy_layer = $World/Enemies
@onready var bullet_layer = $World/Bullets
@onready var bomb_layer = $World/Bombs
@onready var trail_layer = $World/Trails
@onready var effects = $World/Effects
@onready var waves = $WaveDirector
@onready var audio = $Audio
@onready var ui = $UI

var save
var state := "title"
var state_time := 0.0
var clock := 0.0
var debug_run := false

var iframes := 0.0
var cooldown := 0.0
var cooldown_max := 0.1
var shields := 0
var vamp_kills := 0
var nova_kills := 0
var hp := 1
var max_hp := 1
var regen_timer := 0.0
var miss_streak := 0
var boost := 0.0
var phase_left := 0
var focus := 1.0

var aiming := false
var aim_start := Vector2.ZERO
var aim_now := Vector2.ZERO
var queued := Vector2.ZERO

var flying := false
var path: Array = []
var path_index := 0
var blade_dir := Vector2.UP
var throw_id := 0
var throw_kills := 0
var attack_id := 0

var enemies: Array = []
var newborn: Array = []
var bullets: Array = []
var bombs: Array = []
var trails: Array = []
var orbit_ready: Array = [0.0, 0.0, 0.0]

var wave := 0
var score := 0
var run_gold := 0.0
var banked := true
var new_best := false
var kills := 0
var combo := 0
var combo_timer := 0.0
var xp := 0
var xp_fraction := 0.0
var level := 1
var pending_levels := 0
var perks := {}
var choices: Array = []

var shake := 0.0
var hitstop := 0.0
var flash := 0.0
var banner := ""
var banner_tip := ""
var banner_time := 0.0


func _ready() -> void:
	randomize()
	save = Save.new()
	save.read()
	audio.sfx_on = save.sfx
	audio.set_music(save.music)
	ui.command.connect(_on_command)
	blade.hide()
	aim_preview.hide()
	_set_state("title")
	if OS.is_debug_build() and (skip_menu or sandbox_enemy != null or start_wave > 1):
		_start_run()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "play":
		_set_state("pause")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and save != null:
		_bank_run()


func _set_state(next: String) -> void:
	state = next
	state_time = 0.0
	aiming = false
	queued = Vector2.ZERO
	if next in ["title", "armory", "upgrades", "settings"]:
		_clear_world()
	ui.show_state(self)


# Every menu button ends up here.
func _on_command(action: String, arg: String) -> void:
	match action:
		"play":
			_start_run()
		"go":
			_set_state(arg)
		"pause":
			_set_state("pause")
		"resume":
			_set_state("play")
			iframes = maxf(iframes, 0.6)
		"quit_run":
			_bank_run()
			audio.set_intensity(0.0)
			_set_state("title")
		"perk":
			if state == "perk":
				_take_perk(arg)
		"blade":
			audio.play("level" if save.choose_blade(arg) else "block")
			ui.show_state(self)
		"buy":
			audio.play("level" if save.buy_upgrade(arg) else "block", 1.4)
			ui.show_state(self)
		"sfx":
			save.sfx = not save.sfx
			audio.sfx_on = save.sfx
			save.write()
			ui.show_state(self)
		"music":
			save.music = not save.music
			audio.set_music(save.music)
			save.write()
			ui.show_state(self)


# ---------------------------------------------------------------- run

func _start_run() -> void:
	_clear_world()
	var testing := OS.is_debug_build()
	debug_run = testing and (invincible or start_wave > 1 or sandbox_enemy != null
		or test_blade != "saved" or not test_perk_levels.is_empty())
	perks.clear()
	if testing:
		for id in test_perk_levels:
			perks[str(id)] = clampi(int(test_perk_levels[id]), 0, Data.MAX_PERK)
	player.position = Vector2(360, 900)
	player.set_tint(blade_color())
	iframes = 1.0
	cooldown = 0.0
	shields = 1 if perk("aegis") > 0 else 0
	vamp_kills = 0
	nova_kills = 0
	max_hp = 1 + save.level_of("vitality") / 5
	hp = max_hp
	regen_timer = 0.0
	miss_streak = 0
	boost = 0.0
	run_gold = 0.0
	banked = false
	new_best = false
	focus = 1.0
	flying = false
	blade.hide()
	orbit_ready = [0.0, 0.0, 0.0]
	wave = start_wave - 1 if testing else 0
	score = 0
	kills = 0
	combo = 0
	combo_timer = 0.0
	xp = 0
	xp_fraction = 0.0
	level = 1
	pending_levels = 0
	shake = 0.0
	hitstop = 0.0
	flash = 0.0
	banner_time = 0.0
	waves.reset()
	audio.set_intensity(0.0)
	_set_state("play")


func _clear_world() -> void:
	for list in [enemies, newborn, bullets, bombs, trails]:
		for item in list:
			item.queue_free()
		list.clear()
	effects.clear()
	waves.clear()


# Gold and records are saved exactly once per run.
func _bank_run() -> void:
	if banked:
		return
	banked = true
	run_gold = floorf(run_gold)
	new_best = score > save.best
	if debug_run:
		new_best = false
		return
	save.gold += int(run_gold)
	save.best = maxi(save.best, score)
	save.best_wave = maxi(save.best_wave, wave)
	save.write()


# ---------------------------------------------------------------- stats

func perk(id: String) -> int:
	return perks.get(id, 0)


func upgrade(id: String) -> int:
	return save.level_of(id)


func multiplier() -> int:
	return 1 + mini(combo, 40) / 5


func combo_time() -> float:
	return base_combo_time + 0.15 * perk("flow")


func xp_needed() -> int:
	return 8 + level * 4


func blade_id() -> String:
	if OS.is_debug_build() and test_blade != "saved":
		return test_blade
	return save.equipped


func blade_color() -> Color:
	return Data.BLADES[blade_id()]["color"]


func blade_width() -> float:
	return blade_radius + 1.6 * perk("edge")


func shock_radius() -> float:
	return base_shock_radius + 6.0 * perk("shock")


func blade_speed() -> float:
	var value := base_blade_speed * (1.0 + 0.02 * upgrade("speed")) + 90.0 * perk("swift")
	return value * (1.3 if boost > 0.0 else 1.0)


func bounces() -> int:
	var count := (perk("bounce") + 2) / 3
	return count + (1 if blade_id() == "phantom" else 0)


func orbit_count() -> int:
	return 0 if perk("orbit") == 0 else 1 + (perk("orbit") - 1) / 4


func orbit_offset(i: int) -> Vector2:
	return Vector2.from_angle(clock * 2.6 + TAU * i / maxi(orbit_count(), 1)) * 62.0


func _slow_scale() -> float:
	return slowmo * (1.0 - 0.05 * upgrade("slow"))


func _focus_duration_bonus() -> float:
	return (1.0 + 0.05 * upgrade("focus")) * (1.0 + 0.08 * perk("focus"))


func _miss_time() -> float:
	var time := miss_recharge + miss_stack * mini(miss_streak - 1, max_miss_stack)
	return time * (1.0 - 0.035 * perk("recover")) * (1.0 - 0.02 * upgrade("recover"))


# ---------------------------------------------------------------- input and aiming

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release(event.position)
	elif event is InputEventMouseMotion and aiming:
		aim_now = event.position


func _press(at: Vector2) -> void:
	if state != "play":
		return
	if flying and blade_id() == "aether":
		_land(blade.position)
		effects.text(player.position + Vector2(0, -40), "RECALL", CYAN, 22)
		return
	aiming = true
	aim_start = at
	aim_now = at


func _release(at: Vector2) -> void:
	if state != "play" or not aiming:
		return
	aim_now = at
	aiming = false
	var drag := aim_start - aim_now
	if drag.length() < min_drag:
		return
	if not flying and cooldown <= 0.0:
		_throw(drag)
	elif flying or cooldown <= 0.25:
		queued = drag
	else:
		effects.text(player.position + Vector2(0, -45), "RECHARGING", Color(1, 1, 1, 0.8), 22)


func _max_range() -> float:
	var value := (base_max_range + 18.0 * perk("swift") + 14.0 * perk("bounce")) * (1.0 + 0.02 * upgrade("reach"))
	return value * (1.15 if boost > 0.0 else 1.0)


func _range_for(drag: Vector2) -> float:
	var power := clampf((drag.length() - min_drag) / (max_drag - min_drag), 0.0, 1.0)
	return lerpf(min_range, _max_range(), power)


# The aim preview and the real throw share this, so the preview never lies.
func _build_path(from: Vector2, dir: Vector2, dist: float, wall_bounces: int) -> Array:
	var box := ARENA.grow(-PLAYER_R)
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


func _throw(drag: Vector2) -> void:
	path = _build_path(player.position, drag, _range_for(drag), bounces())
	if path.size() < 2:
		return
	flying = true
	path_index = 1
	blade_dir = drag.normalized()
	blade.position = player.position
	blade.rotation = blade_dir.angle()
	blade.modulate = Color.WHITE.lerp(blade_color(), 0.35)
	blade.show()
	attack_id += 1
	throw_id = attack_id
	throw_kills = 0
	phase_left = 2 if blade_id() == "phantom" else 0
	audio.play("throw", randf_range(0.92, 1.1))


# ---------------------------------------------------------------- main loop

func _process(delta: float) -> void:
	var real := minf(delta, 1.0 / 30.0)
	clock += real
	state_time += real
	shake = maxf(0.0, shake - real * 45.0)
	flash = maxf(0.0, flash - real * 3.0)
	banner_time = maxf(0.0, banner_time - real)

	if state == "play":
		var scale_now := 1.0
		if aiming and focus > 0.0 and not flying:
			scale_now = _slow_scale()
			focus = maxf(0.0, focus - real * focus_drain / _focus_duration_bonus())
		elif not aiming:
			focus = minf(1.0, focus + real * focus_regen * (1.0 + 0.05 * upgrade("recharge")))
		if hitstop > 0.0:
			hitstop -= real
		else:
			_simulate(real * scale_now, real)
		if state == "play" and pending_levels > 0 and not flying and bombs.is_empty():
			_open_perks()

	world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake
	_update_visuals()
	ui.refresh(self)


func _update_visuals() -> void:
	player.visible = state in ["play", "perk", "pause"]
	player.refresh(self)
	if aiming and state == "play":
		var drag := aim_start - aim_now
		var points: Array = []
		if drag.length() >= min_drag and not flying:
			points = _build_path(player.position, drag, _range_for(drag), bounces())
		aim_preview.show_aim(points, shock_radius(), aim_start, aim_now)
	else:
		aim_preview.hide()


func _simulate(dt: float, real: float) -> void:
	iframes = maxf(0.0, iframes - dt)
	# Recharge runs on game time, so slow motion can't be used to skip it safely.
	cooldown = maxf(0.0, cooldown - dt)
	boost = maxf(0.0, boost - dt)
	if combo > 0:
		combo_timer -= dt
		if combo_timer <= 0.0:
			combo = 0
	if upgrade("regen") > 0 and hp < max_hp:
		regen_timer += dt
		if regen_timer >= 100.0 - 6.0 * upgrade("regen"):
			regen_timer = 0.0
			hp += 1
			effects.text(player.position + Vector2(0, -50), "+1 HEALTH", PINK, 26)
	if flying:
		# The blade ignores slow motion so every throw stays snappy.
		_update_blade(real)
	if queued != Vector2.ZERO and not flying and cooldown <= 0.0:
		var drag := queued
		queued = Vector2.ZERO
		_throw(drag)
	waves.update_spawns(self, dt)
	_update_enemies(dt)
	_update_orbit(dt)
	_update_trails(dt)
	_update_bombs(dt)
	_update_bullets(dt)
	_cleanup()
	waves.update_waves(self, dt)


# ---------------------------------------------------------------- blade

func _update_blade(dt: float) -> void:
	var travel: float = blade_speed() * dt
	while travel > 0.0 and flying:
		var target: Vector2 = path[path_index]
		var from: Vector2 = blade.position
		var gap := from.distance_to(target)
		var step := minf(travel, gap)
		var to := from.move_toward(target, step)
		blade.position = to
		travel -= step
		if gap > 0.01:
			blade_dir = (target - from).normalized()
			blade.rotation = blade_dir.angle()
		if _sweep_blade(from, to):
			return
		if to.distance_to(target) < 0.01:
			path_index += 1
			if path_index >= path.size():
				_land(to)


# Cuts everything between two points. Returns true if something stopped the blade.
func _sweep_blade(from: Vector2, to: Vector2) -> bool:
	effects.slash(from, to, blade_color(), 9.0, 0.22)
	if blade_id() == "viper":
		var trail = TrailScene.instantiate()
		trail_layer.add_child(trail)
		trail.setup(from, to)
		trails.append(trail)
	for guard in enemies:
		if not guard.dead:
			var caught = guard.intercept(from, to)
			if caught != null:
				var point: Vector2 = caught
				effects.slash(guard.position, point, Color.WHITE, 6.0, 0.3)
				effects.text(point, "INTERCEPTED", Color.WHITE, 26)
				audio.play("block", 1.3)
				_land(inside(point))
				return true
	var hits: Array = []
	for e in enemies:
		if e.dead or e.hit_id == throw_id:
			continue
		var near := Geometry2D.get_closest_point_to_segment(e.position, from, to)
		if near.distance_to(e.position) <= e.radius + blade_width():
			hits.append({"e": e, "d": from.distance_to(near)})
	hits.sort_custom(func(a, b): return a.d < b.d)
	for hit in hits:
		var target = hit.e
		if target.blocks_attack(-blade_dir):
			if phase_left > 0:
				phase_left -= 1
			else:
				var stop: Vector2 = inside(target.position - blade_dir * (target.radius + PLAYER_R + 14.0))
				audio.play("block")
				effects.burst(stop, Color.WHITE, 10, 260.0)
				effects.text(target.position + Vector2(0, -50), "BLOCKED", Color.WHITE, 26)
				_land(stop)
				return true
		damage(target, throw_id)
	for shot in bullets:
		var closest := Geometry2D.get_closest_point_to_segment(shot.position, from, to)
		if shot.position.distance_to(closest) <= blade_width() + 8.0:
			shot.dead = true
			effects.burst(shot.position, PINK, 4, 160.0)
	return false


func inside(point: Vector2) -> Vector2:
	var box := ARENA.grow(-PLAYER_R)
	return point.clamp(box.position, box.end)


func _land(at: Vector2) -> void:
	flying = false
	blade.hide()
	var origin: Vector2 = player.position
	player.position = at
	effects.slash(origin, at, Color.WHITE, 3.0, 0.14)
	effects.burst(origin, blade_color(), 8, 150.0)
	effects.burst(at, blade_color(), 14, 300.0)
	audio.play("land", randf_range(0.9, 1.15))
	shake = maxf(shake, 4.0)

	var radius := shock_radius()
	_strike(at, radius, throw_id, true)
	effects.ring(at, radius, blade_color(), 0.25)

	if blade_id() == "sunburst":
		var flare := radius + 150.0
		effects.ring(at, flare, GOLD, 0.3)
		for shot in bullets:
			if shot.position.distance_to(at) < flare:
				shot.dead = true
		for e in enemies:
			if not e.is_boss and e.position.distance_to(at) < flare:
				e.stun = maxf(e.stun, 0.6)
	if perk("frost") > 0:
		for e in enemies:
			if e.position.distance_to(at) < radius + 110.0:
				e.slow_time = 0.6 + 0.18 * perk("frost")
	if perk("clone") > 0 and origin.distance_to(at) > 120.0:
		add_bomb(origin, 0.5, 42.0 + 7.0 * perk("clone"), true)

	# A throw that hits nothing costs a long recharge and gives almost no safety.
	if throw_kills > 0 or (enemies.is_empty() and bombs.is_empty()):
		miss_streak = 0
		cooldown = throw_cooldown
		if throw_kills > 0:
			iframes = maxf(iframes, iframe_kill)
	else:
		miss_streak += 1
		cooldown = _miss_time()
		iframes = maxf(iframes, iframe_miss)
		queued = Vector2.ZERO
	cooldown_max = cooldown

	if throw_kills >= 2:
		var names := ["", "", "DOUBLE", "TRIPLE", "QUAD", "RAMPAGE"]
		var title: String = names[mini(throw_kills, 5)]
		var bonus := 25 * throw_kills * throw_kills
		score += bonus
		gain_gold(float(throw_kills))
		effects.text(at + Vector2(0, -70), "%s  +%d" % [title, bonus], GOLD, 40)
		audio.play("level", 1.0 + 0.12 * throw_kills)


# Circular attack: the landing shockwave and explosions. Also erases bullets.
func _strike(at: Vector2, radius: float, id: int, respect_shields: bool) -> void:
	for e in enemies:
		if e.dead or e.hit_id == id:
			continue
		if e.position.distance_to(at) > radius + e.radius:
			continue
		if respect_shields and e.blocks_attack((at - e.position).normalized()):
			continue
		damage(e, id)
	for shot in bullets:
		if shot.position.distance_to(at) <= radius:
			shot.dead = true


# ---------------------------------------------------------------- damage and rewards

func damage(e, id: int) -> void:
	if e.dead:
		return
	e.hit_id = id
	if e.is_armored(self):
		effects.text(e.position + Vector2(0, -80), "ARMORED", Color.WHITE, 24)
		effects.burst(e.position, Color.WHITE, 6, 200.0)
		audio.play("block", 0.8)
		return
	e.hp -= 1
	if e.hp > 0:
		hitstop = 0.07
		shake = maxf(shake, 11.0)
		e.stun = 0.25
		effects.burst(e.position, Color.WHITE, 18, 380.0)
		effects.text(e.position + Vector2(0, -80), "%d HP" % e.hp, PINK, 30)
		audio.play("block", 0.6)
		if id == throw_id:
			throw_kills += 1  # damaging a tough enemy counts as a hit
		e.on_damaged(self)
		return

	e.dead = true
	kills += 1
	if id == throw_id:
		throw_kills += 1
		if blade_id() == "executioner":
			boost = 2.0
			focus = minf(1.0, focus + 0.12)
	combo += 1
	combo_timer = combo_time()
	var gained: int = e.points * multiplier()
	score += gained
	effects.text(e.position, "+%d" % gained, Color.WHITE, 24)
	gain_gold(float(e.gold_value))
	focus = minf(1.0, focus + focus_per_kill)
	hitstop = maxf(hitstop, 0.035)
	shake = maxf(shake, 7.0)
	effects.burst(e.position, e.burst_color, 18, 420.0)
	var cut: Vector2 = Vector2.from_angle(randf() * TAU) * (e.radius * 2.2)
	effects.slash(e.position - cut, e.position + cut, Color.WHITE, 5.0, 0.18)
	audio.play("kill", minf(1.9, 0.9 + 0.06 * combo))
	_gain_xp(float(e.xp_value))

	if perk("aegis") > 0:
		vamp_kills += 1
		if vamp_kills >= 48 - 3 * perk("aegis"):
			vamp_kills = 0
			if shields < 1 + perk("aegis") / 5:
				shields += 1
				effects.text(player.position + Vector2(0, -50), "SHIELD READY", GOLD, 26)

	e.on_death(self, id)
	if e.is_boss:
		hitstop = 0.25
		shake = 24.0
		flash = 0.6
		audio.play("boom", 0.7)
		effects.text(e.position, "%s DOWN" % e.display_name, GOLD, 40)

	if perk("chain") > 0 and randf() < 0.05 * perk("chain"):
		_zap(e.position)
	if perk("nova") > 0:
		nova_kills += 1
		if nova_kills >= 24 - perk("nova"):
			nova_kills = 0
			attack_id += 1
			var reach := 150.0 + 8.0 * perk("nova")
			effects.ring(player.position, reach, VIOLET, 0.4)
			_strike(player.position, reach, attack_id, false)


func _zap(from: Vector2) -> void:
	var target = null
	var closest := 260.0
	for e in enemies:
		if not e.dead and not e.is_boss and e.position.distance_to(from) < closest:
			closest = e.position.distance_to(from)
			target = e
	if target != null:
		effects.slash(from, target.position, GOLD, 5.0, 0.25)
		attack_id += 1
		damage(target, attack_id)


func gain_gold(amount: float) -> void:
	run_gold += amount * (1.0 + 0.05 * upgrade("gold") + 0.06 * perk("greed"))


func _gain_xp(amount: float) -> void:
	xp_fraction += amount * (1.0 + 0.03 * upgrade("xp") + 0.05 * perk("scholar"))
	var whole := int(xp_fraction)
	xp_fraction -= whole
	xp += whole
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		pending_levels += 1


func _open_perks() -> void:
	var pool: Array = []
	for id in Data.PERK_ORDER:
		if perk(id) < Data.MAX_PERK:
			pool.append(id)
	if pool.is_empty():
		pending_levels = 0
		return
	pool.shuffle()
	choices = pool.slice(0, 3)
	_set_state("perk")
	audio.play("level")


func _take_perk(id: String) -> void:
	perks[id] = perk(id) + 1
	if id == "aegis" and perks[id] == 1:
		shields += 1
	pending_levels -= 1
	_set_state("play")
	iframes = maxf(iframes, 1.0)
	focus = 1.0


# ---------------------------------------------------------------- spawning helpers

# Creates an enemy that joins the arena at the end of the current frame.
func add_enemy(scene: PackedScene, at: Vector2):
	var e = scene.instantiate()
	e.position = at
	e.setup(self)
	newborn.append(e)
	e.on_spawn(self)
	return e


func shoot(from: Vector2, velocity: Vector2) -> void:
	_add_shot(BulletScene, from, velocity)


func drop_mine(at: Vector2) -> void:
	_add_shot(MineScene, at, Vector2.ZERO)


func _add_shot(scene: PackedScene, from: Vector2, velocity: Vector2) -> void:
	var shot = scene.instantiate()
	bullet_layer.add_child(shot)
	shot.launch(from, velocity)
	bullets.append(shot)


func ring_shot(from: Vector2, count: int, offset: float, speed: float) -> void:
	for i in count:
		shoot(from, Vector2.from_angle(offset + TAU * i / count) * speed)
	audio.play("shoot", 0.7)


func add_bomb(at: Vector2, time: float, radius: float, friendly: bool) -> void:
	var bomb = BombScene.instantiate()
	bomb_layer.add_child(bomb)
	bomb.setup(at, time, radius, friendly)
	bombs.append(bomb)


# ---------------------------------------------------------------- updates

func _update_enemies(dt: float) -> void:
	var speed_up := 1.0 + minf(0.55, wave * 0.025)
	# Nothing here adds to or removes from "enemies"; newborns join afterwards.
	for e in enemies:
		if e.dead:
			continue
		e.tick(self, dt, speed_up)
		if e.dead:
			continue
		var box := ARENA.grow(-e.radius)
		e.position = e.position.clamp(box.position, box.end)
		# No safety while the blade flies: only invincibility frames protect you.
		if iframes <= 0.0 and e.age > 0.35 and e.position.distance_to(player.position) < e.radius + PLAYER_R * 0.7:
			hurt()
	# Push enemies apart so they never hide inside each other.
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var a = enemies[i]
			var b = enemies[j]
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


# Each orbiting dagger breaks on a kill and needs time to come back.
func _update_orbit(dt: float) -> void:
	for i in orbit_count():
		orbit_ready[i] = maxf(0.0, orbit_ready[i] - dt)
		if orbit_ready[i] > 0.0:
			continue
		var at: Vector2 = player.position + orbit_offset(i)
		for e in enemies:
			if not e.dead and not e.is_boss and e.hp == 1 and e.position.distance_to(at) < e.radius + 10.0:
				attack_id += 1
				damage(e, attack_id)
				orbit_ready[i] = 7.0 - 0.4 * perk("orbit")
				break


func _update_trails(dt: float) -> void:
	for trail in trails:
		trail.tick(dt)
		if trail.life <= 0.0:
			continue
		for e in enemies:
			if e.dead or e.is_boss or e.hp > 1 or not e.poisonable:
				continue
			var near := Geometry2D.get_closest_point_to_segment(e.position, trail.start, trail.finish)
			if near.distance_to(e.position) < e.radius + 8.0:
				attack_id += 1
				damage(e, attack_id)


func _update_bombs(dt: float) -> void:
	var exploding: Array = []
	for i in range(bombs.size() - 1, -1, -1):
		bombs[i].time_left -= dt
		if bombs[i].time_left <= 0.0:
			exploding.append(bombs[i])
			bombs.remove_at(i)
	for bomb in exploding:
		audio.play("boom", randf_range(0.9, 1.15))
		shake = maxf(shake, 15.0)
		var color: Color = CYAN if bomb.friendly else ORANGE
		effects.burst(bomb.position, color, 36, 560.0)
		effects.ring(bomb.position, bomb.radius, color, 0.35)
		attack_id += 1
		_strike(bomb.position, bomb.radius, attack_id, false)
		if not bomb.friendly and iframes <= 0.0 and player.position.distance_to(bomb.position) < bomb.radius:
			hurt()
		bomb.queue_free()


func _update_bullets(dt: float) -> void:
	for shot in bullets:
		if shot.dead:
			continue
		var from: Vector2 = shot.position
		shot.tick(dt)
		if shot.life <= 0.0 or not ARENA.has_point(shot.position):
			shot.dead = true
		elif iframes <= 0.0 and shot.arm <= 0.0:
			var near := Geometry2D.get_closest_point_to_segment(player.position, from, shot.position)
			if near.distance_to(player.position) < PLAYER_R * 0.7 + 5.0:
				shot.dead = true
				hurt()


func hurt() -> void:
	if state != "play" or (invincible and OS.is_debug_build()):
		return
	if shields > 0 or hp > 1:
		var lost := "SHIELD BROKEN"
		if shields > 0:
			shields -= 1
		else:
			hp -= 1
			lost = "-1 HEALTH"
		iframes = 1.3
		hitstop = 0.12
		shake = 18.0
		flash = 0.4
		for shot in bullets:
			if shot.position.distance_to(player.position) < 200.0:
				shot.dead = true
		effects.ring(player.position, 200.0, GOLD, 0.4)
		effects.text(player.position + Vector2(0, -50), lost, GOLD, 28)
		audio.play("block", 0.5)
		return
	hp = 0
	flying = false
	blade.hide()
	shake = 26.0
	flash = 0.8
	effects.burst(player.position, CYAN, 60, 520.0)
	audio.play("die")
	audio.set_intensity(0.0)
	_bank_run()
	_set_state("over")


func _cleanup() -> void:
	for list in [enemies, bullets]:
		for i in range(list.size() - 1, -1, -1):
			if list[i].dead:
				list[i].queue_free()
				list.remove_at(i)
	for i in range(trails.size() - 1, -1, -1):
		if trails[i].life <= 0.0:
			trails[i].queue_free()
			trails.remove_at(i)
	for e in newborn:
		enemy_layer.add_child(e)
		enemies.append(e)
	newborn.clear()
