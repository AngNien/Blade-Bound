# Base for game modes. game.gd calls these; each mode overrides what it needs.
extends RefCounted
class_name Mode

var id := "endless"
## Fair modes ignore permanent upgrades and talents, so records compare skill.
var fair := false
## True once the run has been decided.
var finished := false
var won := false
var reward_gold := 0


# Called after the run has been reset, before play starts.
func setup(_game) -> void:
	pass


func update(_game, _dt: float, _real: float) -> void:
	pass


# Decides what spawns next.
func update_waves(_game, _dt: float) -> void:
	pass


func on_kill(_game, _enemy) -> void:
	pass


func on_multi_kill(_game, _count: int) -> void:
	pass


# Return true to stop a fatal hit from ending the run.
func on_fatal(_game) -> bool:
	return false


# Saves records for this mode. Not called for test runs.
func bank(_game) -> void:
	pass


# The score to send to the online leaderboard. Empty means nothing is sent.
# Keys: "mode", "score", "props".
func online_entry(_game) -> Dictionary:
	return {}


# How many times the boss list has already been completed.
func boss_cycle(_game) -> int:
	return 0


func has_mod(_name: String) -> bool:
	return false


func forced_blade() -> String:
	return ""


# Reorders the power-up pool before the choices are taken from it.
func shuffle_pool(_game, pool: Array) -> void:
	pool.shuffle()


func hud_wave(game) -> String:
	return "WAVE %d" % game.wave


func hud_goal(_game) -> String:
	return ""


func boss_label(game) -> String:
	return "BOSS  •  WAVE %d" % game.wave


# Where "main menu" and "end run" lead.
func menu_state() -> String:
	return "title"


# Text for the end screen.
func results(game) -> Dictionary:
	return {"title": "SHATTERED", "score": str(game.score), "best": "",
		"stats": "Wave %d   •   %d kills   •   Level %d" % [game.wave, game.kills, game.level],
		"detail": "", "stars": -1, "retry": "RETRY", "menu": "MAIN MENU"}


static func clock_text(seconds: float) -> String:
	var total := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [total / 60, total % 60]
