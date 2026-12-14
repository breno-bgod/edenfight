extends Node2D

# Capturas da auditoria (M3) para inspecao visual.
# Roda com render real (xvfb + OpenGL), nao headless:
#   xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/CaptureM3.tscn
# Salva PNGs em res://docs/auditoria-captures/.

const OUT_DIR = "res://docs/auditoria-captures"
var stage
var knight
var rogue
var cam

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

func snap_fast(file_name: String):
	await wait_process_frames(1)
	await RenderingServer.frame_post_draw
	var img = get_viewport().get_texture().get_image()
	var path = OUT_DIR + "/" + file_name
	var err = img.save_png(path)
	print("CAPTURE ", file_name, " err=", err, " size=", img.get_size())

func frame_on(target_pos: Vector2, zoom_level: float):
	if cam != null:
		cam.set_process(false)
		cam.global_position = target_pos
		cam.zoom = Vector2(zoom_level, zoom_level)

func free_cam():
	if cam != null:
		cam.set_process(true)

func wait_ground(c, max_frames: int):
	var guard = 0
	while c.currentState != Globals.CharacterState.GROUND and guard < max_frames:
		await wait_frames(5)
		guard += 5

func place_pair(kpos: Vector2, rpos: Vector2):
	knight.global_position = kpos
	rogue.global_position = rpos
	knight.velocity = Vector2.ZERO
	rogue.velocity = Vector2.ZERO
	knight.face_toward_x(612.0, true)
	rogue.face_toward_x(612.0, true)
	await wait_ground(knight, 200)
	await wait_ground(rogue, 200)
	await wait_frames(10)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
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
	await wait_ground(knight, 300)
	await wait_frames(15)
	var gui = stage.get("gameplayGUI")
	if gui != null and gui.get("gameGUITimer") != null:
		gui.gameGUITimer.stop()
	cam = get_viewport().get_camera_2d()

	# --- 01: spawn, rivais de frente um para o outro (camera real) ---
	free_cam()
	await wait_frames(30)
	await snap("01-spawn-frente-a-frente.png")

	# --- 02: Knight correndo ---
	await place_pair(Vector2(350, 520), Vector2(950, 520))
	Input.action_press("Right1")
	await wait_frames(18)
	frame_on(knight.global_position + Vector2(60, -20), 2.2)
	await snap("02-run-knight.png")
	Input.action_release("Right1")
	await wait_frames(15)

	# --- 03: Rogue correndo para a esquerda ---
	await place_pair(Vector2(300, 520), Vector2(900, 520))
	Input.action_press("Left2")
	await wait_frames(18)
	frame_on(rogue.global_position + Vector2(-60, -20), 2.2)
	await snap("03-run-rogue.png")
	Input.action_release("Left2")
	await wait_frames(15)

	# --- 04: short hop da Rogue ---
	await place_pair(Vector2(300, 520), Vector2(700, 520))
	Input.action_press("Jump2")
	await wait_frames(2)
	Input.action_release("Jump2")
	var apex_guard = 0
	while apex_guard < 90:
		await wait_frames(1)
		apex_guard += 1
		if rogue.currentState == Globals.CharacterState.AIR and rogue.velocity.y > -60.0:
			break
	frame_on(rogue.global_position + Vector2(0, -10), 2.2)
	await snap("04-short-hop-rogue.png")
	await wait_ground(rogue, 200)
	await wait_frames(10)

	# --- 05: shield break da Rogue ---
	await place_pair(Vector2(500, 520), Vector2(650, 520))
	Input.action_press("Shield2")
	var guard = 0
	while rogue.currentState != Globals.CharacterState.SHIELDBREAK and guard < 600:
		await wait_frames(5)
		guard += 5
	await wait_frames(10)
	frame_on(rogue.global_position + Vector2(0, -20), 2.2)
	await snap("05-shield-break.png")
	Input.action_release("Shield2")
	rogue.characterShield.shieldHealth = 50.0
	await wait_frames(30)

	# --- 06: Rogue pendurada na borda ---
	await place_pair(Vector2(400, 520), Vector2(900, 520))
	rogue.global_position = Vector2(1250, 560)
	rogue.velocity = Vector2(-200, 0)
	rogue.change_state(Globals.CharacterState.AIR)
	guard = 0
	while rogue.currentState != Globals.CharacterState.EDGE and guard < 150:
		await wait_frames(1)
		guard += 1
	await wait_frames(25)
	frame_on(rogue.global_position + Vector2(-40, -30), 2.0)
	await snap("06-ledge.png")
	Input.action_press("Up2")
	await wait_frames(3)
	Input.action_release("Up2")
	await wait_ground(rogue, 250)
	await wait_frames(10)

	# --- 07: KO — Rogue lancada para a blast zone ---
	await place_pair(Vector2(560, 520), Vector2(620, 520))
	rogue.damagePercent = 100.0
	Input.action_press("Right1")
	Input.action_press("Attack1")
	await wait_frames(3)
	Input.action_release("Attack1")
	Input.action_release("Right1")
	guard = 0
	while guard < 200:
		await wait_frames(1)
		guard += 1
		if rogue.currentState == Globals.CharacterState.HITSTUNAIR and rogue.global_position.x > 800.0:
			break
	frame_on(rogue.global_position + Vector2(180, 60), 1.1)
	await snap_fast("07-ko-blast.png")
	await wait_frames(60)

	# --- 08: camera com os dois afastados (camera real) ---
	await place_pair(Vector2(150, 520), Vector2(1080, 520))
	free_cam()
	await wait_frames(60)
	await snap("08-camera-longe.png")

	# --- 09: Essencia — especial potencializado do Knight ---
	await place_pair(Vector2(420, 520), Vector2(800, 520))
	knight.essence = 100.0
	knight.characterGUI.set_essence(1.0)
	Input.action_press("Special1")
	await wait_frames(3)
	Input.action_release("Special1")
	guard = 0
	while guard < 120:
		await wait_frames(1)
		guard += 1
		var has_proj = false
		for node in stage.get_children():
			if node.is_in_group("Projectile"):
				has_proj = true
		if has_proj and guard > 8:
			break
	frame_on(knight.global_position + Vector2(90, -20), 1.8)
	await snap("09-essencia.png")
	await wait_frames(40)

	# --- 10: palco + HUD (plano aberto) ---
	await place_pair(Vector2(450, 520), Vector2(780, 520))
	knight.essence = 55.0
	knight.characterGUI.set_essence(0.55)
	rogue.damagePercent = 64.0
	rogue.characterGUI.set_damage_percent(64.0)
	free_cam()
	await wait_frames(45)
	await snap("10-palco-hud.png")
