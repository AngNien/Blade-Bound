## Shows unlock messages one after another, each fading out after [constant SHOW_TIME] seconds.
extends Control

## How long, in seconds, each message stays on screen.
const SHOW_TIME := 2.8

## Messages waiting to be shown, each as a [code][title, detail][/code] pair.
var queue: Array = []
## Seconds left for the message being shown; [code]0[/code] when none is visible.
var time_left := 0.0


## Hides the toast until a message arrives.
func _ready() -> void:
	hide()


## Adds a message with [param title] and [param detail] to the end of the [member queue].
func push(title: String, detail: String) -> void:
	queue.append([title, detail])


## Fades out the current message, then shows the next queued one, or hides the toast when the queue is empty.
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
