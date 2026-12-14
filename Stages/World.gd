extends Node2D

class_name CurrentStage

# Fallback (Stage1 aberto direto, sem selecao): Knight (P1) vs Rogue
# (P2), os dois personagens de teste da auditoria. O Sandbag continua
# selecionavel como boneco de treino.
@onready var characterKnight = preload("res://Characters/Knight/Knight.tscn")
@onready var characterRogue = preload("res://Characters/Rogue/Rogue.tscn")

@onready var gameplayGUI = get_node("GameplayGUI")

var characterList = []

@onready var spawnPoints = get_node("SpawnPoints").get_children()
@onready var multiTargetCamera = preload("res://MultiTargetCamera2D.tscn")

var gameStartTimer = null


#var characters = [$Mario, $Dark_Mario]
# Called when the node enters the scene tree for the first time.
func _ready():
	Globals.currentStage = self
	characterList = Globals.smashCharacters
	print(Globals.smashCharacters)
	if characterList.is_empty():
		spawn_characters()
	else:
		add_character_to_stage()
	setup_gui()
	add_child(preload("res://Stages/PauseOverlay.gd").new())
	# Laboratorio de mecanicas (F1 hitboxes, F2 dados, F3 CPU) — desligado por padrao
	add_child(preload("res://Stages/LabOverlay.gd").new())
	add_child(preload("res://Stages/StageBackground.gd").new())
	gameStartTimer = Globals.create_timer("on_gameStart_timeout", "GameStartTimer", self)
	create_gamestart_timer()
	var newMultiTargetCamera = multiTargetCamera.instantiate()
	add_child(newMultiTargetCamera)
	newMultiTargetCamera.setup_multitarget_camera(characterList)
	
func set_up_stage():
	pass
	
func add_character_to_stage():
	var spawnPosition = 0
	for character in characterList:
		self.add_child(character)
		character.global_position = spawnPoints[spawnPosition].global_position
		# Auditoria (pedido do Breno): rivais nascem um de frente para o
		# outro — virados para o centro do estagio, visual 3D alinhado.
		character.face_toward_x(Globals.centerStage.global_position.x, true)
		spawnPosition += 1
	
func setup_controls_characters(character, globalControls):
	character.up = globalControls.get("up")
	character.down = globalControls.get("down")
	character.left = globalControls.get("left")
	character.right = globalControls.get("right")
	character.shield = globalControls.get("shield")
	character.jump = globalControls.get("jump")
	character.attack = globalControls.get("attack")
	character.shield = globalControls.get("shield")
	character.grab = globalControls.get("grab")
	character.special = globalControls.get("special")
	
func spawn_characters():
	# Auditoria: controles corrigidos (antes o da esquerda respondia ao
	# P2 e o da direita ao P1) e stocks padrao de 3.
	var char1 = characterKnight.instantiate()
	self.add_child(char1)
	char1.global_position = spawnPoints[0].global_position
	char1.face_toward_x(Globals.centerStage.global_position.x, true)
	char1.set_name("Knight")
	char1.characterName = "Knight"
	char1.stocks = Globals.DEFAULT_STOCKS
	characterList.append(char1)
	char1.characterControls = Globals.controlsP1
	char1.resultData.resultdata_setup(char1.get_name(), 1, char1.stocks)
	setup_controls_characters(char1, Globals.controlsP1)
	var char2 = characterRogue.instantiate()
	self.add_child(char2)
	char2.global_position = spawnPoints[1].global_position
	char2.face_toward_x(Globals.centerStage.global_position.x, true)
	char2.set_name("Rogue")
	char2.characterName = "Rogue"
	char2.stocks = Globals.DEFAULT_STOCKS
	characterList.append(char2)
	char2.characterControls = Globals.controlsP2
	char2.resultData.resultdata_setup(char2.get_name(), 2, char2.stocks)
	setup_controls_characters(char2, Globals.controlsP2)
	
func setup_gui():
	for character in characterList: 
		character.characterGUI = gameplayGUI.add_character(character)


func create_gamestart_timer():
	Globals.start_timer(gameStartTimer, Globals.gameStartFrames)
	gameplayGUI.gameStartOverlay.gameStartTimer = gameStartTimer
	
func on_gameStart_timeout():
	gameplayGUI.set_timer(Globals.roundTime)
	for character in characterList:
		character.start_game()
