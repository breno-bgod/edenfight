extends "res://Characters/Character.gd"


# Declare member variables here. Examples:
# var a = 2
# var b = "text"

# Called when the node enters the scene tree for the first time.
func _ready():
	super()
	# Controles padrao P2 (comportamento original do Sandbag-dummy),
	# mas sem sobrescrever controles ja definidos pelo fluxo de selecao
	# (Globals.setup_characters define antes do add_child).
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
	
	set_base_stats()
	# Os personagens de exemplo (Mario/Link) foram removidos no import;
	# o Sandbag usa o JSON de debug como frame data (mesmo schema).
	load_attack_data("res://Characters/debugAttacks.json")
	
#	animationPlayer = $AnimatedSprite/AnimationPlayer
	
func set_base_stats():
	weight = 2.0
	baseWalkMaxSpeed = 300
	walkMaxSpeed = 300
	runMaxSpeed = 600
	baseRunMaxSpeed = 600
	jabCombo = 2
	currentMaxSpeed = baseWalkMaxSpeed  # Auditoria: sincroniza com os stats proprios

func apply_attack_movement_stats(step = 0):
	match currentAttack:
		Globals.CharacterAnimations.DAIR: 
			manage_dair(step)
		Globals.CharacterAnimations.DASHATTACK:
			manage_dash_attack(step)
	
func manage_dair(step):
	match step:
		0:
			velocity = Vector2.ZERO
			state.gravity_on_off("off")
			disableInputDI = false
		1:
			state.gravity_on_off("on")
			animationPlayer.pause()
			
func manage_dash_attack(step):
	pass
