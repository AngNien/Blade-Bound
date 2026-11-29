# The page shown before a Daily Challenge or a Time Attack run.
extends Control

signal command(action: String, arg: String)

const DailyMode = preload("res://scripts/modes/daily.gd")
const TimedMode = preload("res://scripts/modes/timed.gd")

var shown := "daily"


func refresh(game) -> void:
	shown = game.brief_id
	if shown == "daily":
		_show_daily(game)
	else:
		_show_timed(game)


func _show_daily(game) -> void:
	var today = DailyMode.new()
	var save = game.save
	$Title.text = "DAILY CHALLENGE"
	$Title.add_theme_color_override("font_color", game.GOLD)
	$Subtitle.text = today.date
	$Description.text = "Beat wave %d for %d gold, once a day. Retry as often as you like. Permanent upgrades and talents are off." % [today.GOAL_WAVE, today.CLEAR_GOLD]
	var blade: Dictionary = Data.BLADES[today.blade]
	var lines: Array = ["BLADE: %s" % blade["name"], ""]
	for rule in today.rules:
		var info: Array = today.rule_text(rule)
		lines.append("%s\n%s" % [info[0], info[1]])
	var names: Array = []
	for id in today.start_perks:
		names.append(Data.PERKS[id]["name"])
	lines.append("")
	lines.append("FREE POWER-UPS:\n%s" % ", ".join(names))
	$Box/Rules.text = "\n".join(lines)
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
	var blade: Dictionary = Data.BLADES[game.save.equipped]
	$Box/Rules.text = "\n\n".join([
		"Start with %d seconds, hold up to %d" % [int(TimedMode.START_TIME), int(TimedMode.MAX_TIME)],
		"Kills add time. Multi-kills add more. The bonus shrinks as you last",
		"Boss kill: +%d seconds" % int(TimedMode.BOSS_TIME),
		"Getting hit costs %d seconds" % int(TimedMode.HIT_PENALTY),
		"Your blade: %s" % blade["name"]])
	$Record.text = "BEST  %d\nMost kills: %d" % [save.timed_best, save.timed_best_kills]


func _on_start_pressed() -> void:
	command.emit("start", shown)


func _on_back_pressed() -> void:
	command.emit("go", "modes")
