# Numbers to tune the feel of the game. Open scenes/tuning.tscn and select the
# Tuning node to change them in the Inspector. Anyone can read them: Tuning.slowmo.
extends Node

@export_group("Throwing")
@export var blade_radius := 14.0
@export var min_drag := 24.0
@export var max_drag := 240.0
# A drag shorter than this always aims exactly where it points. Rotation
# sensitivity applies to how much you turn once you have dragged this far.
@export var aim_lock_drag := 60.0
@export var min_range := 160.0
@export var base_max_range := 700.0
@export var base_blade_speed := 2400.0
@export var throw_cooldown := 0.12
@export_group("Safety and miss penalty")
@export var iframe_kill := 0.50
@export var iframe_miss := 0.12
@export var miss_recharge := 1.1
@export var miss_stack := 0.35
@export var max_miss_stack := 3
## While a boss is alive, blinking is how you dodge: the first throws that hit
## nothing cost only this.
@export var boss_dodge_recharge := 0.3
## How many throws in a row can hit nothing before they count as misses.
@export var boss_free_dodges := 3
@export_group("Focus and combo")
@export var slowmo := 0.30
@export var focus_drain := 0.60
@export var focus_regen := 0.25
@export var focus_per_kill := 0.14
@export var base_combo_time := 2.4
@export_group("Blasts")
@export var base_shock_radius := 55.0
@export var bomb_radius := 135.0
@export var bomb_fuse := 0.9
@export_group("Boss warning")
## Seconds the big boss alert stays up.
@export var boss_warning_duration := 3.6
