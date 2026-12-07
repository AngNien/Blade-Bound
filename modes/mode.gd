## Base class for game modes. [code]game.gd[/code] calls these hooks; each mode overrides the ones it needs. The defaults do nothing, which matches a plain endless run.
extends RefCounted
class_name Mode

## Identifier of the mode, such as [code]"endless"[/code] or [code]"daily"[/code]. Subclasses set it in [method Object._init].
var id := "endless"
## Fair modes ignore permanent upgrades and talents, so records compare skill.
var fair := false
## True once the run has been decided.
var finished := false
## [code]true[/code] if the run was won (used by story levels).
var won := false
## Bonus gold granted when the run is banked, in addition to gold collected during play.
var reward_gold := 0


## Called once after the run has been reset, before play starts.
func setup() -> void:
	pass


## Called every frame. [param _dt] is the game-time delta (affected by slow motion) and [param _real] is the real-time delta in seconds.
func update(_dt: float, _real: float) -> void:
	pass


## Decides what spawns next. Called every frame with the game-time delta [param _dt].
func update_waves(_dt: float) -> void:
	pass


## Called when an enemy dies. [param _enemy] is the enemy that was killed.
func on_kill(_enemy) -> void:
	pass


## Called when one throw kills several enemies. [param _count] is the number of kills.
func on_multi_kill(_count: int) -> void:
	pass


## Called when a hit would end the run. Return [code]true[/code] to stop the fatal hit from ending the run.
func on_fatal() -> bool:
	return false


## Saves records for this mode. Not called for test runs.
func bank() -> void:
	pass


## Returns the score to send to the online leaderboard, or an empty [Dictionary] to send nothing. Keys are [code]"mode"[/code], [code]"score"[/code] and [code]"props"[/code].
func online_entry() -> Dictionary:
	return {}


## Returns how many times the boss list has already been completed.
func boss_cycle() -> int:
	return 0


## Returns [code]true[/code] if the rule named [param _name] is active in this mode.
func has_mod(_name: String) -> bool:
	return false


## Returns what gold earned in this mode is multiplied by. Curses raise it.
func gold_bonus() -> float:
	return 1.0


## Returns what the final score is multiplied by when the run is banked. Curses raise it.
func score_bonus() -> float:
	return 1.0


## Returns the id of the blade this mode forces the player to use, or an empty string for the player's own choice.
func forced_blade() -> String:
	return ""


## Returns the random number generator the perk choices are rolled with. A fresh random one by default.
func choice_rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng


## Returns the text for the wave label of the HUD.
func hud_wave() -> String:
	return "WAVE %d" % Run.wave


## Returns the text for the goal label of the HUD. Empty means nothing is shown.
func hud_goal() -> String:
	return ""


## Returns the text of the boss warning label.
func boss_label() -> String:
	return "BOSS  •  WAVE %d" % Run.wave


## Returns the game state that "main menu" and "end run" lead to.
func menu_state() -> String:
	return "title"


## Returns the text for the end screen as a [Dictionary] with the keys [code]title[/code], [code]score[/code], [code]best[/code], [code]stats[/code], [code]detail[/code], [code]stars[/code] ([code]-1[/code] hides them), [code]retry[/code] and [code]menu[/code].
func results() -> Dictionary:
	return {"title": "SHATTERED", "score": str(Run.score), "best": "",
		"stats": "Wave %d   •   %d kills   •   Level %d" % [Run.wave, Run.kills, Run.level],
		"detail": "", "stars": -1, "retry": "RETRY", "menu": "MAIN MENU"}


## Returns [param seconds] (rounded up, never below 0) formatted as [code]m:ss[/code].
static func clock_text(seconds: float) -> String:
	var total := ceili(maxf(seconds, 0.0))
	return "%d:%02d" % [total / 60, total % 60]
