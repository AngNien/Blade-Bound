extends Control

signal command(action: String, arg: String)

const Row = preload("res://scenes/ui/friend_row.tscn")

var online
var busy := false
var back_to := "account"
var request := 0


func refresh(game) -> void:
	if online == null:
		online = game.online
	back_to = game.friends_back
	$Message.text = ""
	_load()


func _load() -> void:
	request += 1
	var number := request
	$You.text = "Your username: %s" % online.username() if online.is_signed_in() else "Not signed in"
	$AddButton.disabled = not online.is_signed_in()
	_empty_list()
	_add_heading("Loading...")
	var lists: Dictionary = await online.friend_lists()
	if number != request:
		return
	_empty_list()
	if lists["error"] != "":
		_add_heading(lists["error"])
		return
	_add_section("REQUESTS FOR YOU", "incoming", lists["incoming"])
	_add_section("FRIENDS (%d)" % lists["friends"].size(), "friend", lists["friends"])
	_add_section("SENT, WAITING", "outgoing", lists["outgoing"])
	if lists["friends"].is_empty() and lists["incoming"].is_empty() and lists["outgoing"].is_empty():
		_add_heading("No friends yet. Add one by username")


func _empty_list() -> void:
	for child in $Scroll/List.get_children():
		child.queue_free()


func _add_heading(text: String) -> void:
	var row = Row.instantiate()
	$Scroll/List.add_child(row)
	row.setup_heading(text)


func _add_section(title: String, kind: String, people: Array) -> void:
	if people.is_empty():
		return
	_add_heading(title)
	for person in people:
		var row = Row.instantiate()
		$Scroll/List.add_child(row)
		row.setup(kind, person)
		row.chosen.connect(_on_row_chosen)


func _on_row_chosen(kind: String, first: bool, person: Dictionary) -> void:
	if busy:
		return
	busy = true
	$Message.text = "Please wait..."
	var text := ""
	if kind == "incoming" and first:
		text = await online.accept(person["subscription_id"])
	elif kind == "incoming":
		text = await online.decline(person["subscription_id"], person["alias_id"])
	else:
		await online.remove(person["subscription_id"])
	busy = false
	$Message.text = text
	_load()


func _on_add_pressed() -> void:
	if busy or not online.is_signed_in():
		return
	busy = true
	$Message.text = "Searching..."
	var text: String = await online.add_friend($AddName.text)
	busy = false
	$Message.text = text
	$AddName.text = ""
	_load()


func _on_name_submitted(_text: String) -> void:
	_on_add_pressed()


func _on_refresh_pressed() -> void:
	_load()


func _on_back_pressed() -> void:
	command.emit("go", back_to)
