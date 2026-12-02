extends Control


signal command(action: String, arg: String)

var online
var version_status := ""  # filled in once GitHub answers


func _ready() -> void:
	$UpdateCheck.checked.connect(_on_version_checked)
	_show_version()


func _show_version() -> void:
	$Version.text = "v%s%s" % [UpdateCheck.current(), version_status]


func _on_version_checked(status: String, version: String) -> void:
	if status == "update":
		$UpdateButton.text = "UPDATE AVAILABLE  •  v%s" % version
		$UpdateButton.show()
	else:
		version_status = "  •  latest"
		_show_version()


# Opens the download page. The address is fixed in the game, never taken from
# the reply.
func _on_update_pressed() -> void:
	OS.shell_open(UpdateCheck.RELEASES_PAGE)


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


func _show_account() -> void:
	$AccountName.text = online.username() if online.is_signed_in() else "Sign in"


func _on_play_pressed() -> void:
	command.emit("go", "modes")


func _on_armory_pressed() -> void:
	command.emit("go", "armory")


func _on_upgrades_pressed() -> void:
	command.emit("go", "upgrades")


func _on_account_pressed() -> void:
	command.emit("go", "account")


func _on_more_pressed() -> void:
	command.emit("go", "more")
