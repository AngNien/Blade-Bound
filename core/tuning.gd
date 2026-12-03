## Numbers to tune the feel of the game. Open [code]core/tuning.tscn[/code] and select the Tuning node to change them in the Inspector. Anyone can read them, like [code]Tuning.slowmo[/code].
extends Node

@export_group("Throwing")
## Base radius of the blade in pixels, before perks add width.
@export var blade_radius := 14.0
## Drag length in pixels below which a throw has its shortest range.
@export var min_drag := 24.0
## Drag length in pixels that gives full range at normal aim sensitivity.
@export var max_drag := 240.0
## A drag shorter than this (in pixels) always aims exactly where it points. Rotation sensitivity applies to how much you turn once you have dragged this far.
@export var aim_lock_drag := 60.0
## Shortest throw distance in pixels.
@export var min_range := 160.0
## Longest throw distance in pixels before perks and upgrades.
@export var base_max_range := 700.0
## Blade flight speed in pixels per second before perks and upgrades.
@export var base_blade_speed := 2400.0
## Seconds before the next throw after a landing that killed something, or when nothing was left to hit.
@export var throw_cooldown := 0.12
@export_group("Safety and miss penalty")
## Seconds of invulnerability after a throw that killed something.
@export var iframe_kill := 0.50
## Seconds of invulnerability after a throw that hit nothing.
@export var iframe_miss := 0.12
## Seconds of recharge after a miss, before the stacking penalty.
@export var miss_recharge := 1.1
## Extra recharge seconds added for each miss in a row.
@export var miss_stack := 0.35
## The most misses in a row that add to [member miss_stack].
@export var max_miss_stack := 3
## While a boss is alive, blinking is how you dodge: the first throws that hit
## nothing cost only this.
@export var boss_dodge_recharge := 0.3
## How many throws in a row can hit nothing before they count as misses.
@export var boss_free_dodges := 3
@export_group("Focus and combo")
## Game speed while aiming, where 1.0 is normal speed.
@export var slowmo := 0.30
## Focus used per second while aiming. Focus runs from 0 to 1.
@export var focus_drain := 0.60
## Focus gained per second while not aiming.
@export var focus_regen := 0.25
## Focus gained for each kill.
@export var focus_per_kill := 0.14
## Seconds a combo lasts without a kill, before perks and talents.
@export var base_combo_time := 2.4
@export_group("Blasts")
## Radius in pixels of the landing shockwave before perks.
@export var base_shock_radius := 55.0
## Blast radius in pixels of a bomb.
@export var bomb_radius := 135.0
## Seconds before a bomb explodes.
@export var bomb_fuse := 0.9
@export_group("Boss warning")
## Seconds the big boss alert stays up.
@export var boss_warning_duration := 3.6
