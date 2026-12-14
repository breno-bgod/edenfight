extends CharacterBody2D

class_name Character

var characterName = null
#base stats to return to after changes were made
var baseDisableInputInfluence = 1200
var baseWalkMaxSpeed = 300
var baseRunMaxSpeed = 600
var baseStopForce = 1500
var baseJumpSpeed = 850
var baseAirSpeed = 600
# Auditoria: bases para reset_all nao apagar os stats do personagem.
var baseAirMaxSpeed = 500
var baseMaxFallSpeed = 850
# Identidade por personagem (base comum + dados proprios):
# velocidade de animacao por golpe (frame data visual), modelo 3D,
# overrides de clip e cor. Preenchidos em set_base_stats() de cada um.
var animSpeedMap = {}
# Mecanicas/fisica: velocidades base de animacao dos sistemas universais
# (dodges e subidas de borda), afinadas para os totais do genero.
# O animSpeedMap de cada personagem sobrescreve golpe a golpe.
const BASE_ANIM_SPEEDS = {
	"spotdodge": 1.62,        # 42f -> ~26f (genero: 21-26f)
	"roll": 1.25,             # 40f -> 32f (genero: 30-35f)
	"normal_getup": 0.88,     # 30f -> 34f (genero: 34f)
	"roll_getup": 1.70,       # 78f -> 46f (genero: 45f)
	"ledgeAttack_getup": 0.71, # 34f -> 48f (genero: 55f; nosso ataque sai antes)
	"jump_getup": 1.80,       # acionavel ~25f -> ~14f (genero: 14f)
	"airdodge": 1.0,
}

func get_anim_speed(anim_name):
	if animSpeedMap.has(anim_name):
		return animSpeedMap[anim_name]
	return BASE_ANIM_SPEEDS.get(anim_name, 1.0)

var visualModelPath = "res://Characters/Placeholder3D/Knight.glb"
var visualModelScale = 1.0
var visualClipOverrides = {}
var visualTint = Color.WHITE
var hudColor = Color.WHITE
# Sistema original Eden Fight: Essencia (ver Globals.eden_essence_enabled)
var essence = 0.0
var essenceEmpowered = false
# Staleness do genero: fila dos ultimos 9 golpes que conectaram
var staleQueue = []
# % do atacante no ultimo hit (para o "rage" leve)
var lastAttackerPercent = 0.0
@export var damagePercent = 0.0
#walkforce is only used when no input is detected to slow the character down
var disableInputInfluence = 1200
var walkMaxSpeed = 300
var runMaxSpeed = 600
var airMaxSpeed = 500
var airStopForce = 900
var baseFallSpeed = 850
var maxFallSpeed = 850
var maxFallSpeedFastFall = 1200
var maxHitStunFallSpeed = 1500
var groundStopForce = 2600
var jumpSpeed = 900
var shortHopSpeed = 600
# Mecanicas/fisica: pulo aereo um pouco mais fraco que o do chao
# (genero: double jump ~85-95% do full hop). 0 = usa jumpSpeed.
var doubleJumpSpeed = 0
# Upspecial (recovery): impulso vertical proprio por personagem.
# Antes o upspecial nao tinha velocidade nenhuma — recovery impossivel.
var upspecialVelocity = 840.0
var upspecialGravityScale = 0.55
var helplessLandingLag = 16.0
# Investida Despertada do Bruto: atravessa projeteis durante o ativo.
var projectileIntangible = false
# Especial de movimento aereo: 1 uso por tempo de ar (reseta ao pousar/borda).
var airSpecialUsed = false
var specialContinuing = false
# Laboratorio de mecanicas (overlay F1/F2): ultimo golpe e ultimo hit.
var labAttackName = ""
var labAttackStartFrame = 0
var labAttackLengthFrames = 0
var labLastHitPercent = 0.0
var labLastHitLaunchSpeed = 0.0
var labLastHitFrame = 0
var fallingSpeed = 1.0
var currentMaxSpeed = baseWalkMaxSpeed
var pushingAction = false
var droppedPlatform = false
var walkThreashold = 0.35
#jump
var jumpCount = 0
# Auditoria: era 10 (9 pulos aereos). Genero: pulo do chao + 1 aereo.
var availabelJumps = 2
var airTime = 0
#platform
var platformCollision = null
var atPlatformEdge = null
#edge
var snappedEdge = null
var disableInput = false
var edgeGrabShape
var disabledEdgeGrab = false
var onEdge = false
var canGetEdgeInvincibility = true
var stageSlideCollider = null
#attack 
var smashAttack = null
var currentAttack = null
var jabCount = 0
var jabCombo = 1
var dashAttackSpeed = 1000
var chargingSmashAttack = false
var bufferedSmashAttack
var currentHitBox = 1
#movement
var currentMoveDirection = null
var pushingCharacter = null
var disableInputDI = false
var currentPushSpeed = 0
# velocity: propriedade nativa do CharacterBody2D (Godot 4)
var onSolidGround = null
var resetMovementSpeed = false
var shortTurnAround = false
var bufferXInput = 0
#crouch 
var crouchMovement = false
#bufferInput
var bufferInputWindow = 10
#hitstun 
var attackedCalculatedVelocity = 0
var initLaunchVelocity = Vector2.ZERO
var launchSpeedDecay = 0.025
var shortHitStun = false
var groundHitStun = 3.0
var getupRollDistance = 100
# Auditoria: tumble a partir de 80 unidades de knockback (80*5 px/s),
# como no genero; era 600 (120 unidades).
var tumblingThreashold = 400
var characterBouncing = false
var lastVelocity = Vector2.ZERO
var bounceThreashold = 600
var bounceReduction = 0.8
var stageBounceCollider = null
#tech 
var techRollDistance = 100
#shield
@onready var characterShield = get_node("Shield")
var rollDistance = 150
var rolling = false
var shieldDropFrames = 11
var shieldStunFrames = 0
var maxSheildPushBack = 500
var shieldBreakFrames = 500
var shieldBreakVelocity = Vector2(0,-1000)
var enableShieldBreakGroundCheck = false
var perfectShieldFrames = 5
var perfectShieldFramesLeft = 5
var perfectShieldActivated = false
var shieldDropped = false
#grab
var grabbedCharacter = null
var inGrabByCharacter = null
var grabTime = 60
@onready var interactionPoint = get_node("InteractionPoint")
#character stats
var weight = 1
var fastFallGravity = 4000
@onready var gravity = 2000
@onready var baseGravity = gravity
#hitlag 
var backUpHitStunTime = 0
var backUpDisableInputDI = false
var backUpDisableInput = false
var backupStopAnimation = false
var hitlagDI = Vector2.ZERO
var hitLagFrames = 3.0
#invincibility lengths
# Mecanicas/fisica: intangibilidades afinadas para o genero
# (spot 3-17, roll 4-15, subidas de borda cobrindo a maior parte).
var rollInvincibilityFrames = 12
var spotdodgeInvincibilityFrames = 15
var rollGetupInvincibilityFrames = 28
var normalGetupInvincibilityFrames = 33
var attackGetupInvincibilityFrames = 25
var jumpGetupInvincibilityFrames = 12

# Godot 4: sem no Tween; usar tween_global_position() (create_tween)

#signal for character state change
signal character_state_changed(state)

var currentState = null

var collisionAreaShape
var characterSprite
var animationPlayer
var hurtBox

# M2: visual 3D (2.5D). true = modelo 3D via SubViewport (Visual3D),
# false = sprites placeholder da M1. Fisica/hitboxes nao mudam nos dois modos.
@export var use_3d_visual = true
var visual3d = null
# Escala base do corpo (capturada no _ready) para o espelhamento
var baseScale = 2.0

var attackData = null
var attackDataEnum = null
var state = null

#inputs
var up = ""
var down = ""
var left = ""
var right = ""
var jump = ""
var attack = ""
var shield = ""
var grab = ""
var special = ""

var state_factory 
@onready var animatedSprite = get_node("AnimatedSprite2D")
var applySideStepFrames = true
var bufferedInputSmashAttack = false
var edgeRegrabTimer = null
var getUpType = null
var rollType = null
var characterTargetGetUpPosition = null
var grabFrames = 60.0
var hitLagTimer
var bufferHitLagFrames = 0
#var bufferFTiltWalk = false
var stopAreaEntered = false
var applyLandingLag = null
var queueFreeFall = false
#last bounce collision platform 
var lastBounceCollision = null
#airdodge
var directionalAirDodgeInvicibilitFrames = 30.0
var neutralAirDodgeInvicibilitFrames = 30.0
var currentAirDodgeType = null
var airDodgeVelocity = 560  # Mecanicas/fisica: distancia do airdodge direcional ~175px (genero); era 800 (~530px)
#drop platform timer 
var platformCollisionDisabledTimer = null
var platformCollisionDisableFrames = 30.0
#stopAreaVelocity
var stopAreaVelocity = Vector2.ZERO
#airdodge
var airdodgeAvailable = true
#jab combo
var comboNextJab = false
#shorthopAttack 
var shortHopAttack = false
#state already changed 
var stateChangedThisFrame = false
#turn around smash 
var turnAroundSmashAttack = false
#smashAttackMultiplier
var smashAttackMultiplier = 1.0
var attackMultiplicator = 1.0 
#buffered animation 
var bufferedAnimation = null
#rebound 
var bufferReboundFrames = 0.0
#superarmour 
var superArmourOn = false
var damagePercentArmour = 0.0
var knockbackArmour = 0.0
var multiHitArmour = 0
var hitsTaken = 0
#dictionary to keep moves that transition from attackair to attackground and vice versa in check
#dictionary to keep moves that transition from specialair to specialground and vice versa in check
#value of dictionary checks if move continous on ground(1) or applies landing lag while finishing animation(0)
var moveAirGroundTransition = {}
var moveGroundAirTransition = {}
var groundAirMoveTransition = false
var airGroundMoveTransition = false
var moveTransitionBufferedInput = null
#buffer Invincibilty frames to next state 
var bufferInvincibilityFrames = 0
#upspecial 
var upSpecialSpeed = Vector2(0,1200)
var upSpecialAnimationStep = 0
var downSpecialAnimationStep = 0
var sideSpecialAnimationStep = 0
var neutralSpecialAnimationStep = 0
var enableSpecialInput = false
#rehit 
var attackRehit = true
#reversed inputs 
var reversedInputs = false
#character controls 
var characterControls = null
var reverseTimer = null
var reverseFrames = 25.0
#counter 
var counterInvincibilityFrames = 15.0
var bufferedCounterDamage = 0.0
var counterDamageMultiplier = 1.2
var counteredHitlagFrames = 50.0
#landinglag
var normalLandingLag = 3.0
#items 
var grabbedItem = null
var thrownFromGrabbedItemSpawnMove = false
#charging projectile 
var chargingProjectile = null
#backuped disabled hitboxes
var backupDisabledHitboxes = []
#if multiple character attacks connected but cannot clash 
var multiObjectsConnected = false
#charges can be cannceled with multiple actions, save action pressed and execute after cancel animation finished
var cancelChargeTransition = null
#gui
var characterGUI = null
var characterIcon = preload("res://icon.png")
var characterLogo = null 
var characterRender = null
#stocks
var stocks = 0
#resultData 
var resultData = Globals.create_result_data(self)
var playerName = null
var playerNumber = 0
var characterColor = Color(1,1,1,1)

var multiPartSmashAttack = {}
var currentPartSmashAttack = 0
var comboNextSmash = false

func _ready():
	baseScale = absf(scale.x) if absf(scale.x) > 0.01 else 2.0
	self.set_collision_mask_value(1,false)
	self.set_collision_mask_value(3,true)
	animatedSprite.set_position(Vector2(0,0))
	#self.set_collision_mask_bit(1,false)
	#assign nodes easy vars
	edgeGrabShape = $CharacterEdgeGrabArea/CharacterEdgeGrabShape
	collisionAreaShape = $InteractionAreas/CollisionArea/CollisionArea
	characterSprite = $AnimatedSprite2D
	animationPlayer = $AnimatedSprite2D/AnimationPlayer
	hurtBox = $InteractionAreas/Hurtbox
	# Equivalente ao move_and_slide_with_snap(..., Vector2.DOWN, Vector2.UP, true) do Godot 3
	floor_snap_length = 1.0
	edgeRegrabTimer = Globals.create_timer("on_edgeRegrab_timeout", "EdgeRegrabTimer", self)
	platformCollisionDisabledTimer = Globals.create_timer("on_platformCollisionDisabled_timeout", "PlatformCollisionDisabledTimer", self)
	reverseTimer = Globals.create_timer("on_reverse_timeout", "ReverseTimer", self)
	animationPlayer.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	# No projeto original esta conexao vivia nas cenas de cada personagem
	# (Mario.tscn/Link.tscn, removidas no import). Conectar aqui na base
	# garante que todo personagem receba o fim das animacoes de ataque.
	if not animationPlayer.animation_finished.is_connected(_on_AnimationPlayer_animation_finished):
		animationPlayer.animation_finished.connect(_on_AnimationPlayer_animation_finished)
	attackDataEnum = Globals.CharacterAnimations
	# No projeto original quem criava o StateFactory era o script de cada
	# personagem (Mario.gd/Link.gd, removidos no import). A base cria aqui
	# para qualquer personagem funcionar.
	state_factory = StateFactory.new()
	Globals.charactersInGame.append(self)
	self.set_modulate(characterColor)
	if use_3d_visual:
		setup_visual3d()

# M2: instancia o visual 3D (SubViewport + modelo riggado) e oculta o sprite.
# O AnimatedSprite2D continua existindo e recebendo as tracks das animacoes
# de gameplay (posicao/rotacao/modulate sao espelhados pelo Visual3D), e as
# HitBoxes filhas dele seguem colidindo normalmente (visibilidade nao afeta
# fisica no Godot). Com use_3d_visual=false nada disso e criado (modo M1).
func setup_visual3d():
	var scene = load("res://Characters/Placeholder3D/Visual3D.tscn")
	visual3d = scene.instantiate()
	add_child(visual3d)
	visual3d.setup(self, animationPlayer, animatedSprite)
	animatedSprite.visible = false
		
func _physics_process(delta):
	stateChangedThisFrame = false
	
func calc_hitstun_velocity(delta):
	if velocity.x < 0: 
		if(velocity.x - initLaunchVelocity.x *launchSpeedDecay) <= 0:
			velocity.x -= (initLaunchVelocity.x *launchSpeedDecay)
		else: 
			velocity.x = 0
	elif velocity.x > 0: 
		if(velocity.x - initLaunchVelocity.x *launchSpeedDecay) >= 0:
			velocity.x -= (initLaunchVelocity.x *launchSpeedDecay)
		else: 
			velocity.x = 0
	else: 
		velocity.x = 0
	
func snap_edge(collidingEdge):
	if edgeRegrabTimer.get_time_left():
		return
	disableInput = true
	onEdge = true
	velocity = Vector2.ZERO
	jumpCount = 1
	snappedEdge = collidingEdge
	if currentMoveDirection == Globals.MoveDirection.RIGHT && collidingEdge.edgeSnapDirection == "right": 
		currentMoveDirection = Globals.MoveDirection.LEFT
		mirror_areas()
	elif currentMoveDirection == Globals.MoveDirection.LEFT && collidingEdge.edgeSnapDirection == "left": 
		currentMoveDirection = Globals.MoveDirection.RIGHT
		mirror_areas()
	# Auditoria: pendura mais baixo (maos na borda, corpo abaixo do
	# palco); com size/4 o personagem flutuava com as maos acima da borda
	var targetPosition = collidingEdge.global_position + Vector2((characterSprite.sprite_frames.get_frame_texture("idle",0).get_size()/2).x,(characterSprite.sprite_frames.get_frame_texture("idle",0).get_size()/4).y + 24.0)
	if self.global_position < collidingEdge.centerStage.global_position:
		targetPosition = collidingEdge.global_position + Vector2(-(characterSprite.sprite_frames.get_frame_texture("idle",0).get_size()/2).x,(characterSprite.sprite_frames.get_frame_texture("idle",0).get_size()/4).y + 24.0)
	state.play_animation("edgeSnap")
	await tween_global_position(targetPosition, animationPlayer.get_current_animation_length()).finished
	#calculate edge Invincibility time
	change_state(Globals.CharacterState.EDGE)
		

func get_character_size():
	return characterSprite.sprite_frames.get_frame_texture("idle",0).get_size()

# Godot 4: substitui o no Tween do Godot 3 (interpolate_property + start).
# Retorna o Tween para quem precisa aguardar o fim (sinal finished).
func tween_global_position(targetPosition: Vector2, duration: float) -> Tween:
	var t = create_tween()
	t.tween_property(self, "global_position", targetPosition, duration)
	return t

# Carrega o JSON de ataques (frame data) do personagem. O formato dos dados
# e o mesmo do Godot 3; so o parser muda (FileAccess + JSON.parse_string).
func load_attack_data(path: String):
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("load_attack_data: nao foi possivel abrir " + path)
		return
	attackData = JSON.parse_string(file.get_as_text())
	file.close()
	
func disable_invincibility_edge_action():
	state.invincibilityTimer.stop_timer()
	enable_disable_hurtboxes(true)
			
func roll_calculator(distance): 
	if currentMoveDirection == Globals.MoveDirection.LEFT:
		distance = abs(distance) 
		velocity.x = distance
	else:
		distance = abs(distance)* -1
		velocity.x = distance
		
func roll_calculator_tech(distance): 
	if state.get_input_direction_x() >= 0:
		distance = abs(distance) 
		velocity.x = distance
	else:
		distance = abs(distance)* -1
		velocity.x = distance
		
func finish_attack_animation(step):
	if state.inLandingLag: 
		return
	match step:
		0:
			disabledEdgeGrab = false
			if state.enable_player_input():
				match currentState:
					Globals.CharacterState.ATTACKGROUND:
						applySideStepFrames = true
						smashAttack = null
						applyLandingLag = null
						if !state.check_character_crouch():
							change_state(Globals.CharacterState.GROUND)
						disableInput = false
					Globals.CharacterState.ATTACKAIR:
						change_state(Globals.CharacterState.AIR)
						smashAttack = null

#overwrite in character to make special moves change to different states afterwards
func finish_special_animation(step):
	enableSpecialInput = false
	projectileIntangible = false
	if state.enable_player_input():
		if onSolidGround:
			applySideStepFrames = true
			smashAttack = null
			if !state.check_character_crouch():
				change_state(Globals.CharacterState.GROUND)
			disableInput = false
		else:
			disableInput = false
			# Mecanicas/fisica: upspecial no ar termina em HELPLESS
			# (genero: recovery gasta, so deriva ate pousar/borda).
			if currentAttack == Globals.CharacterAnimations.UPSPECIAL:
				change_state(Globals.CharacterState.HELPLESS)
			else:
				change_state(Globals.CharacterState.AIR)
			smashAttack = null
		
func apply_attack_animation_steps(step = 0):
	pass
	
func apply_special_animation_steps(step = 0):
	pass
	
func apply_item_throw_animation_step(step = 0):
	match step:
		0:
			grabbedItem.on_projectile_throw(currentAttack)
			grabbedItem = null
		1: 
			pass
	
func jab_animation_step(step = 0):
	match step: 
		0: 
			comboNextJab = true
			# Mecanicas/fisica: passo a frente do jab (genero) — com o
			# decaimento de lancamento do genero, sem o passo o jab3
			# nao alcancava mais o oponente empurrado.
			if onSolidGround and currentAttack in [Globals.CharacterAnimations.JAB1, Globals.CharacterAnimations.JAB2]:
				velocity.x = (300.0 if currentMoveDirection == Globals.MoveDirection.RIGHT else -300.0)
		1:
			comboNextJab = false
	
func is_attacked_calculations(damage, hitStun,launchAngle, launchVectorInversion, launchVelocity, weightLaunchVelocity, knockBackScaling,  attackingObjectGlobalPosition):
	lastBounceCollision = null
	hitsTaken += 1
	damagePercent += damage
	#set gui percent 
	characterGUI.set_damage_percent(damagePercent)
	if weightLaunchVelocity == 0:
		if state.hitlagAttackedTimer.get_time_left():
			attackedCalculatedVelocity += calculate_attack_knockback(damage, launchVelocity, knockBackScaling)
		else:
			attackedCalculatedVelocity = calculate_attack_knockback(damage, launchVelocity, knockBackScaling)
	else:
		if state.hitlagAttackedTimer.get_time_left():
			attackedCalculatedVelocity += calculate_attack_knockback_weight_based(damage, weightLaunchVelocity, knockBackScaling)
		else:
			attackedCalculatedVelocity = calculate_attack_knockback_weight_based(damage, weightLaunchVelocity, knockBackScaling)
	#check superaromour 
	if superarmour_handler(damage):
		return 
	velocity = Vector2.ZERO
	if attackedCalculatedVelocity == 0: 
		initLaunchVelocity = Vector2.ZERO
	else:
		var launchVector = calculate_launch_vector(launchAngle, attackedCalculatedVelocity)
		if launchVectorInversion:
			launchVector.x = launchVector.x*-1
		# Auditoria: initLaunchVelocity e o VETOR COMPLETO (direcao x KB).
		# O template guardava so a direcao unitaria e o lancamento
		# aplicava 1 px/s — ninguem voava, combos/KO nao existiam.
		initLaunchVelocity = launchVector * attackedCalculatedVelocity
	if attackedCalculatedVelocity > tumblingThreashold || currentState == Globals.CharacterState.INGRAB:
	#todo: calculate if in tumble animation
		shortHitStun = false
	else: 
		shortHitStun = true
	# Auditoria: hitstun derivado do knockback (genero: 0.4*KB - 1, min 5),
	# para os combos escalarem com a %. O hitStun do JSON vira BONUS por
	# golpe (calibrado para preservar o comportamento a 0%).
	var kb_units = attackedCalculatedVelocity / 5.0
	backUpHitStunTime = clampi(int(round(0.4 * kb_units)) - 1 + int(hitStun), 5, 240)
	# Essencia: apanhar tambem enche um pouco o medidor
	add_essence(damage * 0.45)
	# Laboratorio: ultimo hit sofrido (% apos o hit e velocidade de lancamento)
	labLastHitPercent = damagePercent
	labLastHitLaunchSpeed = attackedCalculatedVelocity
	labLastHitFrame = Engine.get_physics_frames()
	if characterShield.shieldBreak:
		characterShield.shieldBreak_end()
		
func calculate_launch_vector(launchAngle, knockBack):
	var launchVector = Vector2(cos(launchAngle), sin(launchAngle))
#	print("type of json angle " +str(launchAngle))
	match launchAngle: 
		deg_to_rad(0.0): 
			pass
#			print("Zero angle")
		deg_to_rad(361.0):
			var scaling = 0.25*PI*clamp(knockBack / 1500, 0.0, 1.0)
			launchVector = Vector2(cos(2*PI-scaling), sin(2*PI-scaling))
#			print("sakurai angle "+ str(launchVector))
#			print("sakurai angle scaling "+str(scaling))
		_:
			pass
#			print("Normal angle nothing to see here " +str(launchAngle))
	return launchVector
		
func is_attacked_calculations_perfect_shield():
	#todo: add perfect shield animation and particle effects
	print("perfect shield")
	
func is_attacked_in_shield_calculations(damage, shieldStunMultiplier, shieldDamage, attackingObject):
	shieldStunFrames = int(floor(damage * 0.8 * shieldStunMultiplier + 2))
	characterShield.buffer_shield_damage(damage, shieldDamage)
	# Auditoria: pushback do escudo escala com o dano (era fixo em 400)
	# e o atacante tambem e empurrado um pouco (como no genero).
	velocity = Vector2.ZERO
	var pushDirection = 1
	if attackingObject.global_position.x <= self.global_position.x:
		pushDirection = 1
	elif attackingObject.global_position.x >= self.global_position.x:
		pushDirection = -1
	var pushSpeed = clampf(150.0 + damage * 25.0, 150.0, 700.0)
	initLaunchVelocity = pushDirection * Vector2(pushSpeed, 0)
	if attackingObject.is_in_group("Character") and attackingObject.onSolidGround != null:
		attackingObject.velocity.x = -pushDirection * clampf(80.0 + damage * 8.0, 80.0, 240.0)
	bufferHitLagFrames = hitLagFrames
	
func calculate_attack_knockback(attackDamage, attackBaseKnockBack, knockBackScaling):
	var calculatedKnockBack = (((((damagePercent/2+(damagePercent*attackDamage)/4)*200/(weight*100/2+100)*1.4)+18)*knockBackScaling)+(attackBaseKnockBack))*1
	# Auditoria: agachar reduz o knockback (crouch-cancel leve do genero)
	if currentState == Globals.CharacterState.CROUCH:
		calculatedKnockBack *= 0.85
	# Auditoria: "rage" leve — atacante com % alto bate um pouco mais forte
	calculatedKnockBack *= 1.0 + 0.1 * clampf(lastAttackerPercent / 150.0, 0.0, 1.0)
	return calculatedKnockBack * 5
	
func calculate_attack_knockback_weight_based(attackDamage, attackBaseKnockBack, knockBackScaling):
	knockBackScaling = 1
	var calculatedKnockBack = attackBaseKnockBack*7+((1/2+(1*attackDamage)/4)*5*knockBackScaling)*(2/weight)
#	var calculatedKnockBack = (((((attackDamage/2+(attackDamage*attackDamage)/4)*200/(1*100/2+100)*1.4)+18)*knockBackScaling)+(attackBaseKnockBack))*1
#	print("calculatedKnockBackWeightBased " +str(calculatedKnockBack))
	return calculatedKnockBack
	
func apply_throw(actionType):
	var currentAttackData = (inGrabByCharacter.attackData[Globals.CharacterAnimations.keys()[actionType]])
	var attackDamage = currentAttackData["damage"]
	if actionType == Globals.CharacterAnimations.GRABJAB:
		return
	# Essencia + staleness do throw (quem joga e o grabber)
	inGrabByCharacter.add_essence(3.0)
	inGrabByCharacter.push_stale(actionType)
	lastAttackerPercent = inGrabByCharacter.damagePercent
	var hitStun = currentAttackData["hitStun"]
	var launchAngle = deg_to_rad(currentAttackData["launchAngle"])
	var launchVector = Vector2(cos(launchAngle), sin(launchAngle))
	var launchVectorX = launchVector.x
	var knockBackScaling = currentAttackData["knockBackGrowth"]/100
	#inverse x launch diretion depending on character position
	if global_position.x < inGrabByCharacter.global_position.x:
		launchVectorX *= -1
#	else:
#		launchVectorX = abs(launchVectorX)
	var launchVectorY = launchVector.y
	var launchVelocity = currentAttackData["launchVelocity"]
	var weightLaunchVelocity = currentAttackData["launchVelocityWeight"]
	var launchVectorInversion = Globals.launchVector_inversion(currentAttackData, inGrabByCharacter, self)
	self.global_position = inGrabByCharacter.global_position
	var isProjectile = false
	inGrabByCharacter = null
	bufferHitLagFrames = hitLagFrames
	print("buffered hitlag frames throw " +str(bufferHitLagFrames))
	change_state(Globals.CharacterState.HITSTUNAIR)
	is_attacked_calculations(attackDamage, hitStun, launchAngle, launchVectorInversion, launchVelocity, weightLaunchVelocity, knockBackScaling,  inGrabByCharacter)
#	if shortHitStun:
#		state.play_animation("hurt_short")
#	elif !shortHitStun:
#		state.play_animation("hurt")
#	state.create_hitlagAttacked_timer(hitLagFrames)
#	inGrabByCharacter = null

func apply_smash_attack_steps(step = 0):
	match step:
		0:
			comboNextSmash = false
			disableInputDI = false
			chargingSmashAttack = true
		1:
			if chargingSmashAttack:
				animationPlayer.pause()
		2:
			animationPlayer.play()
		3:
			comboNextSmash = true

func apply_hurt_animation_step(step =0):
	match step: 
		0:
			disableInputDI = false
		1:
			#if !onSolidGround:
			if currentState == Globals.CharacterState.HITSTUNAIR:
				animationPlayer.pause()
			#else:
				#print(onSolidGround.name)
				
func shieldbreak_animation_step(step = 0):
	match step: 
		0: 
			enableShieldBreakGroundCheck = true
		1:
			state.play_animation("shieldBreakAirLoop")
		2:
			characterSprite.set_rotation_degrees(0.0)
			state.play_animation("shieldBreakLanding")
		3:
			state.play_animation("shieldBreakGroundLoop")
			
func dodge_animation_step(step = 0):
	match step: 
		0:
			match animationPlayer.get_current_animation():
				"roll":
					roll_calculator(rollDistance)
			disableInput = true
		1:
			state.create_invincibility_timer(rollInvincibilityFrames)
		2:
			if onSolidGround && Input.is_action_pressed(shield):
				change_state(Globals.CharacterState.SHIELD)
			elif state.enable_player_input():
				applySideStepFrames = true
				change_state(Globals.CharacterState.GROUND)
			
func getup_animation_step(step = 0):
	match step: 
		0:
			disableInput = true
			match animationPlayer.get_current_animation():
				"roll_getup":
					state.create_invincibility_timer(rollGetupInvincibilityFrames)
				"normal_getup":
					state.create_invincibility_timer(normalGetupInvincibilityFrames)
				"ledgeAttack_getup":  # Mecanicas/fisica: era "attack_getup" e o match nunca casava
					state.create_invincibility_timer(attackGetupInvincibilityFrames)
				"jump_getup":
					state.create_invincibility_timer(jumpGetupInvincibilityFrames)
		1:
			if state.enable_player_input():
				applySideStepFrames = true
				velocity = Vector2.ZERO
				change_state(Globals.CharacterState.GROUND)

func jump_getup_animation_step(step = 0):
	match step:
		0:
			if state.enable_player_input():
				queueFreeFall = true
				match currentMoveDirection:
					Globals.MoveDirection.LEFT:
						velocity = Vector2(-150, -1000)
					Globals.MoveDirection.RIGHT:
						velocity = Vector2(150, -1000)
				change_state(Globals.CharacterState.AIR)
			else:
				match currentMoveDirection:
					Globals.MoveDirection.LEFT:
						velocity = Vector2(-150, -1000)
					Globals.MoveDirection.RIGHT:
						velocity = Vector2(150, -1000)
				queueFreeFall = true

			
func apply_grab_animation_step(step = 0):
	match step: 
		0:
			grabbedCharacter = null
		1:
			if grabbedCharacter == null: 
				disableInput = false
				if Input.is_action_pressed(shield):
					change_state(Globals.CharacterState.SHIELD)
				else:
					change_state(Globals.CharacterState.GROUND)
			else: 
				velocity.x = 0
				# Auditoria: duracao do grab escala com a % da vitima
				# (genero); a vitima encurta mashando (InGrabState).
				var grab_duration = clampi(50 + int(grabbedCharacter.damagePercent * 1.2), 50, 300)
				state.create_grab_timer(grab_duration)
				
func disable_input_animation_step(step = 0):
	match step: 
		0:
			disableInput = true
		1:
			disableInput = false
			#apply grabjab to grabbed enemy
			if currentState == Globals.CharacterState.GRAB\
			&& currentAttack == Globals.CharacterAnimations.GRABJAB:
				state.gravity_on_off("on")
				grabbedCharacter.apply_throw(currentAttack)
			
func apply_throw_animation_step(step = 0):
	match step: 
		0:
			state.grabTimer.stop()
			disableInput = true
			toggle_all_hitboxes("off")
		1:
			state.gravity_on_off("on")
			# Auditoria: o agarrado pode ter escapado (mash) antes do
			# step do throw — sem guarda, apply_throw em Nil quebrava
			if grabbedCharacter != null:
				grabbedCharacter.apply_throw(currentAttack)
				grabbedCharacter = null
			state.create_hitlag_timer(hitLagFrames)
		2: 
			disableInput = false
#			currentMaxSpeed = baseWalkMaxSpeed
			change_state(Globals.CharacterState.GROUND)
			

func apply_tech_animation_step_ground(step = 0):
	match step: 
		0: 
			disableInput = true
		1:
			if onSolidGround && Input.is_action_pressed(shield):
				change_state(Globals.CharacterState.SHIELD)
			elif state.enable_player_input():
				applySideStepFrames = true
				change_state(Globals.CharacterState.GROUND)

func apply_tech_roll_animation_step_ground(step = 0):
	match step: 
		0: 
			disableInput = true
			match animationPlayer.get_current_animation():
				"techroll":
					roll_calculator_tech(techRollDistance)
		1:
			if onSolidGround && Input.is_action_pressed(shield):
				change_state(Globals.CharacterState.SHIELD)
			elif state.enable_player_input():
				applySideStepFrames = true
				change_state(Globals.CharacterState.GROUND)
				
func apply_tech_animation_step_air(step = 0):
	match step: 
		0: 
			disableInput = true
		1:
#			state.bufferedInput = Globals.CharacterAnimations.JUMP
			if state.enable_player_input():
				change_state(Globals.CharacterState.AIR)

func enable_disable_hurtboxes(enable = true):
	for singleHurtbox in hurtBox.get_children():
		if enable:
			singleHurtbox.set_deferred("disabled",false)
		else:
			singleHurtbox.set_deferred("disabled",true)

func other_character_state_changed():
	emit_signal("character_state_changed", self, currentState)

func set_current_hitbox(hitBoxNumber):
	currentHitBox = hitBoxNumber

func _on_AnimationPlayer_animation_finished(anim_name):
	if Globals.attackAnimationList.has(anim_name):
		finish_attack_animation(0)
	if Globals.specialAnimationList.has(anim_name):
		finish_special_animation(0)

func change_state(new_state, transitionBufferedInput = null):
	var changeToState = new_state
	# Essencia: o especial potencializado termina ao sair dos estados
	# de especial (o multiplicador nao vaza para outros golpes).
	if new_state != Globals.CharacterState.SPECIALGROUND and new_state != Globals.CharacterState.SPECIALAIR:
		projectileIntangible = false
	if essenceEmpowered and new_state != Globals.CharacterState.SPECIALGROUND and new_state != Globals.CharacterState.SPECIALAIR:
		essenceEmpowered = false
		attackMultiplicator = 1.0
		if visual3d != null:
			visual3d.set_empowered(false)
	if state != null:
		var returnValues = check_state_transition(changeToState, transitionBufferedInput)
		changeToState = returnValues[0]
		transitionBufferedInput = returnValues[1]
		if bufferInvincibilityFrames == 0:
			bufferInvincibilityFrames = round(state.invincibilityTimer.get_time_left()*60)
	if currentState == changeToState:
		print(str(Globals.CharacterState.keys()[new_state]) +" Switching to current state again ")
		state.switch_to_current_state_again(transitionBufferedInput)
		return
	if stateChangedThisFrame:
		print(str(Globals.CharacterState.keys()[new_state]) +" State already changed this frame ")
		return
	stateChangedThisFrame = true
	moveTransitionBufferedInput = null
	enable_disable_hurtboxes(true)
#	check_character_tilt_walk(new_state)
	if state != null:
		state.stateDone = true
		bufferedAnimation = state.bufferedAnimation
		state.queue_free()
#		if state.is_queued_for_deletion():
#			print(str(state.name) +" STATE CAN BE QUEUED FREE AFTER FRAME")
#		else:
#			print(str(state.name) +"STATE CANNOT BE QUEUED FREE AFTER FRAME")
#	print(self.name + " Changing to " +str(Globals.CharacterState.keys()[changeToState]) + " transitionBufferedInput " +str(transitionBufferedInput))
#	if changeToState == Globals.CharacterState.AIR:
#		pass
	state = state_factory.get_state(changeToState).new()
	state.name = Globals.CharacterState.keys()[new_state]
#	if state.get_parent():
#		print("currentstate " +str(currentState) + " new state " +str(new_state))
#		print("state " +str(Globals.CharacterState.keys()[changeToState]) + " already has parent " +str(state.get_parent()))
	state.setup(Callable(self, "change_state"),transitionBufferedInput, animationPlayer, self)
	currentState = changeToState
	emit_signal("character_state_changed", self, currentState)
	add_child(state)
	
func check_state_transition(changeToState, transitionBufferedInput):
	if changeToState == Globals.CharacterState.GROUND:
		match currentState:
			Globals.CharacterState.ATTACKAIR:
				if moveAirGroundTransition.has(currentAttack):
					if moveAirGroundTransition.get(currentAttack): 
						airGroundMoveTransition = true
						moveTransitionBufferedInput = state.bufferedInput
						changeToState = Globals.CharacterState.ATTACKGROUND
			Globals.CharacterState.SPECIALAIR:
				if moveAirGroundTransition.has(currentAttack):
					if moveAirGroundTransition.get(currentAttack): 
						airGroundMoveTransition = true
						moveTransitionBufferedInput = state.bufferedInput
						changeToState = change_to_special_state()
	elif changeToState == Globals.CharacterState.AIR:
		match currentState:
			Globals.CharacterState.ATTACKGROUND:
				if moveGroundAirTransition.has(currentAttack):
					if moveGroundAirTransition.get(currentAttack): 
						groundAirMoveTransition = true
						moveTransitionBufferedInput = state.bufferedInput
						changeToState = Globals.CharacterState.ATTACKAIR
			Globals.CharacterState.SPECIALGROUND:
				if moveGroundAirTransition.has(currentAttack):
					if moveGroundAirTransition.get(currentAttack): 
						groundAirMoveTransition = true
						moveTransitionBufferedInput = state.bufferedInput
						changeToState = change_to_special_state()
			Globals.CharacterState.GROUND:
				if state.shortHopTimer.get_time_left()\
				|| Input.is_action_pressed(jump):
					if Input.is_action_just_pressed(attack):
						transitionBufferedInput = Globals.CharacterAnimations.JAB1
						changeToState = Globals.CharacterState.ATTACKAIR
					else:
						if velocity.y > 0:
							transitionBufferedInput = Globals.CharacterAnimations.JUMP
						changeToState = Globals.CharacterState.AIR
				elif Input.is_action_just_pressed(attack):
#					transitionBufferedInput = Globals.CharacterAnimations.DSMASH
					changeToState = Globals.CharacterState.ATTACKAIR
			Globals.CharacterState.SHIELD:
				if airdodgeAvailable:
					changeToState = Globals.CharacterState.AIRDODGE
	elif changeToState == Globals.CharacterState.GRAB:
		if grabbedItem:
			changeToState = Globals.CharacterState.ATTACKGROUND
	else:
#		bufferInvincibilityFrames = 0.0
		groundAirMoveTransition = false
		airGroundMoveTransition = false
	return [changeToState, transitionBufferedInput]

func create_edgeRegrab_timer(waitTime):
	disabledEdgeGrab = true
	edgeGrabShape.set_deferred("disabled", true)
	Globals.start_timer(edgeRegrabTimer, waitTime)

func on_edgeRegrab_timeout():
	disabledEdgeGrab = false
	if currentState == Globals.CharacterState.AIR && state.get_input_direction_y() < 0.5:
		edgeGrabShape.set_deferred("disabled", false)
		
func create_platformCollisionDisabled_timer(waitTime):
	Globals.start_timer(platformCollisionDisabledTimer, waitTime)
	
func on_platformCollisionDisabled_timeout():
	call_deferred("set_collision_mask_value",2,true)

func toggle_all_hitboxes(onOff, toggleSpecial = false):
	match onOff: 
		"on":
			for areaHitbox in $AnimatedSprite2D/HitBoxes.get_children():
				for hitbox in areaHitbox.get_children():
					if hitbox is CollisionShape2D:
						#todo: maybe change this to handle special hitboxes differently
#						if !toggleSpecial && !hitbox.is_in_group("SpecialHitBox"):
						if backupDisabledHitboxes.has(hitbox):
							hitbox.set_deferred('disabled',false)
		"off":
			backupDisabledHitboxes.clear()
			for areaHitbox in $AnimatedSprite2D/HitBoxes.get_children():
				for hitbox in areaHitbox.get_children():
					if hitbox is CollisionShape2D:
						if !hitbox.is_disabled():
							backupDisabledHitboxes.append(hitbox)
						hitbox.set_deferred('disabled',true)
			
func reset_hitboxes():
	for areaHitbox in $AnimatedSprite2D/HitBoxes.get_children():
		for hitbox in areaHitbox.get_children():
			if hitbox is CollisionShape2D:
				hitbox.set_scale(Vector2(1,1))
				hitbox.set_position(Vector2(0,0))

func on_grab_release():
	#todo grab release motion
	state.gravity_on_off("on")
	inGrabByCharacter = null
	match currentMoveDirection: 
		0: 
			velocity = Vector2(400,-400)
		1: 
			velocity = Vector2(-400,-400)
	change_state(Globals.CharacterState.AIR)

func calculate_hitlag_di():
	# Auditoria: DI gira o lancamento pela componente PERPENDICULAR do
	# input (max 0.17 rad ~ 9,7 graus), como no genero. Input ao longo
	# do lancamento nao muda nada; sem escala de velocidade.
	if initLaunchVelocity == Vector2.ZERO:
		velocity = initLaunchVelocity
		return
	var launch_dir = initLaunchVelocity.normalized()
	var input_vec = Vector2(hitlagDI.x, hitlagDI.y)
	var perp = launch_dir.cross(input_vec)
	var angle = clampf(perp, -1.0, 1.0) * 0.17
	velocity = initLaunchVelocity.rotated(angle)
		
#called whenever character is attacked
func is_attacked_handler(hitLagFrames, attackingObject):
	bufferHitLagFrames = hitLagFrames
	#handle superarmour 
	if superArmourOn:
		state.create_hitlag_timer(bufferHitLagFrames)
	elif currentState == Globals.CharacterState.SHIELD\
	|| currentState == Globals.CharacterState.SHIELDSTUN:
		change_state(Globals.CharacterState.SHIELDSTUN)
	elif !perfectShieldActivated:
		if currentState == Globals.CharacterState.SPECIALAIR\
		|| currentState == Globals.CharacterState.SPECIALGROUND\
		&& currentAttack == Globals.CharacterAnimations.NSPECIAL:
			if chargingProjectile:
				chargingProjectile.queue_free()
				chargingProjectile = null
		change_state(Globals.CharacterState.HITSTUNAIR)
	else:
		state.create_hitlagAttacked_timer(bufferHitLagFrames)
		
func is_attacked_handler_no_knockback(hitLagFrames, attackingObject):
	bufferHitLagFrames = hitLagFrames
	#current animation is not finished on hitlag timeout
	state.create_hitlag_timer(bufferHitLagFrames)
		
func superarmour_handler(damage):
	if damagePercentArmour > 0.0:
		damagePercentArmour -= damage
		if damagePercent > 0.0:
			superArmourOn = true
			return true
	elif knockbackArmour > attackedCalculatedVelocity:
		superArmourOn = true 
		return true
	elif multiHitArmour > hitsTaken:
		superArmourOn = true
		return true
	superArmourOn = false
	return false
		
	
func change_max_speed(xInput):
	if !state.inMovementLag:
		var useXInput = xInput
		if bufferXInput != 0: 
			useXInput = bufferXInput
			bufferXInput = 0
		resetMovementSpeed = true
		if abs(useXInput) > walkThreashold:
			currentMaxSpeed = baseRunMaxSpeed
			state.play_animation("run")
		elif abs(useXInput) == 0:
			currentMaxSpeed = baseWalkMaxSpeed
			state.play_animation("idle")
		else:
			currentMaxSpeed = baseWalkMaxSpeed
			state.play_animation("walk")

#this function has to be implemented for each character
#it determins if on special attack use character changes to specialground or specialair
func change_to_special_state():
	# Padrao da base (Mario/Link sobrescreviam com seus especiais).
	# Sem isto, change_state(null) quebrava o estado de especial.
	if onSolidGround:
		return Globals.CharacterState.SPECIALGROUND
	return Globals.CharacterState.SPECIALAIR

func initialize_special_animation_steps():
	# Chamado pelos estados de especial ao iniciar a animacao.
	# Essencia: se o medidor esta cheio, este especial sai potencializado.
	try_empower_special()
	if currentAttack == Globals.CharacterAnimations.UPSPECIAL:
		on_upspecial_start()

# --- Ganchos de mecanica de especial (mecanicas/fisica) ---
# special_movement_physics: chamado a cada frame fisico pelos estados
# de especial ANTES da integracao de movimento. A base nao faz nada;
# personagens com especial de movimento (ex.: investida do Bruto)
# sobrescrevem para comandar a velocidade durante o especial.
func special_movement_physics(_delta):
	pass

# Upspecial = recovery: impulso vertical proprio + gravidade reduzida
# durante a subida. Ao terminar no ar, o estado vira HELPLESS
# (ver SpecialAirState). Cada personagem afina upspecialVelocity.
func on_upspecial_start():
	velocity.y = -upspecialVelocity
	if velocity.x > airMaxSpeed:
		velocity.x = airMaxSpeed
	elif velocity.x < -airMaxSpeed:
		velocity.x = -airMaxSpeed
	gravity = baseGravity * upspecialGravityScale

func check_special_animation_steps():
	pass

func set_hitboxes_active(active = 0):
	match active:
		0: 
			state.hitBoxesActive = true
		1:
			state.hitBoxesActive = false
					
func apply_special_hitbox_effect_attacked(effectArray, interactionObject, attackingDamage, interactionType):
#	print(self.name + " apply_special_hitbox_effect_attacking " +str(effectArray) + " " +str(attackedObject.name) + " dmg " +str(attackingDamage) + " interactiontype " +str(interactionType))
	var characterInteracted = false
	for effect in effectArray:
		match effect: 
			Globals.SpecialHitboxType.REVERSE:
				if handle_effect_reverse_attacked(interactionType, interactionObject, attackingDamage):
					characterInteracted = true
			Globals.SpecialHitboxType.REFLECT:
				pass
			Globals.SpecialHitboxType.ABSORB:
				pass
			Globals.SpecialHitboxType.COUNTER:
				pass
	return characterInteracted
				
func handle_effect_reverse_attacked(interactionType, interactionObject, attackingDamage):
	match interactionType:
		Globals.HitBoxInteractionType.CLASHED:
			return false
		Globals.HitBoxInteractionType.CONNECTED:
			print(Globals.CharacterState.keys()[currentState])
			if currentState != Globals.CharacterState.SHIELD\
			&& currentState != Globals.CharacterState.SHIELDSTUN\
			&& !perfectShieldActivated:
				reverse_inputs()
				create_reverse_timer(reverseFrames)
				velocity.x *= -1
				match currentMoveDirection:
					Globals.MoveDirection.LEFT:
						currentMoveDirection = Globals.MoveDirection.RIGHT
						mirror_areas()
					Globals.MoveDirection.RIGHT:
						currentMoveDirection = Globals.MoveDirection.LEFT
						mirror_areas()
				return true
	return false

func handle_effect_counter_attacked(interactionType, interactionObject, attackingDamage):
	match interactionType:
		Globals.HitBoxInteractionType.CLASHED:
			toggle_all_hitboxes("off")
			bufferedCounterDamage = attackingDamage
			change_state(Globals.CharacterState.COUNTER)
		Globals.HitBoxInteractionType.CONNECTED:
			pass

func reverse_inputs():
	if reverseTimer.get_time_left():
		return
	if left == characterControls.get("left")\
	&& right == characterControls.get("right"):
		left = characterControls.get("right")
		right = characterControls.get("left")
	else:
		right = characterControls.get("right")
		left = characterControls.get("left")

func create_reverse_timer(waitTime):
	Globals.start_timer(reverseTimer, waitTime)

func on_reverse_timeout():
	reverse_inputs()

func is_currentAttack_itemthrow():
	match currentAttack:
		Globals.CharacterAnimations.THROWITEMDOWN:
			return true
		Globals.CharacterAnimations.THROWITEMFORWARD:
			return true
		Globals.CharacterAnimations.THROWITEMUP:
			return true
	return false
	
func get_input_direction_x():
	return Input.get_action_strength(right) - Input.get_action_strength(left)
			
func get_input_direction_y():
	return Input.get_action_strength(down) - Input.get_action_strength(up)
	
func mirror_areas():
	# Auditoria: espelhamento deterministico a partir da direcao atual
	# (antes apply_scale(-1,1) nos dois sentidos = toggle cego, fragil
	# e dependente de quantas vezes era chamado).
	var dir_sign = -1.0 if currentMoveDirection == Globals.MoveDirection.LEFT else 1.0
	transform = Transform2D(Vector2(baseScale * dir_sign, 0), Vector2(0, baseScale), position)

# Vira o personagem para uma direcao (spawn/respawn/turnaround).
func face_direction(dir, snap_visual = false):
	if currentMoveDirection != dir:
		currentMoveDirection = dir
		mirror_areas()
	if snap_visual and visual3d != null:
		visual3d.snap_facing()

# Vira o personagem para um x do mundo (centro do estagio/oponente).
func face_toward_x(world_x, snap_visual = false):
	face_direction(Globals.MoveDirection.RIGHT if world_x >= global_position.x else Globals.MoveDirection.LEFT, snap_visual)

func attack_handler_air_throw_attack():
	if (abs(get_input_direction_x()) == 0) \
	&& get_input_direction_y() == 0:
		currentAttack = Globals.CharacterAnimations.THROWITEMFORWARD
		state.play_attack_animation("throw_item_forward")
	elif get_input_direction_y() < 0:
		currentAttack = Globals.CharacterAnimations.THROWITEMUP
		state.play_attack_animation("throw_item_up")
	elif get_input_direction_y() > 0:
		currentAttack = Globals.CharacterAnimations.THROWITEMDOWN
		state.play_attack_animation("throw_item_down")
	elif get_input_direction_x() > 0:
		if currentMoveDirection == Globals.MoveDirection.LEFT:
			currentMoveDirection = Globals.MoveDirection.RIGHT
			mirror_areas()
		currentAttack = Globals.CharacterAnimations.THROWITEMFORWARD
		state.play_attack_animation("throw_item_forward")
	elif get_input_direction_x() < 0:
		if currentMoveDirection == Globals.MoveDirection.RIGHT:
			currentMoveDirection = Globals.MoveDirection.LEFT
			mirror_areas()
		currentAttack = Globals.CharacterAnimations.THROWITEMFORWARD
		state.play_attack_animation("throw_item_forward")

#checks if current attack/state can catch item, pick up item
func check_item_catch_attack():
	if grabbedItem: 
		return false
	match currentState:
		Globals.CharacterState.ATTACKAIR:
			return true
		Globals.CharacterState.ATTACKGROUND:
			match currentAttack:
				Globals.CharacterAnimations.FSMASH: 
					return false
				Globals.CharacterAnimations.DSMASH:
					return false
				Globals.CharacterAnimations.UPSMASH:
					return false
			return true
	return false

func set_character_z_index(index):
	self.set_z_index(index)
	
func cancel_charge_transition():
	if cancelChargeTransition:
		animationPlayer.stop()
		match cancelChargeTransition:
			Globals.CharacterAnimations.ROLL:
				if rollType == left:
					if currentMoveDirection != Globals.MoveDirection.RIGHT:
						currentMoveDirection = Globals.MoveDirection.RIGHT
						mirror_areas()
					change_state(Globals.CharacterState.ROLL)
				elif rollType == right:
					if currentMoveDirection != Globals.MoveDirection.LEFT:
						currentMoveDirection = Globals.MoveDirection.LEFT
						mirror_areas()
					change_state(Globals.CharacterState.ROLL)
			Globals.CharacterAnimations.SPOTDODGE:
				velocity.x = 0
				change_state(Globals.CharacterState.SPOTDODGE)
			Globals.CharacterAnimations.JUMP:
				change_state(Globals.CharacterState.AIR)
				if !Input.is_action_pressed(jump):
					state.shortHop = true
				state.process_jump()
			Globals.CharacterAnimations.DOUBLEJUMP:
				change_state(Globals.CharacterState.AIR)
				state.double_jump_handler()
			Globals.CharacterAnimations.AIRDODGE:
				change_state(Globals.CharacterState.AIRDODGE)
			Globals.CharacterAnimations.SHIELD:
				change_state(Globals.CharacterState.SHIELD)
	cancelChargeTransition = null
					
func apply_charge_projectile_pushback(pushVelocity):
	if !onSolidGround: 
		match currentMoveDirection:
			Globals.MoveDirection.LEFT:
				velocity.x += pushVelocity
			Globals.MoveDirection.RIGHT:
				velocity.x -= pushVelocity
				
func get_attack_damage_multipliers():
	return smashAttackMultiplier * attackMultiplicator

# Limpa o registro anti-retrigger das hitboxes (novo golpe/ativacao)
func clear_hit_registry():
	var hb = get_node_or_null("AnimatedSprite2D/HitBoxes")
	if hb != null and hb.has_method("clear_hit_registry"):
		hb.clear_hit_registry()

# --- Essencia (sistema original do Eden Fight, atras de flag) ---
# Medidor 0-100: enche ao acertar (0.8/%), ao apanhar (0.35/%) e com
# smash/throw (+3). Cheio, o proximo especial vira "Especial
# Despertado": dano x1.5 (o knockback sobe pela formula) e esvazia.
func add_essence(amount):
	if !Globals.eden_essence_enabled:
		return
	essence = clampf(essence + amount, 0.0, 100.0)
	if characterGUI != null and characterGUI.has_method("set_essence"):
		characterGUI.set_essence(essence / 100.0)

func try_empower_special():
	if !Globals.eden_essence_enabled or essenceEmpowered:
		return false
	if essence >= 100.0:
		essence = 0.0
		essenceEmpowered = true
		attackMultiplicator = 1.5
		if characterGUI != null and characterGUI.has_method("set_essence"):
			characterGUI.set_essence(0.0)
		if visual3d != null:
			visual3d.set_empowered(true)
		return true
	return false

# --- Staleness (genero): repetir o mesmo golpe enfraquece o dano ---
func stale_multiplier(move):
	var count = 0
	for m in staleQueue:
		if m == move:
			count += 1
	return maxf(1.0 - 0.08 * count, 0.6)

func push_stale(move):
	staleQueue.append(move)
	if staleQueue.size() > 9:
		staleQueue.pop_front()
				
func check_move_connected_interaction():
	pass
				
func start_game():
	disableInput = false
	change_state(Globals.CharacterState.GROUND)

func reset_all():
	stocks -= 1
	damagePercent = 0.0
	# Auditoria: restaura os stats BASE do personagem (antes valores
	# fixos do Sandbag apagavam a identidade apos o respawn).
	walkMaxSpeed = baseWalkMaxSpeed
	runMaxSpeed = baseRunMaxSpeed
	airMaxSpeed = baseAirMaxSpeed
	maxFallSpeed = baseMaxFallSpeed
	currentMaxSpeed = baseWalkMaxSpeed
	essence = 0.0
	essenceEmpowered = false
	if characterGUI != null and characterGUI.has_method("set_essence"):
		characterGUI.set_essence(0.0)
	if visual3d != null:
		visual3d.set_empowered(false)
	pushingAction = false
	droppedPlatform = false
	#jump
	jumpCount = 0
	airTime = 0
	#platform
	platformCollision = null
	atPlatformEdge = null
	#edge
	snappedEdge = null
	disabledEdgeGrab = false
	onEdge = false
	canGetEdgeInvincibility = true
	stageSlideCollider = null
	#attack 
	smashAttack = null
	currentAttack = null
	jabCount = 0
	chargingSmashAttack = false
	bufferedSmashAttack = null
	currentHitBox = 1
	#movement
	pushingCharacter = null
	disableInputDI = false
	currentPushSpeed = 0
	velocity = Vector2.ZERO
	onSolidGround = null
	resetMovementSpeed = false
	shortTurnAround = false
	bufferXInput = 0
	#hitstun 
	characterBouncing = false
	lastVelocity = Vector2.ZERO
	stageBounceCollider = null
	#shield
	rolling = false
	perfectShieldActivated = false
	shieldDropped = false
	#grab
	grabbedCharacter = null
	inGrabByCharacter = null
	gravity = baseGravity
	#hitlag 
	backUpHitStunTime = 0
	backUpDisableInputDI = false
	backUpDisableInput = false
	backupStopAnimation = false
	hitlagDI = Vector2.ZERO
	applySideStepFrames = true
	bufferedInputSmashAttack = false
	getUpType = null
	rollType = null
	characterTargetGetUpPosition = null
	bufferHitLagFrames = 0
	#var bufferFTiltWalk = false
	stopAreaEntered = false
	applyLandingLag = null
	queueFreeFall = false
	#last bounce collision platform 
	lastBounceCollision = null
	#airdodge
	currentAirDodgeType = null
	#stopAreaVelocity
	stopAreaVelocity = Vector2.ZERO
	#airdodge
	airdodgeAvailable = true
	#jab combo
	comboNextJab = false
	#shorthopAttack 
	shortHopAttack = false
	#state already changed 
	stateChangedThisFrame = false
	#turn around smash 
	turnAroundSmashAttack = false
	#buffered animation 
	bufferedAnimation = null
	#superarmour 
	superArmourOn = false
	damagePercentArmour = 0.0
	knockbackArmour = 0.0
	multiHitArmour = 0
	hitsTaken = 0
	#dictionary to keep moves that transition from attackair to attackground and vice versa in check
	#dictionary to keep moves that transition from specialair to specialground and vice versa in check
	#value of dictionary checks if move continous on ground(1) or applies landing lag while finishing animation(0)
	moveAirGroundTransition.clear()
	moveGroundAirTransition.clear()
	groundAirMoveTransition = false
	airGroundMoveTransition = false
	moveTransitionBufferedInput = null
	#buffer Invincibilty frames to next state 
#	bufferInvincibilityFrames = 0
	#upspecial 
	upSpecialAnimationStep = 0
	downSpecialAnimationStep = 0
	sideSpecialAnimationStep = 0
	neutralSpecialAnimationStep = 0
	enableSpecialInput = false
	#rehit 
	attackRehit = true
	#reversed inputs 
	reversedInputs = false
	#items 
	if grabbedItem:
		grabbedItem.queue_free()
	grabbedItem = null
	#charging projectile 
	if chargingProjectile:
		chargingProjectile.queue_free()
	chargingProjectile = null
	#backuped disabled hitboxes
	backupDisabledHitboxes.clear()
	#if multiple character attacks connected but cannot clash 
	multiObjectsConnected = false
	#charges can be cannceled with multiple actions, save action pressed and execute after cancel animation finished
	cancelChargeTransition = null
	#set character gui
	characterGUI.set_damage_percent(0.0)
	characterGUI.remove_stock()
