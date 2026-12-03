## The mode selection screen with Story, Endless, Daily Challenge and Time Attack, each showing a short progress line.
extends Control

## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)


## Fills the status line of each mode button from [Save]: story stages and stars, best scores and the daily streak.
func refresh(_game) -> void:
	var save = Save
	var stars := 0
	var cleared := 0
	var levels: Array = Story.all_levels()
	for entry in levels:
		var mask: int = save.story_mask(entry["level"]["id"])
		cleared += mask & 1
		stars += (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)
	$StoryButton/Status.text = "Stages %d / %d   •   Stars %d / %d" % [cleared, levels.size(), stars, levels.size() * 3]
	$EndlessButton/Status.text = "Best %d   •   Wave %d" % [save.best, save.best_wave]
	var today := Time.get_date_string_from_system()
	var streak: int = save.streak_for(today)
	if save.daily_cleared == today:
		$DailyButton/Status.text = "Cleared today   •   Streak %d" % streak
	else:
		$DailyButton/Status.text = "Not cleared today   •   Streak %d" % streak
	$TimedButton/Status.text = "Best %d" % save.timed_best


## Opens the story map.
func _on_story_pressed() -> void:
	command.emit("story", "")


## Opens the Endless brief.
func _on_endless_pressed() -> void:
	command.emit("brief", "endless")


## Opens the Daily Challenge brief.
func _on_daily_pressed() -> void:
	command.emit("brief", "daily")


## Opens the Time Attack brief.
func _on_timed_pressed() -> void:
	command.emit("brief", "timed")


## Returns to the title screen.
func _on_back_pressed() -> void:
	command.emit("go", "title")
