extends Control

signal command(action: String, arg: String)

const Story = preload("res://scripts/modes/story_data.gd")


func refresh(game) -> void:
	var save = game.save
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


func _on_story_pressed() -> void:
	command.emit("story", "")


func _on_endless_pressed() -> void:
	command.emit("start", "endless")


func _on_daily_pressed() -> void:
	command.emit("brief", "daily")


func _on_timed_pressed() -> void:
	command.emit("brief", "timed")


func _on_back_pressed() -> void:
	command.emit("go", "title")
