# Runs the game: the screens, starting and ending runs, and the main loop.
# Everything else has its own home:
#   Run      the run in progress (hp, score, perks, aim, the current mode)
#   Field    the enemies, bullets and bombs on screen
#   Stats    numbers worked out from perks and upgrades (blade speed, range...)
#   Thrower  aiming and the blade's flight and landing
#   Combat   hits, kills, rewards and hurting the player
#   Battle   what the arena does every frame
#   Save, Audio, Online, Tuning, TestOptions   (autoloads)
extends Node2D

@onready var ui = $UI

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


func _ready() -> void:
	randomize()
	Field.setup(self)
	Run.state_requested.connect(_set_state)
	Run.finish_requested.connect(_on_finish_requested)
	Run.notice.connect(ui.notify)
	_apply_audio_settings()
	Audio.set_music(Save.music)
	ui.command.connect(_on_command)
	Online.score_failed.connect(_on_score_failed)
	if Save.recovery == "restored":
		ui.notify("SAVE RESTORED", "Your save was damaged. A backup was loaded.")
	elif Save.recovery == "lost":
		ui.notify("SAVE DAMAGED", "It could not be read, so a new one was started.")
	Field.blade.hide()
	Field.aim_preview.hide()
	_set_state("title")
	if OS.is_debug_build() and (TestOptions.skip_menu or TestOptions.sandbox_enemy != null or TestOptions.start_wave > 1):
		_start_run()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Run.state == "play":
		_set_state("pause")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		Run.bank()


func _set_state(next: String) -> void:
	Run.state = next
	Run.state_time = 0.0
	Run.aiming = false
	Run.queued = Vector2.ZERO
	if next in ["title", "armory", "upgrades", "settings", "talents", "achievements",
			"modes", "story", "brief", "dialog", "account", "leaderboard", "friends",
			"more", "credits", "perks"]:
		# Settings opened from the pause menu must keep the run alive.
		if not (next == "settings" and settings_back == "pause"):
			Field.clear_world()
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
			if Run.state == "dialog":
				dialog_index += 1
				if dialog_index >= dialog_lines.size():
					_end_dialog()
				else:
					ui.show_state(self)
		"dialog_skip":
			if Run.state == "dialog":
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
			Run.iframes = maxf(Run.iframes, 0.6)
		"quit_run":
			Run.bank()
			Audio.set_intensity(0.0)
			Audio.set_boss_music(false)
			var back: String = Run.mode.menu_state()
			if back == "story":
				_open_story_map()
			else:
				_set_state(back)
		"perk":
			if Run.state == "perk":
				_take_perk(arg)
		"blade":
			Audio.play("level" if Save.choose_blade(arg) else "block")
			Run.check_achievements()
			ui.show_state(self)
		"talent":
			Audio.play("level" if Save.buy_talent(arg) else "block", 1.2)
			Run.check_achievements()
			ui.show_state(self)
		"reroll":
			if Run.state == "perk" and Run.rerolls > 0:
				Run.rerolls -= 1
				_roll_choices()
				_set_state("perk")
		"buy":
			Audio.play("level" if Save.buy_upgrade(arg) else "block", 1.4)
			ui.show_state(self)
		"toggle":
			Save.set(arg, not Save.get(arg))
			if arg == "music":
				Audio.set_music(Save.music)
			elif arg == "sfx":
				Audio.sfx_on = Save.sfx
			Save.write()
			ui.show_state(self)
		"slider":
			# "arg" looks like "music_volume:0.8".
			var parts := arg.split(":")
			Save.set(parts[0], float(parts[1]))
			Audio.set_volumes(Save.sfx_volume, Save.music_volume)
			Save.write()
			ui.show_state(self)
		"preview_sound":
			Audio.play("level")
		"reset_settings":
			for key in Save.SETTING_DEFAULTS:
				Save.set(key, Save.SETTING_DEFAULTS[key])
			_apply_audio_settings()
			Save.write()
			ui.show_state(self)


# Account and friends open from several places. Going back to one of them from
# the other must not replace where it first came from.
func _remember_back(next: String) -> void:
	if next == "account" and Run.state in ["title", "leaderboard"]:
		account_back = Run.state
	elif next == "friends" and Run.state in ["account", "leaderboard"]:
		friends_back = Run.state
	elif next == "settings" and Run.state in ["more", "pause"]:
		settings_back = Run.state


func _apply_audio_settings() -> void:
	Audio.sfx_on = Save.sfx
	Audio.set_volumes(Save.sfx_volume, Save.music_volume)
	# Restarts the music only when it was switched on or off.
	if Audio.music_on != Save.music:
		Audio.set_music(Save.music)


func _start_mode(id: String) -> void:
	match id:
		"daily":
			Run.mode = DailyMode.new()
		"timed":
			Run.mode = TimedMode.new()
		_:
			Run.mode = EndlessMode.new()
	_start_run()


# The end screen's main button: retry, or the next story level after a win.
func _retry() -> void:
	if Run.mode.id == "story":
		var target: String = Run.mode.level["id"]
		if Run.mode.won:
			var following: String = Run.mode.next_level_id()
			if following != "":
				_start_story(following)
				return
		Run.mode = StoryMode.new(target)
		_start_run()
	else:
		_start_mode(Run.mode.id)


func story_unlocked(id: String) -> bool:
	if TestOptions.unlock_story and OS.is_debug_build():
		return true
	var index: int = Story.index_of(id)
	if index <= 0:
		return index == 0
	var before: String = Story.all_levels()[index - 1]["level"]["id"]
	return Save.story_mask(before) > 0


# Opens the map on the last level played, or the furthest one unlocked.
func _open_story_map() -> void:
	var target := "1-1"
	if Run.mode.id == "story":
		target = Run.mode.level["id"]
		if Run.mode.won and Run.mode.next_level_id() != "":
			target = Run.mode.next_level_id()
	else:
		for entry in Story.all_levels():
			var id: String = entry["level"]["id"]
			if Save.story_mask(id) > 0 or story_unlocked(id):
				target = id
				if Save.story_mask(id) == 0:
					break
	map_level = target
	map_chapter = Story.all_levels()[Story.index_of(target)]["chapter"]
	_set_state("story")


func _start_story(id: String) -> void:
	Run.mode = StoryMode.new(id)
	var lines: Array = Run.mode.level.get("intro", [])
	if lines.is_empty():
		_start_run()
	else:
		_show_dialog("%s   %s" % [id, Run.mode.level["name"]], lines, "run")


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


# Ends a run that was won, or lost without dying (time ran out).
func _on_finish_requested(victory: bool) -> void:
	if Run.mode.finished:
		return
	Run.mode.finished = true
	Run.flying = false
	Field.blade.hide()
	Audio.set_intensity(0.0)
	Audio.set_boss_music(false)
	if not victory:
		Audio.play("die")
	var first: bool = Run.mode.id == "story" and Run.mode.first_clear
	Run.bank()
	var outro: Array = Run.mode.level.get("outro", []) if Run.mode.id == "story" and victory else []
	if first and not outro.is_empty():
		_show_dialog("%s   %s" % [Run.mode.level["id"], Run.mode.level["name"]], outro, "over")
	else:
		_set_state("over")


func _start_run() -> void:
	Field.clear_world()
	var testing := OS.is_debug_build()
	Run.debug_run = testing and (TestOptions.invincible or TestOptions.start_wave > 1 or TestOptions.sandbox_enemy != null
		or TestOptions.test_blade != "saved" or not TestOptions.test_perk_levels.is_empty()
		or (TestOptions.unlock_story and Run.mode.id == "story"))
	Run.perks.clear()
	if testing:
		for id in TestOptions.test_perk_levels:
			Run.perks[str(id)] = clampi(int(TestOptions.test_perk_levels[id]), 0, Data.MAX_PERK)
	Field.player.position = Vector2(360, 900)
	Field.player.set_tint(Stats.blade_color())
	Run.reset()
	Field.blade.hide()
	Audio.set_boss_music(false)
	Field.waves.reset()
	Audio.set_intensity(0.0)
	Run.mode.setup()
	_set_state("play")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			Thrower.press(event.position)
		else:
			Thrower.release(event.position)
	elif event is InputEventMouseMotion and Run.aiming:
		Run.aim_now = event.position
		Thrower.track_aim()


func _process(delta: float) -> void:
	var real := minf(delta, 1.0 / 30.0)
	Run.clock += real
	Run.state_time += real
	Run.shake = maxf(0.0, Run.shake - real * 45.0)
	Run.flash = maxf(0.0, Run.flash - real * 3.0)
	Run.banner_time = maxf(0.0, Run.banner_time - real)

	if Run.state == "play":
		# These only advance during play, so pausing or leveling up freezes them.
		Run.play_time += real
		Run.boss_warning_time = maxf(0.0, Run.boss_warning_time - real)
		var scale_now := 1.0
		if Run.aiming and Run.focus > 0.0 and not Run.flying:
			scale_now = Stats.slow_scale()
			var drain: float = Tuning.focus_drain * (2.0 if Run.mode.has_mod("drain") else 1.0)
			Run.focus = maxf(0.0, Run.focus - real * drain / Stats.focus_duration_bonus())
		elif not Run.aiming:
			Run.focus = minf(1.0, Run.focus + real * Tuning.focus_regen * (1.0 + 0.05 * Run.upgrade("recharge")))
		if Run.hitstop > 0.0:
			Run.hitstop -= real
		else:
			_simulate(real * scale_now, real)
		if Run.state == "play" and Run.pending_levels > 0 and not Run.flying and Field.bombs.is_empty() and not Run.mode.finished:
			_open_perks()

	Field.world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * Run.shake * Save.shake_amount
	_update_visuals()
	ui.refresh(self)


func _update_visuals() -> void:
	Field.player.visible = Run.state in ["play", "perk", "pause"]
	Field.player.refresh()
	if Run.aiming and Run.state == "play":
		var drag := Thrower.aim_drag()
		var points: Array = []
		if drag.length() >= Tuning.min_drag and not Run.flying:
			points = Thrower.build_path(Field.player.position, drag, Stats.range_for(drag), Stats.bounces())
		Field.aim_preview.show_aim(points, Stats.shock_radius(), Run.aim_start, Run.aim_now)
	else:
		Field.aim_preview.hide()


func _simulate(dt: float, real: float) -> void:
	Run.iframes = maxf(0.0, Run.iframes - dt)
	# Recharge runs on game time, so slow motion can't be used to skip it safely.
	Run.cooldown = maxf(0.0, Run.cooldown - dt)
	Run.boost = maxf(0.0, Run.boost - dt)
	if Run.combo > 0:
		Run.combo_timer -= dt
		if Run.combo_timer <= 0.0:
			Run.combo = 0
	if Run.upgrade("regen") > 0 and Run.hp < Run.max_hp:
		Run.regen_timer += dt
		if Run.regen_timer >= 100.0 - 6.0 * Run.upgrade("regen"):
			Run.regen_timer = 0.0
			Run.hp += 1
			Field.effects.text(Field.player.position + Vector2(0, -50), "+1 HEALTH", Palette.PINK, 26)
	Battle.update_timed_perks(dt)
	if Run.flying:
		# The blade ignores slow motion so every throw stays snappy.
		Thrower.update_blade(real)
	if Run.queued != Vector2.ZERO and not Run.flying and Run.cooldown <= 0.0:
		var drag := Run.queued
		Run.queued = Vector2.ZERO
		Thrower.throw(drag)
	Field.waves.update_spawns(dt)
	Battle.update_enemies(dt)
	Combat.update_deep_cuts(dt)
	Battle.update_orbit(dt)
	Battle.update_trails(dt)
	Battle.update_bombs(dt)
	Battle.update_bullets(dt)
	Field.cleanup()
	# Any step above or inside the mode can end the run.
	if Run.state == "play":
		Run.mode.update(dt, real)
	if Run.state == "play" and not Run.mode.finished:
		Run.mode.update_waves(dt)


func _open_perks() -> void:
	_roll_choices()
	if Run.choices.is_empty():
		# Everything is maxed: extra levels turn into gold.
		Run.gain_gold(25.0 * Run.pending_levels)
		Field.effects.text(Field.player.position + Vector2(0, -60), "MAX POWER: BONUS GOLD", Palette.GOLD, 28)
		Run.pending_levels = 0
		return
	_set_state("perk")
	Audio.play("level")


func _roll_choices() -> void:
	var pool: Array = []
	for id in Data.PERK_ORDER:
		if Run.perk(id) < Data.MAX_PERK:
			pool.append(id)
	Run.mode.shuffle_pool(pool)
	Run.choices = pool.slice(0, 3 + Run.talent("choice"))


func _take_perk(id: String) -> void:
	Run.perks[id] = Run.perk(id) + 1
	_discover_perk(id)
	if id == "aegis" and Run.perks[id] == 1:
		Run.shields += 1
	Run.pending_levels -= 1
	var maxed := 0
	for key in Run.perks:
		if Run.perks[key] >= Data.MAX_PERK:
			maxed += 1
	Run.stat_max("best_maxed", maxed)
	Run.check_achievements()
	_set_state("play")
	Run.iframes = maxf(Run.iframes, 1.0)
	Run.focus = 1.0


# Test runs don't count, like achievements.
func _discover_perk(id: String) -> void:
	if Run.debug_run or Save.discovered_perks.has(id):
		return
	Save.discovered_perks.append(id)
	Save.write()
	ui.notify("NEW PERK DISCOVERED", "%s is in the Perk Codex" % Data.PERKS[id]["name"])
