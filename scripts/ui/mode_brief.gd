# The page shown before an Endless, Daily Challenge or Time Attack run.
extends Control

signal command(action: String, arg: String)

const DailyMode = preload("uid://oo7fagafqdks")
const TimedMode = preload("uid://br2u1sp28cryh")

const GREEN := Color(0.4, 1.0, 0.35)

var shown := "daily"
var online
# Counts requests, so a slow old answer can't replace a newer one.
var request := 0


func refresh(game) -> void:
	shown = game.brief_id
	if online == null:
		online = game.online
		online.account_changed.connect(_on_account_changed)
	match shown:
		"daily":
			_show_daily(game)
		"timed":
			_show_timed(game)
		_:
			_show_endless(game)
	_load_top()


func _on_account_changed() -> void:
	if visible:
		_load_top()


# Each rule is [heading, detail, colour]. Rows that aren't needed stay hidden.
func _show_rules(rules: Array) -> void:
	var rows: Array = [$Info/Rule1, $Info/Rule2, $Info/Rule3, $Info/Rule4]
	for i in rows.size():
		if i < rules.size():
			rows[i].show_rule(rules[i][0], rules[i][1], rules[i][2])
		else:
			rows[i].hide()


# The three best scores of all players. For the daily, today's only.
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


func _show_endless(game) -> void:
	var save = game.save
	$Title.text = "ENDLESS"
	$Title.add_theme_color_override("font_color", game.CYAN)
	$Subtitle.text = "The original game"
	$Description.text = "Survive as many waves as you can. Your permanent upgrades and talents are on."
	var waves = game.waves
	_show_rules([
		["NO END", "The waves keep getting harder", game.CYAN],
		["BOSSES", "Wave %d, then every %d waves" % [waves.first_boss_wave, waves.boss_every], game.PINK],
		["POWER-UPS", "Level up to pick a new one", game.GOLD]])
	$Info/BladeBanner.show_blade("YOUR BLADE", save.equipped)
	$Record.text = "BEST  %d\nBest wave: %d" % [save.best, save.best_wave]


func _show_daily(game) -> void:
	var today = DailyMode.new()
	var save = game.save
	$Title.text = "DAILY CHALLENGE"
	$Title.add_theme_color_override("font_color", game.GOLD)
	$Subtitle.text = today.date
	$Description.text = "Beat wave %d for %d gold, once a day. Retry as often as you like. Permanent upgrades and talents are off." % [today.GOAL_WAVE, today.CLEAR_GOLD]
	var hard: Array = today.rule_text(today.rules[0])
	var help: Array = today.rule_text(today.rules[1])
	var names: Array = []
	for id in today.start_perks:
		names.append(Data.PERKS[id]["name"])
	_show_rules([
		["%s  •  CHALLENGE" % hard[0], hard[1], game.PINK],
		["%s  •  BONUS" % help[0], help[1], GREEN],
		["FREE POWER-UPS", ", ".join(names), game.GOLD]])
	$Info/BladeBanner.show_blade("TODAY'S BLADE", today.blade)
	var best := 0
	var wave := 0
	if save.daily_date == today.date:
		best = save.daily_best
		wave = save.daily_best_wave
	$Record.text = "TODAY'S BEST  %d  (wave %d)\nStreak: %d" % [best, wave, save.streak_for(today.date)]


func _show_timed(game) -> void:
	var save = game.save
	$Title.text = "TIME ATTACK"
	$Title.add_theme_color_override("font_color", game.PINK)
	$Subtitle.text = "Beat the clock"
	$Description.text = "Score as much as you can before time runs out. Permanent upgrades and talents are off."
	_show_rules([
		["THE CLOCK", "Start with %d seconds, hold up to %d" % [int(TimedMode.START_TIME), int(TimedMode.MAX_TIME)], game.CYAN],
		["KILLS ADD TIME", "Multi-kills add more. Bonuses shrink later", GREEN],
		["BOSS KILL", "+%d seconds" % int(TimedMode.BOSS_TIME), game.GOLD],
		["GETTING HIT", "Costs %d seconds" % int(TimedMode.HIT_PENALTY), game.PINK]])
	$Info/BladeBanner.show_blade("YOUR BLADE", save.equipped)
	$Record.text = "BEST  %d\nMost kills: %d" % [save.timed_best, save.timed_best_kills]


func _on_leaderboard_pressed() -> void:
	command.emit("go", "leaderboard")


func _on_start_pressed() -> void:
	command.emit("start", shown)


func _on_back_pressed() -> void:
	command.emit("go", "modes")
