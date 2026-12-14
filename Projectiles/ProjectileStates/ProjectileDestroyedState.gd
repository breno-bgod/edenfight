extends ProjectileState

class_name ProjectileDestroyedState

func _ready():
	projectile.deleteOnImpact = true
	animationPlayer.play("destroy")
	
func setup(change_state, animationPlayer, projectile):
	super.setup(change_state, animationPlayer, projectile)
	
