extends "res://Characters/Character.gd"

# Rogue — personagem de teste do Eden Fight (auditoria 2026-12-14).
# Identidade: leve e rapida. Combos de tilt/jab, mata com bair/fsmash,
# morre cedo (peso baixo). Base comum + identidade via dados.
# Modelo/clips: KayKit Adventurers + Character Animations (CC0).

var projectileSpawnedThisSpecial = false

func _ready():
	# Auditoria: stats/modelo ANTES do super() — o setup_visual3d da
	# base le visualModelPath e a Rogue nascia com o modelo do Knight
	set_base_stats()
	super()
	if up == "":
		up = Globals.controlsP2.get("up")
		down = Globals.controlsP2.get("down")
		left = Globals.controlsP2.get("left")
		right = Globals.controlsP2.get("right")
		shield = Globals.controlsP2.get("shield")
		jump = Globals.controlsP2.get("jump")
		attack = Globals.controlsP2.get("attack")
		grab = Globals.controlsP2.get("grab")
		special = Globals.controlsP2.get("special")
	load_attack_data("res://Characters/Rogue/rogueAttacks.json")

func set_base_stats():
	weight = 1.5
	baseWalkMaxSpeed = 340
	walkMaxSpeed = 340
	baseRunMaxSpeed = 720
	runMaxSpeed = 720
	baseAirMaxSpeed = 600
	airMaxSpeed = 600
	jumpSpeed = 980
	shortHopSpeed = 760
	doubleJumpSpeed = 900
	upspecialVelocity = 840.0
	gravity = 1900
	baseGravity = 1900
	baseMaxFallSpeed = 800
	maxFallSpeed = 800
	maxFallSpeedFastFall = 1150
	jabCombo = 2
	currentMaxSpeed = baseWalkMaxSpeed  # Auditoria: sincroniza com os stats proprios
	visualModelPath = "res://Characters/Placeholder3D/Rogue.glb"
	visualTint = Color(0.88, 1.0, 0.90)
	hudColor = Color(0.35, 0.95, 0.45)
	visualModelScale = 1.12
	visualClipOverrides = {
		"jab3": "Melee_1H_Attack_Stab",
		"ftilt": "Melee_1H_Attack_Slice_Horizontal",
		"fsmash": "Melee_1H_Attack_Slice_Diagonal",
		"neutralspecial": "Throw",
		"neutralspecialair": "Throw",
		"dash_attack": "Melee_1H_Attack_Jump_Chop",
	}
	animSpeedMap = {
		"jab1": 1.3, "jab2": 1.3, "jab3": 1.25,
		"ftilt": 1.35, "uptilt": 1.3, "dtilt": 1.3,
		"fsmash": 1.35, "upsmash": 1.3, "dsmash": 1.3,
		"nair": 1.4, "fair": 1.45, "bair": 1.35, "upair": 1.4, "dair": 1.6,
		"dash_attack": 1.8, "run": 1.15, "walk": 1.1,
		"grab": 1.3, "neutralspecial": 1.2, "upspecial": 1.25,
	}

func initialize_special_animation_steps():
	super.initialize_special_animation_steps()
	projectileSpawnedThisSpecial = false

func apply_special_animation_steps(step = 0):
	# neutralspecial: steps em t=0 / 0.167 / 0.25 — arremessa no step 1
	if (currentAttack == Globals.CharacterAnimations.NSPECIAL or currentAttack == Globals.CharacterAnimations.NSPECIALAIR) and step == 1 and !projectileSpawnedThisSpecial:
		projectileSpawnedThisSpecial = true
		spawn_projectile(preload("res://Projectiles/Arrow/Arrow.tscn"))

func spawn_projectile(scene):
	var p = scene.instantiate()
	get_parent().add_child(p)
	p.set_base_stats(self, self)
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
