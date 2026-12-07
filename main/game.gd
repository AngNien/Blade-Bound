## Runs the game: the screens, starting and ending runs, and the main loop.
## Everything else has its own home:
## [code]Run[/code]: the run in progress (hp, score, perks, aim, the current mode).
## [code]Field[/code]: the enemies, bullets and bombs on screen.
## [code]Stats[/code]: numbers worked out from perks and upgrades (blade speed, range...).
## [code]Thrower[/code]: aiming and the blade's flight and landing.
## [code]Combat[/code]: hits, kills, rewards and hurting the player.
## [code]Battle[/code]: what the arena does every frame.
## [code]Save[/code], [code]Audio[/code], [code]Online[/code], [code]Tuning[/code], [code]TestOptions[/code]: autoloads.
extends Node2D

## The [code]UI[/code] child node that draws every screen and sends [code]command[/code] signals.
@onready var ui = $UI

## Which mode the info screen is showing: [code]"daily"[/code] or [code]"timed"[/code].
var brief_id := "daily"
## Screen that BACK leads to from the account screen.
var account_back := "title"
## Screen that BACK leads to from the friends screen.
var friends_back := "account"
## Screen that BACK leads to from the settings screen: [code]"more"[/code] or [code]"pause"[/code], since settings can be opened in the middle of a run.
var settings_back := "more"
## Index of the chapter selected on the story map.
var map_chapter := 0
## Id of the level selected on the story map, such as [code]"1-1"[/code].
var map_level := "1-1"
## Title of the dialogue being shown.
var dialog_title := ""
## Lines of the dialogue being shown.
var dialog_lines: Array = []
## Index of the dialogue line currently shown.
var dialog_index := 0
## What follows the dialogue: [code]"run"[/code] starts the run, anything else opens the end screen.
var dialog_next := ""
## Screen that the fusion screen returns to: [code]"play"[/code], [code]"pause"[/code] or [code]"perk"[/code].
var fuse_back := "play"
## [code]true[/code] while the next run to start is a Perk Lab run.
var lab_next := false
## Held-perk weight when rolling perk choices: perks you already have come up this many times more often.
const HELD_WEIGHT := 6.0
## Weight of a perk that could fuse with one you hold.
const PARTNER_WEIGHT := 2.5


## Connects the game's signals, applies the saved audio settings, reports a damaged save, and opens the title screen (or starts a run directly for debug test options).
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


## Pauses a run when the window loses focus, and banks the run's progress when the window is closed.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and Run.state == "play":
		_set_state("pause")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		Run.bank()


## Switches to the screen or state [param next], resetting aiming and the state timer. Menu screens clear the world, except settings opened from the pause menu. Then refreshes the UI.
func _set_state(next: String) -> void:
	Run.state = next
	Run.state_time = 0.0
	Run.aiming = false
	Run.queued = Vector2.ZERO
	if next in ["title", "armory", "upgrades", "settings", "talents", "achievements",
			"modes", "story", "brief", "dialog", "account", "leaderboard", "friends",
			"more", "credits", "perks", "curses", "skins"]:
		# Settings opened from the pause menu must keep the run alive.
		if not (next == "settings" and settings_back == "pause"):
			Field.clear_world()
	ui.show_state(self)


## Tells the player that a score could not be sent to the server.
func _on_score_failed() -> void:
	ui.notify("Score not sent", "The server couldn't be reached or refused it")


## Handles every menu button. [param action] is the button's command and [param arg] its argument, such as a mode, level, perk or setting name.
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
			elif arg == "lab":
				lab_next = true
				_start_mode("endless")
				_set_state("lab")
			elif arg == "labopen":
				if Run.lab:
					_set_state("lab")
			elif arg == "fuse":
				if Run.state in ["play", "pause", "perk"]:
					fuse_back = Run.state
					_set_state("fuse")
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
		"fuse":
			if Run.state == "fuse" and Run.can_fuse(arg):
				_make_fusion(arg)
		"lab_perk":
			_lab_perk(arg)
		"lab_fusion":
			if Run.lab:
				if Run.fused(arg):
					Run.unfuse(arg)
				else:
					Run.force_fuse(arg)
				ui.show_state(self)
		"lab_blade":
			if Run.lab:
				Run.lab_blade = arg
				Procs.rebuild()
				Field.player.set_tint(Stats.trail_color())
				ui.show_state(self)
		"lab_clear":
			if Run.lab:
				Run.perks.clear()
				Run.fusions.clear()
				Run.fused_count.clear()
				Procs.rebuild()
				ui.show_state(self)
		"lab_play":
			if Run.state == "lab":
				_set_state("play")
				Run.iframes = maxf(Run.iframes, 1.0)
		"fuse_skip":
			if Run.state == "fuse":
				# Saying no hides these until one of their perks levels up again.
				for id in Run.open_fusions(false):
					Run.declined.append(id)
				_leave_fuse()
		"blade":
			Audio.play("level" if Save.choose_blade(arg) else "block")
			Run.check_achievements()
			ui.show_state(self)
		"skin":
			Audio.play("level" if Save.choose_skin(arg) else "block", 1.1)
			ui.show_state(self)
		"curse":
			if arg == "":
				Save.curses.clear()
				Save.write()
			else:
				Save.toggle_curse(arg)
			Audio.play("block" if Save.curses.has(arg) else "land", 0.8)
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


## Records where BACK should lead for the account, friends and settings screens when going to [param next] from the current state. Going back from one screen to another must not replace where it first came from.
func _remember_back(next: String) -> void:
	if next == "account" and Run.state in ["title", "leaderboard"]:
		account_back = Run.state
	elif next == "friends" and Run.state in ["account", "leaderboard"]:
		friends_back = Run.state
	elif next == "settings" and Run.state in ["more", "pause"]:
		settings_back = Run.state


## Applies the saved sound settings to [code]Audio[/code]. Restarts the music only when it was switched on or off.
func _apply_audio_settings() -> void:
	Audio.sfx_on = Save.sfx
	Audio.set_volumes(Save.sfx_volume, Save.music_volume)
	# Restarts the music only when it was switched on or off.
	if Audio.music_on != Save.music:
		Audio.set_music(Save.music)


## Creates the mode with id [param id] ([code]"daily"[/code], [code]"timed"[/code], or endless for anything else) and starts a run.
func _start_mode(id: String) -> void:
	match id:
		"daily":
			Run.mode = DailyMode.new()
		"timed":
			Run.mode = TimedMode.new()
		_:
			Run.mode = EndlessMode.new()
	_start_run()


## The end screen's main button: retry, or start the next story level after a win.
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


## Returns [code]true[/code] if the story level [param id] can be played: the first level, or one whose previous level has been cleared. Debug builds can unlock all.
func story_unlocked(id: String) -> bool:
	if TestOptions.unlock_story and OS.is_debug_build():
		return true
	var index: int = Story.index_of(id)
	if index <= 0:
		return index == 0
	var before: String = Story.all_levels()[index - 1]["level"]["id"]
	return Save.story_mask(before) > 0


## Opens the story map on the last level played, or the furthest one unlocked.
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


## Starts the story level [param id], showing its intro dialogue first if it has one.
func _start_story(id: String) -> void:
	Run.mode = StoryMode.new(id)
	var lines: Array = Run.mode.level.get("intro", [])
	if lines.is_empty():
		_start_run()
	else:
		_show_dialog("%s   %s" % [id, Run.mode.level["name"]], lines, "run")


## Opens the dialogue screen with [param title] and [param lines]. [param next] says what follows it, as in [member dialog_next].
func _show_dialog(title: String, lines: Array, next: String) -> void:
	dialog_title = title
	dialog_lines = lines
	dialog_index = 0
	dialog_next = next
	_set_state("dialog")


## Closes the dialogue and starts the run or opens the end screen, depending on [member dialog_next].
func _end_dialog() -> void:
	if dialog_next == "run":
		_start_run()
	else:
		_set_state("over")


## Ends a run that was won ([param victory] is [code]true[/code]) or lost without dying (time ran out). Banks the run and shows the outro dialogue after a first story clear, otherwise the end screen.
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


## Resets the world and run state, applies debug test options, sets up the current mode and enters the play state.
func _start_run() -> void:
	Field.clear_world()
	var testing := OS.is_debug_build()
	Run.lab = lab_next
	lab_next = false
	if Run.lab and Run.mode.get("curses") != null:
		Run.mode.curses = []  # The lab never uses curses.
	Run.debug_run = Run.lab or testing and (TestOptions.invincible or TestOptions.start_wave > 1 or TestOptions.sandbox_enemy != null
		or TestOptions.test_blade != "saved" or not TestOptions.test_perk_levels.is_empty()
		or (TestOptions.unlock_story and Run.mode.id == "story"))
	Run.perks.clear()
	Run.fusions.clear()
	Run.fused_count.clear()
	Run.declined.clear()
	Procs.reset()
	if testing:
		for id in TestOptions.test_perk_levels:
			Run.perks[str(id)] = clampi(int(TestOptions.test_perk_levels[id]), 0, Data.MAX_PERK)
	Field.player.position = Vector2(360, 900)
	Field.player.set_tint(Stats.trail_color())
	Run.reset()
	Field.blade.hide()
	Audio.set_boss_music(false)
	Field.waves.reset()
	Field.map.set_map("grid")
	Audio.set_intensity(0.0)
	Run.mode.setup()
	Procs.rebuild()
	_set_state("play")


## Turns left mouse button presses, releases and drags into aiming input for [code]Thrower[/code].
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			Thrower.press(event.position)
		else:
			Thrower.release(event.position)
	elif event is InputEventMouseMotion and Run.aiming:
		Run.aim_now = event.position
		Thrower.track_aim()


## Main loop. Advances the clocks and, while playing, handles focus slow motion, hit stop, the simulation step and the level-up perk screen. Then updates screen shake, visuals and the UI. [param delta] is capped at 1/30 second.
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
			if Run.combo >= 10 and Run.fused("perfect_flow"):
				drain = 0.0
			Run.focus = maxf(0.0, Run.focus - real * drain / Stats.focus_duration_bonus())
		elif not Run.aiming:
			Run.focus = minf(1.0, Run.focus + real * Tuning.focus_regen * (1.0 + 0.05 * Run.upgrade("recharge")))
		if Run.hitstop > 0.0:
			Run.hitstop -= real
		else:
			_simulate(real * scale_now, real)
		if Run.state == "play" and Run.pending_levels > 0 and not Run.lab and not Run.flying and Field.bombs.is_empty() and not Run.mode.finished:
			_open_perks()

	Field.world.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * Run.shake * Save.shake_amount
	_update_visuals()
	ui.refresh(self)


## Updates the player visuals and the aim preview for this frame.
func _update_visuals() -> void:
	Field.player.visible = Run.state in ["play", "perk", "pause", "fuse", "lab"]
	Field.player.refresh()
	Field.overlay.refresh()
	if Run.aiming and Run.state == "play":
		var drag := Thrower.aim_drag()
		var points: Array = []
		if drag.length() >= Tuning.min_drag and not Run.flying:
			points = Thrower.build_path(Field.player.position, drag, Stats.range_for(drag), Stats.bounces())
		var blind: bool = Run.mode.has_mod("blind")
		if blind and points.size() >= 2:
			points = Thrower.cut_path(points, 0.4)
		Field.aim_preview.show_aim(points, Stats.shock_radius(), Run.aim_start, Run.aim_now, not blind)
	else:
		Field.aim_preview.hide()


## Runs one step of the game. [param dt] is game time, which slow motion shortens; [param real] is real time, used for the blade.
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
	Procs.tick(dt)
	Combat.update_mark(dt)
	if Run.flying:
		# The blade ignores slow motion so every throw stays snappy.
		Thrower.update_blade(real)
	if Run.queued != Vector2.ZERO and not Run.flying and Run.cooldown <= 0.0:
		var drag := Run.queued
		Run.queued = Vector2.ZERO
		Thrower.throw(drag)
	if Run.time_stop > 0.0:
		# Stopwatch and Last Stand: enemies, their shots, spawns and the map wait.
		Run.time_stop = maxf(0.0, Run.time_stop - dt)
	else:
		Field.waves.update_spawns(dt)
		Battle.update_enemies(dt)
		Battle.update_bullets(dt)
		Field.map.tick(dt)
	Battle.update_orbit(dt)
	Battle.update_trails(dt)
	Battle.update_bombs(dt, Run.time_stop > 0.0)
	Field.cleanup()
	# Any step above or inside the mode can end the run.
	if Run.state == "play":
		Run.mode.update(dt, real)
	if Run.state == "play" and not Run.mode.finished:
		Run.mode.update_waves(dt)
	if Run.wave != Run.proc_wave:
		Run.proc_wave = Run.wave
		Procs.fire("wave", Field.player.position)


## Opens the perk choice screen, or turns the pending levels into bonus gold if every perk is maxed.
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


## Picks the perks offered on the perk screen. A perk can be offered while it is below [constant Data.MAX_PERK] levels taken, and a new perk only while a slot is free. Perks you hold and perks that could fuse with them come up more often. The mode gives the random numbers, so the daily challenge offers the same perks to everyone.
func _roll_choices() -> void:
	var full: bool = Run.slots_used() >= Data.PERK_SLOTS
	var partners := {}
	for held in Run.perks:
		for fusion_id in Data.fusions_of(held):
			if not Run.fused(fusion_id):
				partners[Data.partner_of(fusion_id, held)] = true
	var pool: Array = []
	var weights: Array = []
	for id in Data.perk_order:
		var level: int = Run.taken(id)
		if level >= Data.MAX_PERK or (level == 0 and full):
			continue
		pool.append(id)
		weights.append(HELD_WEIGHT if level > 0 else (PARTNER_WEIGHT if partners.has(id) else 1.0))
	var rng: RandomNumberGenerator = Run.mode.choice_rng()
	var count: int = 3 + Run.talent("choice") - (1 if Run.mode.has_mod("stingy") else 0)
	Run.choices = []
	while Run.choices.size() < count and not pool.is_empty():
		var index: int = rng.rand_weighted(PackedFloat32Array(weights))
		Run.choices.append(pool[index])
		pool.remove_at(index)
		weights.remove_at(index)


## Gives the player the perk [param id], updates achievements and returns to play with brief invulnerability and full focus. If a fusion just became possible, the fusion screen opens first.
func _take_perk(id: String) -> void:
	Run.perks[id] = Run.taken(id) + 1
	Run.declined = Run.declined.filter(func(fusion_id): return not Data.fusions[fusion_id]["perks"].has(id))
	_discover_perk(id)
	if id == "aegis" and Run.perk(id) == 1:
		Run.shields += 1
	Run.pending_levels -= 1
	Procs.rebuild()
	var maxed := 0
	for key in Run.perks:
		if Run.perk(key) >= Data.MAX_PERK:
			maxed += 1
	Run.stat_max("best_maxed", maxed)
	Run.check_achievements()
	_set_state("play")
	Run.iframes = maxf(Run.iframes, 1.0)
	Run.focus = 1.0
	Procs.fire("levelup", Field.player.position)
	if not Run.open_fusions(false).is_empty():
		fuse_back = "play"
		_set_state("fuse")
		Audio.play("level", 0.8)


## Changes the level of a perk in the Perk Lab. [param arg] is the perk id and the change, like [code]"kill_zap|1"[/code]. The level goes from 0 to [constant Data.MAX_PERK], and perks that came from a fusion keep their bonus levels.
func _lab_perk(arg: String) -> void:
	if not Run.lab:
		return
	var parts := arg.split("|")
	var level := clampi(Run.taken(parts[0]) + int(parts[1]), 0, Data.MAX_PERK)
	if level == 0:
		Run.perks.erase(parts[0])
	else:
		Run.perks[parts[0]] = level
	Procs.rebuild()
	ui.show_state(self)


## Makes the fusion [param id], announces it and records it in the Perk Codex. Stays on the fusion screen while other fusions are open. Test runs don't count toward the codex or achievements.
func _make_fusion(id: String) -> void:
	Run.fuse(id)
	var info: Dictionary = Data.fusions[id]
	ui.notify("FUSION: %s" % info["name"], info["desc"])
	Field.effects.ring(Field.player.position, 260.0, Palette.GOLD, 0.6)
	Audio.play("level", 0.8)
	if not Run.debug_run and not Save.discovered_fusions.has(id):
		Save.discovered_fusions.append(id)
		Save.stat_max("fusions_found", Save.discovered_fusions.size())
		Run.check_achievements()
		Save.write()
	if Run.open_fusions(false).is_empty():
		_leave_fuse()
	else:
		ui.show_state(self)


## Leaves the fusion screen for the screen it was opened from, with brief invulnerability when going back to play.
func _leave_fuse() -> void:
	_set_state(fuse_back)
	if fuse_back == "play":
		Run.iframes = maxf(Run.iframes, 0.8)


## Records the perk [param id] in the Perk Codex and notifies the player. Test runs don't count, like achievements.
func _discover_perk(id: String) -> void:
	if Run.debug_run or Save.discovered_perks.has(id):
		return
	Save.discovered_perks.append(id)
	Save.write()
	ui.notify("NEW PERK DISCOVERED", "%s is in the Perk Codex" % Data.perks[id]["name"])
