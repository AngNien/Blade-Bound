## The chapter map. Level content comes from modes/story_data.gd. Shows the chapter's stage nodes, the selected stage's details and the total stars earned.
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)

## Ids of the stage nodes currently visible on the map, in node order.
var level_ids: Array = []
## Id of the stage currently selected, taken from the game state.
var selected := "1-1"


## Redraws the map for the chapter in [param game]: totals, chapter title, the chapter navigation, each stage node (lock, stars, highlight) and the detail panel.
func refresh(game) -> void:
	var chapter: Dictionary = Story.CHAPTERS[game.map_chapter]
	var color: Color = chapter["color"]
	selected = game.map_level
	var total := 0
	for entry in Story.all_levels():
		var mask: int = Save.story_mask(entry["level"]["id"])
		total += (mask & 1) + ((mask >> 1) & 1) + ((mask >> 2) & 1)
	$Total.text = "STARS  %d / %d" % [total, Story.all_levels().size() * 3]
	$ChapterNumber.text = "CHAPTER %d / %d" % [game.map_chapter + 1, Story.CHAPTERS.size()]
	$ChapterName.text = chapter["name"]
	$ChapterName.add_theme_color_override("font_color", color)
	$Blurb.text = chapter["blurb"]
	$Path.default_color = Color(color, 0.45)
	$PrevButton.disabled = game.map_chapter == 0
	$NextButton.disabled = game.map_chapter == Story.CHAPTERS.size() - 1
	$PrevButton.modulate.a = 0.3 if $PrevButton.disabled else 1.0
	$NextButton.modulate.a = 0.3 if $NextButton.disabled else 1.0

	level_ids.clear()
	var levels: Array = chapter["levels"]
	for i in 3:
		var button: Button = get_node("Node%d" % i)
		button.visible = i < levels.size()
		if not button.visible:
			continue
		var level: Dictionary = levels[i]
		var id: String = level["id"]
		level_ids.append(id)
		var open: bool = game.story_unlocked(id)
		var mask: int = Save.story_mask(id)
		button.disabled = not open
		# The chosen stage is brighter.
		if id == selected:
			button.modulate = Color(1.35, 1.35, 1.35)
		else:
			button.modulate = Color(0.85, 0.85, 0.85, 1.0 if open else 0.5)
		button.get_node("Name").text = "%s  %s" % [id, level["name"]]
		button.get_node("Lock").visible = not open
		for k in 3:
			var star: Polygon2D = button.get_node("Star%d" % k)
			star.visible = open
			star.color = Color(1.0, 0.85, 0.3) if mask & (1 << k) else Color(1, 1, 1, 0.18)
	_show_detail(game)


## Fills the detail panel for [member selected]: goal, free power-ups, the two bonus star goals and the start button state.
func _show_detail(game) -> void:
	var entry: Dictionary = Story.all_levels()[Story.index_of(selected)]
	var level: Dictionary = entry["level"]
	var open: bool = game.story_unlocked(selected)
	var mask: int = Save.story_mask(selected)
	$Detail/LevelName.text = "%s  %s" % [selected, level["name"].to_upper()]
	$Detail/Goal.text = Story.goal_text(level) if open else "Clear the stage before this one"
	var picks: int = level["picks"]
	$Detail/Picks.text = "Free power-ups: at least %d" % picks if picks > 0 else ""
	var bonus: Array = level["bonus"]
	for i in 2:
		var label: Label = get_node("Detail/Bonus%d" % i)
		var done: bool = (mask & (2 << i)) != 0
		label.text = "%s  %s" % ["[DONE]" if done else "[ STAR ]", Story.bonus_text(bonus[i])]
		label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if done else Color(1, 1, 1, 0.65))
	$StartButton.disabled = not open
	$StartButton.modulate.a = 1.0 if open else 0.35


## Called when stage node [param index] is pressed; emits [signal command] with [code]"map_level"[/code] and that stage's id if it exists.
func _on_node_pressed(index: int) -> void:
	if index < level_ids.size():
		command.emit("map_level", level_ids[index])


## Emits [signal command] with [code]"map_chapter"[/code] and [code]"-1"[/code].
func _on_prev_pressed() -> void:
	command.emit("map_chapter", "-1")


## Emits [signal command] with [code]"map_chapter"[/code] and [code]"1"[/code].
func _on_next_pressed() -> void:
	command.emit("map_chapter", "1")


## Emits [signal command] with [code]"story_start"[/code] and the [member selected] stage.
func _on_start_pressed() -> void:
	command.emit("story_start", selected)


## Emits [signal command] to go back to the [code]"modes"[/code] screen.
func _on_back_pressed() -> void:
	command.emit("go", "modes")
