extends State

class_name SpecialGround

var landingLagTimer = null
var bReverseTimer = null
var bReverseFrames = 4.0

func _ready():
	super()
	landingLagTimer = Globals.create_timer("on_landingLag_timeout", "LandingLagTimer", self)
	character.currentHitBox = 1
	if !character.airGroundMoveTransition: 
		if character.applyLandingLag:
			create_landingLag_timer(character.applyLandingLag)
			character.applyLandingLag = null
#	else:
#		if character.bufferInvincibilityFrames > 0:
#			create_invincibility_timer(character.bufferInvincibilityFrames)
#			character.bufferInvincibilityFrames = 0
#	character.check_special_animation_steps()
				
func switch_to_current_state_again(transitionBufferedInput):
	self.transitionBufferedInput = transitionBufferedInput
				
func setup(change_state, transitionBufferedInput, animationPlayer, character):
	super.setup(change_state, transitionBufferedInput, animationPlayer, character)
	bufferedInput = character.moveTransitionBufferedInput
	bReverseTimer = Globals.create_timer("on_b_reverse_timeout", "bReverseTimer", self)
	
func manage_transition_buffered_input():
	match transitionBufferedInput:
		Globals.CharacterAnimations.UPSPECIAL:
			character.currentAttack = Globals.CharacterAnimations.UPSPECIAL
			play_attack_animation("upspecial")
		Globals.CharacterAnimations.DOWNSPECIAL:
			character.currentAttack = Globals.CharacterAnimations.DOWNSPECIAL
			play_attack_animation("downspecial")
		Globals.CharacterAnimations.SIDESPECIAL:
			character.currentAttack = Globals.CharacterAnimations.SIDESPECIAL
			play_attack_animation("sidespecial")
		Globals.CharacterAnimations.NSPECIAL:
			character.currentAttack = Globals.CharacterAnimations.NSPECIAL
			play_attack_animation("neutralspecial")
	transitionBufferedInput = null
	character.initialize_special_animation_steps()
	# Mecanicas/fisica: upspecial do chao continua como especial aereo
	# (senao o check_in_air cancelava a subida no primeiro frame).
	if character.currentAttack == Globals.CharacterAnimations.UPSPECIAL:
		character.change_state(Globals.CharacterState.SPECIALAIR, Globals.CharacterAnimations.UPSPECIAL)
		return
	character.disableInputDI = manage_disabled_inputDI()
	create_b_reverse_timer(bReverseFrames)
	
func manage_buffered_input():
	super.manage_buffered_input_ground()
	initialize_superarmour()
	character.disableInputDI = manage_disabled_inputDI()
	bufferedInput = null
	
func handle_input_disabled(_delta):
	if animationPlayer.is_playing():
		var animationFramesLeft = current_animation_frames_left()
		if animationFramesLeft <= character.bufferInputWindow\
		&& bufferedInput == null: 
			super.buffer_input()

func _physics_process(_delta):
	if !stateDone && !hitlagTimer.get_time_left():
		if transitionBufferedInput: 
			manage_transition_buffered_input()
			return
		handle_input_disabled(_delta)
		if character.disableInput:
			check_b_reverse()
			process_movement_physics(_delta)
			if check_in_air():
				# Mecanicas/fisica: especial de movimento continua no ar
				if character.currentAttack == Globals.CharacterAnimations.SIDESPECIAL and !character.airSpecialUsed:
					character.specialContinuing = true
					character.change_state(Globals.CharacterState.SPECIALAIR, Globals.CharacterAnimations.SIDESPECIAL)
					return
				if character.moveGroundAirTransition.has(character.currentAttack):
#					character.check_special_animation_steps()
					character.bufferInvincibilityFrames = invincibilityTimer.get_time_left()
					character.change_state(Globals.CharacterState.AIR)
					return
				else:
					character.disableInput = false
					character.change_state(Globals.CharacterState.AIR)
					return
			if character.airGroundMoveTransition:
				manage_air_ground_move_transition()
		else:
			if (abs(get_input_direction_x()) == 0 || character.jabCount > 0) \
			&& get_input_direction_y() == 0:
				character.currentAttack = Globals.CharacterAnimations.NSPECIAL
				play_attack_animation("neutralspecial")
			elif get_input_direction_y() < 0:
				character.currentAttack = Globals.CharacterAnimations.UPSPECIAL
				play_attack_animation("upspecial")
			elif get_input_direction_y() > 0:
				character.currentAttack = Globals.CharacterAnimations.DOWNSPECIAL
				play_attack_animation("downspecial")
			elif get_input_direction_x() > 0 && character.currentMoveDirection == Globals.MoveDirection.LEFT\
			|| get_input_direction_x() < 0 && character.currentMoveDirection == Globals.MoveDirection.RIGHT: 
				if character.currentMoveDirection != Globals.MoveDirection.RIGHT:
					character.currentMoveDirection = Globals.MoveDirection.RIGHT
				elif character.currentMoveDirection != Globals.MoveDirection.LEFT:
					character.currentMoveDirection = Globals.MoveDirection.LEFT
				character.mirror_areas()
				play_attack_animation("sidespecial")
				character.currentAttack = Globals.CharacterAnimations.SIDESPECIAL
			elif character.currentMoveDirection == Globals.MoveDirection.LEFT:
				play_attack_animation("sidespecial")
				character.currentAttack = Globals.CharacterAnimations.SIDESPECIAL
			elif character.currentMoveDirection == Globals.MoveDirection.RIGHT:
				play_attack_animation("sidespecial")
				character.currentAttack = Globals.CharacterAnimations.SIDESPECIAL
			character.initialize_special_animation_steps()
			character.disableInputDI = manage_disabled_inputDI()
			create_b_reverse_timer(bReverseFrames)
#			initialize_superarmour()
#			manage_disabled_inputDI()

func manage_air_ground_move_transition():
	character.disableInput = true

func create_landingLag_timer(waitTime):
	character.gravity = character.baseGravity
	inLandingLag = true
	character.disableInput = true
	character.disableInputDI = false
	Globals.start_timer(landingLagTimer, waitTime)
	
func on_landingLag_timeout():
	inLandingLag = false
	if !bufferedInput:
		character.applySideStepFrames = true
		character.change_state(Globals.CharacterState.GROUND)
	enable_player_input()

func check_b_reverse():
	if bReverseTimer.get_time_left():
		match character.currentMoveDirection: 
			Globals.MoveDirection.LEFT: 
				if Input.is_action_pressed(character.right):
					character.currentMoveDirection = Globals.MoveDirection.RIGHT
					character.mirror_areas()
					bReverseTimer.stop()
			Globals.MoveDirection.RIGHT: 
				if Input.is_action_pressed(character.left):
					character.currentMoveDirection = Globals.MoveDirection.LEFT
					character.mirror_areas()
					bReverseTimer.stop()
					
func create_b_reverse_timer(waitTime):
	Globals.start_timer(bReverseTimer, waitTime)

func on_b_reverse_timeout():
	pass
