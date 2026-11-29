extends Node2D

const GameAudio = preload("res://audio.gd")
const Data = preload("res://data.gd")
const Save = preload("res://save.gd")
const UI = preload("res://ui.gd")

const SCREEN := Vector2(720, 1280)
const ARENA := Rect2(24, 130, 672, 1120)

# --- Tuning: change these first when adjusting the feel ---
const PLAYER_R := 18.0
const BLADE_R := 14.0
const MIN_DRAG := 24.0
const MAX_DRAG := 240.0
const MIN_RANGE := 160.0
const BASE_MAX_RANGE := 700.0
const BASE_BLADE_SPEED := 2400.0
const THROW_COOLDOWN := 0.12
const IFRAME_KILL := 0.50
const IFRAME_MISS := 0.12
# Recharge after a throw that hits nothing; it grows with each miss in a row.
const MISS_RECHARGE := 1.1
const MISS_STACK := 0.35
const MAX_MISS_STACK := 3
const SLOWMO := 0.30
const FOCUS_DRAIN := 0.60
const FOCUS_REGEN := 0.25
const FOCUS_PER_KILL := 0.14
const BASE_COMBO_TIME := 2.4
const BASE_SHOCK_R := 55.0
const BOMB_R := 135.0
const BOMB_FUSE := 0.9

const CYAN := Color(0.2, 0.9, 1.0)
const PINK := Color(1.0, 0.2, 0.55)
const ORANGE := Color(1.0, 0.55, 0.15)
const VIOLET := Color(0.65, 0.35, 1.0)
const GOLD := Color(1.0, 0.85, 0.3)

var audio: Node
var save
var buttons: Array = []
var state := "title"
var state_time := 0.0
var clock := 0.0

var player := SCREEN / 2
var iframes := 0.0
var cooldown := 0.0
var shields := 0
var vamp_kills := 0
var nova_kills := 0
var hp := 1
var max_hp := 1
var regen_timer := 0.0
var cooldown_max := 0.1
var miss_streak := 0
var boost := 0.0
var phase_left := 0
var run_gold := 0.0
var banked := true
var new_best := false
var newborn: Array = []
var trails: Array = []
var orbit_ready: Array = []
var banner_tip := ""
var focus := 1.0

var aiming := false
var aim_start := Vector2.ZERO
var aim_now := Vector2.ZERO
var queued := Vector2.ZERO

var flying := false
var path: Array = []
var path_index := 0
var blade := Vector2.ZERO
var blade_dir := Vector2.UP
var throw_id := 0
var throw_kills := 0
var attack_id := 0

var enemies: Array = []
var spawns: Array = []
var bullets: Array = []
var bombs: Array = []
var particles: Array = []
var slashes: Array = []
var rings: Array = []
var texts: Array = []

var wave := 0
var wave_delay := 0.0
var score := 0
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
var banner_time := 0.0


func _ready() -> void:
	print("BladeBound build 3 | Godot ", Engine.get_version_info().string, " | ", OS.get_name())
	randomize()
	save = Save.new()
	save.read()
	audio = GameAudio.new()
	add_child(audio)
	audio.sfx_on = save.sfx
	audio.set_music(save.music)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "play":
		_set_state("pause")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and save != null:
		_bank_run()


func _set_state(next: String) -> void:
	state = next
	state_time = 0.0
	buttons.clear()
	aiming = false
	queued = Vector2.ZERO


func _start_run() -> void:
	_set_state("play")
	player = Vector2(360, 900)
	iframes = 1.0
	cooldown = 0.0
	shields = 0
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
	for list in [enemies, spawns, bullets, bombs, particles, slashes, rings, texts, newborn, trails]:
		list.clear()
	perks.clear()
	orbit_ready = [0.0, 0.0, 0.0]
	wave = 0
	wave_delay = 0.3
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
	audio.set_intensity(0.0)


# Gold and records are saved exactly once per run.
func _bank_run() -> void:
	if banked:
		return
	banked = true
	run_gold = floorf(run_gold)
	save.gold += int(run_gold)
	new_best = score > save.best
	save.best = maxi(save.best, score)
	save.best_wave = maxi(save.best_wave, wave)
	save.write()


# ---------------------------------------------------------------- stats

func perk(id: String) -> int:
	return perks.get(id, 0)


func meta(id: String) -> int:
	return save.level_of(id)


func multiplier() -> int:
	return 1 + mini(combo, 40) / 5


func combo_time() -> float:
	return BASE_COMBO_TIME + 0.15 * perk("flow")


func xp_needed() -> int:
	return 8 + level * 4


func _blade_is(id: String) -> bool:
	return save.equipped == id


func _blade_color() -> Color:
	return Data.BLADES[save.equipped]["color"]


func _blade_width() -> float:
	return BLADE_R + 1.6 * perk("edge")


func _shock_radius() -> float:
	return BASE_SHOCK_R + 6.0 * perk("shock")


func _blade_speed() -> float:
	var value := BASE_BLADE_SPEED * (1.0 + 0.02 * meta("speed")) + 90.0 * perk("swift")
	return value * (1.3 if boost > 0.0 else 1.0)


func _bounces() -> int:
	var count := (perk("bounce") + 2) / 3
	return count + (1 if _blade_is("phantom") else 0)


# Slow motion: lower is slower.
func _slow_scale() -> float:
	return SLOWMO * (1.0 - 0.05 * meta("slow"))


func _focus_duration_bonus() -> float:
	return (1.0 + 0.05 * meta("focus")) * (1.0 + 0.08 * perk("focus"))


func _miss_time() -> float:
	var base := MISS_RECHARGE + MISS_STACK * mini(miss_streak - 1, MAX_MISS_STACK)
	return base * (1.0 - 0.035 * perk("recover")) * (1.0 - 0.02 * meta("recover"))


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position)
		else:
			_release(event.position)
	elif event is InputEventMouseMotion and aiming:
		aim_now = event.position


func _press(at: Vector2) -> void:
	for b in buttons:
		if b.rect.has_point(at):
			# A short delay on level-up stops accidental picks.
			if state != "perk" or state_time > 0.45:
				_action(b.action)
			return
	if state != "play":
		return
	if flying and _blade_is("aether"):
		_land(blade)
		_text(player + Vector2(0, -40), "RECALL", CYAN, 22)
		return
	aiming = true
	aim_start = at
	aim_now = at


func _action(action: String) -> void:
	var parts := action.split(":")
	var arg := parts[1] if parts.size() > 1 else ""
	match parts[0]:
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
			_take_perk(arg)
		"blade":
			audio.play("level" if save.choose_blade(arg) else "block")
		"buy":
			audio.play("level" if save.buy_upgrade(arg) else "block", 1.4)
		"sfx":
			save.sfx = not save.sfx
			audio.sfx_on = save.sfx
			save.write()
		"music":
			save.music = not save.music
			audio.set_music(save.music)
			save.write()


func _release(at: Vector2) -> void:
	if state != "play" or not aiming:
		return
	aim_now = at
	aiming = false
	var drag := aim_start - aim_now
	if drag.length() < MIN_DRAG:
		return
	if not flying and cooldown <= 0.0:
		_throw(drag)
	elif flying or cooldown <= 0.25:
		queued = drag
	else:
		_text(player + Vector2(0, -45), "RECHARGING", Color(1, 1, 1, 0.8), 22)


func _max_range() -> float:
	var value := (BASE_MAX_RANGE + 18.0 * perk("swift") + 14.0 * perk("bounce")) * (1.0 + 0.02 * meta("reach"))
	return value * (1.15 if boost > 0.0 else 1.0)


func _range_for(drag: Vector2) -> float:
	var power := clampf((drag.length() - MIN_DRAG) / (MAX_DRAG - MIN_DRAG), 0.0, 1.0)
	return lerpf(MIN_RANGE, _max_range(), power)


# The aim preview and the real throw share this, so the preview never lies.
func _build_path(from: Vector2, dir: Vector2, dist: float, bounces: int) -> Array:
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
		if bounces <= 0:
			break
		bounces -= 1
		if tx <= ty:
			d.x = -d.x
		if ty <= tx:
			d.y = -d.y
	return points


func _throw(drag: Vector2) -> void:
	path = _build_path(player, drag, _range_for(drag), _bounces())
	if path.size() < 2:
		return
	flying = true
	path_index = 1
	blade = player
	blade_dir = drag.normalized()
	attack_id += 1
	throw_id = attack_id
	throw_kills = 0
	phase_left = 2 if _blade_is("phantom") else 0
	audio.play("throw", randf_range(0.92, 1.1))


# ---------------------------------------------------------------- simulation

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
			focus = maxf(0.0, focus - real * FOCUS_DRAIN / _focus_duration_bonus())
		elif not aiming:
			focus = minf(1.0, focus + real * FOCUS_REGEN * (1.0 + 0.05 * meta("recharge")))
		if hitstop > 0.0:
			hitstop -= real
		else:
			_simulate(real * scale_now, real)
		if state == "play" and pending_levels > 0 and not flying and bombs.is_empty():
			_open_perks()
	elif state == "over":
		_update_effects(real * 0.35)
	elif state != "pause" and state != "perk":
		_update_effects(real)

	queue_redraw()


func _simulate(dt: float, real: float) -> void:
	iframes = maxf(0.0, iframes - dt)
	# Recharge runs on game time, so slow motion can't be used to skip it safely.
	cooldown = maxf(0.0, cooldown - dt)
	boost = maxf(0.0, boost - dt)
	if combo > 0:
		combo_timer -= dt
		if combo_timer <= 0.0:
			combo = 0
	if meta("regen") > 0 and hp < max_hp:
		regen_timer += dt
		if regen_timer >= 100.0 - 6.0 * meta("regen"):
			regen_timer = 0.0
			hp += 1
			_text(player + Vector2(0, -50), "+1 HEALTH", PINK, 26)
	if flying:
		# The blade ignores slow motion so every throw stays snappy.
		_update_blade(real)
	if queued != Vector2.ZERO and not flying and cooldown <= 0.0:
		var drag := queued
		queued = Vector2.ZERO
		_throw(drag)
	_update_spawns(dt)
	_update_enemies(dt)
	_update_orbit(dt)
	_update_trails(dt)
	_update_bombs(dt)
	_update_bullets(dt)
	_update_effects(dt)
	_remove_dead()
	_update_waves(dt)


func _update_blade(dt: float) -> void:
	var travel: float = _blade_speed() * dt
	while travel > 0.0 and flying:
		var target: Vector2 = path[path_index]
		var gap := blade.distance_to(target)
		var move := minf(travel, gap)
		var from := blade
		blade = blade.move_toward(target, move)
		travel -= move
		if gap > 0.01:
			blade_dir = (target - from).normalized()
		if _sweep_blade(from, blade):
			return
		if blade.distance_to(target) < 0.01:
			path_index += 1
			if path_index >= path.size():
				_land(blade)


# Cuts everything between two points. Returns true if something stopped the blade.
func _sweep_blade(from: Vector2, to: Vector2) -> bool:
	slashes.append({"a": from, "b": to, "life": 0.22, "max": 0.22, "color": _blade_color(), "width": 9.0})
	if _blade_is("viper"):
		trails.append({"a": from, "b": to, "life": 1.6})
	for guard in enemies:
		if guard.type == "interceptor" and not guard.dead and guard.charge <= 0.0:
			var closest := Geometry2D.get_closest_point_to_segment(guard.pos, from, to)
			if closest.distance_to(guard.pos) < 170.0:
				guard.charge = 3.5
				slashes.append({"a": guard.pos, "b": closest, "life": 0.3, "max": 0.3, "color": Color.WHITE, "width": 6.0})
				_text(closest, "INTERCEPTED", Color.WHITE, 26)
				audio.play("block", 1.3)
				_land(_inside(closest))
				return true
	var hits: Array = []
	for e in enemies:
		if e.dead or e.hit_id == throw_id:
			continue
		var near := Geometry2D.get_closest_point_to_segment(e.pos, from, to)
		if near.distance_to(e.pos) <= e.r + _blade_width():
			hits.append({"e": e, "d": from.distance_to(near)})
	hits.sort_custom(func(a, b): return a.d < b.d)
	for h in hits:
		var target: Dictionary = h.e
		if target.type == "sentry" and _is_shielded(target, -blade_dir):
			if phase_left > 0:
				phase_left -= 1
			else:
				var stop: Vector2 = _inside(target.pos - blade_dir * (target.r + PLAYER_R + 14.0))
				audio.play("block")
				_burst(stop, Color.WHITE, 10, 260.0)
				_text(target.pos + Vector2(0, -50), "BLOCKED", Color.WHITE, 26)
				_land(stop)
				return true
		_damage(target, throw_id)
	for shot in bullets:
		if shot.pos.distance_to(Geometry2D.get_closest_point_to_segment(shot.pos, from, to)) <= _blade_width() + 8.0:
			shot.dead = true
			_burst(shot.pos, PINK, 4, 160.0)
	return false


func _inside(point: Vector2) -> Vector2:
	var box := ARENA.grow(-PLAYER_R)
	return point.clamp(box.position, box.end)


func _is_shielded(e: Dictionary, toward_attacker: Vector2) -> bool:
	return absf(e.facing.angle_to(toward_attacker)) < 1.15


func _land(at: Vector2) -> void:
	flying = false
	var origin := player
	player = at
	slashes.append({"a": origin, "b": at, "life": 0.14, "max": 0.14, "color": Color.WHITE, "width": 3.0})
	_burst(origin, _blade_color(), 8, 150.0)
	_burst(at, _blade_color(), 14, 300.0)
	audio.play("land", randf_range(0.9, 1.15))
	shake = maxf(shake, 4.0)

	var radius := _shock_radius()
	_strike(at, radius, throw_id, true)
	rings.append({"pos": at, "r": radius, "life": 0.25, "max": 0.25, "color": _blade_color()})

	if _blade_is("sunburst"):
		var flare := radius + 150.0
		rings.append({"pos": at, "r": flare, "life": 0.3, "max": 0.3, "color": GOLD})
		for shot in bullets:
			if shot.pos.distance_to(at) < flare:
				shot.dead = true
		for e in enemies:
			if not _is_boss(e) and e.pos.distance_to(at) < flare:
				e.stun = maxf(e.stun, 0.6)
	if perk("frost") > 0:
		for e in enemies:
			if e.pos.distance_to(at) < radius + 110.0:
				e.slow = 0.6 + 0.18 * perk("frost")
	if perk("clone") > 0 and origin.distance_to(at) > 120.0:
		bombs.append({"pos": origin, "t": 0.5, "r": 42.0 + 7.0 * perk("clone"), "friendly": true})

	# A throw that hits nothing costs a long recharge and gives almost no safety.
	if throw_kills > 0 or (enemies.is_empty() and bombs.is_empty()):
		miss_streak = 0
		cooldown = THROW_COOLDOWN
		if throw_kills > 0:
			iframes = maxf(iframes, IFRAME_KILL)
	else:
		miss_streak += 1
		cooldown = _miss_time()
		iframes = maxf(iframes, IFRAME_MISS)
		queued = Vector2.ZERO
	cooldown_max = cooldown

	if throw_kills >= 2:
		var names := ["", "", "DOUBLE", "TRIPLE", "QUAD", "RAMPAGE"]
		var label: String = names[mini(throw_kills, 5)]
		var bonus := 25 * throw_kills * throw_kills
		score += bonus
		_gain_gold(float(throw_kills))
		_text(at + Vector2(0, -70), "%s  +%d" % [label, bonus], GOLD, 40)
		audio.play("level", 1.0 + 0.12 * throw_kills)


# Circular attack: the landing shockwave and explosions. Also erases bullets.
func _strike(at: Vector2, radius: float, id: int, respect_shields: bool) -> void:
	for e in enemies:
		if e.dead or e.hit_id == id:
			continue
		if e.pos.distance_to(at) > radius + e.r:
			continue
		if respect_shields and e.type == "sentry" and _is_shielded(e, (at - e.pos).normalized()):
			continue
		_damage(e, id)
	for shot in bullets:
		if shot.pos.distance_to(at) <= radius:
			shot.dead = true


func _is_boss(e: Dictionary) -> bool:
	return Data.BOSSES.has(e.type)


func _is_armored(e: Dictionary) -> bool:
	if e.type == "ronin":
		return e.mode != "rest"
	if e.type == "hive":
		for other in enemies:
			if other.type == "node" and not other.dead:
				return true
	return false


func _damage(e: Dictionary, id: int) -> void:
	if e.dead:
		return
	e.hit_id = id
	if _is_armored(e):
		_text(e.pos + Vector2(0, -80), "ARMORED", Color.WHITE, 24)
		_burst(e.pos, Color.WHITE, 6, 200.0)
		audio.play("block", 0.8)
		return
	e.hp -= 1
	if e.hp > 0:
		hitstop = 0.07
		shake = maxf(shake, 11.0)
		e.stun = 0.25
		_burst(e.pos, Color.WHITE, 18, 380.0)
		_text(e.pos + Vector2(0, -80), "%d HP" % e.hp, PINK, 30)
		audio.play("block", 0.6)
		if id == throw_id:
			throw_kills += 1  # damaging a tough enemy counts as a hit
		if e.type == "prism":
			_blink_enemy(e)
		return

	e.dead = true
	kills += 1
	if id == throw_id:
		throw_kills += 1
		if _blade_is("executioner"):
			boost = 2.0
			focus = minf(1.0, focus + 0.12)
	combo += 1
	combo_timer = combo_time()
	var gained: int = e.points * multiplier()
	score += gained
	_text(e.pos, "+%d" % gained, Color.WHITE, 24)
	_gain_gold(float(e.gold))
	focus = minf(1.0, focus + FOCUS_PER_KILL)
	hitstop = maxf(hitstop, 0.035)
	shake = maxf(shake, 7.0)
	_burst(e.pos, e.color, 18, 420.0)
	var cut: Vector2 = Vector2.from_angle(randf() * TAU) * (e.r * 2.2)
	slashes.append({"a": e.pos - cut, "b": e.pos + cut, "life": 0.18, "max": 0.18, "color": Color.WHITE, "width": 5.0})
	audio.play("kill", minf(1.9, 0.9 + 0.06 * combo))
	_gain_xp(float(e.xp))

	if perk("aegis") > 0:
		vamp_kills += 1
		if vamp_kills >= 48 - 3 * perk("aegis"):
			vamp_kills = 0
			if shields < 1 + perk("aegis") / 5:
				shields += 1
				_text(player + Vector2(0, -50), "SHIELD READY", GOLD, 26)

	if e.type == "bomber":
		bombs.append({"pos": e.pos, "t": BOMB_FUSE, "r": BOMB_R, "friendly": false})
	elif e.type == "splitter":
		for side in [-1.0, 1.0]:
			var child := _make_enemy("mini", _inside(e.pos + Vector2(side * 34.0, 0.0)))
			child.hit_id = id
			newborn.append(child)
	elif _is_boss(e):
		hitstop = 0.25
		shake = 24.0
		flash = 0.6
		audio.play("boom", 0.7)
		_text(e.pos, "%s DOWN" % Data.BOSSES[e.type]["name"], GOLD, 40)
		for other in enemies:
			if other.type == "node":
				other.dead = true

	if perk("chain") > 0 and randf() < 0.05 * perk("chain"):
		_zap(e.pos)
	if perk("nova") > 0:
		nova_kills += 1
		if nova_kills >= 24 - perk("nova"):
			nova_kills = 0
			attack_id += 1
			var reach := 150.0 + 8.0 * perk("nova")
			rings.append({"pos": player, "r": reach, "life": 0.4, "max": 0.4, "color": VIOLET})
			_strike(player, reach, attack_id, false)


func _zap(from: Vector2) -> void:
	var target = null
	var closest := 260.0
	for e in enemies:
		if not e.dead and not _is_boss(e) and e.pos.distance_to(from) < closest:
			closest = e.pos.distance_to(from)
			target = e
	if target != null:
		slashes.append({"a": from, "b": target.pos, "life": 0.25, "max": 0.25, "color": GOLD, "width": 5.0})
		attack_id += 1
		_damage(target, attack_id)


func _orbit_count() -> int:
	return 0 if perk("orbit") == 0 else 1 + (perk("orbit") - 1) / 4


func _orbit_pos(i: int) -> Vector2:
	return player + Vector2.from_angle(clock * 2.6 + TAU * i / _orbit_count()) * 62.0


# Each orbiting dagger breaks on a kill and needs time to come back.
func _update_orbit(dt: float) -> void:
	for i in _orbit_count():
		orbit_ready[i] = maxf(0.0, orbit_ready[i] - dt)
		if orbit_ready[i] > 0.0:
			continue
		var at := _orbit_pos(i)
		for e in enemies:
			if not e.dead and not _is_boss(e) and e.hp == 1 and e.pos.distance_to(at) < e.r + 10.0:
				attack_id += 1
				_damage(e, attack_id)
				orbit_ready[i] = 7.0 - 0.4 * perk("orbit")
				break


func _update_trails(dt: float) -> void:
	for i in range(trails.size() - 1, -1, -1):
		var trail: Dictionary = trails[i]
		trail.life -= dt
		if trail.life <= 0.0:
			trails.remove_at(i)
			continue
		for e in enemies:
			if e.dead or _is_boss(e) or e.hp > 1 or e.type == "sentry":
				continue
			var near := Geometry2D.get_closest_point_to_segment(e.pos, trail.a, trail.b)
			if near.distance_to(e.pos) < e.r + 8.0:
				attack_id += 1
				_damage(e, attack_id)


func _gain_gold(amount: float) -> void:
	run_gold += amount * (1.0 + 0.05 * meta("gold") + 0.06 * perk("greed"))


func _gain_xp(amount: float) -> void:
	# XP is stored in tenths so that small percentage bonuses count.
	xp_fraction += amount * (1.0 + 0.03 * meta("xp") + 0.05 * perk("scholar"))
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


# ---------------------------------------------------------------- waves and enemies

func _update_waves(dt: float) -> void:
	if not enemies.is_empty() or not spawns.is_empty() or state != "play":
		return
	wave_delay -= dt
	if wave_delay > 0.0:
		return
	if wave > 0:
		_gain_gold(3.0 + wave)
	wave += 1
	wave_delay = 0.7
	audio.set_intensity(clampf((wave - 1) / 10.0, 0.0, 1.0))
	banner = "WAVE %d" % wave
	banner_tip = ""
	banner_time = 1.6

	if wave % 5 == 0:
		var boss: String = Data.BOSS_ORDER[(wave / 5 - 1) % Data.BOSS_ORDER.size()]
		banner = Data.BOSSES[boss]["name"]
		banner_tip = Data.BOSSES[boss]["tip"]
		banner_time = 3.0
		_queue_spawn(boss, 0.3)
		for i in mini(wave / 5, 4):
			_queue_spawn("crawler", 1.2 + i * 0.5)
		return

	var unlocked: Array = []
	var newcomer := ""
	for type in Data.ENEMIES:
		var first: int = Data.ENEMIES[type]["wave"]
		if first <= wave and type != "crawler":
			unlocked.append(type)
		# A type first due on a boss wave is introduced on the next wave.
		if type != "crawler" and (first == wave or (first == wave - 1 and first % 5 == 0)):
			newcomer = type
	if newcomer != "":
		banner_tip = Data.ENEMIES[newcomer]["tip"]
		banner_time = 3.0

	var count := mini(3 + wave * 3 / 4, 18)
	var specials := 0
	for i in count:
		var type := "crawler"
		if i == 0 and newcomer != "":
			type = newcomer
		elif not unlocked.is_empty() and randf() < minf(0.65, 0.2 + wave * 0.025):
			type = unlocked[randi() % unlocked.size()]
		# Cap the types that become unfair in large numbers.
		if type == "sentry" or type == "interceptor" or type == "sniper":
			specials += 1
			if specials > 1 + wave / 12:
				type = "crawler"
		var delay: float = i * 0.15 + (2.8 if i > count / 2 else 0.0)
		_queue_spawn(type, delay)


func _queue_spawn(type: String, delay: float) -> void:
	var box := ARENA.grow(-70.0)
	var pos := box.get_center()
	for attempt in 30:
		pos = Vector2(randf_range(box.position.x, box.end.x), randf_range(box.position.y, box.end.y))
		if type != "sentry" and not Data.BOSSES.has(type):
			match randi() % 4:
				0: pos.x = box.position.x
				1: pos.x = box.end.x
				2: pos.y = box.position.y
				3: pos.y = box.end.y
		if pos.distance_to(player) > 300.0:
			break
	spawns.append({"type": type, "pos": pos, "t": 0.8 + delay})


func _update_spawns(dt: float) -> void:
	for i in range(spawns.size() - 1, -1, -1):
		var s: Dictionary = spawns[i]
		s.t -= dt
		if s.t <= 0.0:
			var e := _make_enemy(s.type, s.pos)
			enemies.append(e)
			if s.type == "hive":
				_add_nodes(e, 3)
			_burst(s.pos, PINK, 8, 180.0)
			spawns.remove_at(i)


func _add_nodes(hive: Dictionary, count: int) -> void:
	for i in count:
		var node := _make_enemy("node", hive.pos)
		node.parent = hive
		node.angle = TAU * i / count
		node.pos = _inside(hive.pos + Vector2.from_angle(node.angle) * 125.0)
		newborn.append(node)


func _make_enemy(type: String, pos: Vector2) -> Dictionary:
	var info: Dictionary = Data.BOSSES[type] if Data.BOSSES.has(type) else Data.ENEMIES[type]
	var e := {"type": type, "pos": pos, "r": info["r"], "hp": info["hp"], "color": info["color"],
		"hit_id": -1, "dead": false, "stun": 0.0, "slow": 0.0, "cd": randf_range(1.4, 2.4),
		"fuse": -1.0, "facing": (player - pos).normalized(), "age": 0.0, "mode": "move",
		"timer": 1.5, "dir": Vector2.DOWN, "charge": 0.0, "parent": null, "angle": 0.0, "phase": 0,
		"points": 0, "xp": 0, "gold": 0}
	if Data.BOSSES.has(type):
		var loop_count := (wave / 5 - 1) / Data.BOSS_ORDER.size()
		e.hp = int(info["hp"]) + 3 * maxi(loop_count, 0)
		e.points = 300 + 20 * wave
		e.xp = 12 + wave
		e.gold = 30 + 4 * wave
	else:
		e.points = info["points"]
		e.xp = info["xp"]
		e.gold = info["gold"]
	return e


func _blink_enemy(e: Dictionary) -> void:
	_burst(e.pos, e.color, 20, 350.0)
	var box := ARENA.grow(-90.0)
	for attempt in 20:
		e.pos = Vector2(randf_range(box.position.x, box.end.x), randf_range(box.position.y, box.end.y))
		if e.pos.distance_to(player) > 330.0:
			break
	e.age = 0.0
	_burst(e.pos, e.color, 20, 350.0)


func _update_enemies(dt: float) -> void:
	var speed_up := 1.0 + minf(0.55, wave * 0.025)
	# Nothing here adds to or removes from "enemies"; newborns join afterwards.
	for e in enemies:
		if e.dead:
			continue
		e.age += dt
		e.charge = maxf(0.0, e.charge - dt)
		var edt := dt
		if e.slow > 0.0:
			e.slow -= dt
			edt = dt * 0.5
		if e.stun > 0.0:
			e.stun -= dt
		else:
			_think(e, edt, speed_up)
		if e.dead:
			continue
		var box := ARENA.grow(-e.r)
		e.pos = e.pos.clamp(box.position, box.end)
		# No safety while the blade flies: only invincibility frames protect you.
		if iframes <= 0.0 and e.age > 0.35 and e.pos.distance_to(player) < e.r + PLAYER_R * 0.7:
			_hurt()
	# Push enemies apart so they never hide inside each other.
	for i in enemies.size():
		for j in range(i + 1, enemies.size()):
			var a: Dictionary = enemies[i]
			var b: Dictionary = enemies[j]
			if a.type == "node" or b.type == "node":
				continue
			var apart: Vector2 = b.pos - a.pos
			var overlap: float = a.r + b.r - apart.length()
			if overlap > 0.0:
				var push := apart.normalized() * overlap * 0.5
				if a.type != "sentry" and not _is_boss(a):
					a.pos -= push
				if b.type != "sentry" and not _is_boss(b):
					b.pos += push


func _think(e: Dictionary, dt: float, speed_up: float) -> void:
	var to_player: Vector2 = player - e.pos
	var dist := to_player.length()
	var dir := to_player.normalized()
	match e.type:
		"crawler":
			e.pos += dir * 90.0 * speed_up * dt
		"mini":
			e.pos += dir * 135.0 * speed_up * dt
		"brute":
			e.pos += dir * 52.0 * speed_up * dt
		"splitter":
			e.pos += dir * 68.0 * speed_up * dt
		"gunner":
			_keep_distance(e, dir, dist, 250.0, 380.0, 75.0 * speed_up * dt)
			e.cd -= dt
			if e.cd <= 0.0:
				e.cd = randf_range(2.2, 3.0)
				_shoot(e.pos, dir, 320.0)
		"sniper":
			_keep_distance(e, dir, dist, 380.0, 560.0, 55.0 * dt)
			e.cd -= dt
			# The aim locks shortly before the shot, so a late blink dodges it.
			if e.cd > 0.35:
				e.dir = dir
			if e.cd <= 0.0:
				e.cd = 3.4
				_shoot(e.pos, e.dir, 980.0)
		"dasher":
			_dash(e, dir, dt, 70.0 * speed_up, 760.0, 0.65, 0.42, 1.0)
		"bomber":
			if e.fuse < 0.0:
				e.pos += dir * 145.0 * speed_up * dt
				if dist < 95.0:
					e.fuse = BOMB_FUSE
			else:
				e.fuse -= dt
				if e.fuse <= 0.0:
					e.dead = true
					bombs.append({"pos": e.pos, "t": 0.0, "r": BOMB_R, "friendly": false})
		"miner":
			e.pos += dir.rotated(PI / 2.0 + sin(e.age) * 0.6) * 100.0 * dt
			e.cd -= dt
			if e.cd <= 0.0:
				e.cd = 2.8
				bullets.append({"pos": e.pos, "vel": Vector2.ZERO, "dead": false, "life": 7.0, "arm": 0.8})
		"interceptor":
			_keep_distance(e, dir, dist, 230.0, 330.0, 65.0 * dt)
			e.pos += dir.orthogonal() * 55.0 * dt
		"sentry":
			e.facing = e.facing.rotated(clampf(e.facing.angle_to(dir), -0.9 * dt, 0.9 * dt))
			e.cd -= dt
			if e.cd <= 0.0:
				e.cd = 2.6
				_shoot(e.pos + e.facing * 34.0, e.facing, 290.0)
		"node":
			if e.parent != null:
				e.angle += 0.9 * dt
				e.pos = e.parent.pos + Vector2.from_angle(e.angle) * 125.0
		"warden":
			e.pos += dir * 38.0 * dt
			e.cd -= dt
			if e.cd <= 0.0:
				e.cd = 2.4
				_ring_shot(e.pos, 12, randf() * TAU, 220.0)
		"ronin":
			var was: String = e.mode
			_dash(e, dir, dt, 60.0, 1100.0, 0.75, 0.55, 1.7)
			# Dashes three times in a row, then rests with its guard down.
			if was == "dash" and e.mode == "rest":
				_ring_shot(e.pos, 8, e.dir.angle(), 240.0)
				e.phase += 1
				if e.phase % 3 != 0:
					e.mode = "wind"
					e.timer = 0.45
		"hive":
			e.pos += dir * 22.0 * dt
			e.cd -= dt
			if e.cd <= 0.0:
				e.cd = 3.2
				if enemies.size() + newborn.size() < 14:
					for side in [-1.0, 1.0]:
						newborn.append(_make_enemy("mini", _inside(e.pos + Vector2(side * 70.0, 40.0))))
			# Exposed for a while after the nodes die, then it grows new ones.
			if _is_armored(e):
				e.timer = 7.0
			else:
				e.timer -= dt
				if e.timer <= 0.0:
					e.timer = 7.0
					_add_nodes(e, 3)
		"prism":
			e.angle += 1.1 * dt
			e.cd -= dt
			if e.cd <= 0.0:
				e.cd = 0.34
				_ring_shot(e.pos, 3, e.angle, 200.0)
			e.timer -= dt
			if e.timer <= 0.0:
				e.timer = 5.0
				e.cd = 1.2
				_blink_enemy(e)


func _keep_distance(e: Dictionary, dir: Vector2, dist: float, near: float, far: float, step: float) -> void:
	if dist > far:
		e.pos += dir * step
	elif dist < near:
		e.pos -= dir * step * 0.7


# Walk, wind up (showing a line), dash in a straight line, rest.
func _dash(e: Dictionary, dir: Vector2, dt: float, walk: float, speed: float,
		wind: float, length: float, rest: float) -> void:
	e.timer -= dt
	match e.mode:
		"move":
			e.pos += dir * walk * dt
			if e.timer <= 0.0:
				e.mode = "wind"
				e.timer = wind
		"wind":
			if e.timer > 0.25:
				e.dir = dir
			if e.timer <= 0.0:
				e.mode = "dash"
				e.timer = length
		"dash":
			e.pos += e.dir * speed * dt
			if e.timer <= 0.0:
				e.mode = "rest"
				e.timer = rest
		"rest":
			if e.timer <= 0.0:
				e.mode = "move"
				e.timer = randf_range(0.8, 1.6)


func _ring_shot(from: Vector2, count: int, offset: float, speed: float) -> void:
	for i in count:
		bullets.append({"pos": from, "vel": Vector2.from_angle(offset + TAU * i / count) * speed,
			"dead": false, "life": 8.0, "arm": 0.0})
	audio.play("shoot", 0.7)


func _shoot(from: Vector2, dir: Vector2, speed: float) -> void:
	bullets.append({"pos": from, "vel": dir * speed, "dead": false, "life": 8.0, "arm": 0.0})
	audio.play("shoot", randf_range(0.9, 1.1))


func _update_bombs(dt: float) -> void:
	var exploding: Array = []
	for i in range(bombs.size() - 1, -1, -1):
		bombs[i].t -= dt
		if bombs[i].t <= 0.0:
			exploding.append(bombs[i])
			bombs.remove_at(i)
	for bomb in exploding:
		audio.play("boom", randf_range(0.9, 1.15))
		shake = maxf(shake, 15.0)
		var color: Color = CYAN if bomb.friendly else ORANGE
		_burst(bomb.pos, color, 36, 560.0)
		rings.append({"pos": bomb.pos, "r": bomb.r, "life": 0.35, "max": 0.35, "color": color})
		attack_id += 1
		_strike(bomb.pos, bomb.r, attack_id, false)
		if not bomb.friendly and iframes <= 0.0 and player.distance_to(bomb.pos) < bomb.r:
			_hurt()


func _update_bullets(dt: float) -> void:
	for shot in bullets:
		if shot.dead:
			continue
		var from: Vector2 = shot.pos
		shot.pos += shot.vel * dt
		shot.arm = maxf(0.0, shot.arm - dt)
		shot.life -= dt
		if shot.life <= 0.0 or not ARENA.has_point(shot.pos):
			shot.dead = true
		elif iframes <= 0.0 and shot.arm <= 0.0:
			var near := Geometry2D.get_closest_point_to_segment(player, from, shot.pos)
			if near.distance_to(player) < PLAYER_R * 0.7 + 5.0:
				shot.dead = true
				_hurt()


func _hurt() -> void:
	if state != "play":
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
			if shot.pos.distance_to(player) < 200.0:
				shot.dead = true
		rings.append({"pos": player, "r": 200.0, "life": 0.4, "max": 0.4, "color": GOLD})
		_text(player + Vector2(0, -50), lost, GOLD, 28)
		audio.play("block", 0.5)
		return
	hp = 0
	_set_state("over")
	flying = false
	shake = 26.0
	flash = 0.8
	_burst(player, CYAN, 60, 520.0)
	audio.play("die")
	audio.set_intensity(0.0)
	_bank_run()


func _remove_dead() -> void:
	for list in [enemies, bullets]:
		for i in range(list.size() - 1, -1, -1):
			if list[i].dead:
				list.remove_at(i)
	enemies.append_array(newborn)
	newborn.clear()


# ---------------------------------------------------------------- effects

func _burst(at: Vector2, color: Color, count: int, speed: float) -> void:
	for i in count:
		if particles.size() >= 400:
			return
		var life := randf_range(0.2, 0.55)
		particles.append({"pos": at, "vel": Vector2.from_angle(randf() * TAU) * randf_range(0.25, 1.0) * speed,
			"life": life, "max": life, "color": color})


func _text(at: Vector2, content: String, color: Color, size: int) -> void:
	at.x = clampf(at.x, 180.0, 540.0)
	texts.append({"pos": at, "text": content, "color": color, "size": size, "life": 0.9})


func _update_effects(dt: float) -> void:
	for list in [particles, slashes, rings, texts]:
		for i in range(list.size() - 1, -1, -1):
			list[i].life -= dt
			if list[i].life <= 0.0:
				list.remove_at(i)
	for p in particles:
		p.pos += p.vel * dt
		p.vel *= maxf(0.0, 1.0 - 4.0 * dt)
	for t in texts:
		t.pos.y -= 55.0 * dt


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	buttons.clear()
	var jitter := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake
	draw_set_transform(jitter)
	_draw_arena()
	if state in ["play", "perk", "pause", "over"]:
		_draw_world()
	draw_set_transform(Vector2.ZERO)

	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(1.0, 0.3, 0.5, flash * 0.4))
	match state:
		"title":
			UI.menu(self)
		"armory":
			UI.armory(self)
		"upgrades":
			UI.upgrades(self)
		"settings":
			UI.settings(self)
		"play":
			UI.hud(self)
		"perk":
			UI.hud(self)
			UI.perk_screen(self)
		"pause":
			UI.hud(self)
			UI.pause_screen(self)
		"over":
			UI.game_over(self)


func _draw_arena() -> void:
	var grid := Color(0.45, 0.25, 0.8, 0.13)
	var x := ARENA.position.x
	while x <= ARENA.end.x:
		draw_line(Vector2(x, ARENA.position.y), Vector2(x, ARENA.end.y), grid, 1.0)
		x += 56.0
	var y := ARENA.position.y
	while y <= ARENA.end.y:
		draw_line(Vector2(ARENA.position.x, y), Vector2(ARENA.end.x, y), grid, 1.0)
		y += 56.0
	var pulse := 0.6 + 0.4 * exp(-fmod(clock, 0.5) * 8.0)
	draw_rect(ARENA, Color(VIOLET, 0.18 * pulse), false, 10.0)
	draw_rect(ARENA, Color(VIOLET, 0.9), false, 2.0)


func _glow(at: Vector2, radius: float, color: Color) -> void:
	draw_circle(at, radius * 1.9, Color(color, 0.08))
	draw_circle(at, radius * 1.35, Color(color, 0.18))


func _shape(at: Vector2, radius: float, sides: int, angle: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in sides:
		points.append(at + Vector2.from_angle(angle + TAU * i / sides) * radius)
	draw_colored_polygon(points, Color(color, 0.35))
	points.append(points[0])
	draw_polyline(points, color, 3.0, true)


func _draw_world() -> void:
	for s in spawns:
		if s.t < 0.75:
			var k: float = 1.0 - s.t / 0.75
			draw_arc(s.pos, 34.0 - 18.0 * k, 0.0, TAU, 24, Color(PINK, 0.25 + 0.6 * k), 2.0)
			draw_line(s.pos - Vector2(8, 8), s.pos + Vector2(8, 8), Color(PINK, k), 2.0)
			draw_line(s.pos - Vector2(8, -8), s.pos + Vector2(8, -8), Color(PINK, k), 2.0)

	for trail in trails:
		draw_line(trail.a, trail.b, Color(0.4, 1.0, 0.35, 0.35 * minf(1.0, trail.life)), 14.0)

	for bomb in bombs:
		var tint: Color = CYAN if bomb.friendly else ORANGE
		draw_circle(bomb.pos, bomb.r, Color(tint, 0.10))
		draw_arc(bomb.pos, bomb.r, 0.0, TAU, 48, Color(tint, 0.7), 2.0)
		_glow(bomb.pos, 12.0, tint)

	for e in enemies:
		_draw_enemy(e)

	for shot in bullets:
		if shot.vel == Vector2.ZERO:
			var lit := 0.35 if shot.arm > 0.0 else 1.0
			_glow(shot.pos, 11.0, ORANGE)
			_shape(shot.pos, 10.0, 4, clock * 2.0, Color(ORANGE, lit))
		else:
			var tail: Vector2 = shot.pos - shot.vel.normalized() * 20.0
			_glow(shot.pos, 7.0, PINK)
			draw_line(tail, shot.pos, PINK, 5.0, true)
			draw_circle(shot.pos, 4.0, Color.WHITE)

	for s in slashes:
		var a: float = s.life / s.max
		draw_line(s.a, s.b, Color(s.color, a * 0.25), s.width * 2.6 * a, true)
		draw_line(s.a, s.b, Color(s.color, a), maxf(1.0, s.width * a), true)

	for ring in rings:
		var left: float = ring.life / ring.max
		draw_arc(ring.pos, ring.r * (1.0 - left * left * 0.6), 0.0, TAU, 48, Color(ring.color, left), 2.0 + 6.0 * left)

	for p in particles:
		var fade: float = p.life / p.max
		draw_line(p.pos, p.pos - p.vel * 0.025, Color(p.color, fade), 1.0 + 3.0 * fade)

	if state != "over":
		if aiming:
			_draw_aim()
		var tone := _blade_color()
		var blink := 0.45 if iframes > 0.0 and fmod(clock, 0.12) < 0.06 else 1.0
		_glow(player, PLAYER_R, tone)
		_shape(player, PLAYER_R, 4, -PI / 2, Color(tone, blink))
		draw_circle(player, 5.0, Color(1, 1, 1, blink))
		for i in shields:
			draw_arc(player, PLAYER_R + 10.0 + i * 7.0, clock * 2.0, clock * 2.0 + TAU * 0.8, 32, GOLD, 3.0)
		for i in _orbit_count():
			if orbit_ready[i] <= 0.0:
				_shape(_orbit_pos(i), 9.0, 3, clock * 9.0, Color.WHITE)
		# Miss recharge: a red ring that fills back up around you.
		if cooldown > THROW_COOLDOWN:
			var done := 1.0 - cooldown / cooldown_max
			draw_arc(player, 34.0, 0.0, TAU, 40, Color(1, 1, 1, 0.15), 6.0)
			draw_arc(player, 34.0, -PI / 2, -PI / 2 + TAU * done, 40, PINK, 6.0, true)
		if flying:
			_glow(blade, 12.0, _blade_color())
			var side := blade_dir.orthogonal() * 7.0
			draw_colored_polygon(PackedVector2Array([blade + blade_dir * 24.0, blade + side,
				blade - blade_dir * 14.0, blade - side]), Color.WHITE)

	for t in texts:
		var alpha := minf(1.0, t.life * 2.5)
		UI.text(self, t.text, t.pos.x, t.pos.y, t.size, Color(t.color, alpha))


func _draw_enemy(e: Dictionary) -> void:
	var tint: Color = Color.WHITE if e.stun > 0.0 else e.color
	var look: float = (player - e.pos).angle()
	if e.slow > 0.0:
		draw_arc(e.pos, e.r + 5.0, 0.0, TAU, 24, Color(0.6, 0.85, 1.0, 0.7), 2.0)
	_glow(e.pos, e.r, tint)
	match e.type:
		"crawler", "mini":
			_shape(e.pos, e.r, 3, look, tint)
		"gunner":
			_shape(e.pos, e.r, 5, look, tint)
			if e.cd < 0.55:
				draw_line(e.pos, e.pos + Vector2.from_angle(look) * 150.0, Color(tint, 0.5), 2.0)
		"sniper":
			_shape(e.pos, e.r, 3, look, tint)
			draw_circle(e.pos, 6.0, tint)
			if e.cd < 1.3:
				draw_line(e.pos, e.pos + e.dir * 1300.0, Color(tint, 0.85 if e.cd <= 0.35 else 0.3), 3.0 if e.cd <= 0.35 else 1.5)
		"dasher":
			_shape(e.pos, e.r, 4, look, tint)
			if e.mode == "wind":
				draw_line(e.pos, e.pos + e.dir * 320.0, Color(tint, 0.55), 6.0)
		"splitter":
			_shape(e.pos, e.r, 6, clock, tint)
			draw_circle(e.pos + Vector2(-8, 0), 5.0, tint)
			draw_circle(e.pos + Vector2(8, 0), 5.0, tint)
		"brute":
			_shape(e.pos, e.r, 4, PI / 4, tint)
			if e.hp > 1:
				_shape(e.pos, e.r * 0.65, 4, PI / 4, Color.WHITE)
		"miner":
			_shape(e.pos, e.r, 7, -clock, tint)
			draw_circle(e.pos, 6.0, ORANGE)
		"interceptor":
			_shape(e.pos, e.r, 8, clock * 3.0, tint)
			if e.charge <= 0.0:
				draw_arc(e.pos, 170.0, 0.0, TAU, 48, Color(tint, 0.28), 2.0)
		"node":
			if e.parent != null:
				draw_line(e.pos, e.parent.pos, Color(tint, 0.45), 3.0)
			_shape(e.pos, e.r, 6, clock * 2.0, tint)
		"bomber":
			_shape(e.pos, e.r, 8, clock * 4.0, tint)
			if e.fuse >= 0.0:
				var hot := 0.35 if fmod(clock, 0.16) < 0.08 else 0.08
				draw_circle(e.pos, BOMB_R, Color(ORANGE, hot * 0.5))
				draw_arc(e.pos, BOMB_R, 0.0, TAU, 48, ORANGE, 2.0)
		"sentry":
			_shape(e.pos, e.r, 4, PI / 4, tint)
			var face: float = e.facing.angle()
			draw_arc(e.pos, e.r + 14.0, face - 1.15, face + 1.15, 24, Color.WHITE, 7.0, true)
			draw_line(e.pos, e.pos + e.facing * (e.r + 8.0), tint, 5.0)
		"warden":
			_shape(e.pos, e.r, 6, clock * 0.8, tint)
			_shape(e.pos, e.r * 0.55, 6, -clock * 1.6, tint)
			if e.cd < 0.6:
				draw_arc(e.pos, e.r + 10.0 + e.cd * 60.0, 0.0, TAU, 48, Color.WHITE, 3.0)
		"ronin":
			_shape(e.pos, e.r, 4, look, tint)
			_shape(e.pos, e.r * 0.5, 3, look, tint)
			if e.mode == "wind":
				draw_line(e.pos, e.pos + e.dir * 600.0, Color(tint, 0.5), 12.0)
			if e.mode == "rest":
				draw_arc(e.pos, e.r + 12.0, 0.0, TAU, 40, GOLD, 5.0)
			else:
				draw_arc(e.pos, e.r + 12.0, 0.0, TAU, 40, Color(1, 1, 1, 0.6), 3.0)
		"hive":
			_shape(e.pos, e.r, 9, clock * 0.4, tint)
			draw_circle(e.pos, 20.0, tint if _is_armored(e) else GOLD)
			if _is_armored(e):
				draw_arc(e.pos, e.r + 12.0, 0.0, TAU, 48, Color(1, 1, 1, 0.6), 4.0)
		"prism":
			_shape(e.pos, e.r, 3, e.angle, tint)
			_shape(e.pos, e.r, 3, -e.angle, Color.WHITE)
	if _is_boss(e):
		for i in e.hp:
			var column: float = i % 12 - (mini(e.hp, 12) - 1) / 2.0
			draw_circle(e.pos + Vector2(column * 16.0, -e.r - 24.0 - (i / 12) * 15.0), 6.0, PINK)


func _draw_aim() -> void:
	var drag := aim_start - aim_now
	draw_arc(aim_start, 26.0, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 2.0)
	draw_line(aim_start, aim_now, Color(1, 1, 1, 0.2), 2.0)
	draw_circle(aim_now, 14.0, Color(1, 1, 1, 0.25))
	if drag.length() < MIN_DRAG or flying:
		return
	var preview := _build_path(player, drag, _range_for(drag), _bounces())
	for i in range(1, preview.size()):
		draw_dashed_line(preview[i - 1], preview[i], Color(CYAN, 0.75), 3.0, 14.0)
	var tip: Vector2 = preview[preview.size() - 1]
	var radius := _shock_radius()
	draw_arc(tip, radius, 0.0, TAU, 40, Color(CYAN, 0.35), 2.0)
	draw_circle(tip, 7.0, CYAN)
