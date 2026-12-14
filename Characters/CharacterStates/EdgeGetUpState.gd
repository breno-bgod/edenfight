extends State

class_name EdgeGetUpState
var rollGetUpVelocity = 650
var normalGetUpVelocity = 0
var attackgetUpVelocity = 400
var jumpGetUpVelocity = 0
var tempGetUpType = null

func _ready():
	super()
	var direction = 1
	if character.currentMoveDirection == Globals.MoveDirection.LEFT: 
		direction = -1
	manage_edge_getup_animation(character.getUpType, character.characterTargetGetUpPosition, direction)
	character.getUpType = null
	character.canGetEdgeInvincibility = true
	
func setup(change_state, transitionBufferedInput, animationPlayer, character):
	super.setup(change_state, transitionBufferedInput, animationPlayer, character)
	character.airTime = 0
	character.airdodgeAvailable = true

func manage_buffered_input_air():
	if bufferedInput == Globals.CharacterAnimations.JUMP:
		character.change_state(Globals.CharacterState.AIR)
		bufferedInput = null
	else:
		super.manage_buffered_input_air()

func manage_buffered_input():
	if tempGetUpType == Globals.CharacterAnimations.LEDGEJUMPGETUP:
		manage_buffered_input_air()
	else:
		manage_buffered_input_ground()

func manage_edge_getup_animation(getUpType, targetPosition, direction):
	character.snappedEdge = null
	character.getUpType = getUpType
	tempGetUpType = getUpType
	match getUpType: 
		Globals.CharacterAnimations.LEDGEROLLGETUP:
			character.velocity.x = direction*normalGetUpVelocity
			character.onEdge = false
			character.tween_global_position(targetPosition, float(character.rollGetupInvincibilityFrames)/60)
			play_animation("roll_getup")
		Globals.CharacterAnimations.LEDGENORMALGETUP:
			character.velocity.x = direction*rollGetUpVelocity
			character.onEdge = false
			character.tween_global_position(targetPosition, float(character.normalGetupInvincibilityFrames)/60)
			play_animation("normal_getup")
		Globals.CharacterAnimations.LEDGEATTACKGETUP:
			character.velocity.x = direction*attackgetUpVelocity
			character.onEdge = false
			character.tween_global_position(targetPosition, float(character.attackGetupInvincibilityFrames)/60)
			play_attack_animation("ledgeAttack_getup")
			character.currentAttack = Globals.CharacterAnimations.LEDGEATTACKGETUP
		Globals.CharacterAnimations.LEDGEJUMPGETUP:
			character.velocity.x = direction*attackgetUpVelocity
			character.onEdge = false
			character.tween_global_position(targetPosition, float(character.attackGetupInvincibilityFrames)/60)
			play_attack_animation("jump_getup")
	
func handle_input(_delta):
	pass

func handle_input_disabled(_delta):
	if !bufferedInput:
		super.buffer_input()

func _physics_process(_delta):
	if !stateDone:
		if character.disableInput:
			handle_input_disabled(_delta)
		else:
			handle_input(_delta)
		character.set_velocity(character.velocity)
		# TODOConverter3To4 looks that snap in Godot 4 is float, not vector like in Godot 3 - previous value `Vector2.DOWN`
		character.set_up_direction(Vector2.UP)
		character.set_floor_stop_on_slope_enabled(true)
		character.move_and_slide()
		character.velocity = character.velocity
	#	process_movement_physics(_delta)
