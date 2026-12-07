## The fusion screen. Lists your perk slots and the fusions you can make now. Fusing two perks sets both back to level 0 and frees their slots, but they keep [constant Data.FUSE_BONUS] levels each through the fusion. You can also keep your perks and fuse later from the pause menu.
extends Control

## Emitted to ask the game to run [param action] with [param arg]: [code]"fuse"[/code] with a fusion id, or [code]"fuse_skip"[/code].
signal command(action: String, arg: String)

## Index of the first fusion shown, when more are open than there are option cards.
var page := 0
## Tween that keeps the options disabled for a short time after the screen is shown.
var delay: Tween


## Connects every option's [signal FusionOption.picked] signal to [method _on_picked].
func _ready() -> void:
	for option in $Options.get_children():
		option.picked.connect(_on_picked)


## Fills the slots, the open fusions and the list of fusions made in this run. The game argument is unused.
func refresh(_game) -> void:
	var held: Array = Run.perks.keys().filter(func(id): return Run.taken(id) > 0)
	var slots := $Slots.get_children()
	for i in slots.size():
		slots[i].refresh(held[i] if i < held.size() else "")
	$SlotsLabel.text = "YOUR PERKS  %d / %d" % [held.size(), Data.PERK_SLOTS]
	var open: Array = Run.open_fusions()
	var options := $Options.get_children()
	if page >= open.size():
		page = 0
	for i in options.size():
		var index := page + i
		options[i].visible = index < open.size()
		if options[i].visible:
			options[i].refresh(open[index])
			options[i].disabled = true
	$ReadyLabel.text = "READY TO FUSE  (%d)" % open.size() if not open.is_empty() else "NO FUSION READY"
	$Empty.visible = open.is_empty()
	$MoreButton.visible = open.size() > options.size()
	$MoreButton.text = "MORE  %d-%d / %d" % [page + 1, mini(page + options.size(), open.size()), open.size()]
	$Made.text = "FUSED THIS RUN: " + ", ".join(Run.fusions.map(func(id): return Data.fusions[id]["name"])) if not Run.fusions.is_empty() else ""
	$KeepButton.text = "KEEP PERKS" if not open.is_empty() else "BACK"
	# A short delay stops accidental picks.
	if delay:
		delay.kill()
	delay = create_tween()
	delay.tween_interval(0.35)
	delay.tween_callback(_enable_options)


## Enables the option cards once the pick delay has passed.
func _enable_options() -> void:
	for option in $Options.get_children():
		option.disabled = false


## Called when a fusion is picked; emits [signal command] with [code]"fuse"[/code] and the fusion [param id].
func _on_picked(id: String) -> void:
	command.emit("fuse", id)


## Shows the next page of open fusions.
func _on_more_pressed() -> void:
	page += $Options.get_child_count()
	refresh(null)


## Leaves without fusing; emits [signal command] with [code]"fuse_skip"[/code].
func _on_keep_pressed() -> void:
	page = 0
	command.emit("fuse_skip", "")
