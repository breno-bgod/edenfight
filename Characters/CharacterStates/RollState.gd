extends State

class_name RollState

func setup(change_state, transitionBufferedInput, animationPlayer, character):
	super.setup(change_state, transitionBufferedInput, animationPlayer, character)
	character.jumpCount = 0
	manage_roll_animation(character.rollType)

func manage_buffered_input():
	manage_buffered_input_ground()
	
func manage_roll_animation(rollType):
	match rollType: 
		character.right:
			play_animation("roll")
		character.left:
			play_animation("roll")
	
func handle_input(_delta):
	pass

func handle_input_disabled(_delta):
	if !bufferedInput:
		super.buffer_input()
	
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
		
