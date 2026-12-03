## Editor testing options (see [code]core/test_options.tscn[/code]). A run with any of these set is NOT saved. They do nothing in an exported game.
extends Node

@export_group("Debug (editor testing)")
## If [code]true[/code], starts a run right away instead of showing the title screen.
@export var skip_menu := false
## If [code]true[/code], the player cannot be hurt.
@export var invincible := false
## Wave an endless run starts on. Any value above 1 also starts a run straight away.
@export_range(1, 100) var start_wave := 1
## Drag an enemy or boss scene here to fight only that.
@export var sandbox_enemy: PackedScene
## How many copies of [member sandbox_enemy] are sent when it is set.
@export_range(1, 20) var sandbox_count := 3
## Blade id to use instead of the equipped one, or [code]"saved"[/code] to use the equipped blade.
@export_enum("saved", "aether", "viper", "phantom", "sunburst", "executioner", "storm", "frost", "gravity", "twin", "reaper", "detonator") var test_blade := "saved"
## Example: add key "orbit" (String) with value 5 (int). Keys are in data.gd.
@export var test_perk_levels: Dictionary = {}
## Opens every story level. Runs are not saved while this is on.
@export var unlock_story := false
