extends State

class_name RespawnState

@onready var revivalPlatform = preload("res://RevivalPlatform/RevivalPlatform.tscn")
var tempRevivalPlatform = null

var respawnTimer = null
var respawnFrames = 40.0
var respawnInvincibilityFrames = 300.0
var respawnPlatformTimer = null
# Auditoria: plataforma de respawn dura 5s (era 100f ~1.7s, apressado)
var respawnPlatformFrames = 300.0

func _ready():
	super()
	create_respawn_timer(respawnFrames)
	create_invincibility_timer(respawnInvincibilityFrames)
	tempRevivalPlatform = revivalPlatform.instantiate()
	character.add_child(tempRevivalPlatform)
	tempRevivalPlatform.position.y += character.get_character_size().y/3
	character.bufferInvincibilityFrames = 120.0
	
func setup(change_state, transitionBufferedInput, animationPlayer, character):
	super.setup(change_state, transitionBufferedInput, animationPlayer, character)
	character.reset_all()
	# Auditoria: respawnPositions sao LOCAIS ao CenterStage; somar a
	# posicao global dele (antes o respawn caia em (200..500,-1000),
	# colado na blast zone superior).
	character.global_position = Globals.centerStage.global_position + Globals.centerStage.respawnPositions[Globals.respawningCharacters.find(character)]
	# Auditoria (pedido do Breno): no respawn nasce virado para o
	# centro do estagio, com o visual 3D acompanhando sem giro tardio.
	character.face_toward_x(Globals.centerStage.global_position.x, true)
	respawnTimer = Globals.create_timer("on_respawn_timeout", "RespawnTimer", self)
	respawnPlatformTimer = Globals.create_timer("on_respawnPlatform_timeout", "RespawnPlatformTimer", self)
	character.disableInput = true
	Globals.respawningCharacters.append(character)
	
func handle_input(_delta): 
	if Input.is_action_just_pressed(character.down):
		tempRevivalPlatform.queue_free()
		character.change_state(Globals.CharacterState.AIR)
	elif Input.is_action_just_pressed(character.jump):
		tempRevivalPlatform.queue_free()
		character.change_state(Globals.CharacterState.AIR)
		double_jump_handler()
	elif Input.is_action_just_pressed(character.attack):
		tempRevivalPlatform.queue_free()
		character.change_state(Globals.CharacterState.ATTACKAIR)
	elif Input.is_action_just_pressed(character.special):
		tempRevivalPlatform.queue_free()
		character.change_state(character.change_to_special_state())
	elif Input.is_action_just_pressed(character.grab):
		tempRevivalPlatform.queue_free()
		character.change_state(Globals.CharacterState.AIRDODGE)
	elif Input.is_action_just_pressed(character.left):
		tempRevivalPlatform.queue_free()
		character.change_state(Globals.CharacterState.AIR)
	elif Input.is_action_just_pressed(character.right):
		tempRevivalPlatform.queue_free()
		character.change_state(Globals.CharacterState.AIR)
		
func _physics_process(_delta):
	if !stateDone: 
		if !character.disableInput:
			handle_input(_delta)
	
func create_respawn_timer(waitTimer):
	Globals.start_timer(respawnTimer, waitTimer)
	
func on_respawn_timeout():
	play_animation("idle")
	# Auditoria: desce ate pairar sobre o palco (plataforma de
	# revival ~80px acima do chao). O tween fixo de +1000 enterrava
	# o personagem no piso (origem y=592, abaixo do topo 560).
	var hover_y = Globals.centerStage.global_position.y - 152.0
	# Mecanicas/fisica: descida fixa de 45f (era ~125f, derivada do timer)
	await character.tween_global_position(Vector2(character.global_position.x, hover_y), 45.0/60.0).finished
	character.disableInput = false
	create_respawn_platform_timer(respawnPlatformFrames)

# Mecanicas/fisica: invencivel durante TODA a plataforma (antes a
# invencibilidade de 300f expirava com a plataforma ainda ativa).
func on_invincibility_timeout():
	character.enable_disable_hurtboxes(false)

func create_respawn_platform_timer(waitTime):
	Globals.start_timer(respawnPlatformTimer, waitTime)
	
func on_respawnPlatform_timeout():
	tempRevivalPlatform.queue_free()
	character.change_state(Globals.CharacterState.AIR)
