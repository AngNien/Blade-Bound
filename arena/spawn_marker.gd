extends Node2D

var enemy_scene: PackedScene
var time_left := 1.0
var elite := false


func setup(scene: PackedScene, at: Vector2, delay: float) -> void:
	enemy_scene = scene
	position = at
	time_left = delay
	visible = false


func tick(dt: float) -> void:
	time_left -= dt
	visible = time_left < 0.8
	var progress := clampf(1.0 - time_left / 0.8, 0.0, 1.0)
	$Ring.scale = Vector2.ONE * (1.0 - 0.5 * progress)
	modulate.a = 0.25 + 0.75 * progress
