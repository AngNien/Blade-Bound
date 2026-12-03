## A warning ring shown where an enemy is about to appear. It counts down and then the wave director spawns the enemy.
extends Node2D

## The enemy scene to spawn when the countdown ends.
var enemy_scene: PackedScene
## Seconds until the enemy spawns. The marker is only visible during the last 0.8 seconds.
var time_left := 1.0
## Whether the enemy spawned here is an elite.
var elite := false


## Places the marker at [param at] for [param scene], hidden, with [param delay] seconds until the spawn.
func setup(scene: PackedScene, at: Vector2, delay: float) -> void:
	enemy_scene = scene
	position = at
	time_left = delay
	visible = false


## Advances the countdown by [param dt] seconds and shrinks and brightens the ring as the spawn nears.
func tick(dt: float) -> void:
	time_left -= dt
	visible = time_left < 0.8
	var progress := clampf(1.0 - time_left / 0.8, 0.0, 1.0)
	$Ring.scale = Vector2.ONE * (1.0 - 0.5 * progress)
	modulate.a = 0.25 + 0.75 * progress
