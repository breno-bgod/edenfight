extends Node

# characterDataGetter do Bruto (base de teste de mecanicas do Eden Fight).
# Visual final pendente: o Breno ainda vai planejar os personagens.
# Implementa a interface que CharacterButton/UIControl/Globals esperam de
# cada personagem em res://Characters/<Nome>/characterDataGetter.gd.
# Os getters originais (Mario/Link) foram removidos no import do upstream.

const CHARACTER_NAME = "Bruto (teste)"
const INSTANCE_PATH = "res://Characters/Bruto/Bruto.tscn"

# Paleta de cores (skins). Cores em uso ficam indisponiveis para os outros.
var availableColors = [
	Color(1, 1, 1, 1),
	Color(0.9, 0.25, 0.25, 1),
	Color(0.25, 0.45, 0.95, 1),
	Color(0.3, 0.85, 0.35, 1),
	Color(0.95, 0.8, 0.25, 1),
	Color(0.7, 0.35, 0.9, 1),
	Color(0.95, 0.55, 0.2, 1),
	Color(0.3, 0.85, 0.85, 1),
]
var takenColors = []
var playersOnButtons = 0

func get_character_name():
	return CHARACTER_NAME

func get_character_icon():
	return load("res://icon.png")

func get_character_logo():
	return load("res://icon.png")

func get_instance_path():
	return load(INSTANCE_PATH)

func get_first_availavle_color():
	for color in availableColors:
		if !takenColors.has(color):
			takenColors.append(color)
			return color
	return availableColors[0]

func get_next_color(currentColor):
	var idx = availableColors.find(currentColor)
	for step in range(1, availableColors.size() + 1):
		var candidate = availableColors[(idx + step) % availableColors.size()]
		if !takenColors.has(candidate):
			takenColors.erase(currentColor)
			takenColors.append(candidate)
			return candidate
	return currentColor

func get_previous_color(currentColor):
	var idx = availableColors.find(currentColor)
	for step in range(1, availableColors.size() + 1):
		var candidate = availableColors[(idx - step) % availableColors.size()]
		if !takenColors.has(candidate):
			takenColors.erase(currentColor)
			takenColors.append(candidate)
			return candidate
	return currentColor

func increase_players_on_buttons():
	playersOnButtons += 1

func decrease_players_on_buttons(color):
	playersOnButtons = max(playersOnButtons - 1, 0)
	takenColors.erase(color)

func on_charactercontainer_delete(color):
	takenColors.erase(color)
