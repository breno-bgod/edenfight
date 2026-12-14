extends State

class_name HelplessState

func setup(change_state, transitionBufferedInput, animationPlayer, character):
	super.setup(change_state, transitionBufferedInput, animationPlayer, character)
	# Mecanicas/fisica: helpless nao devolve o double jump
	character.jumpCount = character.availabelJumps
	reset_gravity()
	play_animation("helpless")
	character.edgeGrabShape.set_deferred("disabled", false)

func manage_buffered_input():
	manage_buffered_input_air()
	
func handle_input(_delta):
	process_disable_input_direction_influence(_delta)
	if Input.is_action_pressed(character.down) && !character.onSolidGround && character.velocity.y >= 0.0 && character.maxFallSpeed != character.maxFallSpeedFastFall:
		character.gravity = character.fastFallGravity
		character.maxFallSpeed = character.maxFallSpeedFastFall
	if character.velocity.y > 0 && get_input_direction_y() >= 0.5: 
		character.set_collision_mask_value(2,false)
	elif character.velocity.y > 0 && get_input_direction_y() < 0.5 && character.platformCollision == null && !character.platformCollisionDisabledTimer.get_time_left():
		character.set_collision_mask_value(2,true) 

func handle_input_disabled(_delta):
	if !bufferedInput:
		super.buffer_input()
	
func _physics_process(_delta):
	if !stateDone:
		handle_input(_delta)
		var solidGroundCollision = check_ground_platform_collision(character.platformCollisionDisabledTimer.get_time_left())
		if solidGroundCollision:
			character.onSolidGround = solidGroundCollision
			character.applyLandingLag = character.helplessLandingLag
			character.change_state(Globals.CharacterState.GROUND)
		
