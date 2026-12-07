## Root of the user interface. Shows the screen that matches [member Run.state], forwards button presses from the screens as [signal command], and updates the HUD, flash, FPS counter and boss warning each frame.
extends CanvasLayer

## Emitted when any child screen sends a command. [param action] is the command name and [param arg] its argument, passed on unchanged from the screen.
signal command(action: String, arg: String)

## Maps each [member Run.state] name to the full-screen control shown for it. Every screen must have a [code]refresh(game)[/code] method.
@onready var screens := {"title": $MainMenu, "armory": $Armory, "upgrades": $Upgrades,
	"settings": $Settings, "talents": $Talents, "achievements": $Achievements,
	"perk": $PerkScreen, "pause": $PauseMenu, "over": $GameOver,
	"modes": $ModeSelect, "brief": $ModeBrief, "story": $StoryMap, "dialog": $StoryDialog,
	"account": $Account, "leaderboard": $Leaderboard, "friends": $Friends,
	"more": $More, "credits": $Credits, "perks": $PerkCodex, "fuse": $FuseScreen, "lab": $LabScreen, "curses": $Curses, "skins": $Skins}


## Connects the [signal command] signal of every child that has one to [method _forward].
func _ready() -> void:
	for child in get_children():
		if child.has_signal("command"):
			child.command.connect(_forward)


## Queues a toast message with [param title] and [param detail], for example an unlock.
func notify(title: String, detail: String) -> void:
	$Toast.push(title, detail)


## Re-emits a child's command as this node's own [signal command].
func _forward(action: String, arg: String) -> void:
	command.emit(action, arg)


## Shows only the screen that matches [member Run.state] and refreshes it with [param game]; hides the others. Also shows the HUD during play, perk choice, fusion and pause. Whatever is left visible in the editor, this sets it correctly at runtime.
func show_state(game) -> void:
	for key in screens:
		var screen: Control = screens[key]
		screen.visible = key == Run.state
		if screen.visible:
			screen.refresh(game)
	$HUD.visible = Run.state in ["play", "perk", "pause", "fuse", "lab"]


## Called every frame. Updates the screen flash, the FPS label, the HUD, the boss warning and, on the game over screen, its fade-in animation.
func refresh(game) -> void:
	$Flash.color.a = Run.flash * 0.4 if Save.flashes else 0.0
	$Fps.visible = Save.show_fps
	if $Fps.visible:
		$Fps.text = "%d FPS" % Engine.get_frames_per_second()
	if $HUD.visible:
		$HUD.refresh(game)
	$BossWarning.refresh(game)
	if Run.state == "over":
		$GameOver.animate(game)
