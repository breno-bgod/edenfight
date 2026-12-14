extends VBoxContainer

func set_label(value):
	var statLabel = get_node("MarginContainer/HBoxContainer/StatLabel")
	statLabel.text = str(value)
func set_value(value):
	var statValue = get_node("MarginContainer2/HBoxContainer/StatValue")
	statValue.text = str(value)