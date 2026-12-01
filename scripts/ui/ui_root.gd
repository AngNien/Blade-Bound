# Shows the right screens and passes button presses on to the game.
extends CanvasLayer

signal command(action: String, arg: String)

@onready var screens := {"title": $MainMenu, "armory": $Armory, "upgrades": $Upgrades,
	"settings": $Settings, "talents": $Talents, "achievements": $Achievements,
	"perk": $PerkScreen, "pause": $PauseMenu, "over": $GameOver,
	"modes": $ModeSelect, "brief": $ModeBrief, "story": $StoryMap, "dialog": $StoryDialog,
	"account": $Account, "leaderboard": $Leaderboard, "friends": $Friends,
	"more": $More, "credits": $Credits, "perks": $PerkCodex}


func _ready() -> void:
	for child in get_children():
		if child.has_signal("command"):
			child.command.connect(_forward)


func notify(title: String, detail: String) -> void:
	$Toast.push(title, detail)


func _forward(action: String, arg: String) -> void:
	command.emit(action, arg)


# Whatever you leave visible in the editor, this sets it correctly at runtime.
func show_state(game) -> void:
	for key in screens:
		var screen: Control = screens[key]
		screen.visible = key == game.state
		if screen.visible:
			screen.refresh(game)
	$HUD.visible = game.state in ["play", "perk", "pause"]


func refresh(game) -> void:
	$Flash.color.a = game.flash * 0.4 if game.save.flashes else 0.0
	$Fps.visible = game.save.show_fps
	if $Fps.visible:
		$Fps.text = "%d FPS" % Engine.get_frames_per_second()
	if $HUD.visible:
		$HUD.refresh(game)
	$BossWarning.refresh(game)
	if game.state == "over":
		$GameOver.animate(game)
