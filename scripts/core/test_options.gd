# Editor testing only (see scenes/test_options.tscn). A run with any of these set
# is NOT saved. They do nothing in an exported game.
extends Node

@export_group("Debug (editor testing)")
@export var skip_menu := false
@export var invincible := false
@export_range(1, 100) var start_wave := 1
## Drag an enemy or boss scene here to fight only that.
@export var sandbox_enemy: PackedScene
@export_range(1, 20) var sandbox_count := 3
@export_enum("saved", "aether", "viper", "phantom", "sunburst", "executioner", "storm", "frost", "gravity", "twin", "reaper", "detonator") var test_blade := "saved"
## Example: add key "orbit" (String) with value 5 (int). Keys are in data.gd.
@export var test_perk_levels: Dictionary = {}
## Opens every story level. Runs are not saved while this is on.
@export var unlock_story := false
