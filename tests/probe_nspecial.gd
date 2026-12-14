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
	knight.stocks = 99
	rogue.stocks = 99
	await wait_state(knight, Globals.CharacterState.GROUND, 400)
	var gui = stage.get("gameplayGUI")
	if gui != null and gui.get("gameGUITimer") != null:
		gui.gameGUITimer.stop()
	await wait_frames(10)
	knight.global_position = center + Vector2(-200, 0)
	rogue.global_position = center + Vector2(200, 0)
	knight.face_toward_x(center.x, true)
	rogue.face_toward_x(center.x, true)
	await wait_frames(10)
	print("PROBE nspecial start Kstate=", knight.currentState, " Kspecial=", knight.special)
	Input.action_press("Special1")
	await wait_frames(3)
	Input.action_release("Special1")
	for i in 120:
		await wait_frames(1)
		var proj = 0
		for node in stage.get_children():
			if node.is_in_group("Projectile"):
				proj += 1
		if i % 6 == 0 or proj > 0:
			print("PROBE nspecial f=", i, " Kstate=", knight.currentState, " Katk=", knight.currentAttack, " proj=", proj, " anim=", knight.animationPlayer.current_animation, " animPos=", snappedf(knight.animationPlayer.current_animation_position, 0.001), " spawned=", knight.projectileSpawnedThisSpecial, " Rdmg=", rogue.damagePercent)
		if rogue.damagePercent > 0.0:
			break
	print("PROBE DONE")
	get_tree().quit(0)
