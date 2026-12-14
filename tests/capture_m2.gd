extends Node2D

# Capturas da M2 (visual 3D) para inspecao visual.
# Roda com render real (xvfb + OpenGL), nao headless:
#   xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/CaptureM2.tscn
# Salva PNGs em res://docs/m2-captures/.

const OUT_DIR = "res://docs/m2-captures"

func wait_frames(n: int):
	for i in n:
		await get_tree().physics_frame

func wait_process_frames(n: int):
	for i in n:
		await get_tree().process_frame

func _ready():
	await run()
	print("CAPTURE DONE")
	get_tree().quit(0)

func snap(file_name: String):
	await wait_process_frames(3)
	await RenderingServer.frame_post_draw
	var img = get_viewport().get_texture().get_image()
	var path = OUT_DIR + "/" + file_name
	var err = img.save_png(path)
	print("CAPTURE ", file_name, " err=", err, " size=", img.get_size())

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var stage = load("res://Stages/Stage1.tscn").instantiate()
	add_child(stage)
	await wait_frames(10)
	var chars = stage.get("characterList")
	# Auditoria: P1/P2 resolvidos pelos controles (o quirk de
	# controles trocados do fallback foi corrigido no World.gd)
	var p1 = chars[0] if chars[0].attack == "Attack1" else chars[1]
	var p2 = chars[1] if p1 == chars[0] else chars[0]
	p1.stocks = 99
	p2.stocks = 99
	var waited = 0
	while (p1.currentState == null or p1.currentState == Globals.CharacterState.GAMESTART) and waited < 500:
		await wait_frames(10)
		waited += 10
	var guard = 0
	while p1.currentState != Globals.CharacterState.GROUND and guard < 300:
		await wait_frames(5)
		guard += 5
	var gui = stage.get("gameplayGUI")
	if gui != null and gui.get("gameGUITimer") != null:
		gui.gameGUITimer.stop()

	# Camera fixa de perto (desliga o multitarget para enquadrar o P1)
	var cam = get_viewport().get_camera_2d()
	var center = Vector2.ZERO
	var spawns = stage.get_node("SpawnPoints").get_children()
	for s in spawns:
		center += s.global_position
	center /= max(spawns.size(), 1)

	var frame_on = func(target_pos: Vector2):
		if cam != null:
			cam.set_process(false)
			cam.global_position = target_pos + Vector2(0, -30)
			cam.zoom = Vector2(2.4, 2.4)

	# --- idle (virado para a direita) ---
	p1.global_position = center + Vector2(-40, -40)
	p2.global_position = center + Vector2(260, -40)
	p1.velocity = Vector2.ZERO
	p2.velocity = Vector2.ZERO
	guard = 0
	while p1.currentState != Globals.CharacterState.GROUND and guard < 200:
		await wait_frames(5)
		guard += 5
	Input.action_press("Right1")
	await wait_frames(12)
	Input.action_release("Right1")
	await wait_frames(25)
	frame_on.call(p1.global_position)
	await snap("01-idle.png")

	# --- idle virado para a esquerda (prova do flip 3D) ---
	Input.action_press("Left1")
	await wait_frames(30)
	Input.action_release("Left1")
	await wait_frames(25)
	frame_on.call(p1.global_position)
	await snap("02-idle-esquerda.png")

	# --- run ---
	Input.action_press("Right1")
	var run_guard = 0
	while p1.visual3d.current_clip_name() != "Running_A" and run_guard < 120:
		await wait_frames(1)
		run_guard += 1
	await wait_frames(6)
	frame_on.call(p1.global_position + Vector2(70, 0))
	await snap("03-run.png")
	Input.action_release("Right1")
	await wait_frames(20)

	# --- jump (perto do apice) ---
	p2.global_position = center + Vector2(320, -40)
	p2.velocity = Vector2.ZERO
	guard = 0
	while p1.currentState != Globals.CharacterState.GROUND and guard < 200:
		await wait_frames(5)
		guard += 5
	Input.action_press("Jump1")
	await wait_frames(3)
	Input.action_release("Jump1")
	var apex_guard = 0
	while apex_guard < 90:
		await wait_frames(1)
		apex_guard += 1
		if p1.currentState == Globals.CharacterState.AIR and p1.velocity.y > -60.0:
			break
	frame_on.call(p1.global_position)
	await snap("04-jump.png")
	guard = 0
	while p1.currentState != Globals.CharacterState.GROUND and guard < 200:
		await wait_frames(5)
		guard += 5
	await wait_frames(15)

	# --- jab acertando o P2 ---
	p2.global_position = p1.global_position + Vector2(46, 0)
	p2.velocity = Vector2.ZERO
	guard = 0
	while p2.currentState != Globals.CharacterState.GROUND and guard < 120:
		await wait_frames(5)
		guard += 5
	await wait_frames(5)
	Input.action_press("Attack1")
	await wait_frames(3)
	Input.action_release("Attack1")
	var jab_guard = 0
	while jab_guard < 60:
		await wait_frames(1)
		jab_guard += 1
		if p1.animationPlayer.current_animation == "jab1" and p1.animationPlayer.current_animation_position > 0.12:
			break
	frame_on.call(p1.global_position + Vector2(20, 0))
	await snap("05-jab.png")

	# --- shield ---
	guard = 0
	while p1.currentState != Globals.CharacterState.GROUND and guard < 300:
		await wait_frames(5)
		guard += 5
	Input.action_press("Shield1")
	await wait_frames(14)
	frame_on.call(p1.global_position)
	await snap("06-shield.png")
	Input.action_release("Shield1")
