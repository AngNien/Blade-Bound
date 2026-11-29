# Shows unlock messages one after another.
extends Control

const SHOW_TIME := 2.2

var queue: Array = []
var time_left := 0.0


func _ready() -> void:
	hide()


func push(title: String, detail: String) -> void:
	queue.append([title, detail])


func _process(delta: float) -> void:
	if time_left > 0.0:
		time_left -= delta
		modulate.a = clampf(time_left * 3.0, 0.0, 0.95)
		return
	if queue.is_empty():
		hide()
		return
	var message: Array = queue.pop_front()
	$Title.text = message[0]
	$Detail.text = message[1]
	time_left = SHOW_TIME
	modulate.a = 0.95
	show()
