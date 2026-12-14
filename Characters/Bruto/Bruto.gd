extends "res://Characters/Character.gd"

# Bruto — BASE DE TESTE DE MECANICAS do Eden Fight (etapa mecanicas/fisica).
# Papel: brutamontes pesado (conceito A aprovado pelo Breno). SEM visual
# final: usa o rig/modelo do Knight (KayKit CC0) com tint quente e escala
# maior so para se distinguir no teste. O personagem final (modelo, nome,
# arte) sera planejado pelo Breno depois — esta ficha e o molde.
#
# Mecanicas proprias:
# - Sidespecial = INVESTIDA DE OMBRO: startup 6f, ativo f7-21 com
#   velocidade comandada (800->520 px/s), recuperacao ate f52.
# - Despertado (Essencia cheia): investida mais longa (1080->700) e
#   ATRAVESSA PROJETEIS durante o ativo (destroi o projetil, sem dano).
# - Nspecial = punho pesado (melee, sem projetil).
# - Fsmash = ombro/punho (KO na faixa de 85-95% no centro).

var chargeFrame = 0
var chargeDir = 1.0
var chargeEmpowered = false
var chargeAirborne = false

const CHARGE_STARTUP = 6
const CHARGE_ACTIVE_END = 21
const CHARGE_V_START = 800.0
const CHARGE_V_END = 520.0
const CHARGE_V_START_AWAKENED = 1080.0
const CHARGE_V_END_AWAKENED = 700.0
const CHARGE_AIR_GRAVITY_SCALE = 0.35

func _ready():
	set_base_stats()
	super()
	if up == "":
		up = Globals.controlsP1.get("up")
		down = Globals.controlsP1.get("down")
		left = Globals.controlsP1.get("left")
		right = Globals.controlsP1.get("right")
		shield = Globals.controlsP1.get("shield")
		jump = Globals.controlsP1.get("jump")
		attack = Globals.controlsP1.get("attack")
		grab = Globals.controlsP1.get("grab")
		special = Globals.controlsP1.get("special")
	load_attack_data("res://Characters/Bruto/brutoAttacks.json")

func set_base_stats():
	weight = 2.6
	baseWalkMaxSpeed = 240
	walkMaxSpeed = 240
	baseRunMaxSpeed = 500
	runMaxSpeed = 500
	baseAirMaxSpeed = 440
	airMaxSpeed = 440
	jumpSpeed = 820
	shortHopSpeed = 625
	doubleJumpSpeed = 755
	gravity = 2150
	baseGravity = 2150
	baseMaxFallSpeed = 920
	maxFallSpeed = 920
	maxFallSpeedFastFall = 1280
	upspecialVelocity = 820.0
	jabCombo = 2
	currentMaxSpeed = baseWalkMaxSpeed
	# Visual de teste: rig do Knight, tint quente, um pouco maior.
	visualModelPath = "res://Characters/Placeholder3D/Knight.glb"
	visualTint = Color(1.05, 0.88, 0.72)
	hudColor = Color(1.0, 0.62, 0.25)
	visualModelScale = 1.06
	visualClipOverrides = {
		"sidespecial": "Dodge_Forward",
		"sidespecialair": "Dodge_Forward",
		"fsmash": "Melee_Unarmed_Attack_Punch_A",
		"neutralspecial": "Melee_Unarmed_Attack_Punch_A",
		"neutralspecialair": "Melee_Unarmed_Attack_Punch_A",
		"jab1": "Melee_Unarmed_Attack_Punch_A",
		"jab2": "Melee_Unarmed_Attack_Punch_A",
		"jab3": "Melee_Unarmed_Attack_Kick",
	}
	animSpeedMap = {
		"jab1": 1.05, "jab2": 1.05, "jab3": 0.95,
		"ftilt": 0.95, "uptilt": 1.0, "dtilt": 1.0,
		"fsmash": 1.05, "upsmash": 1.05, "dsmash": 1.05,
		"nair": 1.1, "fair": 1.2, "bair": 1.1, "upair": 1.1, "dair": 1.35,
		"dash_attack": 1.4, "run": 0.95, "walk": 0.95,
		"neutralspecial": 0.9, "upspecial": 1.05, "sidespecial": 1.25,  # hitbox ativa ~f8, alinhada ao inicio do movimento
	}

func initialize_special_animation_steps():
	super.initialize_special_animation_steps()
	if currentAttack == Globals.CharacterAnimations.SIDESPECIAL:
		if !specialContinuing:
			chargeFrame = 0
			chargeEmpowered = essenceEmpowered
			chargeDir = -1.0 if currentMoveDirection == Globals.MoveDirection.LEFT else 1.0
			chargeAirborne = onSolidGround == null
			if chargeAirborne:
				airSpecialUsed = true
		specialContinuing = false

func special_movement_physics(delta):
	if currentAttack != Globals.CharacterAnimations.SIDESPECIAL:
		return
	if currentState != Globals.CharacterState.SPECIALGROUND and currentState != Globals.CharacterState.SPECIALAIR:
		return
	chargeFrame += 1
	var v_start = CHARGE_V_START_AWAKENED if chargeEmpowered else CHARGE_V_START
	var v_end = CHARGE_V_END_AWAKENED if chargeEmpowered else CHARGE_V_END
	if chargeFrame <= CHARGE_STARTUP:
		# Startup: planta os pes (chao) / freia o drift (ar)
		if currentState == Globals.CharacterState.SPECIALGROUND:
			velocity.x = move_toward(velocity.x, 0.0, groundStopForce * delta)
		projectileIntangible = false
	elif chargeFrame <= CHARGE_ACTIVE_END:
		var t = float(chargeFrame - CHARGE_STARTUP) / float(CHARGE_ACTIVE_END - CHARGE_STARTUP)
		velocity.x = chargeDir * lerpf(v_start, v_end, t)
		if currentState == Globals.CharacterState.SPECIALAIR:
			gravity = baseGravity * CHARGE_AIR_GRAVITY_SCALE
		# Despertado: atravessa projeteis durante todo o ativo
		projectileIntangible = chargeEmpowered
	else:
		# Recuperacao: friccao extra e gravidade normal
		if currentState == Globals.CharacterState.SPECIALAIR:
			gravity = baseGravity
		velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
		projectileIntangible = false

func apply_special_animation_steps(step = 0):
	# Bruto nao dispara projetil; o nspecial e melee (hitbox da animacao).
	pass
