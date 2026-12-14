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
	knight.essence = 0.0
	rogue.essence = 0.0
	for c in [knight, rogue]:
		c.bufferInvincibilityFrames = 0
		c.enable_disable_hurtboxes(true)
		if c.state != null and c.state.invincibilityTimer != null:
			c.state.invincibilityTimer.stop()
	knight.staleQueue.clear()
	rogue.staleQueue.clear()
	knight.characterShield.shieldHealth = 50.0
	rogue.characterShield.shieldHealth = 50.0
	knight.global_position = kpos
	rogue.global_position = rpos
	knight.velocity = Vector2.ZERO
	rogue.velocity = Vector2.ZERO
	knight.face_toward_x(center.x, true)
	rogue.face_toward_x(center.x, true)
	await wait_state(knight, Globals.CharacterState.GROUND, 400)
	await wait_state(rogue, Globals.CharacterState.GROUND, 400)
	await wait_frames(5)

func press_attack():
	Input.action_press("Attack1")
	await wait_frames(2)
	Input.action_release("Attack1")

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

	# combo mash (padrao SmokeM3) com timeline do jab3
	await reset_pair(center + Vector2(-18, 0), center + Vector2(18, 0))
	await press_attack()
	await wait_frames(22)
	await press_attack()
	await wait_frames(28)
	var sweet0 = knight.get_node("AnimatedSprite2D/HitBoxes/HitBoxSweetArea/Sweet")
	var neu0 = knight.get_node("AnimatedSprite2D/HitBoxes/HitBoxNeutralArea/Neutral")
	Input.action_press("Attack1")
	await wait_frames(2)
	Input.action_release("Attack1")
	for i in 40:
		await wait_frames(1)
		print("PROBE jab3 f=", i, " Katk=", knight.currentAttack, " sweetDis=", sweet0.disabled, " neuDis=", neu0.disabled, " Rdmg=", rogue.damagePercent, " Rstate=", rogue.currentState, " dist=", snappedf(rogue.global_position.x - knight.global_position.x, 0.1), " animPos=", snappedf(knight.animationPlayer.current_animation_position, 0.001), " sweetPos=", sweet0.global_position)
	print("PROBE combo dmg=", rogue.damagePercent, " Katk=", knight.currentAttack)
	await wait_state(knight, Globals.CharacterState.GROUND, 150)
	await wait_state(rogue, Globals.CharacterState.GROUND, 200)

	# jab isolado pos-combo
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	var neu = knight.get_node("AnimatedSprite2D/HitBoxes/HitBoxNeutralArea/Neutral")
	var sweet = knight.get_node("AnimatedSprite2D/HitBoxes/HitBoxSweetArea/Sweet")
	var hurt = rogue.get_node("InteractionAreas/Hurtbox/HurtBoxBody")
	print("PROBE pre-jab neuDis=", neu.disabled, " sweetDis=", sweet.disabled, " hurtDis=", hurt.disabled, " Kstate=", knight.currentState, " Rstate=", rogue.currentState)
	await press_attack()
	for i in 40:
		await wait_frames(1)
		if i % 2 == 0:
			print("PROBE jab f=", i, " Katk=", knight.currentAttack, " neuDis=", neu.disabled, " sweetDis=", sweet.disabled, " hurtDis=", hurt.disabled, " Rdmg=", rogue.damagePercent, " Rstate=", rogue.currentState, " animPos=", snappedf(knight.animationPlayer.current_animation_position, 0.001), " dist=", snappedf(rogue.global_position.x - knight.global_position.x, 0.1))
	print("PROBE DONE")
	get_tree().quit(0)
