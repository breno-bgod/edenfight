extends Node2D

# Capturas da etapa mecanicas/fisica para inspecao visual.
# Roda com render real (xvfb + OpenGL), nao headless:
#   xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/CaptureMec.tscn
# Salva PNGs em res://docs/mecanicas-captures/.

const OUT_DIR = "res://docs/mecanicas-captures"
var stage
var bruto
var rogue
var cam
var center = Vector2(612, 520)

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

func frame_on(target_pos: Vector2, zoom_level: float):
	if cam != null:
		cam.set_process(false)
		cam.global_position = target_pos
		cam.zoom = Vector2(zoom_level, zoom_level)

func free_cam():
	if cam != null:
		cam.set_process(true)

func wait_state(c, st, max_frames: int) -> bool:
	var guard = 0
	while c.currentState != st and guard < max_frames:
		await wait_frames(1)
		guard += 1
	return c.currentState == st

func release_all():
	for a in ["Right1","Left1","Up1","Down1","Jump1","Attack1","Shield1","Grab1","Special1","Right2","Left2","Up2","Down2","Jump2","Attack2","Shield2","Grab2","Special2"]:
		Input.action_release(a)

func place(a_pos: Vector2, b_pos: Vector2):
	release_all()
	bruto.global_position = a_pos
	rogue.global_position = b_pos
	bruto.velocity = Vector2.ZERO
	rogue.velocity = Vector2.ZERO
	bruto.face_toward_x(center.x, true)
	rogue.face_toward_x(center.x, true)

func reset_pair(a_pos = null, b_pos = null):
	place(a_pos if a_pos != null else center + Vector2(-120, 0), b_pos if b_pos != null else center + Vector2(120, 0))
	bruto.damagePercent = 0.0
	rogue.damagePercent = 0.0
	bruto.essence = 0.0
	rogue.essence = 0.0
	await wait_state(bruto, Globals.CharacterState.GROUND, 400)
	await wait_state(rogue, Globals.CharacterState.GROUND, 400)
	await wait_frames(5)

func setup_character(c, controls, idx):
	c.up = controls.get("up")
	c.down = controls.get("down")
	c.left = controls.get("left")
	c.right = controls.get("right")
	c.shield = controls.get("shield")
	c.jump = controls.get("jump")
	c.attack = controls.get("attack")
	c.grab = controls.get("grab")
	c.special = controls.get("special")
	c.characterControls = controls
	c.stocks = 3
	c.resultData.resultdata_setup(c.characterName, idx, 3)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	bruto = load("res://Characters/Bruto/Bruto.tscn").instantiate()
	bruto.characterName = "Bruto"
	setup_character(bruto, Globals.controlsP1, 1)
	rogue = load("res://Characters/Rogue/Rogue.tscn").instantiate()
	rogue.characterName = "Rogue"
	setup_character(rogue, Globals.controlsP2, 2)
	Globals.smashCharacters = [bruto, rogue]
	stage = load("res://Stages/Stage1.tscn").instantiate()
	add_child(stage)
	await wait_frames(10)
	await wait_state(bruto, Globals.CharacterState.GROUND, 400)
	var gui = stage.get("gameplayGUI")
	if gui != null and gui.get("gameGUITimer") != null:
		gui.gameGUITimer.stop()
	for child in stage.get_children():
		if child is Camera2D:
			cam = child
			break

	# 1) Dash + turnaround (skid)
	await reset_pair(center + Vector2(-300, 0), center + Vector2(320, 0))
	frame_on(Vector2(560, 470), 1.35)
	Input.action_press("Right1")
	await wait_frames(34)
	Input.action_press("Left1")
	Input.action_release("Right1")
	await wait_frames(7)
	await snap("mec_turnaround.png")
	release_all()
	free_cam()

	# 2) Short hop (apex) e full hop (apex)
	await reset_pair()
	frame_on(Vector2(612, 430), 1.15)
	Input.action_press("Jump1")
	await wait_frames(1)
	Input.action_release("Jump1")
	await wait_frames(17)
	await snap("mec_shorthop.png")
	await wait_state(bruto, Globals.CharacterState.GROUND, 200)
	await reset_pair()
	Input.action_press("Jump1")
	await wait_frames(24)
	await snap("mec_fullhop.png")
	Input.action_release("Jump1")
	await wait_state(bruto, Globals.CharacterState.GROUND, 200)
	free_cam()

	# 3) Investida do Bruto (meio do ativo)
	await reset_pair(center + Vector2(-260, 0), center + Vector2(300, 0))
	frame_on(Vector2(560, 470), 1.35)
	Input.action_press("Right1")
	Input.action_press("Special1")
	await wait_frames(4)
	Input.action_release("Special1")
	Input.action_release("Right1")
	await wait_frames(11)
	await snap("mec_investida.png")
	await wait_state(bruto, Globals.CharacterState.GROUND, 200)
	free_cam()

	# 4) Investida Despertada atravessando a flecha
	await reset_pair(center + Vector2(-260, 0), center + Vector2(140, 0))
	bruto.essence = 100.0
	frame_on(Vector2(560, 470), 1.25)
	Input.action_press("Special2")
	await wait_frames(3)
	Input.action_release("Special2")
	for i in 90:
		await wait_frames(1)
		var arrows = get_tree().get_nodes_in_group("Projectile")
		if !arrows.is_empty() and arrows[0].global_position.x < 640.0:
			break
	Input.action_press("Right1")
	Input.action_press("Special1")
	await wait_frames(4)
	Input.action_release("Special1")
	Input.action_release("Right1")
	await wait_frames(9)
	await snap("mec_despertado.png")
	await wait_state(bruto, Globals.CharacterState.GROUND, 200)
	free_cam()

	# 5) Hitbox viewer ligado (jab ativo)
	var overlay = null
	for child in stage.get_children():
		if child.has_method("set_hitbox_viewer"):
			overlay = child
			break
	await reset_pair(center + Vector2(-60, 0), center + Vector2(60, 0))
	frame_on(Vector2(612, 470), 1.6)
	if overlay != null:
		overlay.set_hitbox_viewer(true)
		overlay.set_lab_text(true)
	Input.action_press("Attack1")
	await wait_frames(2)
	Input.action_release("Attack1")
	await wait_frames(3)
	await snap("mec_hitbox_viewer.png")
	if overlay != null:
		overlay.set_hitbox_viewer(false)
		overlay.set_lab_text(false)
	free_cam()

	# 6) CPU lutando
	await reset_pair(center + Vector2(-220, 0), center + Vector2(220, 0))
	if overlay != null:
		overlay.set_cpu(true)
		overlay.set_lab_text(true)
	for i in 240:
		await wait_frames(1)
		if bruto.damagePercent > 0.0:
			break
	await wait_frames(10)
	await snap("mec_cpu.png")
	if overlay != null:
		overlay.set_cpu(false)
		overlay.set_lab_text(false)
