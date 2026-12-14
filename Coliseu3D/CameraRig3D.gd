extends Node3D
# CameraRig3D — sistema de cameras de 4 niveis do Coliseu (S0.5).
#
# Niveis (documento mestre, secao 6):
#  1 Arena: enquadra a plataforma inteira + lutadores (elevacao ~35 graus).
#  2 Dinamica: segue o ponto medio, afasta conforme os lutadores se
#    espalham. Padrao do duelo.
#  3 Sobre o ombro: atras do jogador, orbita suave (mouse/analogico),
#    trava suave no rival quando nao ha input de orbita.
#  4 Primeira pessoa: segurar mira (arqueiro) — olhos, crosshair, solta
#    e volta ao nivel anterior.
#
# Regras anti-tontura (queixa real do Breno com Marvel Rivals):
# - Toda transicao usa amortecimento exponencial (sem snaps).
# - Velocidade angular automatica com teto (azimute <= ~80 graus/s;
#   orbita do jogador <= ~150 graus/s).
# - Durante o knockback do jogador, a orientacao automatica CONGELA:
#   a camera mantem o azimute e desliza para o meio da acao, nunca gira
#   atras do lutador voando.
# - FOV padrao 75, ajustavel 60-90. Shake: nenhum (desligado).
# - Troca de nivel com blend de 0.35s (posicao + orientacao).

signal level_changed(level: int)

const BLEND_TIME := 0.35
const ZOOM_MIN := 0.6
const ZOOM_MAX := 1.7
const FOV_MIN := 60.0
const FOV_MAX := 90.0

var level := 2
var prev_level := 2
var zoom_factor := 1.0
var fov := 75.0
var player = null
var rival = null

var _cam: Camera3D
var _cur_pos := Vector3(0, 12, 22)
var _cur_look := Vector3(0, 1, 0)
var _l1_azimuth := 0.0
var _l2_azimuth := 0.0
var _orbit_yaw := 0.0
var _orbit_pitch := 0.34
var _aim_yaw := 0.0
var _aim_pitch := 0.0
var _aiming := false
var _time_since_orbit := 0.0
var _blend_t := 1.0
var _blend_from_pos := Vector3.ZERO
var _blend_from_basis := Basis.IDENTITY
var _move_yaw := 0.0
var _initialized := false
var _was_fp := false


func _ready() -> void:
	process_physics_priority = 10
	_cam = Camera3D.new()
	_cam.name = "ColiseuCamera"
	_cam.fov = fov
	_cam.near = 0.08
	_cam.far = 160.0
	_cam.current = true
	add_child(_cam)


func setup(p_player, p_rival) -> void:
	player = p_player
	rival = p_rival
	# Azimutes iniciais: camera atras do jogador, olhando para o rival
	if player != null and rival != null:
		var mid: Vector3 = (player.global_position + rival.global_position) * 0.5
		var back: Vector3 = player.global_position - mid
		back.y = 0.0
		if back.length() > 0.1:
			_l2_azimuth = atan2(back.x, back.z)
			_l1_azimuth = _l2_azimuth
			_orbit_yaw = _l2_azimuth + PI
	_cur_pos = _desired_pos_l2()
	_cur_look = _midpoint()
	_initialized = true
	_apply_camera(0.0, true)


# ------------------------------------------------------------------ API

func get_camera() -> Camera3D:
	return _cam


func is_aiming() -> bool:
	return _aiming


func set_level(n: int) -> void:
	if n == 4:
		set_aiming(true)
		return
	if _aiming:
		_aiming = false
	n = clampi(n, 1, 3)
	if n == level:
		return
	_begin_blend()
	level = n
	level_changed.emit(level)


func cycle_level() -> void:
	if _aiming:
		return
	set_level(level % 3 + 1)


func set_aiming(on: bool) -> void:
	if on == _aiming:
		return
	_begin_blend()
	if on:
		prev_level = level
		level = 4
		_aiming = true
		# Comeca mirando para onde o jogador esta olhando (sem giro brusco)
		if player != null:
			_aim_yaw = player.facing_yaw
		_aim_pitch = 0.0
	else:
		_aiming = false
		level = prev_level
	level_changed.emit(level)


func zoom_by(steps: float) -> void:
	zoom_factor = clampf(zoom_factor * pow(1.12, steps), ZOOM_MIN, ZOOM_MAX)


func adjust_fov(delta_fov: float) -> void:
	fov = clampf(fov + delta_fov, FOV_MIN, FOV_MAX)
	_cam.fov = fov


func orbit_by(dyaw: float, dpitch: float) -> void:
	_time_since_orbit = 0.0
	if _aiming:
		_aim_yaw = wrapf(_aim_yaw + clampf(dyaw, -2.6, 2.6), -PI, PI)
		_aim_pitch = clampf(_aim_pitch + clampf(dpitch, -2.6, 2.6), deg_to_rad(-78.0), deg_to_rad(78.0))
	else:
		_orbit_yaw = wrapf(_orbit_yaw + clampf(dyaw, -2.6, 2.6), -PI, PI)
		_orbit_pitch = clampf(_orbit_pitch + clampf(dpitch, -2.6, 2.6), deg_to_rad(-12.0), deg_to_rad(62.0))


func get_move_yaw() -> float:
	return _move_yaw


func get_aim_dir() -> Vector3:
	var fwd := Vector3(sin(_aim_yaw) * cos(_aim_pitch), sin(_aim_pitch), cos(_aim_yaw) * cos(_aim_pitch))
	return fwd.normalized()


func camera_distance_to_player() -> float:
	if player == null:
		return 0.0
	return _cam.global_position.distance_to(player.global_position + Vector3(0, 1.2, 0))


# ------------------------------------------------------------------ nucleo

func _begin_blend() -> void:
	_blend_t = 0.0
	_blend_from_pos = _cam.global_position
	_blend_from_basis = _cam.global_transform.basis


func _midpoint() -> Vector3:
	if player == null or rival == null:
		return Vector3(0, 1, 0)
	var a: Vector3 = player.global_position + Vector3(0, 1.1, 0)
	var b: Vector3 = rival.global_position + Vector3(0, 1.1, 0)
	if not rival.alive:
		return a
	if not player.alive:
		return b
	return (a + b) * 0.5


func _spread() -> float:
	if player == null or rival == null:
		return 6.0
	return player.global_position.distance_to(rival.global_position)


func _player_in_knockback() -> bool:
	if player == null:
		return false
	return player.is_hitstun()


func _desired_pos_l1() -> Vector3:
	# Distancia para caber a plataforma (r=14) + margem, com zoom manual
	var fit_r := 23.5
	var half_fov := deg_to_rad(fov * 0.5)
	var dist := fit_r / maxf(tan(half_fov), 0.2)
	dist = clampf(dist * zoom_factor, 20.0, 60.0)
	var elev := deg_to_rad(35.0)
	var center := Vector3(0, 0.6, 0)
	var offset := Vector3(sin(_l1_azimuth) * cos(elev), sin(elev), cos(_l1_azimuth) * cos(elev)) * dist
	return center + offset


func _desired_pos_l2() -> Vector3:
	var dist := clampf(7.5 + _spread() * 0.85, 9.5, 34.0) * zoom_factor
	var elev := deg_to_rad(30.0)
	var offset := Vector3(sin(_l2_azimuth) * cos(elev), sin(elev), cos(_l2_azimuth) * cos(elev)) * dist
	return _midpoint() + offset


func _desired_pos_l3() -> Vector3:
	var anchor: Vector3 = player.global_position + Vector3(0, 1.62, 0)
	var dist := clampf(3.8 * zoom_factor, 2.0, 6.5)
	var back := Vector3(sin(_orbit_yaw) * cos(_orbit_pitch), sin(_orbit_pitch), cos(_orbit_yaw) * cos(_orbit_pitch))
	var desired := anchor + back * dist
	# Colisao: nao entra na plataforma/muros (puxa para perto do ancora)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(anchor, desired, 1)
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var p: Vector3 = hit["position"]
		var n: Vector3 = hit["normal"]
		desired = p + n * 0.25
		if anchor.distance_to(desired) < 0.7:
			desired = anchor + (desired - anchor).normalized() * 0.7
	return desired


func _desired_pos_l4() -> Vector3:
	var head: Vector3 = player.global_position + Vector3(0, 1.62, 0)
	return head + get_aim_dir() * 0.12


func _physics_process(delta: float) -> void:
	if not _initialized or player == null:
		return
	_time_since_orbit += delta
	var knockback := _player_in_knockback()

	# --- azimutes automaticos (congelam durante o knockback) ---
	if not knockback:
		if level == 1:
			var mid := _midpoint()
			var flat := Vector3(mid.x, 0, mid.z)
			if flat.length() > 2.5:
				var desired := atan2(flat.x, flat.z)
				_l1_azimuth = _move_angle_toward(_l1_azimuth, desired, deg_to_rad(28.0) * delta)
		elif level == 2:
			var mid := _midpoint()
			var back: Vector3 = player.global_position - mid
			back.y = 0.0
			if back.length() > 1.2:
				var desired := atan2(back.x, back.z)
				_l2_azimuth = _move_angle_toward(_l2_azimuth, desired, deg_to_rad(80.0) * delta)
		elif level == 3 and _time_since_orbit > 0.4:
			# Trava suave: orbita devagar para atras do jogador x rival
			if rival != null and rival.alive:
				var to_rival: Vector3 = rival.global_position - player.global_position
				to_rival.y = 0.0
				if to_rival.length() > 0.5:
					var desired := atan2(to_rival.x, to_rival.z) + PI
					_orbit_yaw = _move_angle_toward(_orbit_yaw, desired, deg_to_rad(65.0) * delta)

	# --- posicao/alvo desejados por nivel ---
	var desired_pos: Vector3
	var desired_look: Vector3
	match level:
		1:
			desired_pos = _desired_pos_l1()
			desired_look = Vector3(0, 0.8, 0).lerp(_midpoint(), 0.35)
		2:
			desired_pos = _desired_pos_l2()
			desired_look = _midpoint()
		3:
			desired_pos = _desired_pos_l3()
			desired_look = player.global_position + Vector3(0, 1.45, 0) + Vector3(-sin(_orbit_yaw), 0, -cos(_orbit_yaw)) * 2.2
		4:
			desired_pos = _desired_pos_l4()
			desired_look = desired_pos + get_aim_dir() * 10.0
		_:
			desired_pos = _desired_pos_l2()
			desired_look = _midpoint()

	# --- amortecimento (anti-tontura: nada de snap) ---
	var k_pos := 5.0
	var k_look := 7.0
	if level == 3:
		k_pos = 9.0
	if level == 4:
		_cur_pos = desired_pos
		_cur_look = desired_look
	else:
		_cur_pos = _cur_pos.lerp(desired_pos, 1.0 - exp(-k_pos * delta))
		_cur_look = _cur_look.lerp(desired_look, 1.0 - exp(-k_look * delta))
	_cur_pos.y = maxf(_cur_pos.y, -1.6)

	_apply_camera(delta, false)


func _apply_camera(delta: float, snap: bool) -> void:
	var pos := _cur_pos
	var look := _cur_look
	if not snap and _blend_t < 1.0:
		_blend_t = minf(1.0, _blend_t + delta / BLEND_TIME)
		var t := _blend_t * _blend_t * (3.0 - 2.0 * _blend_t)
		pos = _blend_from_pos.lerp(_cur_pos, t)
		# Orienta pelo blend de basis: constroi a basis alvo e interpola
		var target_basis := _basis_looking(pos, look)
		var blended := _blend_from_basis.slerp(target_basis, t)
		_cam.global_transform = Transform3D(blended, pos)
	else:
		_cam.global_transform = Transform3D(_basis_looking(pos, look), pos)
	# Yaw de movimento (base camera-relativa)
	var fwd := -_cam.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() > 0.05:
		_move_yaw = atan2(fwd.x, fwd.z)
	# Modelo do jogador some na primeira pessoa (o lutador cuida do
	# restante da visibilidade: blink de respawn, morte)
	if player != null:
		if level == 4:
			player.set_model_visible(false)
			_was_fp = true
		elif _was_fp:
			_was_fp = false
			if not player.is_dead_state():
				player.set_model_visible(true)


func _basis_looking(pos: Vector3, look: Vector3) -> Basis:
	var dir := look - pos
	if dir.length() < 0.05:
		dir = Vector3(0, 0, -1)
	dir = dir.normalized()
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.98:
		up = Vector3(0, 0, 1)
	var z_axis := -dir
	var x_axis := up.cross(z_axis).normalized()
	var y_axis := z_axis.cross(x_axis).normalized()
	return Basis(x_axis, y_axis, z_axis)


func _move_angle_toward(current: float, target: float, max_step: float) -> float:
	var diff := angle_difference(current, target)
	return current + clampf(diff, -max_step, max_step)


# Posicao do rival na tela para o indicador fora-da-tela (HUD).
# Retorna Vector3(x_px, y_px, visivel 1/0) com a direcao da seta em
# get_offscreen_angle().
func rival_screen_pos() -> Vector3:
	if rival == null or not rival.alive:
		return Vector3(0, 0, 0)
	var p: Vector3 = rival.global_position + Vector3(0, 1.2, 0)
	var vp := get_viewport().get_visible_rect().size
	var behind := _cam.is_position_behind(p)
	var sp := _cam.unproject_position(p)
	var margin := 46.0
	var inside := not behind and sp.x > margin and sp.x < vp.x - margin and sp.y > margin and sp.y < vp.y - margin
	return Vector3(sp.x, sp.y, 1.0 if inside else 0.0)


func rival_indicator() -> Dictionary:
	# Posicao clampada na borda + angulo da seta (radianos, 0 = direita)
	if rival == null or not rival.alive:
		return {"show": false}
	var p: Vector3 = rival.global_position + Vector3(0, 1.2, 0)
	var vp := get_viewport().get_visible_rect().size
	var sp := _cam.unproject_position(p)
	var behind := _cam.is_position_behind(p)
	var center := vp * 0.5
	var dir := sp - center
	if behind:
		dir = -dir
		if dir.length() < 1.0:
			dir = Vector2(0, 1)
	var margin := 52.0
	var inside := not behind and sp.x > margin and sp.x < vp.x - margin and sp.y > margin and sp.y < vp.y - margin
	if inside:
		return {"show": false}
	# Clampa o ponto na borda do retangulo util
	var half := Vector2(vp.x * 0.5 - margin, vp.y * 0.5 - margin)
	var scale := 1.0
	if absf(dir.x) > 0.001:
		scale = minf(scale, half.x / absf(dir.x))
	if absf(dir.y) > 0.001:
		scale = minf(scale, half.y / absf(dir.y))
	var pos := center + dir * scale
	var dist_m := 0.0
	if player != null:
		dist_m = player.global_position.distance_to(rival.global_position)
	return {"show": true, "pos": pos, "angle": dir.angle(), "dist": dist_m}
