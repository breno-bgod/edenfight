extends State

class_name GameStartState

func _ready():
	super()
	play_animation("gamestart")
	play_animation("idle", true)
	character.applySideStepFrames = true
	
		
func setup(change_state, transitionBufferedInput, animationPlayer, character):
	super.setup(change_state, transitionBufferedInput, animationPlayer, character)
	character.disableInput = true
	
	

