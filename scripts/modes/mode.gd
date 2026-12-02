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
func setup() -> void:
	pass


func update(_dt: float, _real: float) -> void:
	pass


# Decides what spawns next.
func update_waves(_dt: float) -> void:
	pass


func on_kill(_enemy) -> void:
	pass


func on_multi_kill(_count: int) -> void:
	pass


# Return true to stop a fatal hit from ending the run.
func on_fatal() -> bool:
	return false


# Saves records for this mode. Not called for test runs.
func bank() -> void:
	pass


# The score to send to the online leaderboard. Empty means nothing is sent.
# Keys: "mode", "score", "props".
func online_entry() -> Dictionary:
	return {}


# How many times the boss list has already been completed.
func boss_cycle() -> int:
	return 0


func has_mod(_name: String) -> bool:
	return false


func forced_blade() -> String:
	return ""


# Reorders the power-up pool before the choices are taken from it.
func shuffle_pool(pool: Array) -> void:
	pool.shuffle()


func hud_wave() -> String:
	return "WAVE %d" % Run.wave


func hud_goal() -> String:
	return ""


func boss_label() -> String:
	return "BOSS  •  WAVE %d" % Run.wave


# Where "main menu" and "end run" lead.
func menu_state() -> String:
	return "title"


# Text for the end screen.
func results() -> Dictionary:
	return {"title": "SHATTERED", "score": str(Run.score), "best": "",
		"stats": "Wave %d   •   %d kills   •   Level %d" % [Run.wave, Run.kills, Run.level],
		"detail": "", "stars": -1, "retry": "RETRY", "menu": "MAIN MENU"}


static func clock_text(seconds: float) -> String:
	var total := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [total / 60, total % 60]
