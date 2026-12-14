extends State

class_name GroundTechState
var groundTechInvincibilityFrames = 25.0

func _ready():
	super()
	create_invincibility_timer(groundTechInvincibilityFrames)

func setup(change_state, transitionBufferedInput, animationPlayer, character):
	super.setup(change_state, transitionBufferedInput, animationPlayer, character)
	character.jumpCount = 0
	manage_tech_animation()
	character.airdodgeAvailable = true
	
func manage_buffered_input():
	manage_buffered_input_ground()
	
func manage_tech_animation():
	if Input.is_action_pressed(character.right):
		play_animation("techroll")
	elif Input.is_action_pressed(character.left):
		play_animation("techroll")
	else:
		play_animation("techground")
		
func handle_input(_delta):
	pass

func handle_input_disabled(_delta):
	if !bufferedInput:
		buffer_input()
	
func _physics_process(_delta):
	if !stateDone:
		handle_input_disabled(_delta)
		check_stop_area_entered(_delta)
		character.set_velocity(character.velocity)
		# TODOConverter3To4 looks that snap in Godot 4 is float, not vector like in Godot 3 - previous value `Vector2.DOWN`
		character.set_up_direction(Vector2.UP)
		character.set_floor_stop_on_slope_enabled(true)
		character.move_and_slide()
		character.velocity = character.velocity
		

func check_stop_area_entered(_delta):
	match character.atPlatformEdge:
		Globals.MoveDirection.RIGHT:
			if character.velocity.x >= 0:
				character.velocity.x = 0
		Globals.MoveDirection.LEFT:
			if character.velocity.x <= 0:
				character.velocity.x = 0
