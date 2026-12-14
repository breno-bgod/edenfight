extends Node3D
# Capturas do Espadachim Colossal + template universal (S0.6).
# Roda com render real (xvfb + OpenGL), nao headless:
#   xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/CaptureColiseu.tscn
# Salva PNGs 13-18 em res://docs/coliseu-captures/.

const OUT_DIR = "res://docs/coliseu-captures"

var match_ref = null
var p1 = null
var p2 = null
var rig = null


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func snap(file_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(OUT_DIR + "/" + file_name)
	print("CAPTURE ", file_name, " err=", err, " size=", img.get_size())


func clear_inputs(f) -> void:
	f.in_move_world = true
	f.in_move = Vector2.ZERO
	f.in_attack_dir = "neutral"
	f.in_aiming = false
	f.in_jump = false
	f.in_light = false
	f.in_heavy = false
	f.in_special = false
	f.in_shield = false
	f.in_dash = false
	f.in_grab = false
	f.in_taunt = false


func place(f, pos: Vector3, face_pos: Vector3) -> void:
	f.debug_reset()
	f.global_position = pos
	f.velocity = Vector3.ZERO
	f.set_facing(face_pos - pos)
	clear_inputs(f)


func press(f, action: String, hold_frames: int = 2) -> void:
	f.set("in_" + action, true)
	await frames(hold_frames)
	f.set("in_" + action, false)
	await frames(1)


func wait_grounded(f, max_frames: int = 180) -> void:
	var g := 0
	while not f.is_on_floor() and g < max_frames:
		await frames(1)
		g += 1


func _ready() -> void:
	await run()
	var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var objs := Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
	var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	print("CAPTURE PERF draw_calls=", dc, " objects=", objs, " primitives=", prims)
	print("CAPTURE DONE")
	get_tree().quit(0)


func run() -> void:
	match_ref = load("res://Coliseu3D/Coliseu3D.tscn").instantiate()
	add_child(match_ref)
	await frames(10)
	p1 = match_ref.player_fighter
	p2 = match_ref.cpu_fighter
	rig = match_ref.camera_rig
	match_ref.cpu_controller.set_physics_process(false)
	match_ref.cpu_controller.set_process(false)
	match_ref.player_input.set_process(false)

	# 13 — Tela de selecao de personagem (durante a contagem)
	await place(p1, Vector3(-3, 0.1, 0), Vector3(3, 0, 0))
	await place(p2, Vector3(3, 0.1, 0), Vector3(-3, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	match_ref.start_match()
	await frames(30)
	rig.set_level(2)
	await frames(40)
	await snap("13-selecao-personagem.png")

	match_ref._countdown = 0.05
	await frames(8)
	p1.control_locked = false
	p2.control_locked = false
	p1.percent = 42.0
	p2.percent = 87.0

	# 14 — Reverencia do escudo (espada cravada, joelho no chao)
	await place(p1, Vector3(-1.5, 0.1, 0), Vector3(3, 0, 0))
	await place(p2, Vector3(3, 0.1, 0), Vector3(-3, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p1.percent = 42.0
	p2.percent = 87.0
	rig.set_level(2)
	await frames(50)
	p1.in_shield = true
	await frames(30)
	await snap("14-reverencia-escudo.png")
	p1.in_shield = false
	await frames(20)

	# 15 — Pulo duplo jogando a espada pra cima (thrust)
	await place(p1, Vector3(0, 0.1, 0), Vector3(1, 0, 0))
	await place(p2, Vector3(3.5, 0.1, 0), Vector3(0, 0, 0))
	await wait_grounded(p1)
	rig.set_level(2)
	await frames(40)
	await press(p1, "jump")
	await frames(12)
	await press(p1, "jump")
	await frames(2)
	await snap("15-pulo-duplo-thrust.png")
	await wait_grounded(p1)

	# 16 — Dash de ombro (investida com atordoamento)
	await place(p1, Vector3(-3.5, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0.5, 0.1, 0), Vector3(-3, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 55.0
	rig.set_level(3)
	await frames(40)
	p1.in_move = Vector2(1, 0)
	await press(p1, "dash")
	await frames(6)
	await snap("16-dash-ombro.png")
	p1.in_move = Vector2.ZERO
	await frames(30)

	# 17 — Machadada com rachadura no chao (fsmash)
	await place(p1, Vector3(-1.4, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0.2, 0.1, 0), Vector3(-2, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 30.0
	rig.set_level(3)
	await frames(40)
	p1.in_attack_dir = "forward"
	await press(p1, "heavy")
	await frames(52)
	await snap("17-machadada-rachadura.png")
	p1.in_attack_dir = "neutral"
	await frames(30)

	# 18 — Despertado: onda colossal de Ressonancia
	await place(p1, Vector3(-3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(1.5, 0.1, 0), Vector3(-3, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 20.0
	rig.set_level(2)
	await frames(40)
	p1.debug_force_empowered()
	await frames(10)
	p1.in_attack_dir = "neutral"
	await press(p1, "special")
	await frames(8)
	await snap("18-despertado-onda.png")
