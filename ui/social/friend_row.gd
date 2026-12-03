## One row of the friends list: a person with action buttons, or a plain section heading.
extends Panel

## Emitted when a row button is pressed. [param kind] is [code]"friend"[/code], [code]"incoming"[/code] or [code]"outgoing"[/code]; [param first] is [code]true[/code] for the first button (accept) and [code]false[/code] for the second; [param person] is the row's data.
signal chosen(kind: String, first: bool, person: Dictionary)

## Kind of the row: [code]"friend"[/code], [code]"incoming"[/code] or [code]"outgoing"[/code].
var kind := "friend"
## Data of the person shown, as given to [method setup].
var person := {}


## Sets the row to [param new_kind] and [param new_person]. Shows the name, the first button only for incoming requests, and a second button labelled REMOVE, DECLINE or CANCEL by kind.
func setup(new_kind: String, new_person: Dictionary) -> void:
	kind = new_kind
	person = new_person
	$Name.text = person["name"]
	$FirstButton.visible = kind == "incoming"
	var labels := {"friend": "REMOVE", "incoming": "DECLINE", "outgoing": "CANCEL"}
	$SecondButton.text = labels[kind]


## A plain line of text, used for section headings. Shows [param text] with no buttons and no panel background.
func setup_heading(text: String) -> void:
	$Name.text = text
	$Name.size.x = 600.0
	$FirstButton.hide()
	$SecondButton.hide()
	self_modulate.a = 0.0


## Emits [signal chosen] for the first button.
func _on_first_pressed() -> void:
	chosen.emit(kind, true, person)


## Emits [signal chosen] for the second button.
func _on_second_pressed() -> void:
	chosen.emit(kind, false, person)
