extends Node
# PlayerInput3D — mapeia teclado/controle para os inputs do Fighter3D
# conforme a Biblioteca de Golpes (docs/biblioteca-de-golpes.md S1):
#   Analogico/WASD move (relativo a camera), Espaco/A pulo,
#   J/quadrado leve, K/triangulo forte, L/circulo especial,
#   L1/LB defesa, R1/RB dash, U/L2 agarrão, T/clique analogico provocacao.
#   F (segurar) mira em primeira pessoa do arqueiro; mouse mira.
# in_attack_dir: direcao do golpe relativa ao facing do lutador
# (up = empurrar o analogico para longe da camera; down = puxar).

var fighter = null
var match_ref = null
var aiming := false


func setup(p_fighter, p_match) -> void:
	fighter = p_fighter
	match_ref = p_match


func _process(_delta: float) -> void:
	if fighter == null:
		return
	var mx := 0.0
	var my := 0.0
	if Input.is_key_pressed(KEY_A):
		mx -= 1.0
	if Input.is_key_pressed(KEY_D):
		mx += 1.0
	if Input.is_key_pressed(KEY_W):
		my += 1.0
	if Input.is_key_pressed(KEY_S):
		my -= 1.0
	var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if joy.length() > 0.2:
		mx = joy.x
		my = joy.y
	fighter.in_move = Vector2(mx, my)
	fighter.in_move_world = false
	fighter.in_attack_dir = _attack_dir(Vector2(mx, my))
	fighter.in_jump = Input.is_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	fighter.in_light = Input.is_key_pressed(KEY_J) or Input.is_joy_button_pressed(0, JOY_BUTTON_X)
	fighter.in_heavy = Input.is_key_pressed(KEY_K) or Input.is_joy_button_pressed(0, JOY_BUTTON_Y)
	fighter.in_special = Input.is_key_pressed(KEY_L) or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	fighter.in_shield = Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_SHOULDER)
	fighter.in_dash = Input.is_key_pressed(KEY_E) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER)
	fighter.in_grab = Input.is_key_pressed(KEY_U) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4
	fighter.in_taunt = Input.is_key_pressed(KEY_T) or Input.is_joy_button_pressed(0, JOY_BUTTON_LEFT_STICK)
	aiming = Input.is_key_pressed(KEY_F) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4
	fighter.in_aiming = aiming
	if aiming and match_ref != null:
		fighter.in_aim_dir = match_ref.aim_direction()
		var cam_yaw: float = match_ref.camera_yaw()
		fighter.set_facing(Vector3(sin(cam_yaw), 0, cos(cam_yaw)) * -1.0)


func _attack_dir(move: Vector2) -> String:
	if move.length() < 0.35:
		return "neutral"
	var world := Vector3(move.x, 0, -move.y)
	if match_ref != null and match_ref.has_method("camera_relative_dir"):
		world = match_ref.camera_relative_dir(move)
	var fwd: Vector3 = fighter.facing_dir()
	var right := Vector3(-fwd.z, 0, fwd.x)
	var f := world.dot(fwd)
	var r := world.dot(right)
	var up_component := move.y
	if absf(up_component) > 0.55 and absf(f) < 0.75 and absf(r) < 0.75:
		return "up" if up_component > 0.0 else "down"
	if f > 0.45:
		return "forward"
	if f < -0.45:
		return "back"
	if absf(f) > 0.1:
		return "forward" if f > 0.0 else "back"
	return "up" if up_component > 0.0 else "down"
