extends Control

signal command(action: String, arg: String)

const Row = preload("res://scenes/ui/leaderboard_row.tscn")

var online
const TITLES := {"endless": "ENDLESS", "daily": "DAILY CHALLENGE", "timed": "TIME ATTACK"}

var mode_id := "daily"
# Remembered while the game stays open.
var friends_only := false
# Counts requests, so a slow old answer can't replace a newer one.
var request := 0


func refresh(game) -> void:
	if online == null:
		online = game.online
		online.account_changed.connect(_on_account_changed)
	mode_id = game.brief_id
	$Title.text = TITLES[mode_id]
	_load()


func _on_account_changed() -> void:
	if visible:
		_load()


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


func _show_tabs() -> void:
	$FriendsTab.modulate = Color.WHITE if friends_only else Color(1, 1, 1, 0.45)
	$GlobalTab.modulate = Color(1, 1, 1, 0.45) if friends_only else Color.WHITE


func _on_scope_pressed(friends: bool) -> void:
	friends_only = friends
	_load()


func _on_refresh_pressed() -> void:
	_load()


func _on_friend_list_pressed() -> void:
	command.emit("go", "friends")


func _on_account_pressed() -> void:
	command.emit("go", "account")


func _on_back_pressed() -> void:
	command.emit("go", "brief")
