extends MarginContainer

@onready var characterIcon = get_node("VBoxContainer/HBoxContainer/MarginContainer/CharacterIcon")
@onready var characterLogo = get_node("VBoxContainer/HBoxContainer/VBoxContainer/MarginContainer/MarginContainer/HBoxContainer/CharacterLogo")
@onready var characterNameLabel = get_node("VBoxContainer/HBoxContainer/VBoxContainer/CharacterName/CharacterNameLabel")
@onready var characterNameBg = get_node("VBoxContainer/HBoxContainer/VBoxContainer/CharacterName/CharacterNameBg")
@onready var stocksContainer = get_node("VBoxContainer/StocksContainer")
@onready var damagePercentLabel = get_node("VBoxContainer/HBoxContainer/VBoxContainer/MarginContainer/DamagePercent")

@onready var stocksTextureRect = preload("res://GameplayUI/StocksTextureRect.tscn")

var character = null
var essenceBar: ProgressBar = null
var essenceLabel: Label = null

# Called when the node enters the scene tree for the first time.
func _ready():
	set_label_name(character.characterName)
	# Icone do HUD tingido com a cor do jogador (identidade visual)
	set_character_icon(character.characterIcon, character.hudColor)
	set_character_logo(character.characterLogo)
	set_damage_percent(0.0)
	set_stocks(character.stocks)
	_build_essence_bar()

# Auditoria: barra da Essencia (sistema original do Eden Fight)
func _build_essence_bar():
	var vbox = get_node("VBoxContainer")
	essenceLabel = Label.new()
	essenceLabel.text = "ESSENCIA"
	essenceLabel.add_theme_font_size_override("font_size", 12)
	essenceLabel.modulate = Color(0.85, 0.9, 1.0)
	vbox.add_child(essenceLabel)
	essenceBar = ProgressBar.new()
	essenceBar.min_value = 0.0
	essenceBar.max_value = 1.0
	essenceBar.value = 0.0
	essenceBar.custom_minimum_size = Vector2(180, 12)
	essenceBar.show_percentage = false
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.13, 0.2, 0.9)
	bg.corner_radius_top_left = 4
	bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_left = 4
	bg.corner_radius_bottom_right = 4
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color(0.35, 0.75, 1.0)
	fill.corner_radius_top_left = 4
	fill.corner_radius_top_right = 4
	fill.corner_radius_bottom_left = 4
	fill.corner_radius_bottom_right = 4
	essenceBar.add_theme_stylebox_override("background", bg)
	essenceBar.add_theme_stylebox_override("fill", fill)
	vbox.add_child(essenceBar)

func set_essence(fraction: float):
	if essenceBar == null:
		return
	essenceBar.value = clampf(fraction, 0.0, 1.0)
	var fill = essenceBar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill != null:
		# Cheia = dourada (especial potencializado pronto)
		fill.bg_color = Color(1.0, 0.8, 0.25) if fraction >= 1.0 else Color(0.35, 0.75, 1.0)
	if essenceLabel != null:
		essenceLabel.modulate = Color(1.0, 0.85, 0.35) if fraction >= 1.0 else Color(0.85, 0.9, 1.0)

func setup(character):
	self.character = character

func set_label_name(charName):
	characterNameLabel.text = "[center]"+charName+"[/center]"
func set_character_icon(iconTexture, color):
	characterIcon.set_texture(iconTexture)
	characterIcon.set_modulate(color)
	
func set_character_logo(logoTexture):
	characterLogo.set_texture(logoTexture)
	
func set_damage_percent(damagePercent):
	# Auditoria: % inteira com rampa de cor (branco -> laranja -> vermelho)
	damagePercentLabel.text = "[center]"+str(int(round(damagePercent)))+"%[/center]"
	var t = clampf(damagePercent / 150.0, 0.0, 1.0)
	var c = Color(1, 1, 1).lerp(Color(1.0, 0.55, 0.2), clampf(t * 2.0, 0.0, 1.0)).lerp(Color(0.95, 0.15, 0.1), clampf((t - 0.5) * 2.0, 0.0, 1.0))
	damagePercentLabel.modulate = c
func set_stocks(stocks):
	for i in stocks:
		var newStock = stocksTextureRect.instantiate()
		stocksContainer.add_child(newStock)
	
func remove_stock():
	var allStocks = stocksContainer.get_children()
	# Auditoria: sem icone restante (ex.: stocks acima dos icones
	# criados), nao quebra com queue_free em Nil
	if !allStocks.is_empty():
		allStocks.back().queue_free()
