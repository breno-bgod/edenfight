extends State

class_name HitStunGroundState
var hitStunGroundFrames = 25
var lyingFrames = 0
#
func _ready():
	super()
	# Auditoria: hitstun no chao usa o valor calculado do golpe
	# (backUpHitStunTime), nao um fixo de 25f.
	create_hitStun_timer(maxi(character.backUpHitStunTime, 5))

func setup(change_state, transitionBufferedInput, animationPlayer, character):
	super.setup(change_state, transitionBufferedInput, animationPlayer, character)
	character.airTime = 0
	character.disabledEdgeGrab = false
	character.jumpCount = 0
#	character.velocity = Vector2.ZERO


func handle_input(_delta):
	if Input.is_action_just_pressed(character.attack):
		character.getUpType = Globals.CharacterAnimations.ATTACKGETUP
		character.change_state(Globals.CharacterState.GETUP)
	elif Input.is_action_just_pressed(character.up):
		character.getUpType = Globals.CharacterAnimations.NORMALGETUP
		character.change_state(Globals.CharacterState.GETUP)
	elif Input.is_action_just_pressed(character.left):
		character.getUpType = Globals.CharacterAnimations.ROLLGETUP
		if character.currentMoveDirection != Globals.MoveDirection.LEFT:
			character.currentMoveDirection = Globals.MoveDirection.LEFT
			character.mirror_areas()
		character.velocity.x = -400
		character.change_state(Globals.CharacterState.GETUP)
	elif Input.is_action_just_pressed(character.right):
		character.getUpType = Globals.CharacterAnimations.ROLLGETUP
		if character.currentMoveDirection != Globals.MoveDirection.RIGHT:
			character.currentMoveDirection = Globals.MoveDirection.RIGHT
			character.mirror_areas()
		character.velocity.x = 400
		character.change_state(Globals.CharacterState.GETUP)

func handle_input_disabled(_delta):
	pass

func _physics_process(_delta):
	if !stateDone:
		process_movement_physics(_delta)
		if !character.disableInput:
			handle_input(_delta)
			if character.pushingCharacter:
				if check_in_air():
					character.disableInput = false
					character.change_state(Globals.CharacterState.AIR)
			# Auditoria: knockdown (tumble) sem input levanta sozinho
			# apos ~30f deitado, como no genero.
			if !character.shortHitStun:
				lyingFrames += 1
				if lyingFrames > 30:
					character.getUpType = Globals.CharacterAnimations.NORMALGETUP
					character.change_state(Globals.CharacterState.GETUP)
