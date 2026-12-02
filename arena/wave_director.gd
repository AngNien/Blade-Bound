# Decides what spawns. Edit the Roster and Bosses lists in the Inspector.
extends Node

const MarkerScene = preload("uid://i2hvu8f344sa")

## Normal enemies. The first entry is the basic filler enemy.
@export var roster: Array = []
## One boss per boss wave, in this order, then repeating.
@export var bosses: Array = []
@export var first_boss_wave := 5
## After the first boss, one every this many waves.
@export var boss_every := 15
## From this wave, some normal enemies are elites with +1 health.
@export var elite_from_wave := 40
@export var max_per_wave := 18

var markers: Array = []
var delay_left := 0.3
var info: Array = []


func _ready() -> void:
	for scene in roster:
		var sample = scene.instantiate()
		info.append({"scene": scene, "first": sample.first_wave, "tip": sample.intro_tip,
			"limited": sample.limited_per_wave})
		sample.free()
	# Keep the filler first and the rest in the order they unlock.
	var filler: Dictionary = info.pop_front()
	info.sort_custom(func(a, b): return a["first"] < b["first"])
	info.push_front(filler)


func reset() -> void:
	delay_left = 0.3


func clear() -> void:
	for marker in markers:
		marker.queue_free()
	markers.clear()


func update_spawns(dt: float) -> void:
	for i in range(markers.size() - 1, -1, -1):
		var marker = markers[i]
		marker.tick(dt)
		if marker.time_left <= 0.0:
			var e = Field.add_enemy(marker.enemy_scene, marker.position)
			if e.is_boss:
				e.scale_boss(Run.wave, Run.mode.boss_cycle())
			elif marker.elite and e.max_hp == 1:
				e.hp += 1
				e.gold_value *= 2
			Field.effects.burst(marker.position, Palette.PINK, 8, 180.0)
			marker.queue_free()
			markers.remove_at(i)


func update_waves(dt: float) -> void:
	if not Field.enemies.is_empty() or not markers.is_empty() or Run.state != "play":
		return
	delay_left -= dt
	if delay_left > 0.0:
		return
	if Run.wave > 0:
		Run.gain_gold(3.0 + Run.wave)
	Run.wave += 1
	delay_left = 0.7
	var wave: int = Run.wave
	Run.stat_max("best_wave", wave)
	Run.check_achievements()
	Audio.set_intensity(clampf((wave - 1) / 10.0, 0.0, 1.0))
	Run.banner = "WAVE %d" % wave
	Run.banner_tip = ""
	Run.banner_time = 1.6

	if OS.is_debug_build() and TestOptions.sandbox_enemy != null:
		Run.banner = "SANDBOX"
		var tested = TestOptions.sandbox_enemy.instantiate()
		var wait := 0.0
		if tested.is_boss:
			Run.show_boss_warning(tested, 0)
			wait = 3.0
		tested.free()
		for i in TestOptions.sandbox_count:
			queue(TestOptions.sandbox_enemy, wait + i * 0.4)
		return

	if is_boss_wave(wave) and not bosses.is_empty():
		var scene: PackedScene = bosses[_boss_number(wave) % bosses.size()]
		var sample = scene.instantiate()
		var cycle: int = _boss_number(wave) / bosses.size()
		Run.show_boss_warning(sample, cycle)
		sample.free()
		# Nothing appears until the warning is nearly over.
		queue(scene, 3.0)
		for i in mini(_boss_number(wave) + 1, 4):
			queue(roster[0], 4.0 + i * 0.5)
		return

	Audio.set_boss_music(false)

	var unlocked: Array = []
	var newcomer = null
	for k in range(1, info.size()):
		var entry: Dictionary = info[k]
		var first: int = entry["first"]
		if first <= wave:
			unlocked.append(entry)
		# A type first due on a boss wave is introduced on the next wave.
		if (first == wave) or (first == wave - 1 and is_boss_wave(first)):
			newcomer = entry
	if newcomer != null:
		Run.banner_tip = newcomer["tip"]
		Run.banner_time = 3.0

	var count := mini(3 + wave * 3 / 4, max_per_wave)
	var limited := 0
	for i in count:
		var pick: Dictionary = info[0]
		if i == 0 and newcomer != null:
			pick = newcomer
		elif not unlocked.is_empty() and randf() < minf(0.65, 0.2 + wave * 0.025):
			pick = unlocked[randi() % unlocked.size()]
			# Lean toward recently introduced types.
			if unlocked.size() > 4 and randf() < 0.35:
				pick = unlocked[unlocked.size() - 1 - randi() % 3]
		if pick["limited"]:
			limited += 1
			if limited > 1 + wave / 12:
				pick = info[0]
		var delay: float = i * 0.15 + (2.8 if i > count / 2 else 0.0)
		queue(pick["scene"], delay)


func is_boss_wave(wave: int) -> bool:
	return wave >= first_boss_wave and (wave - first_boss_wave) % boss_every == 0


# 0 for the first boss, 1 for the second, and so on.
func _boss_number(wave: int) -> int:
	return maxi((wave - first_boss_wave) / boss_every, 0)


# Times the endless boss list has been completed by this wave.
func boss_cycle(wave: int) -> int:
	return _boss_number(wave) / maxi(bosses.size(), 1)


# Roster entries (without the basic filler) that are available by "tier".
func unlocked_types(tier: int) -> Array:
	var result: Array = []
	for k in range(1, info.size()):
		if int(info[k]["first"]) <= tier:
			result.append(info[k])
	return result


# Shows a spawn marker. A negative elite chance uses the endless rule.
# Pass "rng" to get the same position again (daily challenge).
func queue(scene: PackedScene, delay: float, elite_chance := -1.0,
		rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var elite_roll := rng.randf()
	var sample = scene.instantiate()
	var on_edge: bool = sample.spawns_on_edge
	sample.free()
	var box: Rect2 = Arena.RECT.grow(-70.0)
	var pos := box.get_center()
	for attempt in 30:
		pos = Vector2(rng.randf_range(box.position.x, box.end.x), rng.randf_range(box.position.y, box.end.y))
		if on_edge:
			match rng.randi() % 4:
				0: pos.x = box.position.x
				1: pos.x = box.end.x
				2: pos.y = box.position.y
				3: pos.y = box.end.y
		if pos.distance_to(Field.player.position) > 300.0:
			break
	var marker = MarkerScene.instantiate()
	Field.spawns.add_child(marker)
	marker.setup(scene, pos, 0.8 + delay)
	var wave: int = Run.wave
	if elite_chance < 0.0:
		elite_chance = 0.0
		if wave >= elite_from_wave:
			elite_chance = minf(0.25, 0.05 + 0.004 * (wave - elite_from_wave))
	marker.elite = elite_roll < elite_chance
	markers.append(marker)
