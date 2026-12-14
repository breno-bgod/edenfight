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
	if knight.currentState != Globals.CharacterState.GROUND:
		knight.change_state(Globals.CharacterState.GROUND)
	if rogue.currentState != Globals.CharacterState.GROUND:
		rogue.change_state(Globals.CharacterState.GROUND)
	await wait_state(knight, Globals.CharacterState.GROUND, 200)
	await wait_state(rogue, Globals.CharacterState.GROUND, 200)
	await wait_frames(5)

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

	# --- combo timeline (padrao SmokeM3: press f0, f16, f46) ---
	await reset_pair(center + Vector2(-18, 0), center + Vector2(18, 0))
	print("PROBE combo start K=", knight.global_position, " R=", rogue.global_position, " Kstate=", knight.currentState, " Rstate=", rogue.currentState)
	var press_frames = [0, 16, 46]
	for f in 90:
		if f in press_frames:
			Input.action_press("Attack1")
		if f - 2 in press_frames:
			Input.action_release("Attack1")
		await wait_frames(1)
		var frames_left = -1.0
		if knight.state != null and knight.state.has_method("current_animation_frames_left"):
			frames_left = knight.state.current_animation_frames_left()
		print("PROBE f=", f, " Katk=", knight.currentAttack, " jabCount=", knight.jabCount, " Kstate=", knight.currentState, " buf=", knight.state.bufferedInput if knight.state != null else -1, " framesLeft=", snappedf(frames_left, 0.1), " comboNext=", knight.comboNextJab, " atkPressed=", Input.is_action_pressed("Attack1"), " Rdmg=", rogue.damagePercent)
	print("PROBE combo total dmg=", rogue.damagePercent)

	# --- DI fsmash ---
	await reset_pair(center + Vector2(-20, 0), center + Vector2(20, 0))
	rogue.damagePercent = 60.0
	print("PROBE di start Kstate=", knight.currentState, " Rstate=", rogue.currentState, " Kdir=", knight.currentMoveDirection)
	Input.action_press("Right1")
	Input.action_press("Attack1")
	await wait_frames(3)
	Input.action_release("Attack1")
	Input.action_release("Right1")
	for i in 60:
		await wait_frames(1)
		if i % 6 == 0 or rogue.damagePercent > 60.0:
			print("PROBE di f=", i, " Katk=", knight.currentAttack, " Kstate=", knight.currentState, " Rdmg=", rogue.damagePercent, " Rstate=", rogue.currentState, " Rvel=", rogue.velocity)
		if rogue.damagePercent > 60.0 and i > 40:
			break

	# --- grab ---
	await reset_pair(center + Vector2(-16, 0), center + Vector2(16, 0))
	print("PROBE grab start Kstate=", knight.currentState, " Rstate=", rogue.currentState, " dist=", rogue.global_position.x - knight.global_position.x)
	Input.action_press("Grab1")
	await wait_frames(3)
	Input.action_release("Grab1")
	for i in 40:
		await wait_frames(1)
		if i % 4 == 0:
			print("PROBE grab f=", i, " Kstate=", knight.currentState, " Rstate=", rogue.currentState, " dist=", snappedf(rogue.global_position.x - knight.global_position.x, 0.1), " grabbed=", knight.grabbedCharacter != null)
	print("PROBE DONE")
	get_tree().quit(0)
