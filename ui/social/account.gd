## The online account screen: sign in, register, sign out and delete the account through the [code]Online[/code] service.
extends Control

## Emitted to ask the game to run [param action] with [param arg], e.g. [code]"go"[/code] with a screen name.
signal command(action: String, arg: String)

## Reference to the [code]Online[/code] service, set on the first [method refresh]. [code]null[/code] until then.
var online
## [code]true[/code] while an online request is running, so that other requests are ignored.
var busy := false
## Screen to go to when Back is pressed, taken from the game state.
var back_to := "title"


## Connects to [code]Online[/code] on first use, remembers where Back leads and resets the message and password fields.
func refresh(game) -> void:
	if online == null:
		online = Online
		online.account_changed.connect(_update)
	back_to = game.account_back
	$Message.text = ""
	_clear_passwords()
	_update()


## Shows the sign-in form or the profile depending on the sign-in state, and sets the status text.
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


## Empties the password fields.
func _clear_passwords() -> void:
	$Form/Password.text = ""
	$Profile/DeletePassword.text = ""


## Starts a request. Returns [code]false[/code] if one is already running, otherwise marks the screen busy and returns [code]true[/code].
func _begin() -> bool:
	if busy:
		return false
	busy = true
	$Message.text = "Please wait..."
	return true


## Ends a request: clears [member busy], shows [param text] as the message and updates the screen.
func _finish(text: String) -> void:
	busy = false
	$Message.text = text
	_update()


## Logs in with the entered username and password and shows the result.
func _on_login_pressed() -> void:
	if not _begin():
		return
	var problem: String = await online.log_in($Form/Username.text, $Form/Password.text)
	if problem == "":
		_clear_passwords()
	_finish(problem if problem != "" else "Welcome back!")


## Creates an account with the entered username and password and shows the result.
func _on_register_pressed() -> void:
	if not _begin():
		return
	var problem: String = await online.register($Form/Username.text, $Form/Password.text)
	if problem == "":
		_clear_passwords()
	_finish(problem if problem != "" else "Account created!")


## Signs out and shows a confirmation.
func _on_logout_pressed() -> void:
	if not _begin():
		return
	await online.log_out()
	_finish("Signed out")


## Deletes the account using the password in the delete field and shows the result.
func _on_delete_pressed() -> void:
	if not _begin():
		return
	var problem: String = await online.delete_account($Profile/DeletePassword.text)
	if problem == "":
		_clear_passwords()
	_finish(problem if problem != "" else "Account deleted")


## Emits [signal command] to go to [member back_to].
func _on_back_pressed() -> void:
	command.emit("go", back_to)


## Emits [signal command] to go to the [code]"friends"[/code] screen.
func _on_friends_pressed() -> void:
	command.emit("go", "friends")
