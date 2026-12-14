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
	knight.global_position = Vector2(582, 520)
	rogue.global_position = Vector2(642, 520)
	knight.face_toward_x(612.0, true)
	rogue.face_toward_x(612.0, true)
	await wait_frames(15)
	print("SHIELDPROBE rogue state=", rogue.currentState, " shieldHealth=", rogue.characterShield.shieldHealth)
	Input.action_press("Shield2")
	await wait_frames(12)
	print("SHIELDPROBE shielding state=", rogue.currentState, " shield visible=", rogue.characterShield.visible, " shieldHealth=", rogue.characterShield.shieldHealth)
	Input.action_press("Right1")
	Input.action_press("Attack1")
	await wait_frames(3)
	Input.action_release("Attack1")
	Input.action_release("Right1")
	for i in 90:
		await wait_frames(1)
		if i % 10 == 0:
			print("SHIELDPROBE f=", i, " rogueState=", rogue.currentState, " dmg=", rogue.damagePercent, " shieldHealth=", rogue.characterShield.shieldHealth, " vx=", snappedf(rogue.velocity.x, 1), " knightState=", knight.currentState, " knightVx=", snappedf(knight.velocity.x, 1))
	print("SHIELDPROBE final dmg=", rogue.damagePercent, " shieldHealth=", rogue.characterShield.shieldHealth)
	Input.action_release("Shield2")
	print("SHIELDPROBE DONE")
	get_tree().quit(0)
