## The friends screen: lists friends and requests, and lets the player add, accept, decline or remove friends through [code]Online[/code].
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)

## Scene used for each row of the list.
const Row = preload("res://ui/social/friend_row.tscn")

## Reference to the [code]Online[/code] service, set on the first [method refresh].
var online
## [code]true[/code] while a friend action is running, so that other actions are ignored.
var busy := false
## Screen to go to when Back is pressed, taken from the game state.
var back_to := "account"
## Counts list loads, so a slow old answer can't replace a newer one.
var request := 0


## Connects to [code]Online[/code] on first use, remembers where Back leads, clears the message and loads the lists.
func refresh(game) -> void:
	if online == null:
		online = Online
	back_to = game.friends_back
	$Message.text = ""
	_load()


## Reloads the friend lists from the server and rebuilds the rows. Ignores the answer if a newer load has started.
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


## Frees all rows of the list.
func _empty_list() -> void:
	for child in $Scroll/List.get_children():
		child.queue_free()


## Adds a heading row with [param text].
func _add_heading(text: String) -> void:
	var row = Row.instantiate()
	$Scroll/List.add_child(row)
	row.setup_heading(text)


## Adds a heading [param title] and one row of [param kind] for each entry of [param people]. Adds nothing if [param people] is empty.
func _add_section(title: String, kind: String, people: Array) -> void:
	if people.is_empty():
		return
	_add_heading(title)
	for person in people:
		var row = Row.instantiate()
		$Scroll/List.add_child(row)
		row.setup(kind, person)
		row.chosen.connect(_on_row_chosen)


## Handles a row button: accepts or declines an incoming request, or removes a friend or cancels a sent request, then reloads the list. See [signal friend_row.chosen] for the arguments.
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


## Sends a friend request to the username in the input field and reloads the list. Does nothing while busy or signed out.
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


## Called when Enter is pressed in the name field; same as [method _on_add_pressed].
func _on_name_submitted(_text: String) -> void:
	_on_add_pressed()


## Reloads the lists.
func _on_refresh_pressed() -> void:
	_load()


## Emits [signal command] to go to [member back_to].
func _on_back_pressed() -> void:
	command.emit("go", back_to)
