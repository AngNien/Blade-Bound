# Game rules. Visuals live in the scenes; select a node to edit how it looks.
extends Node2D
const Save = preload("uid://dbg5bdnsmxvnm")
const BulletScene = preload("uid://dv2c27w70oftb")
const MineScene = preload("uid://dkv0qady4j14s")
const BombScene = preload("uid://wvmjv4lytqkp")
const TrailScene = preload("uid://72cimrkdx725")
const EndlessMode = preload("uid://bmqb4pjex6aoq")
const StoryMode = preload("uid://ttfch0t2fqwy")
const DailyMode = preload("uid://oo7fagafqdks")
const TimedMode = preload("uid://br2u1sp28cryh")

const ARENA := Rect2(24, 130, 672, 1120)
const PLAYER_R := 18.0

const CYAN := Color(0.2, 0.9, 1.0)
const PINK := Color(1.0, 0.2, 0.55)
const ORANGE := Color(1.0, 0.55, 0.15)
const VIOLET := Color(0.65, 0.35, 1.0)
const GOLD := Color(1.0, 0.85, 0.3)

@export_group("Throwing")
@export var blade_radius := 14.0
@export var min_drag := 24.0
@export var max_drag := 240.0
# A drag shorter than this always aims exactly where it points. Rotation
# sensitivity applies to how much you turn once you have dragged this far.
@export var aim_lock_drag := 60.0
@export var min_range := 160.0
@export var base_max_range := 700.0
@export var base_blade_speed := 2400.0
@export var throw_cooldown := 0.12
@export_group("Safety and miss penalty")
@export var iframe_kill := 0.50
@export var iframe_miss := 0.12
@export var miss_recharge := 1.1
@export var miss_stack := 0.35
@export var max_miss_stack := 3
## While a boss is alive, blinking is how you dodge: the first throws that hit
## nothing cost only this.
@export var boss_dodge_recharge := 0.3
## How many throws in a row can hit nothing before they count as misses.
@export var boss_free_dodges := 3
@export_group("Focus and combo")
@export var slowmo := 0.30
@export var focus_drain := 0.60
@export var focus_regen := 0.25
@export var focus_per_kill := 0.14
@export var base_combo_time := 2.4
@export_group("Blasts")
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
@export_enum("saved", "aether", "viper", "phantom", "sunburst", "executioner", "storm", "frost", "gravity", "twin", "reaper", "detonator") var test_blade := "saved"
## Example: add key "orbit" (String) with value 5 (int). Keys are in data.gd.
@export var test_perk_levels: Dictionary = {}
## Opens every story level. Runs are not saved while this is on.
@export var unlock_story := false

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
@onready var online = $Online

var save
var state := "title"
var state_time := 0.0
var clock := 0.0
var debug_run := false

# The rules of the current run. See scripts/modes.
var mode = EndlessMode.new()
# Which mode the info screen is showing: "daily" or "timed".
var brief_id := "daily"
# Where BACK leads from the account and friend screens.
var account_back := "title"
var friends_back := "account"
# "more" or "pause": settings can be opened in the middle of a run.
var settings_back := "more"
# Story map selection and the dialogue being shown.
var map_chapter := 0
var map_level := "1-1"
var dialog_title := ""
var dialog_lines: Array = []
var dialog_index := 0
var dialog_next := ""
var run_misses := 0
var run_multis := 0
var run_best_combo := 0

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
# Throws in a row that hit nothing during a boss fight.
var boss_dodges := 0
var boost := 0.0
var phase_left := 0
var focus := 1.0

var aiming := false
var aim_start := Vector2.ZERO
var aim_now := Vector2.ZERO
var aim_locked := false
var aim_anchor := 0.0  # drag angle when the lock distance was reached
var aim_last := 0.0
var aim_turned := 0.0  # how far the finger has turned since then
var queued := Vector2.ZERO

var flying := false
var path: Array = []
var path_index := 0
var blade_dir := Vector2.UP
var throw_id := 0
var throw_kills := 0
var attack_id := 0
var deep_cut_attack := -1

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
var run_xp := 0.0
var ranks_gained := 0
var rank_gold := 0
var rerolls := 0
var revives := 0
var landings := 0
var meteor_timer := 0.0
var barrier_timer := 0.0

var shake := 0.0
var hitstop := 0.0
var flash := 0.0
var banner := ""
var banner_tip := ""
var banner_time := 0.0
var boss_warning := {}
var boss_warning_time := 0.0
var boss_warning_duration := 3.6
var play_time := 0.0


func _ready() -> void:
	randomize()
	save = Save.new()
	save.read()
	# Pays any achievements your existing save already earned.
	save.collect_achievements()
	_apply_audio_settings()
	audio.set_music(save.music)
	ui.command.connect(_on_command)
	online.score_failed.connect(_on_score_failed)
	if save.recovery == "restored":
		ui.notify("SAVE RESTORED", "Your save was damaged. A backup was loaded.")
	elif save.recovery == "lost":
		ui.notify("SAVE DAMAGED", "It could not be read, so a new one was started.")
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
	if next in ["title", "armory", "upgrades", "settings", "talents", "achievements",
			"modes", "story", "brief", "dialog", "account", "leaderboard", "friends",
			"more", "credits", "perks"]:
		# Settings opened from the pause menu must keep the run alive.
		if not (next == "settings" and settings_back == "pause"):
			_clear_world()
	ui.show_state(self)


func _on_score_failed() -> void:
	ui.notify("Score not sent", "The server couldn't be reached or refused it")


# Every menu button ends up here.
func _on_command(action: String, arg: String) -> void:
	match action:
		"play":
			_retry()
		"start":
			_start_mode(arg)
		"brief":
			brief_id = arg
			_set_state("brief")
		"story":
			_open_story_map()
		"map_chapter":
			map_chapter = clampi(map_chapter + int(arg), 0, Story.CHAPTERS.size() - 1)
			map_level = Story.CHAPTERS[map_chapter]["levels"][0]["id"]
			ui.show_state(self)
		"map_level":
			map_level = arg
			ui.show_state(self)
		"story_start":
			if story_unlocked(arg):
				_start_story(arg)
		"dialog_next":
			if state == "dialog":
				dialog_index += 1
				if dialog_index >= dialog_lines.size():
					_end_dialog()
				else:
					ui.show_state(self)
		"dialog_skip":
			if state == "dialog":
				_end_dialog()
		"go":
			if arg == "story":
				_open_story_map()
			else:
				_remember_back(arg)
				_set_state(arg)
		"pause":
			_set_state("pause")
		"resume":
			_set_state("play")
			iframes = maxf(iframes, 0.6)
		"quit_run":
			_bank_run()
			audio.set_intensity(0.0)
			audio.set_boss_music(false)
			var back: String = mode.menu_state()
			if back == "story":
				_open_story_map()
			else:
				_set_state(back)
		"perk":
			if state == "perk":
				_take_perk(arg)
		"blade":
			audio.play("level" if save.choose_blade(arg) else "block")
			_check_achievements()
			ui.show_state(self)
		"talent":
			audio.play("level" if save.buy_talent(arg) else "block", 1.2)
			_check_achievements()
			ui.show_state(self)
		"reroll":
			if state == "perk" and rerolls > 0:
				rerolls -= 1
				_roll_choices()
				_set_state("perk")
		"buy":
			audio.play("level" if save.buy_upgrade(arg) else "block", 1.4)
			ui.show_state(self)
		"toggle":
			save.set(arg, not save.get(arg))
			if arg == "music":
				audio.set_music(save.music)
			elif arg == "sfx":
				audio.sfx_on = save.sfx
			save.write()
			ui.show_state(self)
		"slider":
			# "arg" looks like "music_volume:0.8".
			var parts := arg.split(":")
			save.set(parts[0], float(parts[1]))
			audio.set_volumes(save.sfx_volume, save.music_volume)
			save.write()
			ui.show_state(self)
		"preview_sound":
			audio.play("level")
		"reset_settings":
			for key in Save.SETTING_DEFAULTS:
				save.set(key, Save.SETTING_DEFAULTS[key])
			_apply_audio_settings()
			save.write()
			ui.show_state(self)


# Account and friends open from several places. Going back to one of them from
# the other must not replace where it first came from.
func _remember_back(next: String) -> void:
	if next == "account" and state in ["title", "leaderboard"]:
		account_back = state
	elif next == "friends" and state in ["account", "leaderboard"]:
		friends_back = state
	elif next == "settings" and state in ["more", "pause"]:
		settings_back = state


# ---------------------------------------------------------------- settings

func _apply_audio_settings() -> void:
	audio.sfx_on = save.sfx
	audio.set_volumes(save.sfx_volume, save.music_volume)
	# Restarts the music only when it was switched on or off.
	if audio.music_on != save.music:
		audio.set_music(save.music)


# ---------------------------------------------------------------- modes and story

func _start_mode(id: String) -> void:
	match id:
		"daily":
			mode = DailyMode.new()
		"timed":
			mode = TimedMode.new()
		_:
			mode = EndlessMode.new()
	_start_run()


# The end screen's main button: retry, or the next story level after a win.
func _retry() -> void:
	if mode.id == "story":
		var target: String = mode.level["id"]
		if mode.won:
			var following: String = mode.next_level_id()
			if following != "":
				_start_story(following)
				return
		mode = StoryMode.new(target)
		_start_run()
	else:
		_start_mode(mode.id)


func story_unlocked(id: String) -> bool:
	if unlock_story and OS.is_debug_build():
		return true
	var index: int = Story.index_of(id)
	if index <= 0:
		return index == 0
	var before: String = Story.all_levels()[index - 1]["level"]["id"]
	return save.story_mask(before) > 0


# Opens the map on the last level played, or the furthest one unlocked.
func _open_story_map() -> void:
	var target := "1-1"
	if mode.id == "story":
		target = mode.level["id"]
		if mode.won and mode.next_level_id() != "":
			target = mode.next_level_id()
	else:
		for entry in Story.all_levels():
			var id: String = entry["level"]["id"]
			if save.story_mask(id) > 0 or story_unlocked(id):
				target = id
				if save.story_mask(id) == 0:
					break
	map_level = target
	map_chapter = Story.all_levels()[Story.index_of(target)]["chapter"]
	_set_state("story")


func _start_story(id: String) -> void:
	mode = StoryMode.new(id)
	var lines: Array = mode.level.get("intro", [])
	if lines.is_empty():
		_start_run()
	else:
		_show_dialog("%s   %s" % [id, mode.level["name"]], lines, "run")


func _show_dialog(title: String, lines: Array, next: String) -> void:
	dialog_title = title
	dialog_lines = lines
	dialog_index = 0
	dialog_next = next
	_set_state("dialog")


func _end_dialog() -> void:
	if dialog_next == "run":
		_start_run()
	else:
		_set_state("over")


# ---------------------------------------------------------------- run

# Ends a run that was won, or lost without dying (time ran out).
func finish_run(victory: bool) -> void:
	if mode.finished:
		return
	mode.finished = true
	flying = false
	blade.hide()
	audio.set_intensity(0.0)
	audio.set_boss_music(false)
	if not victory:
		audio.play("die")
	var first: bool = mode.id == "story" and mode.first_clear
	_bank_run()
	var outro: Array = mode.level.get("outro", []) if mode.id == "story" and victory else []
	if first and not outro.is_empty():
		_show_dialog("%s   %s" % [mode.level["id"], mode.level["name"]], outro, "over")
	else:
		_set_state("over")


# Removes everything that could still hurt the player (story level won).
func clear_threats() -> void:
	for e in enemies + newborn:
		if not e.dead:
			effects.burst(e.position, e.burst_color, 10, 300.0)
		e.dead = true
	for e in newborn:
		e.queue_free()
	newborn.clear()
	for shot in bullets:
		shot.dead = true
	for bomb in bombs:
		bomb.queue_free()
	bombs.clear()


func _start_run() -> void:
	_clear_world()
	var testing := OS.is_debug_build()
	debug_run = testing and (invincible or start_wave > 1 or sandbox_enemy != null
		or test_blade != "saved" or not test_perk_levels.is_empty()
		or (unlock_story and mode.id == "story"))
	perks.clear()
	if testing:
		for id in test_perk_levels:
			perks[str(id)] = clampi(int(test_perk_levels[id]), 0, Data.MAX_PERK)
	player.position = Vector2(360, 900)
	player.set_tint(blade_color())
	iframes = 1.0
	cooldown = 0.0
	shields = (1 if perk("aegis") > 0 else 0) + talent("ward")
	run_xp = 0.0
	ranks_gained = 0
	rank_gold = 0
	rerolls = talent("reroll")
	revives = talent("revive")
	landings = 0
	meteor_timer = 5.0
	barrier_timer = 20.0
	vamp_kills = 0
	nova_kills = 0
	max_hp = 1 + upgrade("vitality") / 5
	hp = max_hp
	regen_timer = 0.0
	miss_streak = 0
	boss_dodges = 0
	boost = 0.0
	run_gold = 0.0
	banked = false
	new_best = false
	focus = 1.0
	flying = false
	blade.hide()
	orbit_ready = [0.0, 0.0, 0.0]
	wave = start_wave - 1 if testing and mode.id == "endless" else 0
	score = 0
	kills = 0
	combo = 0
	combo_timer = 0.0
	xp = 0
	xp_fraction = 0.0
	level = 1
	pending_levels = talent("headstart")
	run_misses = 0
	run_multis = 0
	run_best_combo = 0
	banner = ""
	banner_tip = ""
	shake = 0.0
	hitstop = 0.0
	flash = 0.0
	banner_time = 0.0
	boss_warning_time = 0.0
	play_time = 0.0
	audio.set_boss_music(false)
	waves.reset()
	audio.set_intensity(0.0)
	mode.setup(self)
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
	new_best = false
	if debug_run:
		return
	save.gold += int(run_gold)
	mode.bank(self)
	# Test runs returned earlier, so they are never sent.
	online.submit(mode.online_entry(self))
	# XP is permanent: it raises your rank.
	var old_rank: int = save.rank()
	save.lifetime_xp += int(run_xp)
	ranks_gained = save.rank() - old_rank
	for i in ranks_gained:
		rank_gold += 40 + 10 * (old_rank + i)
	save.gold += rank_gold
	save.stat_add("runs", 1)
	save.stat_add("gold_earned", int(run_gold))
	_check_achievements()
	save.write()


func _check_achievements() -> void:
	if debug_run:
		return
	for entry in save.collect_achievements():
		ui.notify("ACHIEVEMENT: %s" % entry["name"], "+%d gold" % entry["gold"])
		audio.play("level", 1.5)


func _stat_max(id: String, value: int) -> void:
	if not debug_run:
		save.stat_max(id, value)


# ---------------------------------------------------------------- stats

func perk(id: String) -> int:
	return perks.get(id, 0)


func upgrade(id: String) -> int:
	return 0 if mode.fair else save.level_of(id)


func talent(id: String) -> int:
	return 0 if mode.fair else save.talent(id)


func multiplier() -> int:
	return 1 + mini(combo, 40) / 5


func combo_time() -> float:
	return base_combo_time + 0.15 * perk("flow") + 0.2 * talent("chain")


func xp_needed() -> int:
	return 8 + level * 4


func blade_id() -> String:
	var forced: String = mode.forced_blade()
	if forced != "":
		return forced
	if OS.is_debug_build() and test_blade != "saved":
		return test_blade
	return save.equipped


func blade_color() -> Color:
	return Data.BLADES[blade_id()]["color"]


func blade_width() -> float:
	return blade_radius + 1.6 * perk("edge") + (16.0 if blade_id() == "reaper" else 0.0)


func shock_radius() -> float:
	return base_shock_radius + 6.0 * perk("shock")


func blade_speed() -> float:
	var value := base_blade_speed * (1.0 + 0.02 * upgrade("speed")) + 90.0 * perk("swift")
	if blade_id() == "reaper":
		value *= 0.85
	return value * (1.3 if boost > 0.0 else 1.0) * _momentum()


func _momentum() -> float:
	return 1.0 + 0.0015 * perk("momentum") * mini(combo, 15)


func bounces() -> int:
	var count := (perk("bounce") + 2) / 3
	if mode.has_mod("bouncy"):
		count += 2
	return count + (1 if blade_id() == "phantom" else 0)


func orbit_count() -> int:
	return 0 if perk("orbit") == 0 else 1 + (perk("orbit") - 1) / 4


func orbit_offset(i: int) -> Vector2:
	return Vector2.from_angle(clock * 2.6 + TAU * i / maxi(orbit_count(), 1)) * 62.0


func _slow_scale() -> float:
	return slowmo * (1.0 - 0.05 * upgrade("slow"))


func _focus_duration_bonus() -> float:
	return (1.0 + 0.05 * upgrade("focus")) * (1.0 + 0.08 * perk("focus"))


func _boss_alive() -> bool:
	for e in enemies + newborn:
		if e.is_boss and not e.dead:
			return true
	return false


func _miss_time() -> float:
	var time := miss_recharge + miss_stack * mini(miss_streak - 1, max_miss_stack)
	if mode.has_mod("heavy"):
		time *= 1.8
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
		_track_aim()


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
	aim_locked = false


func _release(at: Vector2) -> void:
	if state != "play" or not aiming:
		return
	aim_now = at
	_track_aim()
	aiming = false
	var drag := _aim_drag()
	if drag.length() < min_drag:
		return
	if not flying and cooldown <= 0.0:
		_throw(drag)
	elif flying or cooldown <= 0.25:
		queued = drag
	else:
		effects.text(player.position + Vector2(0, -45), "RECHARGING", Color(1, 1, 1, 0.8), 22)


# Counts how far the finger turns around the point where the drag started.
func _track_aim() -> void:
	var drag := aim_start - aim_now
	if drag.length() < min_drag:
		# Back at the start: the next drag aims exactly again.
		aim_locked = false
		return
	var angle := drag.angle()
	if aim_locked:
		# Added up step by step, so full turns never make the aim jump.
		aim_turned += angle_difference(aim_last, angle)
		aim_last = angle
	elif drag.length() >= aim_lock_drag:
		aim_locked = true
		aim_anchor = angle
		aim_last = angle
		aim_turned = 0.0


# The drag with rotation sensitivity applied. Its length never changes.
func _aim_drag() -> Vector2:
	var drag := aim_start - aim_now
	if not aim_locked:
		return drag
	return Vector2.from_angle(aim_anchor + aim_turned * save.aim_rotation) * drag.length()


func _max_range() -> float:
	var value := (base_max_range + 18.0 * perk("swift") + 14.0 * perk("bounce")) * (1.0 + 0.02 * upgrade("reach"))
	if blade_id() == "reaper":
		value *= 0.75
	if mode.has_mod("short"):
		value *= 0.75
	return value * (1.15 if boost > 0.0 else 1.0) * _momentum()


func _range_for(drag: Vector2) -> float:
	# Higher sensitivity: a shorter drag reaches full range.
	var full_drag: float = max_drag / save.aim_sensitivity
	var power := clampf((drag.length() - min_drag) / (full_drag - min_drag), 0.0, 1.0)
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
	if blade_id() == "twin":
		for angle in [-0.32, 0.32]:
			_side_cut(drag.rotated(angle), _range_for(drag) * 0.7)


# Twin Fangs: an instant straight cut. Front shields stop it from killing.
func _side_cut(dir: Vector2, reach: float) -> void:
	var line := _build_path(player.position, dir, reach, 0)
	if line.size() < 2:
		return
	var from: Vector2 = line[0]
	var to: Vector2 = line[1]
	effects.slash(from, to, blade_color(), 6.0, 0.25)
	for e in enemies:
		if e.dead or e.hit_id == throw_id or e.blocks_attack(-dir.normalized()):
			continue
		var near := Geometry2D.get_closest_point_to_segment(e.position, from, to)
		if near.distance_to(e.position) <= e.radius + blade_width() * 0.7:
			damage(e, throw_id)


# ---------------------------------------------------------------- main loop

func _process(delta: float) -> void:
	var real := minf(delta, 1.0 / 30.0)
	clock += real
	state_time += real
	shake = maxf(0.0, shake - real * 45.0)
	flash = maxf(0.0, flash - real * 3.0)
	banner_time = maxf(0.0, banner_time - real)

	if state == "play":
		# These only advance during play, so pausing or leveling up freezes them.
		play_time += real
		boss_warning_time = maxf(0.0, boss_warning_time - real)
		var scale_now := 1.0
		if aiming and focus > 0.0 and not flying:
			scale_now = _slow_scale()
			var drain: float = focus_drain * (2.0 if mode.has_mod("drain") else 1.0)
			focus = maxf(0.0, focus - real * drain / _focus_duration_bonus())
		elif not aiming:
			focus = minf(1.0, focus + real * focus_regen * (1.0 + 0.05 * upgrade("recharge")))
		if hitstop > 0.0:
			hitstop -= real
		else:
			_simulate(real * scale_now, real)
		if state == "play" and pending_levels > 0 and not flying and bombs.is_empty() and not mode.finished:
			_open_perks()

	world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake * save.shake_amount
	_update_visuals()
	ui.refresh(self)


func _update_visuals() -> void:
	player.visible = state in ["play", "perk", "pause"]
	player.refresh(self)
	if aiming and state == "play":
		var drag := _aim_drag()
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
	_update_timed_perks(dt)
	if flying:
		# The blade ignores slow motion so every throw stays snappy.
		_update_blade(real)
	if queued != Vector2.ZERO and not flying and cooldown <= 0.0:
		var drag := queued
		queued = Vector2.ZERO
		_throw(drag)
	waves.update_spawns(self, dt)
	_update_enemies(dt)
	_update_deep_cuts(dt)
	_update_orbit(dt)
	_update_trails(dt)
	_update_bombs(dt)
	_update_bullets(dt)
	_cleanup()
	# Any step above or inside the mode can end the run.
	if state == "play":
		mode.update(self, dt, real)
	if state == "play" and not mode.finished:
		mode.update_waves(self, dt)


func _update_timed_perks(dt: float) -> void:
	if perk("meteor") > 0:
		meteor_timer -= dt
		if meteor_timer <= 0.0 and not enemies.is_empty():
			meteor_timer = 12.0 - 0.8 * perk("meteor")
			var victim = enemies[randi() % enemies.size()]
			var at: Vector2 = victim.position
			effects.slash(at + Vector2(90, -260), at, GOLD, 8.0, 0.3)
			effects.ring(at, 70.0, GOLD, 0.3)
			attack_id += 1
			_strike(at, 70.0, attack_id, false)
	if perk("barrier") > 0 and shields < 1:
		barrier_timer -= dt
		if barrier_timer <= 0.0:
			barrier_timer = 50.0 - 3.0 * perk("barrier")
			shields = 1
			effects.text(player.position + Vector2(0, -50), "BARRIER", GOLD, 24)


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
	if blade_id() == "viper" or perk("venom") > 0:
		var trail = TrailScene.instantiate()
		trail_layer.add_child(trail)
		trail.setup(from, to)
		if blade_id() != "viper":
			trail.life = 0.4 + 0.15 * perk("venom")
		elif perk("venom") > 0:
			trail.life += 0.15 * perk("venom")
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
			if phase_left > 0 and not target.only_blade():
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
	if origin.distance_to(at) > 450.0:
		radius *= 1.0 + 0.08 * perk("longshot")
	if blade_id() == "gravity":
		for e in enemies:
			if not e.dead and e.pushable and e.position.distance_to(at) < 230.0:
				e.position = e.position.move_toward(at, 100.0)
		effects.ring(at, 230.0, blade_color(), 0.35)
	_strike(at, radius, throw_id, true)
	effects.ring(at, radius, blade_color(), 0.25)
	landings += 1
	if blade_id() == "detonator" and landings % 3 == 0:
		effects.ring(at, 180.0, ORANGE, 0.4)
		effects.burst(at, ORANGE, 40, 600.0)
		audio.play("boom")
		shake = maxf(shake, 14.0)
		_strike(at, 180.0, throw_id, false)
	if blade_id() == "frost":
		effects.ring(at, radius + 130.0, blade_color(), 0.3)
		for e in enemies:
			if e.position.distance_to(at) < radius + 130.0:
				if e.only_blade():
					e.slow_time = maxf(e.slow_time, 1.0)
				else:
					e.stun = maxf(e.stun, 1.1)
	if perk("ward") > 0:
		for shot in bullets:
			if shot.position.distance_to(at) < radius + 18.0 * perk("ward"):
				shot.dead = true
	if randf() < 0.05 * perk("echo"):
		add_bomb(at, 0.35, radius, true)

	if blade_id() == "sunburst":
		var flare := radius + 150.0
		effects.ring(at, flare, GOLD, 0.3)
		for shot in bullets:
			if shot.position.distance_to(at) < flare:
				shot.dead = true
		for e in enemies:
			if not e.only_blade() and e.position.distance_to(at) < flare:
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
		boss_dodges = 0
		cooldown = throw_cooldown
		if throw_kills > 0:
			iframes = maxf(iframes, iframe_kill + 0.025 * perk("ghost"))
		_stat_max("best_multi", throw_kills)
	elif _boss_alive() and boss_dodges < boss_free_dodges:
		# A free dodge: short recharge, not counted as a miss. After these,
		# the normal miss rules below apply until you hit something.
		boss_dodges += 1
		miss_streak = 0
		cooldown = boss_dodge_recharge * (1.8 if mode.has_mod("heavy") else 1.0)
		iframes = maxf(iframes, iframe_miss)
	else:
		miss_streak += 1
		run_misses += 1
		cooldown = _miss_time()
		iframes = maxf(iframes, iframe_miss)
		queued = Vector2.ZERO
	cooldown_max = cooldown

	if throw_kills >= 2:
		run_multis += 1
		mode.on_multi_kill(self, throw_kills)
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
		if (respect_shields or e.only_blade()) and e.blocks_attack((at - e.position).normalized()):
			continue
		damage(e, id)
	for shot in bullets:
		if shot.position.distance_to(at) <= radius:
			shot.dead = true


# ---------------------------------------------------------------- damage and rewards

func damage(e, id: int) -> void:
	if e.dead:
		return
	if e.only_blade() and id != throw_id:
		return
	e.hit_id = id
	if e.only_blade():
		var outcome: String = e.blade_contact(self)
		if outcome == "counter":
			throw_kills += 1  # counts as a hit
			hitstop = 0.1
			shake = maxf(shake, 9.0)
		if outcome != "":
			return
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
		_open_deep_cut(e, id)
		return

	e.dead = true
	kills += 1
	if id == throw_id:
		throw_kills += 1
		if blade_id() == "executioner":
			boost = 2.0
			focus = minf(1.0, focus + 0.12)
	combo += 1
	run_best_combo = maxi(run_best_combo, combo)
	combo_timer = combo_time()
	var gained: int = e.points * multiplier()
	score += gained
	if save.score_numbers:
		effects.text(e.position, "+%d" % gained, Color.WHITE, 24)
	var reward := float(e.gold_value)
	if e.is_boss:
		reward *= 1.0 + 0.1 * talent("bounty")
	gain_gold(reward)
	focus = minf(1.0, focus + focus_per_kill * (1.0 + 0.12 * perk("siphon")))
	if not debug_run:
		save.stat_add("kills", 1)
		if e.is_boss:
			save.stat_add("boss_kills", 1)
	_stat_max("best_combo", combo)
	_check_achievements()
	mode.on_kill(self, e)
	if blade_id() == "storm" and id == throw_id and randf() < 0.5:
		_zap(e.position)
	if randf() < 0.03 * perk("volatile"):
		add_bomb(e.position, 0.25, 60.0 + 3.0 * perk("volatile"), true)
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


# Deep Cut: a tough foe that survives a hit loses 1 more health a little later.
# Bosses are immune, and the delayed damage never opens a new cut by itself.
func _open_deep_cut(e, id: int) -> void:
	if perk("critical") == 0 or e.is_boss or e.only_blade() or id == deep_cut_attack or e.deep_cut > 0.0:
		return
	e.deep_cut = 4.3 - 0.35 * perk("critical")  # 3.95 s down to 0.8 s
	effects.text(e.position + Vector2(0, -112), "CUT", PINK, 24)


func _update_deep_cuts(dt: float) -> void:
	for e in enemies:
		if e.dead or e.deep_cut <= 0.0:
			continue
		e.deep_cut -= dt
		if e.deep_cut > 0.0:
			continue
		if e.is_armored(self):
			e.deep_cut = 0.1  # waits until the foe can be hurt
			continue
		e.deep_cut = 0.0
		attack_id += 1
		deep_cut_attack = attack_id
		effects.text(e.position + Vector2(0, -112), "DEEP CUT", PINK, 28)
		damage(e, deep_cut_attack)


func _zap(from: Vector2) -> void:
	var target = null
	var closest := 260.0
	for e in enemies:
		if not e.dead and not e.only_blade() and e.position.distance_to(from) < closest:
			closest = e.position.distance_to(from)
			target = e
	if target != null:
		effects.slash(from, target.position, GOLD, 5.0, 0.25)
		attack_id += 1
		damage(target, attack_id)


func gain_gold(amount: float) -> void:
	if mode.has_mod("rich"):
		amount *= 2.0
	run_gold += amount * (1.0 + 0.05 * upgrade("gold") + 0.06 * perk("greed"))


func _gain_xp(amount: float) -> void:
	var gained: float = amount * (1.0 + 0.03 * upgrade("xp") + 0.05 * perk("scholar") + 0.04 * talent("wisdom"))
	if mode.has_mod("frenzy"):
		gained *= 2.0
	run_xp += gained
	xp_fraction += gained
	var whole := int(xp_fraction)
	xp_fraction -= whole
	xp += whole
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		pending_levels += 1
		_stat_max("best_level", level)


func _open_perks() -> void:
	_roll_choices()
	if choices.is_empty():
		# Everything is maxed: extra levels turn into gold.
		gain_gold(25.0 * pending_levels)
		effects.text(player.position + Vector2(0, -60), "MAX POWER: BONUS GOLD", GOLD, 28)
		pending_levels = 0
		return
	_set_state("perk")
	audio.play("level")


func _roll_choices() -> void:
	var pool: Array = []
	for id in Data.PERK_ORDER:
		if perk(id) < Data.MAX_PERK:
			pool.append(id)
	mode.shuffle_pool(self, pool)
	choices = pool.slice(0, 3 + talent("choice"))


func _take_perk(id: String) -> void:
	perks[id] = perk(id) + 1
	_discover_perk(id)
	if id == "aegis" and perks[id] == 1:
		shields += 1
	pending_levels -= 1
	var maxed := 0
	for key in perks:
		if perks[key] >= Data.MAX_PERK:
			maxed += 1
	_stat_max("best_maxed", maxed)
	_check_achievements()
	_set_state("play")
	iframes = maxf(iframes, 1.0)
	focus = 1.0


# Test runs don't count, like achievements.
func _discover_perk(id: String) -> void:
	if debug_run or save.discovered_perks.has(id):
		return
	save.discovered_perks.append(id)
	save.write()
	ui.notify("NEW PERK DISCOVERED", "%s is in the Perk Codex" % Data.PERKS[id]["name"])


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


# The big alert for a boss wave. "boss" is a temporary copy used for its text.
func show_boss_warning(boss, cycle: int) -> void:
	boss_warning = {"label": mode.boss_label(self), "name": boss.display_name, "description": boss.boss_description,
		"tip": boss.intro_tip, "color": boss.burst_color, "cycle": cycle}
	boss_warning_time = boss_warning_duration
	banner_time = 0.0
	flash = 0.7
	shake = maxf(shake, 12.0)
	audio.play("warning")
	audio.set_boss_music(true)


# A beam that hurts the player if they stand on it.
func beam_hit(from: Vector2, to: Vector2, width: float) -> void:
	var near := Geometry2D.get_closest_point_to_segment(player.position, from, to)
	if iframes <= 0.0 and near.distance_to(player.position) < width + PLAYER_R * 0.6:
		hurt()


func add_bomb(at: Vector2, time: float, radius: float, friendly: bool) -> void:
	var bomb = BombScene.instantiate()
	bomb_layer.add_child(bomb)
	bomb.setup(at, time, radius, friendly)
	bombs.append(bomb)


# ---------------------------------------------------------------- updates

func _update_enemies(dt: float) -> void:
	var speed_up := 1.0 + minf(0.55, wave * 0.025)
	if mode.has_mod("haste"):
		speed_up *= 1.25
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
		if iframes <= 0.0 and e.age > 0.35 and not e.is_harmless() and e.position.distance_to(player.position) < e.radius + PLAYER_R * 0.7:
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
			if not e.dead and not e.only_blade() and e.hp == 1 and e.position.distance_to(at) < e.radius + 10.0:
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
		if not bomb.friendly:
			for e in enemies:
				if not e.dead and e.position.distance_to(bomb.position) < bomb.radius + e.radius * 0.5:
					e.on_enemy_blast(self)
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
	if state != "play" or mode.finished or (invincible and OS.is_debug_build()):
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
	if revives > 0:
		revives -= 1
		hp = max_hp
		iframes = 2.5
		flash = 0.8
		shake = 20.0
		for shot in bullets:
			shot.dead = true
		effects.ring(player.position, 320.0, ORANGE, 0.6)
		effects.text(player.position + Vector2(0, -60), "PHOENIX!", ORANGE, 44)
		audio.play("level", 0.7)
		return
	if mode.on_fatal(self):
		return
	hp = 0
	flying = false
	blade.hide()
	shake = 26.0
	flash = 0.8
	effects.burst(player.position, CYAN, 60, 520.0)
	audio.play("die")
	audio.set_intensity(0.0)
	audio.set_boss_music(false)
	_bank_run()
	_set_state("over")


# A hit that costs something other than the run (Time Attack).
func survive_hit(message: String) -> void:
	iframes = 1.6
	hitstop = 0.12
	shake = 18.0
	flash = 0.5
	for shot in bullets:
		if shot.position.distance_to(player.position) < 220.0:
			shot.dead = true
	effects.ring(player.position, 220.0, PINK, 0.4)
	effects.text(player.position + Vector2(0, -50), message, PINK, 30)
	audio.play("block", 0.5)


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
