extends Control

signal command(action: String, arg: String)

var online
var busy := false
var back_to := "title"


func refresh(game) -> void:
	if online == null:
		online = game.online
		online.account_changed.connect(_update)
	back_to = game.account_back
	$Message.text = ""
	_clear_passwords()
	_update()


func _update() -> void:
	if online == null:
		return
	var signed_in: bool = online.is_signed_in()
	$Form.visible = not signed_in
	$Profile.visible = signed_in
	$Profile/Name.text = online.username()
	if not online.is_configured():
		$Status.text = "Online isn't set up yet: add your Talo access key"
	elif signed_in:
		$Status.text = "Signed in. Your best scores are sent after each run"
	else:
		$Status.text = "Sign in to join the rankings and add friends"


func _clear_passwords() -> void:
	$Form/Password.text = ""
	$Profile/DeletePassword.text = ""


func _begin() -> bool:
	if busy:
		return false
	busy = true
	$Message.text = "Please wait..."
	return true


func _finish(text: String) -> void:
	busy = false
	$Message.text = text
	_update()


func _on_login_pressed() -> void:
	if not _begin():
		return
	var problem: String = await online.log_in($Form/Username.text, $Form/Password.text)
	if problem == "":
		_clear_passwords()
	_finish(problem if problem != "" else "Welcome back!")


func _on_register_pressed() -> void:
	if not _begin():
		return
	var problem: String = await online.register($Form/Username.text, $Form/Password.text)
	if problem == "":
		_clear_passwords()
	_finish(problem if problem != "" else "Account created!")


func _on_logout_pressed() -> void:
	if not _begin():
		return
	await online.log_out()
	_finish("Signed out")


func _on_delete_pressed() -> void:
	if not _begin():
		return
	var problem: String = await online.delete_account($Profile/DeletePassword.text)
	if problem == "":
		_clear_passwords()
	_finish(problem if problem != "" else "Account deleted")


func _on_back_pressed() -> void:
	command.emit("go", back_to)


func _on_friends_pressed() -> void:
	command.emit("go", "friends")
