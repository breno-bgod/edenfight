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

func _ready():
	stage = load("res://Stages/Stage1.tscn").instantiate()
	add_child(stage)
	await wait_frames(10)
	var chars = stage.get("characterList")
	knight = chars[0]
	rogue = chars[1]
	await wait_state(knight, Globals.CharacterState.GROUND, 400)
	var gui = stage.get("gameplayGUI")
	if gui != null and gui.get("gameGUITimer") != null:
		gui.gameGUITimer.stop()
	await wait_frames(10)
	# timer test replica
	knight.stocks = 3
	rogue.stocks = 3
	rogue.damagePercent = 80.0
	knight.damagePercent = 10.0
	gui.set_timer(30)
	var decided = false
	for i in 240:
		await wait_frames(1)
		if rogue.currentState == Globals.CharacterState.DEFEAT:
			decided = true
			break
	print("PROBE timer decided=", decided, " Rstate=", rogue.currentState, " ranking=", Globals.characterRanking.size(), " ts=", Engine.time_scale)
	if gui.gameSetTimer != null:
		gui.gameSetTimer.stop()
	Engine.set_time_scale(1.0)
	Globals.characterRanking.clear()
	rogue.change_state(Globals.CharacterState.GROUND)
	knight.change_state(Globals.CharacterState.GROUND)
	await wait_frames(10)
	print("PROBE restored Kstate=", knight.currentState, " Rstate=", rogue.currentState)
	# flow replica
	knight.stocks = 3
	rogue.stocks = 3
	for ko in 3:
		rogue.global_position = Vector2(center.x, 1450)
		await wait_frames(10)
		print("PROBE ko=", ko, " Rstate=", rogue.currentState, " stocks=", rogue.stocks, " Rpos=", rogue.global_position)
		if ko < 2:
			var rs = await wait_state(rogue, Globals.CharacterState.RESPAWN, 120)
			print("PROBE ko=", ko, " respawned=", rs, " Rpos=", rogue.global_position)
			Input.action_press("Down2")
			await wait_frames(3)
			Input.action_release("Down2")
			var gd = false
			for gi in 400:
				await wait_frames(1)
				if gi % 30 == 0:
					print("PROBE ko=", ko, " gi=", gi, " Rstate=", rogue.currentState, " Rpos=", rogue.global_position, " Rvel=", rogue.velocity)
				if rogue.currentState == Globals.CharacterState.GROUND:
					gd = true
					break
			print("PROBE ko=", ko, " grounded=", gd, " Rstate=", rogue.currentState, " Rpos=", rogue.global_position)
	var defeated = await wait_state(rogue, Globals.CharacterState.DEFEAT, 120)
	print("PROBE defeated=", defeated, " Rstate=", rogue.currentState, " stocks=", rogue.stocks)
	for i in 25:
		await wait_frames(1)
		if Globals.characterRanking.size() >= 2 and Engine.time_scale < 1.0:
			print("PROBE gameset at f=", i)
			break
	print("PROBE DONE ranking=", Globals.characterRanking.size(), " ts=", Engine.time_scale)
	get_tree().quit(0)
