extends Node2D

class_name State

var change_state
var animationPlayer
var character = null
var stateDone = false
#smash Attack 
var smashAttackTimer = null
var smashAttackInputFrames = 5.0
#shorthop 
var shortHopTimer = null
var shortHop = false
var shortHopWaitTime = 3.0
var inMovementLag = false
#buffer 
var bufferedInput = null
var bufferedAnimation = null
#invincibility 
var invincibilityTimer = null
var invincibilityFrames
#hitlag 
var hitlagTimer = null
var hitlagAttackedTimer = null
# Posicao da animacao ao pausar (hitlag). No Godot 3, stop(false)+play()
# retomava do mesmo ponto; no Godot 4, play() apos pause() pode reiniciar
# a animacao e re-disparar hitboxes. Guardamos nome+posicao e retomamos
# com seek para preservar o comportamento.
var pausedAnimName = ""
var pausedAnimPos = 0.0

func pause_animation():
	if animationPlayer.is_playing():
		pausedAnimName = animationPlayer.current_animation
		pausedAnimPos = animationPlayer.current_animation_position
	animationPlayer.pause()

func resume_animation():
	# Auditoria: guard contra "AnimationPlayer has no current animation"
	if pausedAnimName != "" and animationPlayer.has_animation(pausedAnimName):
		animationPlayer.play(pausedAnimName)
		animationPlayer.seek(pausedAnimPos, true)
	elif animationPlayer.current_animation != "":
		animationPlayer.play()

# Frames restantes da animacao atual (9999 se nenhuma tocando).
func current_animation_frames_left():
	if animationPlayer.current_animation == "" or !animationPlayer.is_playing():
		return 9999
	return int((animationPlayer.get_current_animation_length() - animationPlayer.get_current_animation_position()) * 60)
#hitStun 
var hitStunTimer = null
var hitStunTimerDone = true
#disableInputDI
var attackedInitLaunchAngle = 0
#lag
var inLandingLag = false
#rehit timer (after multihit moves hit how many frames till next hit can occur)
var rehitTimer = null
var hitBoxesActive = false
#transition buffer (if e.g. attack was buffered it is executed in corresponding class)
var transitionBufferedInput = null


# Writing _delta instead of delta here prevents the unused variable warning.
func _physics_process(_delta):
	pass
#	print(Globals.CharacterState.keys()[character.currentState])
	
func manage_buffered_input():
	pass
	
func manage_transition_buffered_input():
	pass
	
func manage_buffered_input_ground():
	print("Input ground was buffered " +str(Globals.CharacterAnimations.keys()[bufferedInput]))
	match bufferedInput: 
		Globals.CharacterAnimations.SHORTHOPATTACK:
			process_shorthop_attack()
		Globals.CharacterAnimations.JAB1:
			if Input.is_action_pressed(character.jump):
				process_shorthop_attack()
			else:
				character.change_state(Globals.CharacterState.ATTACKGROUND, bufferedInput)
		Globals.CharacterAnimations.JUMP:
			if Input.is_action_pressed(character.attack):
				process_shorthop_attack()
			else:
				process_jump()
				character.change_state(Globals.CharacterState.AIR, bufferedInput)
		Globals.CharacterAnimations.GRAB:
			character.change_state(Globals.CharacterState.GRAB, bufferedInput)
		Globals.CharacterAnimations.FSMASHR:
			character.smashAttack = Globals.CharacterAnimations.FSMASHR
			character.change_state(Globals.CharacterState.ATTACKGROUND, bufferedInput)
		Globals.CharacterAnimations.FSMASHL:
			character.smashAttack = Globals.CharacterAnimations.FSMASHL
			character.change_state(Globals.CharacterState.ATTACKGROUND, bufferedInput)
		Globals.CharacterAnimations.UPSMASH:
			character.smashAttack = Globals.CharacterAnimations.UPSMASH
			character.change_state(Globals.CharacterState.ATTACKGROUND, bufferedInput)
		Globals.CharacterAnimations.DSMASH: 
			character.smashAttack = Globals.CharacterAnimations.DSMASH
			character.change_state(Globals.CharacterState.ATTACKGROUND, bufferedInput)
		Globals.CharacterAnimations.UPTILT:
			character.change_state(Globals.CharacterState.ATTACKGROUND, bufferedInput)
		Globals.CharacterAnimations.DTILT:
			character.change_state(Globals.CharacterState.ATTACKGROUND, bufferedInput)
		Globals.CharacterAnimations.FTILTR:
			character.change_state(Globals.CharacterState.ATTACKGROUND, bufferedInput)
		Globals.CharacterAnimations.FTILTL:
			character.change_state(Globals.CharacterState.ATTACKGROUND, bufferedInput)
		Globals.CharacterAnimations.UPSPECIAL:
			var changeToState = character.change_to_special_state()
			character.change_state(changeToState, bufferedInput)
		Globals.CharacterAnimations.DOWNSPECIAL:
			var changeToState = character.change_to_special_state()
			character.change_state(changeToState, bufferedInput)
		Globals.CharacterAnimations.DOWNSPECIAL:
			var changeToState = character.change_to_special_state()
			character.change_state(changeToState, bufferedInput)
		Globals.CharacterAnimations.SIDESPECIAL:
			var changeToState = character.change_to_special_state()
			character.change_state(changeToState, bufferedInput)
		Globals.CharacterAnimations.NSPECIAL:
			var changeToState = character.change_to_special_state()
			character.change_state(changeToState, bufferedInput)
	bufferedInput = null
	
func manage_buffered_input_air():
	print("bufferedInput " +str(bufferedInput))
	match bufferedInput: 
		Globals.CharacterAnimations.SHORTHOPATTACK:
			double_jump_attack_handler()
			character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		Globals.CharacterAnimations.JAB1:
			character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		Globals.CharacterAnimations.JUMP:
			double_jump_handler()
			character.disableInput = false
			character.change_state(Globals.CharacterState.AIR, bufferedInput)
		Globals.CharacterAnimations.FSMASHR:
			character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		Globals.CharacterAnimations.FSMASHL:
			character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		Globals.CharacterAnimations.UPSMASH:
			character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		Globals.CharacterAnimations.DSMASH: 
			character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		Globals.CharacterAnimations.UPTILT:
			character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		Globals.CharacterAnimations.DTILT:
			character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		Globals.CharacterAnimations.FTILTR:
			character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		Globals.CharacterAnimations.FTILTL:
			character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		Globals.CharacterAnimations.SHIELD:
			if character.airdodgeAvailable:
				character.change_state(Globals.CharacterState.AIRDODGE, bufferedInput)
		Globals.CharacterAnimations.UPSPECIAL:
			var changeToState = character.change_to_special_state()
			character.change_state(changeToState, bufferedInput)
		Globals.CharacterAnimations.DOWNSPECIAL:
			var changeToState = character.change_to_special_state()
			character.change_state(changeToState, bufferedInput)
		Globals.CharacterAnimations.DOWNSPECIAL:
			var changeToState = character.change_to_special_state()
			character.change_state(changeToState, bufferedInput)
		Globals.CharacterAnimations.SIDESPECIAL:
			var changeToState = character.change_to_special_state()
			character.change_state(changeToState, bufferedInput)
		Globals.CharacterAnimations.NSPECIAL:
			var changeToState = character.change_to_special_state()
			character.change_state(changeToState, bufferedInput)
	bufferedInput = null
	
func handle_input(_delta):
	pass

func handle_input_disabled(_delta):
	pass

func process_movement_physics(_delta):
	# Mecanicas/fisica: jump squat preserva o momentum horizontal
	# (sem friccao durante os 3f de squat, como no genero).
	if shortHopTimer == null or !shortHopTimer.get_time_left():
		character.velocity.x = move_toward(character.velocity.x, 0, character.groundStopForce * _delta)
	calculate_vertical_velocity(_delta)
	# Mecanicas/fisica: gancho de movimento de especial (ex.: investida)
	character.special_movement_physics(_delta)
	character.set_velocity(character.velocity)
	character.move_and_slide()
	character.velocity = character.velocity
	
func process_movement_physics_air(_delta):
	character.velocity.x = move_toward(character.velocity.x, 0, character.airStopForce * _delta)
	# Auditoria: sem clamp duro em airMaxSpeed — o momentum de um
	# lancamento decai pela friccao aerea, nao e cortado na hora.
	calculate_vertical_velocity(_delta)
	character.special_movement_physics(_delta)
	character.set_velocity(character.velocity)
	character.move_and_slide()
	character.velocity = character.velocity     

	
func process_disable_input_direction_influence(_delta):
	if !hitlagTimer.get_time_left():
		var xInput = get_input_direction_x()
		var walk = character.airMaxSpeed * xInput
		var before = character.velocity.x
		character.velocity.x += (walk * _delta) *4
		# Input nao empurra alem do teto; momentum lancado e preservado
		if xInput != 0 and absf(before) <= character.airMaxSpeed and absf(character.velocity.x) > character.airMaxSpeed:
			character.velocity.x = signf(character.velocity.x) * character.airMaxSpeed
	process_movement_physics_air(_delta)

func buffer_input():
	if Input.is_action_just_pressed(character.jump)\
	&& Input.is_action_just_pressed(character.attack):
		bufferedInput = Globals.CharacterAnimations.SHORTHOPATTACK
	elif Input.is_action_just_pressed(character.attack)\
	&& get_input_direction_x() == 0 && get_input_direction_y() == 0:
		bufferedInput = Globals.CharacterAnimations.JAB1
	elif Input.is_action_just_pressed(character.special):
		if Input.is_action_pressed(character.right):
			bufferedInput = Globals.CharacterAnimations.SIDESPECIAL
		elif Input.is_action_pressed(character.left):
			bufferedInput = Globals.CharacterAnimations.SIDESPECIAL
		elif Input.is_action_pressed(character.up):
			bufferedInput = Globals.CharacterAnimations.UPSPECIAL
		elif Input.is_action_pressed(character.down):
			bufferedInput = Globals.CharacterAnimations.DOWNSPECIAL
		else:
			bufferedInput = Globals.CharacterAnimations.NSPECIAL
	elif Input.is_action_just_pressed(character.jump):
		bufferedInput = Globals.CharacterAnimations.JUMP
		if character.onSolidGround: 
			create_shortHop_timer()
	elif Input.is_action_just_pressed(character.grab):
		bufferedInput = Globals.CharacterAnimations.GRAB
	elif Input.is_action_just_pressed(character.right):
		create_smashAttack_timer(smashAttackInputFrames)
		character.bufferedSmashAttack = Globals.CharacterAnimations.FSMASHR
	elif Input.is_action_just_pressed(character.left):
		create_smashAttack_timer(smashAttackInputFrames)
		character.bufferedSmashAttack = Globals.CharacterAnimations.FSMASHL
	elif Input.is_action_just_pressed(character.up):
		create_smashAttack_timer(smashAttackInputFrames)
		character.bufferedSmashAttack = Globals.CharacterAnimations.UPSMASH
	elif Input.is_action_just_pressed(character.down):
		create_smashAttack_timer(smashAttackInputFrames)
		character.bufferedSmashAttack = Globals.CharacterAnimations.DSMASH
	if smashAttackTimer.get_time_left()\
	&& Input.is_action_just_pressed(character.attack)\
	&& character.bufferedSmashAttack != null:
		if Input.is_action_pressed(character.right):
			bufferedInput = character.bufferedSmashAttack
		elif Input.is_action_pressed(character.left):
			bufferedInput = character.bufferedSmashAttack
		elif Input.is_action_pressed(character.up):
			bufferedInput = character.bufferedSmashAttack
		elif Input.is_action_pressed(character.down):
			bufferedInput = character.bufferedSmashAttack
	elif !smashAttackTimer.get_time_left() && Input.is_action_just_pressed(character.attack):
		if Input.is_action_pressed(character.right):
			bufferedInput = Globals.CharacterAnimations.FTILTR
		elif Input.is_action_pressed(character.left):
			bufferedInput = Globals.CharacterAnimations.FTILTL
		elif Input.is_action_pressed(character.up):
			bufferedInput = Globals.CharacterAnimations.UPTILT
		elif Input.is_action_pressed(character.down):
			bufferedInput = Globals.CharacterAnimations.DTILT

func _ready():
	if character.bufferInvincibilityFrames > 0:
		create_invincibility_timer(character.bufferInvincibilityFrames)
		character.bufferInvincibilityFrames = 0

func setup(change_state, transitionBufferedInput, animationPlayer, character):
	smashAttackTimer = Globals.create_timer("on_smashAttack_timeout", "SmashAttackTimer", self)
	shortHopTimer = Globals.create_timer("on_shorthop_timeout", "ShortHopTimer", self)
	invincibilityTimer = Globals.create_timer("on_invincibility_timeout", "InvincibilityTimer", self)
	hitlagTimer = Globals.create_timer("on_hitlag_timeout", "HitLagTimer", self)
	hitStunTimer = Globals.create_timer("on_hitstun_timeout", "HitStunTimer", self)
	hitlagAttackedTimer = Globals.create_timer("on_hitlagAttacked_timeout", "HitLagAttackedTimer", self)
	rehitTimer = Globals.create_timer("on_rehit_timeout", "RehitTimer", self)
	self.change_state = change_state
	self.animationPlayer = animationPlayer
	self.character = character
	self.bufferedInput = null
	self.bufferedAnimation = character.bufferedAnimation
	self.transitionBufferedInput = transitionBufferedInput
	reset_attributes()

func reset_attributes():
	character.shortTurnAround = false
	character.pushingAction = false
	character.perfectShieldActivated = false
	character.bufferedSmashAttack = null
	character.stopAreaVelocity.x = 0
	character.currentHitBox = 1
	character.toggle_all_hitboxes("off")
	character.characterShield.disable_shield()
	character.reset_hitboxes()
	character.jabCount = 0
	if bufferedAnimation:
		animationPlayer.play()
		bufferedAnimation = null
	character.damagePercentArmour = 0.0
	character.knockbackArmour = 0.0
	character.multiHitArmour = 0.0
	character.hitsTaken = 0
	character.backUpDisableInputDI = false
	character.backUpDisableInput = false
	character.backupDisabledHitboxes.clear()
	character.attackMultiplicator = 1.0
	character.set_character_z_index(0)
	character.currentPartSmashAttack = 0
	
func switch_to_current_state_again(transitionBufferedInput):
	self.transitionBufferedInput = transitionBufferedInput
	# Auditoria: jab bufferizado encadeia o combo (jab1->jab2->jab3);
	# sem preservar jabCount, o reset abaixo reiniciava sempre no jab1.
	var keep_jab_count = 0
	if transitionBufferedInput in [Globals.CharacterAnimations.JAB1, Globals.CharacterAnimations.JAB2, Globals.CharacterAnimations.JAB3]:
		keep_jab_count = character.jabCount
	character.shortTurnAround = false
	character.pushingAction = false
	character.perfectShieldActivated = false
	character.bufferedSmashAttack = null
	character.stopAreaVelocity.x = 0
	character.currentHitBox = 1
	character.toggle_all_hitboxes("off")
	character.characterShield.disable_shield()
	character.reset_hitboxes()
	character.jabCount = keep_jab_count
	if bufferedAnimation:
		animationPlayer.play()
		bufferedAnimation = null
	character.damagePercentArmour = 0.0
	character.knockbackArmour = 0.0
	character.multiHitArmour = 0.0
	character.hitsTaken = 0
	character.backUpDisableInputDI = false
	character.backUpDisableInput = false
	character.backupDisabledHitboxes.clear()
	character.currentPartSmashAttack = 0

func input_movement_physics(_delta):
#	character.move_and_slide(character.velocity, Vector2.UP)
	character.set_velocity(character.velocity)
	character.move_and_slide()
	character.velocity

func calculate_vertical_velocity(_delta):
	character.velocity.y += character.gravity * _delta
	if character.velocity.y >= character.maxFallSpeed: 
		character.velocity.y = character.maxFallSpeed

func gravity_on_off(status):
	if status == "on":
		character.gravity = character.baseGravity
	elif status == "off":
		character.gravity = 0
	
func get_input_direction_x():
	return Input.get_action_strength(character.right) - Input.get_action_strength(character.left)
			
func get_input_direction_y():
	return Input.get_action_strength(character.down) - Input.get_action_strength(character.up)
	
func play_animation(animationToPlay, queue = false):
	# Auditoria: velocidade de animacao por personagem/golpe (frame
	# data visual). O Visual3D le o speed_scale e sincroniza o clip 3D.
	animationPlayer.speed_scale = character.get_anim_speed(animationToPlay)
	reset_animatedSprite()
	if queue:
		animationPlayer.queue(animationToPlay)
	else:
		animationPlayer.play(animationToPlay)
		
		
func play_attack_animation(animationToPlay, queue = false):
	character.disableInput = true
	animationPlayer.speed_scale = character.get_anim_speed(animationToPlay)
	# Laboratorio: registra o golpe para o contador de frames (F2)
	character.labAttackName = animationToPlay
	character.labAttackStartFrame = Engine.get_physics_frames()
	var lab_anim = animationPlayer.get_animation(animationToPlay)
	if lab_anim != null:
		character.labAttackLengthFrames = int(round(lab_anim.length * 60.0 / maxf(animationPlayer.speed_scale, 0.01)))
	else:
		character.labAttackLengthFrames = 0
	# Novo golpe = nova ativacao de hitbox (anti-retrigger)
	character.clear_hit_registry()
	# Auditoria: desliga as hitboxes antes do golpe novo. Sem isso, a
	# forma continua ativa entre jab1->jab2 (a chave disabled=true do
	# fim do jab1 e a false do inicio do jab2 caem no mesmo frame de
	# processo) e nenhum area_entered novo dispara — o jab2 errava
	# mesmo sobreposto. As chaves da animacao religam no tempo certo.
	character.toggle_all_hitboxes("off")
	reset_animatedSprite()
	if queue: 
		animationPlayer.queue(animationToPlay)
	else:
		animationPlayer.play(animationToPlay)
		
func reset_animatedSprite():
	character.animatedSprite.set_rotation_degrees(0.0)
	character.animatedSprite.set_position(Vector2(0,0))
	character.animatedSprite.set_modulate(Color(1,1,1,1))
	character.animatedSprite.set_flip_v(false)
	character.animatedSprite.set_flip_h(false)
	
func reset_interactionareas():
	pass

func check_in_air():
	if character.gravity != 0:
		if !character.get_slide_collision_count():
			if character.velocity.x == 0: 
				character.velocity.x = character.stopAreaVelocity.x
			character.jumpCount = 1
			return true
	return false
	
func check_ground_platform_collision(platformCollisionDisabledTimerRunning = 0):
	if character.velocity.y >= 0 && character.get_slide_collision_count():
		var collision = character.get_slide_collision(0)
		if ((collision.get_collider().is_in_group("Platform")\
		&& platformCollisionDisabledTimerRunning == 0)\
		|| collision.get_collider().is_in_group("Ground"))\
		&& check_max_ground_radians(collision):
			character.platformCollision = collision.get_collider()
			return character.platformCollision
	return null
	
func check_max_ground_radians(collision):
	var collisionNoraml = collision.get_normal()
	var collisionNormalRadians = atan2(collisionNoraml.y, collisionNoraml.x)
	if collisionNormalRadians >= 0: 
		return false 
	return true

func check_stage_slide_collide(doubleJump = false):
	if character.stageSlideCollider: 
		if (character.velocity.y <= 0 || doubleJump)\
		&& character.global_position < character.stageSlideCollider.global_position: 
			if get_input_direction_x() >= 0: 
				return true
		elif (character.velocity.y <= 0 || doubleJump)\
		&& character.global_position > character.stageSlideCollider.global_position: 
			if get_input_direction_x() <= 0: 
				return true
		else:
			return false


func create_smashAttack_timer(waitTime):
	Globals.start_timer(smashAttackTimer, waitTime)
	
func on_smashAttack_timeout():
#	if !inMovementLag: 
#		pass
#		check_character_crouch()
	character.bufferedSmashAttack = null

func create_shortHop_timer():
	character.disableInput = true
	Globals.start_timer(shortHopTimer, shortHopWaitTime)
			
func on_shorthop_timeout():
#	print(self.name + " shorthop timeout")
	if !bufferedInput:
		process_jump()
		character.change_state(Globals.CharacterState.AIR)
	shortHop = false
		
func process_jump():
	inMovementLag = false
	character.queueFreeFall = true
	character.jumpCount += 1
	var animationToPlay = "jump"
	if shortHop:
		character.velocity.y = -character.shortHopSpeed
	else: 
		character.velocity.y = -character.jumpSpeed
	# Auditoria: o pulo preserva o momentum horizontal (correr a 600 e
	# pular nao freia para 500). Backflip so quando o input e contrario
	# ao facing; parado, o input da um impulso inicial parcial.
	var x_in = get_input_direction_x()
	var facing_sign = 1.0 if character.currentMoveDirection == Globals.MoveDirection.RIGHT else -1.0
	if x_in != 0 and signf(x_in) != facing_sign:
		animationToPlay = "backflip"
		character.velocity.x = x_in * character.airMaxSpeed * 0.7
	elif absf(character.velocity.x) < 1.0 and x_in != 0:
		character.velocity.x = x_in * character.airMaxSpeed * 0.5
	play_animation(animationToPlay)
	character.disableInput = false
	if character.velocity.x == 0: 
		character.velocity.x = character.stopAreaVelocity.x
	
func process_shorthop_attack():
	bufferedInput = null
	character.shortHopAttack = true
	inMovementLag = false
	character.queueFreeFall = true
	character.jumpCount += 1
	character.velocity.y = -character.shortHopSpeed
	# Auditoria: preserva momentum (ver process_jump)
	var x_in = get_input_direction_x()
	var facing_sign = 1.0 if character.currentMoveDirection == Globals.MoveDirection.RIGHT else -1.0
	if x_in != 0 and signf(x_in) != facing_sign:
		character.velocity.x = x_in * character.airMaxSpeed * 0.7
	elif absf(character.velocity.x) < 1.0 and x_in != 0:
		character.velocity.x = x_in * character.airMaxSpeed * 0.5
	if character.velocity.x == 0: 
		character.velocity.x = character.stopAreaVelocity.x
	character.change_state(Globals.CharacterState.ATTACKAIR, bufferedInput)
		
func enable_player_input():
	if bufferedInput:
		character.disableInput = false
		character.disableInputDI = false
		manage_buffered_input()
		return false
	elif bufferedAnimation:
		animationPlayer.play()
		bufferedAnimation = false
		return false
	else:
		character.jabCount = 0
		character.disableInput = false
		character.disableInputDI = false
		return true
		#reset InteractionArea Position/Rotation/Scale to default
#		$InteractionAreas.reset_global_transform()

func check_character_crouch():
	pass
	
func create_invincibility_timer(waitTime):
	character.enable_disable_hurtboxes(false)
	Globals.start_timer(invincibilityTimer, waitTime)

func on_invincibility_timeout():
	character.enable_disable_hurtboxes(true)
	var direction = 1
	if character.currentMoveDirection == Globals.MoveDirection.LEFT: 
		direction = -1
		
func create_hitlag_timer(waitTime):
	if !hitlagTimer.get_time_left():
	#	character.toggle_all_hitboxes("off")
		pause_animation()
		gravity_on_off("off")
		character.initLaunchVelocity = character.velocity
		character.velocity = Vector2.ZERO
		character.backUpDisableInput = character.disableInput
		character.disableInput = true
		character.backUpDisableInputDI = character.disableInputDI
		character.disableInputDI = false
	Globals.start_timer(hitlagTimer, waitTime)
		
func on_hitlag_timeout():
	#character.toggle_all_hitboxes("on")
	gravity_on_off("on")
	character.velocity = character.initLaunchVelocity
	if (character.superArmourOn\
	&& character.smashAttack)\
	|| character.smashAttack:
		character.superArmourOn = false
	elif !bufferedAnimation:
		resume_animation()
	character.check_move_connected_interaction()
	character.disableInputDI = character.backUpDisableInputDI
	character.disableInput = character.backUpDisableInput

func create_hitlagAttacked_timer(waitTime):
	hitlagTimer.stop()
	if !hitlagAttackedTimer.get_time_left():
		reset_gravity()
		gravity_on_off("off")
		character.chargingSmashAttack = false
		character.smashAttack = null
		hitStunTimer.stop()
		hitStunTimerDone = true
		pause_animation()
		character.velocity = Vector2.ZERO
		character.disableInput = true
		character.backUpDisableInputDI = character.disableInputDI
		character.disableInputDI = false
	Globals.start_timer(hitlagAttackedTimer, waitTime)
	
func on_hitlagAttacked_timeout():
#	print("current damagqe " +str(character.damagePercent))
	gravity_on_off("on")
	attackedInitLaunchAngle = atan2(character.initLaunchVelocity.y, character.initLaunchVelocity.x)
	character.velocity = character.initLaunchVelocity
	resume_animation()
	character.disableInputDI = character.backUpDisableInputDI
	if character.currentState == Globals.CharacterState.GROUND && character.perfectShieldActivated:
		character.initLaunchVelocity = Vector2.ZERO
		character.perfectShieldActivated = false
		play_animation("idle", true)
		enable_player_input()
	
	
func create_hitStun_timer(waitTime):
	hitStunTimerDone = false
	character.disableInput = true
	character.disableInputDI = false
	Globals.start_timer(hitStunTimer, waitTime)
	
func on_hitstun_timeout():
	hitStunTimerDone = true
	character.disableInput = false
	if character.shortHitStun: 
		if character.onSolidGround:
			# Auditoria: hitstun leve no chao termina em GROUND (acionavel).
			# O template tinha esta transicao comentada e o personagem
			# ficava preso em HITSTUNGROUND ate apertar um getup.
			character.change_state(Globals.CharacterState.GROUND)
		else:
			character.change_state(Globals.CharacterState.AIR)
	else: 
		if character.currentState == Globals.CharacterState.HITSTUNAIR:
			play_animation("tumble")
	
func reset_gravity():
	if character.gravity!=character.baseGravity:
		character.gravity=character.baseGravity
		character.maxFallSpeed = character.baseFallSpeed

func check_stop_area_entered(_delta):
	match character.atPlatformEdge:
		Globals.MoveDirection.RIGHT:
			match character.currentMoveDirection:
				Globals.MoveDirection.LEFT:
					character.velocity.x = 0
				Globals.MoveDirection.RIGHT:
					pass
		Globals.MoveDirection.LEFT:
			match character.currentMoveDirection:
				Globals.MoveDirection.LEFT:
					pass
				Globals.MoveDirection.RIGHT:
					character.velocity.x = 0
						

func double_jump_handler():
	if character.jumpCount < character.availabelJumps:
		character.jumpCount += 1
		var xInput = get_input_direction_x()
		animationPlayer.stop()
		play_animation("doublejump")
		reset_gravity()
		character.disableInput = false
		# Mecanicas/fisica: double jump proprio (um pouco mais fraco)
		character.velocity.y = -(character.doubleJumpSpeed if character.doubleJumpSpeed > 0 else character.jumpSpeed)
		if check_stage_slide_collide(true):
			character.velocity.y *=2
		else:
			# Auditoria: double jump direciona sem apagar todo o momentum
			if xInput != 0:
				character.velocity.x = xInput * character.airMaxSpeed * 0.85
			else:
				character.velocity.x *= 0.6
			

func double_jump_attack_handler():
	if character.jumpCount < character.availabelJumps:
		character.jumpCount += 1
		var xInput = get_input_direction_x()
		reset_gravity()
		character.velocity.y = -character.jumpSpeed
		if check_stage_slide_collide(true):
			character.velocity.y *=2
		else:
			if xInput != 0:
				character.velocity.x = xInput * character.airMaxSpeed * 0.85
			else:
				character.velocity.x *= 0.6

func initialize_superarmour():
	if character.currentAttack && !character.is_currentAttack_itemthrow():
		var combinedAttackDataString = Globals.CharacterAnimations.keys()[character.currentAttack] + "_neutral"
		var currentAttackData = character.attackData[combinedAttackDataString]
		character.damagePercentArmour = currentAttackData["damagePercentArmour"]
		character.knockbackArmour = currentAttackData["knockbackArmour"]
		character.multiHitArmour = currentAttackData["multiHitArmour"]
		
func manage_disabled_inputDI():
	if character.currentAttack && !character.is_currentAttack_itemthrow():
		var combinedAttackDataString = Globals.CharacterAnimations.keys()[character.currentAttack] + "_neutral"
		var currentAttackData = character.attackData[combinedAttackDataString]
		if currentAttackData["disableInputDI"] == 0: 
			return false
	return true

func create_rehit_timer(waitTime):
	print("rehit turn off")
	Globals.start_timer(rehitTimer, waitTime)
	
func on_rehit_timeout():
	if hitBoxesActive:
		character.toggle_all_hitboxes("on")
		
