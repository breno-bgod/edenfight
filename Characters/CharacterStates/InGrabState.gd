extends State

class_name InGrabState

func _ready():
	super()
	character.characterShield.disable_shield()
	reset_gravity()
	character.chargingSmashAttack = false
	character.smashAttack = null
	character.global_position = character.inGrabByCharacter.interactionPoint.global_position
	character.velocity = Vector2.ZERO
	gravity_on_off("off")
	play_animation("ingrab")
	
func setup(change_state, transitionBufferedInput, animationPlayer, character):
	super.setup(change_state, transitionBufferedInput, animationPlayer, character)
	character.disableInput = false
	character.initLaunchVelocity = Vector2.ZERO
	character.airTime = 0
	character.disabledEdgeGrab = false
	character.jumpCount = 0
	character.airdodgeAvailable = true

func _physics_process(_delta):
	character.characterSprite.global_position = character.inGrabByCharacter.interactionPoint.global_position
	# Auditoria: mash para escapar do grab (genero). Cada input da
	# vitima encurta o tempo restante do grab em ~4 frames.
	var grabber = character.inGrabByCharacter
	if grabber != null and grabber.state != null and grabber.state.get("grabTimer") != null:
		var mashed = Input.is_action_just_pressed(character.attack) or Input.is_action_just_pressed(character.jump) or Input.is_action_just_pressed(character.special) or Input.is_action_just_pressed(character.shield) or Input.is_action_just_pressed(character.left) or Input.is_action_just_pressed(character.right) or Input.is_action_just_pressed(character.up) or Input.is_action_just_pressed(character.down)
		if mashed:
			var t = grabber.state.grabTimer
			t.start(maxf(0.01, t.get_time_left() - 4.0 / 60.0))
