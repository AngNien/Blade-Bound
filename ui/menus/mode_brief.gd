## The page shown before an Endless, Daily Challenge or Time Attack run: title, rules, blade, personal record and the world top 3.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)


## Colour used for bonus and helpful rules.
const GREEN := Color(0.4, 1.0, 0.35)

## The mode being shown: [code]"daily"[/code], [code]"timed"[/code] or [code]"endless"[/code].
var shown := "daily"
## The [code]Online[/code] service, looked up on the first [method refresh]; used to load the world ranking.
var online
## Counts requests, so a slow old answer can't replace a newer one.
var request := 0


## Shows the page for the mode in [code]game.brief_id[/code] and loads its world top 3.
func refresh(game) -> void:
	shown = game.brief_id
	if online == null:
		online = Online
		online.account_changed.connect(_on_account_changed)
	$CursesButton.visible = shown == "endless"
	match shown:
		"daily":
			_show_daily(game)
		"timed":
			_show_timed(game)
		_:
			_show_endless(game)
	_load_top()


## Reloads the world top 3 when the account changes while this page is visible.
func _on_account_changed() -> void:
	if visible:
		_load_top()


## Shows up to four rule rows. Each entry of [param rules] is [code][heading, detail, colour][/code]. Rows that aren't needed stay hidden.
func _show_rules(rules: Array) -> void:
	var rows: Array = [$Info/Rule1, $Info/Rule2, $Info/Rule3, $Info/Rule4]
	for i in rows.size():
		if i < rules.size():
			rows[i].show_rule(rules[i][0], rules[i][1], rules[i][2])
		else:
			rows[i].hide()


## Loads and shows the three best scores of all players; for the daily, today's only. Ignores the answer if a newer request was started meanwhile.
func _load_top() -> void:
	request += 1
	var number := request
	var slots: Array = [$Top/Row1, $Top/Row2, $Top/Row3]
	for slot in slots:
		slot.hide()
	$Top/Heading.text = "TODAY'S WORLD TOP 3" if shown == "daily" else "WORLD TOP 3"
	$Top/Info.text = "Loading..."
	var result: Dictionary = await online.global_ranking(shown, Time.get_date_string_from_system(), false)
	if number != request:
		return
	if result["error"] != "":
		$Top/Info.text = result["error"]
		return
	var rows: Array = result["rows"]
	$Top/Info.text = "No scores yet. Be the first!" if rows.is_empty() else ""
	var colors: Array = [Color(1.0, 0.85, 0.3), Color(0.8, 0.85, 0.95), Color(0.9, 0.6, 0.35)]
	for i in mini(rows.size(), slots.size()):
		var data: Dictionary = rows[i]
		var slot = slots[i]
		slot.get_node("Rank").text = str(data["rank"])
		slot.get_node("Rank").add_theme_color_override("font_color", colors[i])
		slot.get_node("Name").text = data["name"]
		slot.get_node("Score").text = str(data["score"])
		slot.self_modulate = Color(2.2, 1.8, 0.8) if data["mine"] else Color.WHITE
		slot.show()


## Fills the page for Endless mode.
func _show_endless(_game) -> void:
	var save = Save
	$Title.text = "ENDLESS"
	$Title.add_theme_color_override("font_color", Palette.CYAN)
	$Subtitle.text = "The original game"
	$Description.text = "Survive as many waves as you can. Your permanent upgrades and talents are on."
	var waves = Field.waves
	var gap: int = 10 if save.curses.has("bossrush") else waves.boss_every
	var curse_line := ["NO CURSES", "Add curses for more score and gold", Color(1, 1, 1, 0.7)]
	if save.heat() > 0:
		var names: Array = save.curses.map(func(id): return Data.CURSES[id]["name"])
		curse_line = ["HEAT %d  •  +%d%% SCORE  +%d%% GOLD" % [save.heat(), roundi(save.heat() * Data.CURSE_SCORE * 100.0),
			roundi(save.heat() * Data.CURSE_GOLD * 100.0)], ", ".join(names), Palette.ORANGE]
	_show_rules([
		["NO END", "The waves keep getting harder", Palette.CYAN],
		["BOSSES", "Wave %d, then every %d. New arena after each" % [waves.first_boss_wave, gap], Palette.PINK],
		["POWER-UPS", "Pick one each level. Fuse pairs at level 4", Palette.GOLD],
		curse_line])
	$CursesButton.text = "CURSES (%d)" % save.heat() if save.heat() > 0 else "CURSES"
	$Info/BladeBanner.show_blade("YOUR BLADE", save.equipped)
	$Record.text = "BEST  %d\nBest wave: %d" % [save.best, save.best_wave]


## Fills the page for the Daily Challenge: today's rules, free power-ups, blade, best score and streak.
func _show_daily(_game) -> void:
	var today = DailyMode.new()
	var save = Save
	$Title.text = "DAILY CHALLENGE"
	$Title.add_theme_color_override("font_color", Palette.GOLD)
	$Subtitle.text = today.date
	$Description.text = "Beat wave %d for %d gold, once a day. Retry as often as you like. Permanent upgrades and talents are off." % [today.GOAL_WAVE, today.CLEAR_GOLD]
	var hard: Array = today.rule_text(today.rules[0])
	var help: Array = today.rule_text(today.rules[1])
	var names: Array = []
	for id in today.start_perks:
		names.append(Data.perks[id]["name"])
	var arena: Dictionary = Data.MAPS[today.map]
	_show_rules([
		["%s  •  CHALLENGE" % hard[0], hard[1], Palette.PINK],
		["%s  •  BONUS" % help[0], help[1], GREEN],
		["FREE POWER-UPS", ", ".join(names), Palette.GOLD],
		["ARENA  •  %s" % arena["name"], arena["desc"], Palette.VIOLET]])
	$Info/BladeBanner.show_blade("TODAY'S BLADE", today.blade)
	var best := 0
	var wave := 0
	if save.daily_date == today.date:
		best = save.daily_best
		wave = save.daily_best_wave
	$Record.text = "TODAY'S BEST  %d  (wave %d)\nStreak: %d" % [best, wave, save.streak_for(today.date)]


## Fills the page for Time Attack, using the time constants of [TimedMode].
func _show_timed(_game) -> void:
	var save = Save
	$Title.text = "TIME ATTACK"
	$Title.add_theme_color_override("font_color", Palette.PINK)
	$Subtitle.text = "Beat the clock"
	$Description.text = "Score as much as you can before time runs out. Permanent upgrades and talents are off."
	_show_rules([
		["THE CLOCK", "Start with %d seconds, hold up to %d" % [int(TimedMode.START_TIME), int(TimedMode.MAX_TIME)], Palette.CYAN],
		["KILLS ADD TIME", "Multi-kills add more. Bonuses shrink later", GREEN],
		["BOSS KILL", "+%d seconds" % int(TimedMode.BOSS_TIME), Palette.GOLD],
		["GETTING HIT", "Costs %d seconds" % int(TimedMode.HIT_PENALTY), Palette.PINK]])
	$Info/BladeBanner.show_blade("YOUR BLADE", save.equipped)
	$Record.text = "BEST  %d\nMost kills: %d" % [save.timed_best, save.timed_best_kills]


## Opens the curse picker for Endless.
func _on_curses_pressed() -> void:
	command.emit("go", "curses")


## Opens the full leaderboard.
func _on_leaderboard_pressed() -> void:
	command.emit("go", "leaderboard")


## Starts a run in the mode in [member shown].
func _on_start_pressed() -> void:
	command.emit("start", shown)


## Returns to the mode selection.
func _on_back_pressed() -> void:
	command.emit("go", "modes")
