extends "res://Characters/Character.gd"

# Knight — personagem de teste do Eden Fight (auditoria 2026-12-14).
# Identidade: pesado de espada. Lento, knockback alto, aguenta muito.
# Base comum (Character.gd) + identidade via dados: stats, frame data
# JSON proprio, velocidade de animacao por golpe, modelo/clips 3D e
# especial unico (nspecial dispara a FireBall).
# Modelo/clips: KayKit Adventurers + Character Animations (CC0).

var projectileSpawnedThisSpecial = false

func _ready():
	# Auditoria: stats/modelo ANTES do super() (idem Rogue)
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
	load_attack_data("res://Characters/Knight/knightAttacks.json")

func set_base_stats():
	weight = 2.6
	baseWalkMaxSpeed = 260
	walkMaxSpeed = 260
	baseRunMaxSpeed = 520
	runMaxSpeed = 520
	baseAirMaxSpeed = 460
	airMaxSpeed = 460
	jumpSpeed = 840
	shortHopSpeed = 640
	doubleJumpSpeed = 775
	upspecialVelocity = 835.0
	gravity = 2100
	baseGravity = 2100
	baseMaxFallSpeed = 900
	maxFallSpeed = 900
	maxFallSpeedFastFall = 1250
	jabCombo = 2
	currentMaxSpeed = baseWalkMaxSpeed  # Auditoria: sincroniza com os stats proprios
	visualModelPath = "res://Characters/Placeholder3D/Knight.glb"
	visualTint = Color(0.90, 0.93, 1.0)
	hudColor = Color(0.55, 0.70, 1.0)
	visualModelScale = 1.0
	visualClipOverrides = {
		"neutralspecial": "Ranged_Magic_Shoot",
		"neutralspecialair": "Ranged_Magic_Shoot",
		"fsmash": "Melee_2H_Attack_Chop",
		"upsmash": "Melee_2H_Attack_Slice",
	}
	animSpeedMap = {
		"jab1": 1.1, "jab2": 1.1, "jab3": 1.0,
		"ftilt": 1.0, "uptilt": 1.05, "dtilt": 1.05,
		"fsmash": 1.15, "upsmash": 1.1, "dsmash": 1.1,
		"nair": 1.15, "fair": 1.25, "bair": 1.15, "upair": 1.15, "dair": 1.4,
		"dash_attack": 1.5, "run": 1.0, "walk": 1.0,
		"neutralspecial": 1.0, "upspecial": 1.1,
	}

func initialize_special_animation_steps():
	super.initialize_special_animation_steps()
	projectileSpawnedThisSpecial = false

func apply_special_animation_steps(step = 0):
	# neutralspecial: steps em t=0 / 0.167 / 0.25 — dispara no step 1
	if (currentAttack == Globals.CharacterAnimations.NSPECIAL or currentAttack == Globals.CharacterAnimations.NSPECIALAIR) and step == 1 and !projectileSpawnedThisSpecial:
		projectileSpawnedThisSpecial = true
		spawn_projectile(preload("res://Projectiles/FireBall/FireBall.tscn"))

func spawn_projectile(scene):
	var p = scene.instantiate()
	get_parent().add_child(p)
	p.set_base_stats(self, self)
	# Especial Despertado: projetil tambem sai potencializado
	if essenceEmpowered:
		for key in p.attackData.keys():
			if p.attackData[key].has("damage_1"):
				p.attackData[key]["damage_1"] *= 1.5

func apply_attack_movement_stats(step = 0):
	match currentAttack:
		Globals.CharacterAnimations.DAIR:
			manage_dair(step)

func manage_dair(step):
	match step:
		0:
			velocity = Vector2.ZERO
			state.gravity_on_off("off")
			disableInputDI = false
		1:
			state.gravity_on_off("on")
			animationPlayer.pause()
