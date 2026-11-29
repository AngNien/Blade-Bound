extends Panel

# "kind" is "friend", "incoming" or "outgoing".
signal chosen(kind: String, first: bool, person: Dictionary)

var kind := "friend"
var person := {}


func setup(new_kind: String, new_person: Dictionary) -> void:
	kind = new_kind
	person = new_person
	$Name.text = person["name"]
	$FirstButton.visible = kind == "incoming"
	var labels := {"friend": "REMOVE", "incoming": "DECLINE", "outgoing": "CANCEL"}
	$SecondButton.text = labels[kind]


# A plain line of text, used for section headings.
func setup_heading(text: String) -> void:
	$Name.text = text
	$Name.size.x = 600.0
	$FirstButton.hide()
	$SecondButton.hide()
	self_modulate.a = 0.0


func _on_first_pressed() -> void:
	chosen.emit(kind, true, person)


func _on_second_pressed() -> void:
	chosen.emit(kind, false, person)
