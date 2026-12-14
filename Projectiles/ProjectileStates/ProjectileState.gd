extends Node2D

class_name ProjectileState

var change_state = null
var animationPlayer = null
var projectile = null
#projectile timers
var hitlagTimer = null
var hitlagAttackedTimer = null
#buffer animations 
var bufferedAnimation = null
#state done 
var stateDone = false

func _ready():
	pass
	
func setup(change_state, animationPlayer, projectile):
	self.change_state = change_state
	self.animationPlayer = animationPlayer
	self.projectile = projectile
	self.bufferedAnimation = projectile.bufferedAnimation
	projectile.animatedSprite.set_visible(true)
	hitlagTimer = Globals.create_timer("on_hitlag_timeout", "HitLagTimer", self)
	hitlagAttackedTimer = Globals.create_timer("on_hitlagAttacked_timeout", "HitLagTimer", self)

func switch_to_current_state_again():
	pass
	
var pausedAnimName = ""
var pausedAnimPos = 0.0

func pause_animation():
	if animationPlayer.is_playing():
		pausedAnimName = animationPlayer.current_animation
		pausedAnimPos = animationPlayer.current_animation_position
	animationPlayer.pause()

func resume_animation():
	if pausedAnimName != "":
		animationPlayer.play(pausedAnimName)
		animationPlayer.seek(pausedAnimPos, true)
	else:
		animationPlayer.play()

func create_hitlag_timer(waitTime):
	if !hitlagTimer.get_time_left():
		projectile.projectileTTLTimer.set_paused(true)
	#	character.toggle_all_hitboxes("off")
		pause_animation()
		gravity_on_off("off")
		if projectile.initLaunchVelocity == null:
			projectile.initLaunchVelocity = projectile.velocity
		projectile.velocity = Vector2.ZERO
		projectile.backUpDisableInput = projectile.disableInput
		projectile.disableInput = true
	Globals.start_timer(hitlagTimer, waitTime)
	
func on_hitlag_timeout():
	projectile.projectileTTLTimer.set_paused(false)
	gravity_on_off("on")
	projectile.velocity = projectile.initLaunchVelocity
	projectile.airMaxSpeed = abs(projectile.velocity.x)
	projectile.initLaunchVelocity = null
	resume_animation()
	projectile.on_impact()

func create_hitlagAttacked_timer(waitTime):
	projectile.projectileTTLTimer.set_paused(true)
	hitlagTimer.stop()
	gravity_on_off("off")
	if projectile.initLaunchVelocity == null:
		projectile.initLaunchVelocity = projectile.velocity
	pause_animation()
	projectile.disableInput = true
	projectile.velocity = Vector2.ZERO
	Globals.start_timer(hitlagAttackedTimer, waitTime)
	
func on_hitlagAttacked_timeout():
	projectile.projectileTTLTimer.set_paused(false)
	gravity_on_off("on")
	projectile.velocity = projectile.initLaunchVelocity
	projectile.initLaunchVelocity = null
	resume_animation()
	projectile.on_impact()

func gravity_on_off(status):
	if status == "on":
		projectile.gravity = projectile.baseGravity
	elif status == "off":
		projectile.gravity = 0

func play_animation(animationToPlay, queue = false):
#	print("play " +str(animationToPlay) +str(queue))
	animationPlayer.speed_scale = 1.0
	reset_animatedSprite()
	if queue:
		animationPlayer.queue(animationToPlay)
	else:
		animationPlayer.play(animationToPlay)
		
func reset_animatedSprite(setup = false):
	projectile.animatedSprite.set_rotation_degrees(0.0)
	projectile.animatedSprite.set_position(Vector2(0,0))
	projectile.animatedSprite.set_modulate(Color(1,1,1,1))
