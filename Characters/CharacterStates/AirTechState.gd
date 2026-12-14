extends State

class_name AirTechState

var airTechInvincibilityFrames = 25.0

func _ready():
	super()
	create_invincibility_timer(airTechInvincibilityFrames)

func setup(change_state, transitionBufferedInput, animationPlayer, character):
	super.setup(change_state, transitionBufferedInput, animationPlayer, character)
	character.jumpCount = 1
	manage_tech_animation()
	
func manage_tech_animation():
	play_animation("techair")
		
func manage_buffered_input():
	manage_buffered_input_air()
		
func handle_input(_delta):
	pass

func handle_input_disabled(_delta):
	var animationFramesLeft = int((animationPlayer.get_current_animation_length()-animationPlayer.get_current_animation_position())*60)
	if animationFramesLeft <= character.bufferInputWindow\
	&& bufferedInput == null: 
		super.buffer_input()
	
func _physics_process(_delta):
	if !stateDone:
		handle_input_disabled(_delta)
		character.set_velocity(character.velocity)
		# TODOConverter3To4 looks that snap in Godot 4 is float, not vector like in Godot 3 - previous value `Vector2.DOWN`
		character.set_up_direction(Vector2.UP)
		character.set_floor_stop_on_slope_enabled(true)
		character.move_and_slide()
		character.velocity = character.velocity
		

