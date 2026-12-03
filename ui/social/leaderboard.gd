## The online leaderboard for one game mode, with global and friends-only tabs. Scores come from [code]Online[/code].
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)

## Scene used for each score row.
const Row = preload("res://ui/social/leaderboard_row.tscn")

## Reference to the [code]Online[/code] service, set on the first [method refresh].
var online
## Screen title for each mode id.
const TITLES := {"endless": "ENDLESS", "daily": "DAILY CHALLENGE", "timed": "TIME ATTACK"}

## Id of the mode whose ranking is shown, one of the keys of [constant TITLES].
var mode_id := "daily"
## [code]true[/code] to show only friends' scores. Remembered while the game stays open.
var friends_only := false
## Counts requests, so a slow old answer can't replace a newer one.
var request := 0


## Connects to [code]Online[/code] on first use, takes the mode from [param game] and loads the ranking.
func refresh(game) -> void:
	if online == null:
		online = Online
		online.account_changed.connect(_on_account_changed)
	mode_id = game.brief_id
	$Title.text = TITLES[mode_id]
	_load()


## Reloads the ranking when the account changes, if the screen is visible.
func _on_account_changed() -> void:
	if visible:
		_load()


## Fetches the global or friends ranking for [member mode_id] and rebuilds the rows. Ignores the answer if a newer request has started.
func _load() -> void:
	request += 1
	var number := request
	_show_tabs()
	for child in $Scroll/List.get_children():
		child.queue_free()
	var day := Time.get_date_string_from_system()
	var heading := "Daily Challenge of %s" % day if mode_id == "daily" else "All-time best scores"
	$Info.text = "%s\nLoading..." % heading
	var result: Dictionary
	if friends_only:
		result = await online.friends_ranking(mode_id, day)
	else:
		result = await online.global_ranking(mode_id, day)
	if number != request:
		return
	if result["error"] != "":
		$Info.text = "%s\n%s" % [heading, result["error"]]
		return
	$Info.text = "%s\n%s" % [heading, "No scores yet" if result["rows"].is_empty() else ""]
	for data in result["rows"]:
		var row = Row.instantiate()
		row.get_node("Rank").text = str(data["rank"]) if data["rank"] > 0 else "-"
		row.get_node("Name").text = data["name"]
		row.get_node("Score").text = str(data["score"]) if data["score"] >= 0 else "no score"
		if data["mine"]:
			row.self_modulate = Color(2.2, 1.8, 0.8)
		$Scroll/List.add_child(row)


## Dims the tab of the scope that is not selected.
func _show_tabs() -> void:
	$FriendsTab.modulate = Color.WHITE if friends_only else Color(1, 1, 1, 0.45)
	$GlobalTab.modulate = Color(1, 1, 1, 0.45) if friends_only else Color.WHITE


## Switches between friends-only ([param friends] is [code]true[/code]) and global scores and reloads.
func _on_scope_pressed(friends: bool) -> void:
	friends_only = friends
	_load()


## Reloads the ranking.
func _on_refresh_pressed() -> void:
	_load()


## Emits [signal command] to go to the [code]"friends"[/code] screen.
func _on_friend_list_pressed() -> void:
	command.emit("go", "friends")


## Emits [signal command] to go to the [code]"account"[/code] screen.
func _on_account_pressed() -> void:
	command.emit("go", "account")


## Emits [signal command] to go back to the [code]"brief"[/code] screen.
func _on_back_pressed() -> void:
	command.emit("go", "brief")
