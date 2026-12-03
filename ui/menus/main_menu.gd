## The title screen: rank, gold, equipped blade, best score, account name, version and the buttons to other screens. Also shows when a new game version is available.
extends Control


## Emitted when a button is pressed. [param action] is the command name and [param arg] its argument, both handled by the game.
signal command(action: String, arg: String)

## The [code]Online[/code] service, looked up on the first [method refresh]; used for the account name.
var online
## Text appended to the version label, such as that this is the latest version. Filled in once GitHub answers.
var version_status := ""  # filled in once GitHub answers


## Connects to the update check and shows the version.
func _ready() -> void:
	$UpdateCheck.checked.connect(_on_version_checked)
	_show_version()


## Writes the current version and [member version_status] to the version label.
func _show_version() -> void:
	$Version.text = "v%s%s" % [UpdateCheck.current(), version_status]


## Called when the update check finishes. If [param status] is [code]"update"[/code], shows the update button with [param version]; otherwise marks the game as the latest version.
func _on_version_checked(status: String, version: String) -> void:
	if status == "update":
		$UpdateButton.text = "UPDATE AVAILABLE  •  v%s" % version
		$UpdateButton.show()
	else:
		version_status = "  •  latest"
		_show_version()


## Opens the download page. The address is fixed in the game, never taken from the reply.
func _on_update_pressed() -> void:
	OS.shell_open(UpdateCheck.RELEASES_PAGE)


## Updates the version, rank bar, upgrade button, account name, gold, equipped blade and best score from [Save].
func refresh(_game) -> void:
	_show_version()
	var rank: int = Save.rank()
	var have: int = Save.rank_progress()
	var need: int = Save.rank_cost(rank)
	var points: int = Save.points_free()
	$Rank.text = "RANK %d   •   %d / %d XP" % [rank, have, need]
	$RankBar.value = float(have) / need
	# The number shows that talent points are waiting to be spent.
	$UpgradesButton.text = "UPGRADES (%d)" % points if points > 0 else "UPGRADES"
	if online == null:
		online = Online
		online.account_changed.connect(_show_account)
	_show_account()
	$Gold.text = "GOLD  %d" % Save.gold
	var blade: Dictionary = Data.BLADES[Save.equipped]
	$Equipped.text = "Equipped: %s" % blade["name"]
	$Equipped.add_theme_color_override("font_color", blade["color"])
	$Best.text = "Best %d   •   Wave %d" % [Save.best, Save.best_wave]


## Shows the signed-in user name, or [code]"Sign in"[/code] when signed out.
func _show_account() -> void:
	$AccountName.text = online.username() if online.is_signed_in() else "Sign in"


## Opens the mode selection.
func _on_play_pressed() -> void:
	command.emit("go", "modes")


## Opens the armory.
func _on_armory_pressed() -> void:
	command.emit("go", "armory")


## Opens the upgrades screen.
func _on_upgrades_pressed() -> void:
	command.emit("go", "upgrades")


## Opens the account screen.
func _on_account_pressed() -> void:
	command.emit("go", "account")


## Opens the More menu.
func _on_more_pressed() -> void:
	command.emit("go", "more")
