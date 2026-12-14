extends Node

var allConnectedHitboxes = []

var allConnectedHurtBoxes = []

enum InteractionState {WIN, LOSE, REBOUND, TRANSCENDENT}

func add_connected_hitbox(attackingObject, hbType, attackDamage, hitStun, launchAngle, launchVectorInversion, launchVelocity, weightLaunchVelocity, knockBackScaling, shieldStunMultiplier, shieldDamage, specialHitBoxEffects, hitlagMultiplier):
	allConnectedHitboxes.append([attackingObject,hbType, attackDamage, hitStun, launchAngle, launchVectorInversion, launchVelocity, weightLaunchVelocity, knockBackScaling, shieldStunMultiplier, shieldDamage, specialHitBoxEffects, hitlagMultiplier])

func add_connected_hurtbox(attackingObject, attackedObject, hbType):
	allConnectedHurtBoxes.append([attackingObject, attackedObject, hbType])

func match_connected_hit_hurtboxes():
	while !allConnectedHurtBoxes.is_empty():
		for hitObject in allConnectedHitboxes: 
			for hurtObject in allConnectedHurtBoxes:
				if hurtObject[0] == hitObject[0]\
				&& hurtObject[2] == hitObject[1]:
					apply_attack_connected(hitObject, hurtObject[1])
					allConnectedHurtBoxes.erase(hurtObject)
					break
	allConnectedHitboxes.clear()
	allConnectedHurtBoxes.clear()

func _process(delta):
	if allConnectedHitboxes.size() >= 1\
	&& allConnectedHurtBoxes.size() >= 1:
		match_connected_hit_hurtboxes()

func apply_attack_connected(attackingObjectArray, attackedObject):
	var attackingObject = attackingObjectArray[0]
	# Mecanicas/fisica: investida Despertada (Bruto) atravessa projeteis —
	# o projetil e destruido e nao causa dano nem hitlag.
	if attackingObject.is_in_group("Projectile") and attackedObject.is_in_group("Character") and attackedObject.projectileIntangible:
		attackingObject.change_state(Globals.ProjectileState.DESTROYED)
		return
	if attackedObject.is_in_group("Projectile") and attackingObject.is_in_group("Character") and attackingObject.projectileIntangible:
		attackedObject.change_state(Globals.ProjectileState.DESTROYED)
		return
	var hitboxType = attackingObjectArray[1]
	var attackDamage = attackingObjectArray[2]
	var hitStun = attackingObjectArray[3]
	var launchAngle = attackingObjectArray[4]
	var launchVectorInversion = attackingObjectArray[5]
	var launchVelocity = attackingObjectArray[6]
	var weightLaunchVelocity = attackingObjectArray[7]
	var knockBackScaling = attackingObjectArray[8]
	var shieldStunMultiplier = attackingObjectArray[9]
	var shieldDamage = attackingObjectArray[10]
	var specialHitBoxEffects = attackingObjectArray[11]
	var hitlagMultiplier = attackingObjectArray[12]
	if attackedObject.is_in_group("Character"):
		if attackedObject.currentState == Globals.CharacterState.SHIELD\
		|| attackedObject.currentState == Globals.CharacterState.SHIELDSTUN:
			attackedObject.is_attacked_in_shield_calculations(attackDamage, shieldStunMultiplier, shieldDamage, attackingObject)
		elif attackedObject.perfectShieldActivated:
			attackedObject.is_attacked_calculations_perfect_shield()
		else:
			# Auditoria: rage (guardar a % do atacante), staleness e Essencia
			if attackingObject.is_in_group("Character"):
				attackedObject.lastAttackerPercent = attackingObject.damagePercent
				attackingObject.push_stale(attackingObject.currentAttack)
				attackingObject.add_essence(attackDamage * 1.0)
				if attackingObject.currentAttack in [Globals.CharacterAnimations.FSMASH, Globals.CharacterAnimations.UPSMASH, Globals.CharacterAnimations.DSMASH]:
					attackingObject.add_essence(3.0)
			manage_hurtbox_special_interactions_character(attackingObject, attackedObject, specialHitBoxEffects, attackDamage)
			attackedObject.is_attacked_calculations(attackDamage, hitStun, launchAngle, launchVectorInversion, launchVelocity, weightLaunchVelocity, knockBackScaling,  attackingObject.global_position)
	elif attackedObject.is_in_group("Projectile"):
		if !manage_hurtbox_special_interactions_projectile(attackingObject, attackedObject, specialHitBoxEffects, attackDamage):
			pass
	calculate_hitlag_frames_connected(attackingObject, attackedObject, attackDamage, hitlagMultiplier, launchVelocity, weightLaunchVelocity)
	
func calculate_hitlag_frames_connected(attackingObject, attackedObject, attackDamage, hitlagMultiplier, launchVelocity, weightLaunchVelocity):
	# Auditoria: hitlag do genero (dano*0.65 + 6, teto 30f); era +4 sem teto
	var attackingObjectHitlag = mini(int(floor((attackDamage*0.65+6)*hitlagMultiplier)) + int(attackingObject.state.hitlagTimer.get_time_left()*60), 30)
	var attackedObjectHitlag = mini(int(floor((attackDamage*0.65+6)*hitlagMultiplier)) + int(attackedObject.state.hitlagTimer.get_time_left()*60), 30)
	if attackedObject.is_in_group("Character"):
		if attackedObject.currentState == Globals.CharacterState.SHIELD\
		|| attackedObject.perfectShieldActivated:
			attackingObjectHitlag = floor(attackingObjectHitlag * 0.67)
			attackedObjectHitlag = floor(attackedObjectHitlag * 0.67)
#	attackingObjectHitlag = 200
#	attackedObjectHitlag = 200
	if attackedObject.multiObjectsConnected: 
		attackedObject.multiObjectsConnected = false
	else: 
		if attackingObject.is_in_group("Projectile")\
		&& attackedObject.is_in_group("Character"):
			if attackedObject.currentState == Globals.CharacterState.SHIELD\
			|| attackedObject.currentState == Globals.CharacterState.SHIELDSTUN: 
				attackingObject.shieldBounceCharacter = attackedObject
				attackingObject.projectileSpecialInteraction = Globals.ProjectileInteractions.HITOTHERCHARACTERSHIELD
			else:
				attackingObject.projectileSpecialInteraction = Globals.ProjectileInteractions.HITOTHERCHARACTER
		Globals.start_timer(attackingObject.state.hitlagTimer, attackingObjectHitlag)
#	print("attackingObjectHitlag " +str(attackingObjectHitlag))
#	print("attackedObjectHitlag " +str(attackedObjectHitlag))
	if launchVelocity == 0 && weightLaunchVelocity == 0:
		attackedObject.is_attacked_handler_no_knockback(attackedObjectHitlag, attackingObject)
	else:
		attackedObject.is_attacked_handler(attackedObjectHitlag, attackingObject)
#	elif attackedObject.is_in_group("Projectile"):
#		attackedObject.state.create_hitlagAttacked_timer(attackedObjectHitlag)


func manage_hurtbox_special_interactions_projectile(attackingObject, attackedObject, specialHitBoxEffects, attackDamage):
	if attackedObject.is_in_group("Projectile"):
		var interactionTypeToUse = Globals.HitBoxInteractionType.CONNECTED
		var attackedObjectInteracted = attackedObject.apply_special_hitbox_effect_attacked(specialHitBoxEffects, attackingObject, attackDamage, interactionTypeToUse)
		if attackedObjectInteracted:
			return true
	return false
	
func manage_hurtbox_special_interactions_character(attackingObject, attackedObject, specialHitBoxEffects, attackDamage):
	if attackingObject.is_in_group("Character") && attackedObject.is_in_group("Character"):
		var interactionTypeToUse = Globals.HitBoxInteractionType.CONNECTED
		var attackedObjectInteracted = attackedObject.apply_special_hitbox_effect_attacked(specialHitBoxEffects, attackingObject, attackDamage, interactionTypeToUse)
