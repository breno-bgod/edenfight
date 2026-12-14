extends Node2D

var stage
var knight
var rogue
var center = Vector2(612, 520)

func wait_frames(n: int):
	for i in n:
		await get_tree().physics_frame

func wait_state(c, st, max_frames: int) -> bool:
	var guard = 0
	while c.currentState != st and guard < max_frames:
		await wait_frames(1)
		guard += 1
	return c.currentState == st

func reset_pair(kpos, rpos):
	for a in ["Right1","Left1","Up1","Down1","Jump1","Attack1","Shield1","Grab1","Special1","Right2","Left2","Up2","Down2","Jump2","Attack2","Shield2","Grab2","Special2"]:
		Input.action_release(a)
	for c in [knight, rogue]:
		if c.grabbedCharacter != null:
			c.grabbedCharacter.on_grab_release()
			c.grabbedCharacter = null
	knight.damagePercent = 0.0
	rogue.damagePercent = 0.0
	knight.staleQueue.clear()
	rogue.staleQueue.clear()
	knight.global_position = kpos
	rogue.global_position = rpos
	knight.velocity = Vector2.ZERO
	rogue.velocity = Vector2.ZERO
	knight.face_toward_x(center.x, true)
	rogue.face_toward_x(center.x, true)
	await wait_state(knight, Globals.CharacterState.GROUND, 400)
	await wait_state(rogue, Globals.CharacterState.GROUND, 400)
	await wait_frames(5)

func fsmash_knight():
	Input.action_press("Right1")
	Input.action_press("Attack1")
	await wait_frames(3)
	Input.action_release("Attack1")
	Input.action_release("Right1")

func _ready():
	stage = load("res://Stages/Stage1.tscn").instantiate()
	add_child(stage)
	await wait_frames(10)
	var chars = stage.get("characterList")
	knight = chars[0]
	rogue = chars[1]
	knight.stocks = 99
	rogue.stocks = 99
	await wait_state(knight, Globals.CharacterState.GROUND, 400)
	var gui = stage.get("gameplayGUI")
	if gui != null and gui.get("gameGUITimer") != null:
		gui.gameGUITimer.stop()
	await wait_frames(10)

	# DI up
	await reset_pair(center + Vector2(-20, 0), center + Vector2(20, 0))
	rogue.damagePercent = 60.0
	var dmg0 = rogue.damagePercent
	await fsmash_knight()
	var di_applied = false
	for i in 90:
		await wait_frames(1)
		if rogue.damagePercent > dmg0 and !di_applied:
			di_applied = true
			Input.action_press("Up2")
			print("PROBE di-up applied at f=", i, " Rstate=", rogue.currentState)
		if i % 5 == 0:
			print("PROBE di-up f=", i, " Rstate=", rogue.currentState, " Rvel=", rogue.velocity, " Rpos=", rogue.global_position, " hitlagDI=", rogue.hitlagDI)
		if rogue.currentState == Globals.CharacterState.HITSTUNAIR and rogue.velocity.length() > 100.0:
			print("PROBE di-up sampled angle=", rad_to_deg(atan2(-rogue.velocity.y, rogue.velocity.x)), " f=", i)
			break
	Input.action_release("Up2")
	await wait_state(rogue, Globals.CharacterState.GROUND, 400)

	# crouch standing measure
	await reset_pair(center + Vector2(-30, 0), center + Vector2(30, 0))
	rogue.damagePercent = 50.0
	print("PROBE crouch-stand Kstate=", knight.currentState, " Rstate=", rogue.currentState, " Kdir=", knight.currentMoveDirection)
	await fsmash_knight()
	for i in 90:
		await wait_frames(1)
		if i % 3 == 0:
			var neu = knight.get_node("AnimatedSprite2D/HitBoxes/HitBoxNeutralArea/Neutral")
			var hurt = rogue.get_node("InteractionAreas/Hurtbox/HurtBoxBody")
			var hb = knight.get_node("AnimatedSprite2D/HitBoxes")
			print("PROBE crouch-stand f=", i, " Kpos=", knight.global_position, " Rpos=", rogue.global_position, " Rdmg=", rogue.damagePercent, " neuDis=", neu.disabled, " neuPos=", neu.global_position, " hurtDis=", hurt.disabled, " registry=", hb.hitRegistry.keys(), " connected=", hb.connectedObjectArray.keys(), " animPos=", snappedf(knight.animationPlayer.current_animation_position, 0.001))
		if rogue.attackedCalculatedVelocity > 10.0 and rogue.currentState == Globals.CharacterState.HITSTUNAIR and rogue.damagePercent > 50.0:
			print("PROBE crouch-stand sampled calcVel=", rogue.attackedCalculatedVelocity, " f=", i)
			break
	print("PROBE DONE")
	get_tree().quit(0)
