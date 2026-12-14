extends Node2D

var stage
var knight
var rogue

func wait_frames(n: int):
	for i in n:
		await get_tree().physics_frame

func _ready():
	stage = load("res://Stages/Stage1.tscn").instantiate()
	add_child(stage)
	await wait_frames(10)
	var chars = stage.get("characterList")
	knight = chars[0]
	rogue = chars[1]
	knight.stocks = 99
	rogue.stocks = 99
	var waited = 0
	while (knight.currentState == null or knight.currentState == Globals.CharacterState.GAMESTART) and waited < 500:
		await wait_frames(10)
		waited += 10
	var guard = 0
	while knight.currentState != Globals.CharacterState.GROUND and guard < 300:
		await wait_frames(5)
		guard += 5
	var gui = stage.get("gameplayGUI")
	if gui != null and gui.get("gameGUITimer") != null:
		gui.gameGUITimer.stop()
	await wait_frames(10)
	for dist in [30, 40, 50, 60, 70, 80, 90, 100]:
		await trial("fsmash", dist)
	for dist in [24, 30, 36, 42, 50, 60]:
		await trial("grab", dist)
	for dist in [42, 56, 70, 84]:
		await trial("jab", dist)
	print("REACH DONE")
	get_tree().quit(0)

func reset_pair(dist: float):
	knight.global_position = Vector2(612 - dist / 2.0, 520)
	rogue.global_position = Vector2(612 + dist / 2.0, 520)
	knight.velocity = Vector2.ZERO
	rogue.velocity = Vector2.ZERO
	rogue.damagePercent = 0.0
	knight.damagePercent = 0.0
	knight.face_toward_x(612.0, true)
	rogue.face_toward_x(612.0, true)
	var guard = 0
	while (knight.currentState != Globals.CharacterState.GROUND or rogue.currentState != Globals.CharacterState.GROUND) and guard < 300:
		await wait_frames(5)
		guard += 5
	await wait_frames(8)

func trial(kind: String, dist: int):
	await reset_pair(float(dist))
	var dmg0 = rogue.damagePercent
	if kind == "fsmash":
		Input.action_press("Right1")
		Input.action_press("Attack1")
		await wait_frames(3)
		Input.action_release("Attack1")
		Input.action_release("Right1")
	elif kind == "grab":
		Input.action_press("Grab1")
		await wait_frames(3)
		Input.action_release("Grab1")
	else:
		Input.action_press("Attack1")
		await wait_frames(2)
		Input.action_release("Attack1")
	var hit = false
	var atk = ""
	for i in 120:
		await wait_frames(1)
		if knight.currentAttack != null:
			atk = str(knight.currentAttack)
		if rogue.damagePercent > dmg0 or rogue.currentState == Globals.CharacterState.INGRAB:
			hit = true
			break
	print("REACH ", kind, " dist=", dist, " hit=", hit, " attack=", atk, " dmg=", snappedf(rogue.damagePercent - dmg0, 0.1))
	await wait_frames(30)
