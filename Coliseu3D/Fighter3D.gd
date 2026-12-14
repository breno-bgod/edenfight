extends CharacterBody3D
# Fighter3D — lutador 3D do Coliseu de Velora, orientado a dados.
# Toda a movimentacao e todos os golpes vem do template universal
# (Coliseu3D/data/moves_template.json + ficha do personagem), conforme
# docs/biblioteca-de-golpes.md: personagem novo preenche slots, nao
# cria sistema. Sistemas do template: andar/correr/freio, pulo e pulo
# duplo, dash (sem intangibilidade), esquivas (rolamento, no lugar,
# aerea), escudo + parry, borda (ledge), knockdown/tech/levantar,
# agarrão + arremessos, cadeias de combo com cancelamento, armadura,
# queda rapida, Essencia/Despertado, anti-camper.
# Fisica de combate (%, knockback, hitstun, DI) em CombatMath3D.

const CombatMath = preload("res://Coliseu3D/CombatMath3D.gd")
const CharData = preload("res://Coliseu3D/CharacterData3D.gd")
const ArrowScene = preload("res://Coliseu3D/Arrow3D.gd")
const WaveScene = preload("res://Coliseu3D/Wave3D.gd")

enum State {
	GROUND, AIR, ATTACK, HITSTUN, SHIELD, SHIELD_ENTER, SHIELDSTUN,
	DASH, DODGE, LEDGE, LEDGE_GETUP, KNOCKDOWN, GETUP, GRAB, GRABBED,
	THROW, LANDLAG, SKID, TAUNT, DEAD, RESPAWN
}

const KNIGHT_SCENE := "res://Characters/Placeholder3D/Knight.glb"
const ROGUE_SCENE := "res://Characters/Placeholder3D/Rogue.glb"
const SWORD_SCENE := "res://Coliseu3D/assets/espada_colossal.glb"
const CLIP_LIB := "res://Characters/Placeholder3D/kaykit_clips.tres"
const FIGHTER_HEIGHT := 1.8
const HITBOX_LAYER := 8 # layer 4
const HURTBOX_LAYER := 4 # layer 3
const PROJECTILE_LAYER := 16 # layer 5

# ---- identidade / dados ----
var char_id := "espadachim"
var display_name := "Espadachim Colossal"
var data: Dictionary = {}
var mv_data: Dictionary = {}
var mov: Dictionary = {}
var identity: Dictionary = {}
var is_swordsman := false
var arena = null
var opponent = null
var match_ref = null

# ---- estado de luta ----
var state: int = State.GROUND
var percent := 0.0
var stocks := 3
var essence := 0.0
var empowered := false
var alive := true
var control_locked := false
var stat_damage_dealt := 0.0
var stat_ringouts := 0
var stat_max_launch := 0.0
var facing := 1.0 # +1 = +X local; direcao real em _facing_dir
var _facing_dir := Vector3(1, 0, 0)

var _jumps_left := 1
var _air_jump_armed := true
var _dash_cooldown := 0.0
var _air_dash_used := false
var _air_dodge_used := false
var _special_used_air := false
var _was_grounded := true
var _was_tumble := false
var _bounce_once := false

# hitstun / hitlag
var _hitstun := 0.0
var _hitlag := 0.0
var _tumble := false
var _launch_dir := Vector3.ZERO
var _launch_speed := 0.0
var _hit_from: Vector3 = Vector3.ZERO

# escudo
var shield_hp := 100.0
var _shieldstun := 0.0
var _shield_regen_delay := 0.0
var _shield_broken_stun := 0.0
var _shield_phase_t := 0.0
var _parry_flash := 0.0

# ataque em curso
var _move_id := ""
var _move: Dictionary = {}
var _phase := "" # charge | startup | active | recovery
var _phase_t := 0.0
var _charge := 0.0
var _charge_mult := 1.0
var _move_connected := false
var _move_was_empowered := false
var _hitbox: Area3D = null
var _hitbox_shape: CollisionShape3D = null
var _hitbox_move_id := ""
var _hit_done := {}
var _chain_step := 0 # 0..2 jab chain
var chain_hits := 0 # contador publico p/ testes (hits conectados na cadeia)
var _chain_timer := 0.0
var _plunging := false
var _projectile_spawned := false
var _drag_t := 0.0
var _leap_done := false

# buffers de input (segundos restantes)
var _buf := {"jump": 0.0, "light": 0.0, "heavy": 0.0, "special": 0.0, "dash": 0.0, "shield": 0.0, "grab": 0.0, "taunt": 0.0}
var _last_shield_press := -9.0
var _last_dash_press := -9.0
var _time := 0.0

# esquiva / dash / skid
var _dodge_t := 0.0
var _dodge_total := 0.0
var _dodge_dir := Vector3.ZERO
var _dodge_kind := ""
var _dash_t := 0.0
var _dash_dir := Vector3.ZERO
var _dash_air := false
var _skid_t := 0.0

# borda
var _ledge: Dictionary = {}
var _ledge_intangible := 0.0
var _ledge_regrab_cd := 0.0
var _ledge_getup_kind := ""
var _ledge_getup_t := 0.0
var _ledge_from := Vector3.ZERO
var _ledge_to := Vector3.ZERO

# knockdown / levantar
var _kd_t := 0.0
var _getup_t := 0.0
var _getup_kind := ""

# agarrão
var _grab_t := 0.0
var _grab_phase := ""
var _grab_victim = null
var _grab_hold := 0.0
var _grabber = null
var _pummel_cd := 0.0
var _mash_prev := {}

# respawn / morte
var _respawn_t := 0.0
var _respawn_point := Vector3.ZERO
var _respawn_invincible := 0.0
var _off_platform_time := 0.0

# ---- inputs (preenchidos pelo controlador) ----
var in_move := Vector2.ZERO # espaco de tela (x=direita, y=cima na tela)
var in_attack_dir := "neutral" # neutral|forward|back|up|down (relativo ao facing)
var in_move_world := false # true: in_move ja e direcao de mundo (CPU/testes)
var in_jump := false
var in_light := false
var in_heavy := false
var in_special := false
var in_shield := false
var in_dash := false
var in_grab := false
var in_taunt := false
var in_aiming := false
var in_aim_dir := Vector3(1, 0, 0)
var _prev := {}
var _just_now := {}

# ---- visual ----
var _model: Node3D
var _ap: AnimationPlayer
var _skeleton: Skeleton3D
var _current_clip := ""
var _clip_blend := 0.08
var _shield_mesh: MeshInstance3D
var _shield_mat: StandardMaterial3D
var _hurtbox: Area3D
var _sword_pivot: Node3D
var _sword_root: Node3D
var _sword_crystals: Node3D
var _sword_blade_mat: StandardMaterial3D
var _sword_mode := "hand" # hand | planted | dropped
var _sword_blend := 1.0
var _sword_from_pos := Vector3.ZERO
var _sword_from_quat := Quaternion.IDENTITY
var _pose := {} # bone -> Quaternion alvo
var _pose_hips := Vector3.ZERO
var _pose_cur := {}
var _pose_hips_cur := Vector3.ZERO
var _bone_idx := {}
var _bone_rest := {}
var _bone_rest_pos := {}
var _trail: MeshInstance3D
var _trail_pts: Array = []
var _dust: CPUParticles3D
var _sparks: CPUParticles3D
var _cracks: Array = []
var _crack_i := 0
var _camper_smoke: CPUParticles3D


func _ready() -> void:
	add_to_group("fighter")
	collision_layer = 2
	collision_mask = 1
	_build_body()
	_build_hurtbox()
	_build_shield_mesh()
	_build_fx()
	_load_visuals()


func setup(p_arena, p_char_id: String, p_match) -> void:
	arena = p_arena
	match_ref = p_match
	char_id = p_char_id
	data = CharData.load_character(char_id)
	mv_data = data.get("moves", {})
	mov = data.get("movement", {})
	identity = data.get("identity", {})
	display_name = String(data.get("display_name", char_id))
	is_swordsman = bool(identity.get("sword", false))
	shield_hp = float(mov.get("shield_hp", 100.0))
	_load_visuals()


func mv(move_id: String) -> Dictionary:
	return mv_data.get(move_id, {})


func facing_dir() -> Vector3:
	return _facing_dir


var facing_yaw: float:
	get:
		return atan2(_facing_dir.x, _facing_dir.z)


func set_facing(dir: Vector3) -> void:
	var d := Vector3(dir.x, 0, dir.z)
	if d.length() < 0.05:
		return
	_facing_dir = d.normalized()
	facing = 1.0 if _facing_dir.x >= 0.0 else -1.0


func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = FIGHTER_HEIGHT
	shape.shape = cap
	shape.position = Vector3(0, FIGHTER_HEIGHT * 0.5, 0)
	add_child(shape)


func _build_hurtbox() -> void:
	_hurtbox = Area3D.new()
	_hurtbox.collision_layer = HURTBOX_LAYER
	_hurtbox.collision_mask = HITBOX_LAYER | PROJECTILE_LAYER
	_hurtbox.monitoring = true
	_hurtbox.monitorable = true
	_hurtbox.add_to_group("hurtbox")
	_hurtbox.set_meta("fighter", self)
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = FIGHTER_HEIGHT
	shape.shape = cap
	shape.position = Vector3(0, FIGHTER_HEIGHT * 0.5, 0)
	_hurtbox.add_child(shape)
	add_child(_hurtbox)


func _build_shield_mesh() -> void:
	_shield_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.05
	sphere.height = 2.1
	_shield_mesh.mesh = sphere
	_shield_mat = StandardMaterial3D.new()
	_shield_mat.albedo_color = Color(0.55, 0.75, 1.0, 0.3)
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mesh.material_override = _shield_mat
	_shield_mesh.position = Vector3(0, 0.95, 0)
	_shield_mesh.visible = false
	add_child(_shield_mesh)


func _build_fx() -> void:
	_dust = CPUParticles3D.new()
	_dust.amount = 26
	_dust.one_shot = true
	_dust.explosiveness = 0.9
	_dust.lifetime = 0.7
	_dust.direction = Vector3(0, 1, 0)
	_dust.spread = 65.0
	_dust.initial_velocity_min = 1.2
	_dust.initial_velocity_max = 3.2
	_dust.gravity = Vector3(0, -1.5, 0)
	_dust.scale_amount_min = 0.12
	_dust.scale_amount_max = 0.3
	var dm := SphereMesh.new()
	dm.radius = 0.5
	dm.height = 1.0
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.85, 0.78, 0.66, 0.55)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.material = dmat
	_dust.mesh = dm
	_dust.emitting = false
	add_child(_dust)
	_sparks = CPUParticles3D.new()
	_sparks.amount = 40
	_sparks.lifetime = 0.35
	_sparks.direction = Vector3(0, 1, 0)
	_sparks.spread = 50.0
	_sparks.initial_velocity_min = 0.8
	_sparks.initial_velocity_max = 2.4
	_sparks.gravity = Vector3(0, -6, 0)
	_sparks.scale_amount_min = 0.02
	_sparks.scale_amount_max = 0.05
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.75, 0.3)
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.6, 0.15)
	smat.emission_energy_multiplier = 2.0
	sm.material = smat
	_sparks.mesh = sm
	_sparks.emitting = false
	add_child(_sparks)
	_camper_smoke = CPUParticles3D.new()
	_camper_smoke.amount = 18
	_camper_smoke.lifetime = 0.8
	_camper_smoke.direction = Vector3(0, 1, 0)
	_camper_smoke.spread = 25.0
	_camper_smoke.initial_velocity_min = 0.6
	_camper_smoke.initial_velocity_max = 1.2
	_camper_smoke.scale_amount_min = 0.15
	_camper_smoke.scale_amount_max = 0.3
	var cm := SphereMesh.new()
	cm.radius = 0.5
	cm.height = 1.0
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(1.0, 0.45, 0.2, 0.5)
	cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.material = cmat
	_camper_smoke.mesh = cm
	_camper_smoke.position = Vector3(0, 1.2, 0)
	_camper_smoke.emitting = false
	add_child(_camper_smoke)
	_trail = MeshInstance3D.new()
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.85, 0.9, 1.0, 0.4)
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tmat.vertex_color_use_as_albedo = true
	_trail.material_override = tmat
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)
	var crack_tex := load("res://Coliseu3D/assets/tex/impacto_rachadura.png") as Texture2D
	var crack_mat := StandardMaterial3D.new()
	crack_mat.albedo_texture = crack_tex
	crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	crack_mat.no_depth_test = false
	for i in 6:
		var dec := MeshInstance3D.new()
		var quad := PlaneMesh.new()
		quad.size = Vector2(2.6, 2.6)
		dec.mesh = quad
		dec.material_override = crack_mat
		dec.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dec.visible = false
		dec.set_meta("fade", 0.0)
		add_child(dec)
		_cracks.append(dec)


func _load_visuals() -> void:
	if _model != null:
		_model.queue_free()
		_model = null
		_sword_root = null
		_sword_pivot = null
	if data.is_empty():
		return
	var scene_path := KNIGHT_SCENE if String(identity.get("model_scene", "knight")) == "knight" else ROGUE_SCENE
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("Fighter3D: modelo nao carregou: " + scene_path)
		return
	_model = packed.instantiate()
	_model.scale = Vector3.ONE * float(identity.get("model_scale", 0.8))
	add_child(_model)
	_ap = AnimationPlayer.new()
	_ap.name = "AnimationPlayer3D"
	_model.add_child(_ap)
	_ap.root_node = _ap.get_path_to(_model)
	var lib := load(CLIP_LIB) as AnimationLibrary
	if lib != null:
		_ap.add_animation_library("kaykit", lib)
	_skeleton = _find_skeleton(_model)
	_cache_bones()
	if is_swordsman:
		_attach_sword()
	_play_clip("Idle", 1.0)


func _find_animation_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var found := _find_animation_player(c)
		if found != null:
			return found
	return null


func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var found := _find_skeleton(c)
		if found != null:
			return found
	return null


func _cache_bones() -> void:
	_bone_idx.clear()
	_bone_rest.clear()
	_bone_rest_pos.clear()
	if _skeleton == null:
		return
	for i in _skeleton.get_bone_count():
		var bn := _skeleton.get_bone_name(i)
		_bone_idx[bn] = i
		_bone_rest[bn] = _skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
		_bone_rest_pos[bn] = _skeleton.get_bone_rest(i).origin


func _attach_sword() -> void:
	if _skeleton == null:
		return
	var packed := load(SWORD_SCENE) as PackedScene
	if packed == null:
		push_error("Fighter3D: espada nao carregou")
		return
	var attach := BoneAttachment3D.new()
	attach.bone_name = "handslot.r"
	_skeleton.add_child(attach)
	_sword_pivot = Node3D.new()
	attach.add_child(_sword_pivot)
	_sword_root = packed.instantiate()
	_sword_pivot.add_child(_sword_root)
	# O glb traz a lamina em -Z; gira a raiz para a lamina ficar em +Y
	_sword_root.rotation = Vector3(PI / 2.0, 0, 0)
	_sword_crystals = _sword_root.find_child("Cristais", true, false)
	if _sword_crystals != null:
		_sword_crystals.visible = false
	for node in _sword_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi != null and mi.name == "Lamina":
			var mat := mi.get_surface_override_material(0)
			if mat == null:
				mat = mi.mesh.surface_get_material(0)
			if mat != null:
				_sword_blade_mat = mat.duplicate()
				mi.set_surface_override_material(0, _sword_blade_mat)


func _play_clip(clip: String, speed := 1.0) -> void:
	if _ap == null:
		return
	if clip == "Idle":
		clip = "Idle_A"
	var full := "kaykit/" + clip
	if not _ap.has_animation(full):
		full = "kaykit/Idle_A"
		clip = "Idle_A"
	if _current_clip == clip:
		_ap.speed_scale = speed
		return
	_current_clip = clip
	_ap.speed_scale = speed
	_ap.play(full, _clip_blend)


func clip_exists(clip: String) -> bool:
	return _ap != null and _ap.has_animation("kaykit/" + clip)


# ------------------------------------------------------------------ inputs

func _just(key: String, _pressed: bool) -> bool:
	return bool(_just_now.get(key, false))


func _update_inputs(delta: float) -> void:
	_time += delta
	var buf_s := float(data.get("chain", {}).get("input_buffer_frames", 8)) / 60.0
	var checks := {
		"jump": in_jump, "light": in_light, "heavy": in_heavy,
		"special": in_special, "dash": in_dash, "shield": in_shield, "grab": in_grab,
		"taunt": in_taunt,
	}
	_just_now.clear()
	for key in checks:
		var was: bool = _prev.get(key, false)
		_just_now[key] = checks[key] and not was
		if _just_now[key]:
			_buf[key] = buf_s
			if key == "shield":
				_last_shield_press = _time
			if key == "dash":
				_last_dash_press = _time
		else:
			_buf[key] = maxf(0.0, _buf[key] - delta)
	_prev = checks.duplicate()
	if not in_jump:
		_air_jump_armed = true


func _consume(key: String) -> bool:
	if _buf[key] > 0.0:
		_buf[key] = 0.0
		return true
	return false


func _desired_dir() -> Vector3:
	# Direcao de movimento no mundo (plano XZ).
	if in_move_world:
		return Vector3(in_move.x, 0, in_move.y)
	if match_ref != null and match_ref.has_method("camera_relative_dir"):
		return match_ref.camera_relative_dir(in_move)
	return Vector3(in_move.x, 0, -in_move.y)


func _is_invincible() -> bool:
	if _respawn_invincible > 0.0:
		return true
	if state == State.DODGE:
		var inv := 0.0
		if _dodge_kind == "roll":
			inv = float(mov.get("roll_invincible_frames", 0.2))
		elif _dodge_kind == "spot":
			inv = float(mov.get("spot_dodge_invincible_frames", 0.2))
		elif _dodge_kind == "air":
			inv = float(mov.get("air_dodge_invincible_frames", 0.18))
		if _dodge_t < inv:
			return true
	if state == State.LEDGE and _ledge_intangible > 0.0:
		return true
	if state == State.LEDGE_GETUP and _ledge_getup_t < 0.12:
		return true
	if state == State.GETUP and _getup_t < 0.15:
		return true
	return false


func _is_intangible() -> bool:
	# Intangivel = nao pode ser agarrado nem atingido (respawn, borda).
	return _is_invincible() or state == State.DEAD or state == State.RESPAWN


func _actionable() -> bool:
	return state == State.GROUND or state == State.AIR


# ------------------------------------------------------------------ loop principal

func _physics_process(delta: float) -> void:
	_update_inputs(delta)
	if _hitlag > 0.0:
		_hitlag -= delta
		return
	if not alive:
		_process_dead(delta)
		return
	if control_locked:
		velocity = Vector3(0, -0.5, 0)
		move_and_slide()
		_update_facing_visual(delta)
		_update_shield_visual()
		_update_sword(delta)
		return
	_dash_cooldown = maxf(0.0, _dash_cooldown - delta)
	_ledge_regrab_cd = maxf(0.0, _ledge_regrab_cd - delta)
	_respawn_invincible = maxf(0.0, _respawn_invincible - delta)
	_parry_flash = maxf(0.0, _parry_flash - delta)
	_chain_timer = maxf(0.0, _chain_timer - delta)
	if _chain_timer <= 0.0:
		_chain_step = 0
		chain_hits = 0
	_shield_regen_delay = maxf(0.0, _shield_regen_delay - delta)
	if state != State.SHIELD and state != State.SHIELD_ENTER and _shield_regen_delay <= 0.0:
		shield_hp = minf(float(mov.get("shield_hp", 100.0)), shield_hp + delta * 8.0)
	_update_anti_camper(delta)

	match state:
		State.GROUND:
			_process_ground(delta)
		State.AIR:
			_process_air(delta)
		State.ATTACK:
			_process_attack(delta)
		State.HITSTUN:
			_process_hitstun(delta)
		State.SHIELD_ENTER:
			_process_shield_enter(delta)
		State.SHIELD:
			_process_shield(delta)
		State.SHIELDSTUN:
			_process_shieldstun(delta)
		State.DASH:
			_process_dash(delta)
		State.DODGE:
			_process_dodge(delta)
		State.SKID:
			_process_skid(delta)
		State.LEDGE:
			_process_ledge(delta)
		State.LEDGE_GETUP:
			_process_ledge_getup(delta)
		State.KNOCKDOWN:
			_process_knockdown(delta)
		State.GETUP:
			_process_getup(delta)
		State.GRAB:
			_process_grab(delta)
		State.GRABBED:
			_process_grabbed(delta)
		State.THROW:
			_process_throw(delta)
		State.LANDLAG:
			_process_landlag(delta)
		State.TAUNT:
			_process_taunt(delta)
		State.RESPAWN:
			_process_respawn(delta)

	_update_facing_visual(delta)
	_update_shield_visual()
	_update_sword(delta)
	_update_trail(delta)
	_update_cracks(delta)
	_update_sparks(delta)


func _process_dead(_delta: float) -> void:
	if state == State.RESPAWN:
		_process_respawn(_delta)


# ------------------------------------------------------------------ movimento base

func _apply_gravity(delta: float, fast_fall: bool) -> void:
	var g := float(mov.get("gravity", 24.0))
	var cap := float(mov.get("fall_cap", 11.0))
	if fast_fall and velocity.y < 0.0:
		g *= float(mov.get("fast_fall_multiplier", 1.6))
		cap *= 1.45
	velocity.y = maxf(velocity.y - g * delta, -cap)


func _ground_move(delta: float, allow_run: bool) -> void:
	var desired := _desired_dir()
	var mag := desired.length()
	var walk := float(mov.get("walk_speed", 3.0))
	var run := float(mov.get("run_speed", 6.0))
	var target_speed := 0.0
	if mag > 0.05:
		target_speed = lerpf(walk, run, clampf((mag - 0.35) / 0.65, 0.0, 1.0)) if allow_run else walk
		desired = desired.normalized() * mag
	var horiz := Vector3(velocity.x, 0, velocity.z)
	var cur := horiz.length()
	# Freio de arrasto: correndo e soltando/invertendo o analogico
	if cur > float(mov.get("skid_min_speed", 3.2)) and (mag < 0.12 or desired.normalized().dot(horiz.normalized()) < -0.25):
		state = State.SKID
		_skid_t = float(mov.get("skid_frames", 0.17))
		_spawn_dust(global_position, 1.2)
		return
	var accel := 40.0
	var new_speed := move_toward(cur, target_speed * clampf(mag, 0.0, 1.0), accel * delta)
	if mag > 0.05:
		horiz = desired.normalized() * new_speed
		set_facing(desired)
	else:
		horiz = horiz.normalized() * new_speed if cur > 0.01 else Vector3.ZERO
	velocity.x = horiz.x
	velocity.z = horiz.z
	velocity.y = -0.5
	move_and_slide()
	if not is_on_floor():
		state = State.AIR
		_jumps_left = 1


func _air_move(delta: float, drift: float) -> void:
	var desired := _desired_dir()
	var air_speed := float(mov.get("air_speed", 5.5))
	var horiz := Vector3(velocity.x, 0, velocity.z)
	var target := Vector3.ZERO
	if desired.length() > 0.05:
		target = desired.normalized() * air_speed * clampf(desired.length(), 0.0, 1.0)
		set_facing(desired)
	horiz = horiz.move_toward(target, 14.0 * drift * delta)
	velocity.x = horiz.x
	velocity.z = horiz.z
	var fast_fall := in_attack_dir == "down" and velocity.y < 0.0
	_apply_gravity(delta, fast_fall)
	move_and_slide()
	_check_landing()


func _check_landing() -> void:
	if not is_on_floor():
		return
	if _plunging:
		_plunging = false
		_plunge_land()
		return
	if state == State.HITSTUN:
		_land_from_hitstun()
		return
	_land_normal()


func _land_normal() -> void:
	_jumps_left = 1
	_air_dash_used = false
	_air_dodge_used = false
	_special_used_air = false
	_bounce_once = false
	if state == State.ATTACK:
		var lag := float(_move.get("landing_lag", 0.14))
		_end_hitbox()
		_move_id = ""
		_move = {}
		state = State.LANDLAG
		_phase_t = lag
		_play_clip("Jump_Land", 1.6)
		return
	state = State.GROUND
	_play_clip("Jump_Land", 1.6)


func _land_from_hitstun() -> void:
	_jumps_left = 1
	_air_dash_used = false
	_air_dodge_used = false
	_special_used_air = false
	if _bounce_once:
		_bounce_once = false
		velocity.y = 5.5
		_spawn_dust(global_position, 1.4)
		_spawn_crack(global_position, 1.6)
		return
	if _tumble:
		# Tech: defesa/dash pressionados dentro da janela antes de tocar o chao
		var window := float(mov.get("tech_window_frames", 0.33))
		if _time - _last_shield_press <= window or _time - _last_dash_press <= window:
			var desired := _desired_dir()
			if desired.length() > 0.35:
				_start_dodge("roll", desired.normalized())
				_dodge_total = 0.3
			else:
				state = State.GETUP
				_getup_kind = "tech"
				_getup_t = 0.17
				velocity = Vector3.ZERO
				_play_clip("Lie_StandUp", 2.2)
			_tumble = false
			_hitstun = 0.0
			return
		state = State.KNOCKDOWN
		_kd_t = float(mov.get("knockdown_frames", 0.6))
		velocity = Vector3.ZERO
		_tumble = false
		_hitstun = 0.0
		_play_clip("Lie_Idle", 1.0)
		return
	state = State.LANDLAG
	_phase_t = 0.12
	_hitstun = 0.0
	_play_clip("Jump_Land", 1.6)


# ------------------------------------------------------------------ estados basicos

func _process_ground(delta: float) -> void:
	if _try_ground_actions():
		return
	_ground_move(delta, true)
	_update_locomotion_clip()


func _try_ground_actions() -> bool:
	if _consume("jump"):
		_do_jump(false)
		return true
	if _consume("dash") and _dash_cooldown <= 0.0:
		_start_dash(false)
		return true
	if in_shield:
		if in_attack_dir == "down":
			_start_dodge("spot", Vector3.ZERO)
		elif _desired_dir().length() > 0.35:
			_start_dodge("roll", _desired_dir().normalized())
		else:
			_start_shield()
		return true
	if _consume("grab"):
		_start_grab()
		return true
	if _consume("light"):
		_start_move(_ground_light_id())
		return true
	if _consume("heavy"):
		_start_move(_ground_heavy_id())
		return true
	if _consume("special"):
		_start_move(_ground_special_id())
		return true
	if _just("taunt", in_taunt):
		state = State.TAUNT
		_phase_t = float(mov.get("taunt_frames", 0.6))
		velocity = Vector3.ZERO
		_play_clip("Cheering", 1.0)
		return true
	return false


func _process_air(delta: float) -> void:
	if _air_jump_armed and _consume("jump") and _jumps_left > 0:
		_do_jump(true)
		return
	if _consume("dash") and not _air_dash_used and _dash_cooldown <= 0.0:
		_start_dash(true)
		return
	if _just("shield", in_shield) and not _air_dodge_used:
		_start_dodge("air", _desired_dir())
		return
	if _consume("light"):
		_start_move(_air_light_id())
		return
	if _consume("heavy"):
		_start_move("air_strong")
		return
	if _consume("special") and not _special_used_air:
		_start_move(_air_special_id())
		return
	if _try_ledge_grab():
		return
	_air_move(delta, 1.0)
	_update_air_clip()


func _do_jump(double_jump: bool) -> void:
	if double_jump:
		_jumps_left -= 1
		velocity.y = float(mov.get("double_jump_velocity", 9.0))
		if is_swordsman:
			# Pulo duplo: joga a espada pra cima, hitbox ascendente
			_spawn_thrust_hitbox()
			_play_clip("Jump_Start", 1.3)
		else:
			_play_clip("Jump_Start", 1.3)
	else:
		velocity.y = float(mov.get("jump_velocity", 9.0))
		_play_clip("Jump_Start", 1.3)
	state = State.AIR
	_air_jump_armed = false
	# Impulso horizontal do pulo na direcao do analogico
	var desired := _desired_dir()
	if desired.length() > 0.1:
		var hs := float(mov.get("air_speed", 5.5)) * 0.7
		velocity.x = desired.normalized().x * hs
		velocity.z = desired.normalized().z * hs
		set_facing(desired)


func _process_landlag(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
	velocity.y = -0.5
	move_and_slide()
	_phase_t -= delta
	if _phase_t <= 0.0:
		state = State.GROUND


func _process_skid(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 55.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 55.0 * delta)
	velocity.y = -0.5
	move_and_slide()
	_skid_t -= delta
	_play_clip("Walking_Backwards", 0.7)
	if _skid_t <= 0.0:
		state = State.GROUND


func _process_taunt(delta: float) -> void:
	velocity = Vector3(0, -0.5, 0)
	move_and_slide()
	_phase_t -= delta
	if _phase_t <= 0.0:
		state = State.GROUND


# ------------------------------------------------------------------ dash e esquivas

func _start_dash(air: bool) -> void:
	var desired := _desired_dir()
	_dash_dir = desired.normalized() if desired.length() > 0.1 else _facing_dir
	_dash_air = air
	_dash_t = float(mov.get("dash_duration_frames", 0.2))
	_dash_cooldown = float(mov.get("dash_cooldown_frames", 0.55))
	if air:
		_air_dash_used = true
	state = State.DASH
	set_facing(_dash_dir)
	_spawn_dust(global_position, 0.8)
	if is_swordsman:
		# Dash de ombro: hitbox com atordoamento, armadura contra fracos
		var dm := mv("dash_shoulder")
		_begin_hitbox(dm, "dash_shoulder")
		_play_clip("Running_A", 1.5)
	else:
		_play_clip("Running_A", 1.6)


func _process_dash(delta: float) -> void:
	var speed := float(mov.get("dash_speed", 12.0))
	velocity.x = _dash_dir.x * speed
	velocity.z = _dash_dir.z * speed
	if _dash_air:
		velocity.y = move_toward(velocity.y, 0.0, 30.0 * delta)
		# Dash aereo cancela para aereo (Combo 10)
		if _consume("light"):
			_end_hitbox()
			_start_move(_air_light_id())
			return
	else:
		velocity.y = -0.5
		# Dash attack: leve durante o dash no chao
		if _consume("light"):
			_end_hitbox()
			_start_move("dash_attack")
			return
		if _consume("jump"):
			_end_hitbox()
			_do_jump(false)
			return
	move_and_slide()
	if _dash_air and is_on_floor():
		_land_normal()
		return
	if not _dash_air and not is_on_floor():
		_dash_air = true
	_dash_t -= delta
	if _dash_t <= 0.0:
		_end_hitbox()
		state = State.AIR if _dash_air else State.GROUND


func _start_dodge(kind: String, dir: Vector3) -> void:
	_dodge_kind = kind
	_dodge_t = 0.0
	state = State.DODGE
	if kind == "roll":
		_dodge_total = float(mov.get("roll_total_frames", 0.45))
		_dodge_dir = dir.normalized() if dir.length() > 0.05 else _facing_dir
		set_facing(_dodge_dir)
		_play_clip("Dodge_Forward", 1.0)
	elif kind == "spot":
		_dodge_total = float(mov.get("spot_dodge_total_frames", 0.4))
		_dodge_dir = Vector3.ZERO
		_play_clip("Dodge_Forward", 0.8)
	elif kind == "air":
		_dodge_total = float(mov.get("air_dodge_total_frames", 0.42))
		_air_dodge_used = true
		_dodge_dir = dir.normalized() if dir.length() > 0.05 else Vector3.ZERO
		_play_clip("Dodge_Forward", 1.0)


func _process_dodge(delta: float) -> void:
	_dodge_t += delta
	if _dodge_kind == "roll":
		var dist := float(mov.get("roll_distance", 3.0))
		var speed := dist / maxf(_dodge_total, 0.01)
		var curve := 1.0 - (_dodge_t / _dodge_total) * 0.5
		velocity.x = _dodge_dir.x * speed * curve
		velocity.z = _dodge_dir.z * speed * curve
		velocity.y = -0.5
		move_and_slide()
		if not is_on_floor():
			state = State.AIR
			return
	elif _dodge_kind == "spot":
		velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 40.0 * delta)
		velocity.y = -0.5
		move_and_slide()
	elif _dodge_kind == "air":
		var sp := float(mov.get("air_dodge_speed", 7.0))
		velocity.x = _dodge_dir.x * sp
		velocity.z = _dodge_dir.z * sp
		velocity.y = move_toward(velocity.y, 0.0, 26.0 * delta)
		move_and_slide()
		if _try_ledge_grab():
			return
		if is_on_floor():
			_land_normal()
			return
	if _dodge_t >= _dodge_total:
		state = State.AIR if _dodge_kind == "air" else State.GROUND


# ------------------------------------------------------------------ escudo e parry

func _start_shield() -> void:
	state = State.SHIELD_ENTER
	_shield_phase_t = float(mov.get("shield_enter_frames", 0.12))
	velocity.x = 0.0
	velocity.z = 0.0
	_play_clip("Melee_Blocking", 1.4)


func _process_shield_enter(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
	velocity.y = -0.5
	move_and_slide()
	_shield_phase_t -= delta
	if _shield_phase_t <= 0.0:
		if in_shield:
			state = State.SHIELD
		else:
			_exit_shield()


func _process_shield(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
	velocity.y = -0.5
	move_and_slide()
	# Esquivas a partir do escudo
	if in_attack_dir == "down":
		_start_dodge("spot", Vector3.ZERO)
		return
	var desired := _desired_dir()
	if desired.length() > 0.35:
		_start_dodge("roll", desired.normalized())
		return
	if _consume("grab"):
		_start_grab()
		return
	if not in_shield:
		_exit_shield()


func _exit_shield() -> void:
	# Espadachim: soltar o escudo com pesado = corte ascendente
	var exit_move := String(identity.get("shield_exit_move", ""))
	if exit_move != "" and (in_heavy or _consume("heavy")):
		_start_move(exit_move)
		return
	state = State.LANDLAG
	_phase_t = float(mov.get("shield_exit_frames", 0.14))
	_play_clip("Idle", 1.0)


func _process_shieldstun(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
	velocity.y = -0.5
	move_and_slide()
	_shieldstun -= delta
	if _shieldstun <= 0.0:
		state = State.SHIELD if in_shield else State.GROUND


func _shield_blocks(attacker_pos: Vector3) -> bool:
	if state != State.SHIELD and state != State.SHIELD_ENTER and state != State.SHIELDSTUN:
		return false
	if bool(mov.get("shield_directional", false)):
		var to_attacker := attacker_pos - global_position
		to_attacker.y = 0.0
		if to_attacker.length() < 0.05:
			return true
		# Escudo direcional: bloqueia a frente (~100 graus), vulneravel atras
		return _facing_dir.dot(to_attacker.normalized()) > -0.18
	return true


func _in_parry_window() -> bool:
	if state != State.SHIELD_ENTER:
		return false
	var total := float(mov.get("shield_enter_frames", 0.12))
	var window := float(mov.get("parry_window_frames", 0.067))
	return (total - _shield_phase_t) <= window


# ------------------------------------------------------------------ selecao de golpes

func _ground_light_id() -> String:
	match in_attack_dir:
		"up":
			return "utilt"
		"down":
			return "dtilt"
		"forward":
			return "ftilt"
		"back":
			set_facing(-_facing_dir)
			return "ftilt"
		_:
			return "jab" + str(_chain_step + 1)


func _ground_heavy_id() -> String:
	match in_attack_dir:
		"up":
			return "usmash"
		"down":
			return "dsmash"
		"back":
			set_facing(-_facing_dir)
			return "fsmash"
		_:
			return "fsmash"


func _ground_special_id() -> String:
	match in_attack_dir:
		"up":
			return "special_up"
		"down":
			return "special_down"
		"forward":
			return "special_side"
		"back":
			set_facing(-_facing_dir)
			return "special_side"
		_:
			return "special_n"


func _air_light_id() -> String:
	match in_attack_dir:
		"up":
			return "uair"
		"down":
			return "dair"
		"forward":
			return "fair"
		"back":
			return "bair"
		_:
			return "nair"


func _air_special_id() -> String:
	match in_attack_dir:
		"up":
			return "special_up"
		"down":
			return "special_down"
		"forward", "back":
			if in_attack_dir == "back":
				set_facing(-_facing_dir)
			return "special_side"
		_:
			return "special_n"


func _is_special(move_id: String) -> bool:
	return move_id.begins_with("special_")


func _is_strong(move_id: String) -> bool:
	return String(mv(move_id).get("power_class", "weak")) == "strong"


# ------------------------------------------------------------------ sistema de golpes

func _start_move(move_id: String) -> void:
	var m := mv(move_id)
	if m.is_empty():
		return
	_move_id = move_id
	_move = m
	_move_connected = false
	_hit_done.clear()
	_projectile_spawned = false
	_leap_done = false
	_charge = 0.0
	_charge_mult = 1.0
	_move_was_empowered = empowered and _is_special(move_id)
	if _move_was_empowered:
		empowered = false
		_update_empower_visual()
	if not is_on_floor():
		_special_used_air = _special_used_air or _is_special(move_id)
	# Carga: smashes e corte carregavel seguram o botao
	var charge_max := float(m.get("charge_max_frames", 0.0))
	var chargeable := charge_max > 0.0 and (move_id.ends_with("smash") or String(m.get("effect", "")) == "charge_slash" or String(m.get("effect", "")) == "charged_arrow")
	if chargeable:
		_phase = "charge"
		_phase_t = 0.0
	else:
		_phase = "startup"
		_phase_t = float(m.get("startup", 0.1))
	state = State.ATTACK
	# Clip
	var clip := String(m.get("air_clip", m.get("clip", "Idle"))) if not is_on_floor() else String(m.get("clip", "Idle"))
	var total := float(m.get("startup", 0.1)) + float(m.get("active", 0.05)) + float(m.get("endlag", 0.15))
	var clip_len := 0.5
	if _ap != null and _ap.has_animation("kaykit/" + clip):
		clip_len = _ap.get_animation("kaykit/" + clip).length
	_play_clip(clip, clampf(clip_len / maxf(total, 0.05), 0.6, 3.0))
	# Efeitos de inicio
	var effect := String(m.get("effect", ""))
	if effect == "leap_cleave" or effect == "leap_arrow_down":
		_leap_done = true
		velocity.y = float(m.get("leap_velocity", 10.0))
		var fwd := _facing_dir
		velocity.x = fwd.x * 2.2
		velocity.z = fwd.z * 2.2
	if effect == "drag_charge":
		_drag_t = float(m.get("drag_frames", 0.27))
	if effect == "plunge":
		_plunging = true
		velocity.y = -float(m.get("plunge_speed", 15.0))
		velocity.x = _facing_dir.x * 1.5
		velocity.z = _facing_dir.z * 1.5
	if effect == "recoil_arrow" or effect == "dash_shot":
		var back := -_facing_dir
		velocity.x = back.x * float(m.get("hop_speed", 5.0))
		velocity.z = back.z * float(m.get("hop_speed", 5.0))
		if is_on_floor():
			velocity.y = 3.2


func _process_attack(delta: float) -> void:
	var grounded := is_on_floor()
	match _phase:
		"charge":
			_process_charge(delta)
		"startup":
			_phase_t -= delta
			_attack_move(delta, grounded, 0.8)
			if state != State.ATTACK:
				return
			_update_boss_delay()
			if _phase_t <= 0.0:
				_begin_active()
		"active":
			_phase_t -= delta
			_attack_move(delta, grounded, 1.0)
			if state != State.ATTACK:
				return
			_update_active_effects(delta)
			if _phase_t <= 0.0:
				_end_hitbox()
				_phase = "recovery"
				_phase_t = float(_move.get("endlag", 0.15))
		"recovery":
			_phase_t -= delta
			_attack_move(delta, grounded, 0.5)
			if state != State.ATTACK:
				return
			if _try_cancel():
				return
			if _phase_t <= 0.0:
				_finish_move()


func _process_charge(delta: float) -> void:
	_charge += delta
	var charge_max := float(_move.get("charge_max_frames", 0.5))
	# Cancelar carga com escudo (carga perdida, sem guardar)
	if _just("shield", in_shield):
		_move_id = ""
		_move = {}
		_start_shield()
		return
	var held := in_heavy or (String(_move.get("effect", "")) == "charge_slash" and in_special)
	if String(_move.get("effect", "")) == "charged_arrow":
		held = in_heavy
	# Corte carregavel: anda devagar carregando
	if String(_move.get("effect", "")) == "charge_slash":
		var desired := _desired_dir()
		var sp := float(mov.get("walk_speed", 3.0)) * float(_move.get("charge_walk_mult", 0.35))
		if desired.length() > 0.1:
			velocity.x = desired.normalized().x * sp
			velocity.z = desired.normalized().z * sp
			set_facing(desired)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		velocity.y = -0.5
		move_and_slide()
	else:
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		velocity.y = -0.5
		move_and_slide()
	if not held or _charge >= charge_max:
		var frac := clampf(_charge / maxf(charge_max, 0.01), 0.0, 1.0)
		_charge_mult = 1.0 + frac * (float(_move.get("charge_mult_max", 1.4)) - 1.0)
		_phase = "startup"
		_phase_t = float(_move.get("startup", 0.1))


func _update_boss_delay() -> void:
	# Machadada com atraso de chefao: pausa no alto antes de cair
	var delay_f := float(_move.get("boss_delay_frames_f", 0.0))
	if delay_f <= 0.0 or _ap == null:
		return
	var startup := float(_move.get("startup", 0.1))
	var elapsed := startup - _phase_t
	var hang_start := startup - (delay_f / 60.0) - 0.08
	if elapsed >= hang_start and _phase_t > 0.08:
		_ap.speed_scale = 0.04
	else:
		_ap.speed_scale = 1.6


func _begin_active() -> void:
	_phase = "active"
	_phase_t = float(_move.get("active", 0.05))
	var effect := String(_move.get("effect", ""))
	match effect:
		"arrow", "charged_arrow", "arrow_up", "arrow_down", "dash_shot", "leap_arrow_down", "recoil_arrow":
			_spawn_arrow(effect)
		"charge_slash":
			if _move_was_empowered:
				_spawn_wave()
			else:
				_begin_hitbox(_move, _move_id)
		"wave_slash":
			_spawn_wave()
		"planted_wave":
			_begin_hitbox(_move, _move_id)
			_spawn_crack(global_position, 2.0)
			_spawn_dust(global_position, 1.6)
		"drag_charge":
			_begin_hitbox(_move, _move_id)
		"plunge":
			_begin_hitbox(_move, _move_id)
		_:
			_begin_hitbox(_move, _move_id)
	if String(_move.get("fx", "")) == "slam":
		_spawn_crack(global_position + _facing_dir * 1.2, 2.2)
		_spawn_dust(global_position + _facing_dir * 1.2, 1.5)


func _update_active_effects(delta: float) -> void:
	var effect := String(_move.get("effect", ""))
	if effect == "drag_charge" and _drag_t > 0.0:
		_drag_t -= delta
		var sp := float(_move.get("drag_speed", 9.0))
		velocity.x = _facing_dir.x * sp
		velocity.z = _facing_dir.z * sp
		velocity.y = -0.5
		move_and_slide()
		_spawn_sparks_at(_blade_tip_world(), 1.0)


func _attack_move(delta: float, grounded: bool, drift_mult: float) -> void:
	if grounded:
		var fs := float(_move.get("forward_speed", 0.0))
		if fs > 0.0 and (_phase == "active" or _phase == "startup"):
			# Investida carrega o momento (dash attack avanca desde o startup)
			velocity.x = _facing_dir.x * fs
			velocity.z = _facing_dir.z * fs
		else:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
		velocity.y = -0.5
		move_and_slide()
		if not is_on_floor():
			state = State.AIR
			_end_hitbox()
			_move_id = ""
			_move = {}
	else:
		if _plunging:
			velocity.y = -float(_move.get("plunge_speed", 15.0))
			move_and_slide()
			_check_landing()
			return
		# Aereos flutuam um pouco (genero: o golpe segura o momento)
		var g_scale := 0.55 if _phase != "recovery" else 1.0
		velocity.y = maxf(velocity.y - float(mov.get("gravity", 24.0)) * g_scale * delta, -float(mov.get("fall_cap", 11.0)))
		var desired := _desired_dir()
		if desired.length() > 0.05:
			velocity.x = move_toward(velocity.x, desired.normalized().x * float(mov.get("air_speed", 5.5)) * 0.8, 26.0 * drift_mult * delta)
			velocity.z = move_toward(velocity.z, desired.normalized().z * float(mov.get("air_speed", 5.5)) * 0.8, 26.0 * drift_mult * delta)
		move_and_slide()
		_check_landing()
		if state == State.ATTACK and _try_ledge_grab():
			pass


func _finish_move() -> void:
	_end_hitbox()
	var was_air := not is_on_floor()
	_move_id = ""
	_move = {}
	_chain_step = 0
	state = State.AIR if was_air else State.GROUND


func _try_cancel() -> bool:
	# Cadeias da biblioteca: so continua se conectou (hit ou escudo)
	if not _move_connected:
		return false
	var chain: Dictionary = data.get("chain", {})
	var window := float(chain.get("cancel_window_frames", 10)) / 60.0
	if _phase_t > window:
		return false
	var strong := _is_strong(_move_id)
	var weak_to_weak := bool(chain.get("weak_to_weak", true))
	var weak_to_strong := bool(chain.get("weak_to_strong", true))
	var weak_to_special := bool(chain.get("weak_to_special", true))
	var weak_to_grab := bool(chain.get("weak_to_grab", true))
	var strong_to_special := bool(chain.get("strong_to_special_empowered", true))
	var grounded := is_on_floor()
	if _consume("light"):
		if grounded:
			if _move_id.begins_with("jab"):
				_chain_step = mini(_chain_step + 1, 2)
			else:
				_chain_step = 0
			_start_move(_ground_light_id())
			return true
		if weak_to_weak:
			_start_move(_air_light_id())
			return true
	if _consume("heavy"):
		if not strong and weak_to_strong:
			if grounded:
				_start_move(_ground_heavy_id())
			else:
				_start_move("air_strong")
			return true
	if _consume("special"):
		var allowed := weak_to_special if not strong else (strong_to_special and _move_was_empowered)
		if allowed:
			if grounded:
				_start_move(_ground_special_id())
			else:
				_start_move(_air_special_id())
			return true
	if _consume("grab") and grounded and not strong and weak_to_grab:
		_start_grab()
		return true
	if _consume("jump"):
		# Combo 6: smash que lanca pra cima aceita pulo
		if _move_id == "usmash" or _move_id == "utilt" or _move_id == "uair":
			if not grounded and _jumps_left <= 0:
				return false
			_end_hitbox()
			_move_id = ""
			_move = {}
			_do_jump(not grounded)
			return true
	return false


# ------------------------------------------------------------------ hitboxes e projeteis

func _begin_hitbox(m: Dictionary, move_id: String) -> void:
	_end_hitbox()
	if move_id != _hitbox_move_id:
		_hit_done.clear()
		_hitbox_move_id = move_id
	_hitbox = Area3D.new()
	_hitbox.collision_layer = HITBOX_LAYER
	_hitbox.collision_mask = HURTBOX_LAYER | PROJECTILE_LAYER
	_hitbox.monitoring = true
	_hitbox.monitorable = true
	_hitbox.add_to_group("hitbox")
	_hitbox.set_meta("fighter", self)
	var destroys := String(m.get("power_class", "weak")) == "strong" or _move_was_empowered
	_hitbox.set_meta("destroys_projectiles", destroys)
	_hitbox_shape = CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = float(m.get("radius", 0.9))
	_hitbox_shape.shape = sphere
	_hitbox.add_child(_hitbox_shape)
	add_child(_hitbox)
	_position_hitbox(m)
	_hitbox.area_entered.connect(_on_hitbox_area.bind(move_id))


func _position_hitbox(m: Dictionary) -> void:
	if _hitbox == null:
		return
	var range_m := float(m.get("range", 1.5))
	var height := float(m.get("height", 1.0))
	var dir := _facing_dir
	if _move_id == "bair":
		dir = -dir
	_hitbox.position = Vector3(dir.x * range_m, height, dir.z * range_m)


func _end_hitbox() -> void:
	if _hitbox != null:
		_hitbox.queue_free()
		_hitbox = null
		_hitbox_shape = null


func _spawn_thrust_hitbox() -> void:
	var m := mv("double_jump_thrust")
	if m.is_empty():
		return
	_move_id = "double_jump_thrust"
	_move = m
	_move_connected = false
	_hit_done.clear()
	_begin_hitbox(m, "double_jump_thrust")
	# Hitbox some apos os frames ativos (timer via _phase_t em AIR)
	_phase = "thrust"
	_phase_t = float(m.get("active", 0.15))


func _on_hitbox_area(area: Area3D, move_id: String) -> void:
	if area.is_in_group("projectile"):
		return # destruicao tratada no projetil
	if area.is_in_group("refuge_hurtbox"):
		var refuge = area.get_meta("refuge")
		if refuge != null and not _hit_done.has(refuge.get_instance_id()):
			_hit_done[refuge.get_instance_id()] = true
			var m := mv(move_id)
			var dmg := float(m.get("damage", 5.0)) * _charge_mult
			if _move_was_empowered:
				dmg *= 1.5
			refuge.take_damage(dmg)
			_move_connected = true
		return
	if not area.is_in_group("hurtbox"):
		return
	var victim = area.get_meta("fighter")
	if victim == null or victim == self or not victim.alive:
		return
	if _hit_done.has(victim.get_instance_id()):
		return
	_hit_done[victim.get_instance_id()] = true
	var m := mv(move_id)
	var dmg := float(m.get("damage", 5.0)) * _charge_mult
	if _move_was_empowered:
		dmg *= 1.5
	var bkb := float(m.get("kb_base", 25.0)) * (1.0 + (_charge_mult - 1.0) * 0.6)
	var kbg := float(m.get("kb_scale", 1.0))
	var angle := float(m.get("angle_deg", 45.0))
	var data := {"angle": "sakurai" if angle == 361.0 else "flat", "elevation": deg_to_rad(angle) if angle != 361.0 else 0.0,
		"hitstun_bonus": int(m.get("hitstun_bonus", 0)), "power_class": String(m.get("power_class", "weak")),
		"hitstop_frames": int(m.get("hitstop_frames", 3)), "bounce": bool(m.get("bounce", false))}
	var launch_dir := _facing_dir
	if move_id == "bair":
		launch_dir = -_facing_dir
	if angle > 90.0 and angle < 270.0:
		launch_dir = -_facing_dir
		data["elevation"] = deg_to_rad(180.0 - angle)
	victim.take_hit(self, dmg, bkb, kbg, data, launch_dir)
	_move_connected = true
	chain_hits += 1
	_chain_timer = 0.9
	# Hitstop do atacante (peso do golpe)
	var hs := float(m.get("hitstop_frames", 3)) / 60.0
	_hitlag = maxf(_hitlag, hs * 0.7)
	essence = minf(100.0, essence + CombatMath.ESSENCE_GAIN_DEALT * dmg)
	if essence >= 100.0 and not empowered:
		empowered = true
		essence = 0.0
		_update_empower_visual()


func _spawn_arrow(effect: String) -> void:
	var m := _move
	var arrow = ArrowScene.new()
	var dir := _facing_dir
	var origin := global_position + Vector3(0, 1.3, 0) + dir * 0.6
	var speed := float(m.get("projectile_speed", 40.0))
	var dmg := float(m.get("damage", 8.0))
	if effect == "charged_arrow":
		dmg *= _charge_mult
		speed *= 1.0 + (_charge_mult - 1.0) * 0.3
	if _move_was_empowered:
		dmg *= 1.5
		speed = float(m.get("empowered_speed", speed * 1.25))
	match effect:
		"arrow":
			if in_aiming:
				dir = in_aim_dir.normalized()
				origin = global_position + Vector3(0, 1.4, 0) + dir * 0.6
		"arrow_up":
			dir = Vector3(_facing_dir.x * 0.25, 1.0, _facing_dir.z * 0.25).normalized()
		"arrow_down", "leap_arrow_down":
			dir = Vector3(_facing_dir.x * 0.3, -1.0, _facing_dir.z * 0.3).normalized()
		"recoil_arrow":
			dir = Vector3(_facing_dir.x * 0.7, -0.5, _facing_dir.z * 0.7).normalized()
	get_parent().add_child(arrow)
	arrow.global_position = origin
	arrow.setup(self, dir, speed, dmg, float(m.get("kb_base", 40.0)), float(m.get("kb_scale", 0.3)), 0)
	_projectile_spawned = true
	_move_connected = true # projétil conta como conectado p/ cadeia (biblioteca Combo 8)


func _spawn_wave() -> void:
	var m := _move
	var wave = WaveScene.new()
	get_parent().add_child(wave)
	wave.global_position = global_position + _facing_dir * 0.9
	var dmg := float(m.get("wave_damage", 16.0)) * 1.5 # Despertado x1.5
	wave.setup(self, _facing_dir, float(m.get("wave_speed", 14.0)), dmg, float(m.get("kb_base", 44.0)), float(m.get("kb_scale", 0.5)))
	_projectile_spawned = true
	_move_connected = true
	_spawn_crack(global_position + _facing_dir * 0.9, 2.4)
	_spawn_dust(global_position + _facing_dir * 0.9, 1.8)


func _plunge_land() -> void:
	var m := _move
	var dmg := float(m.get("land_damage", 10.0))
	var radius := float(m.get("land_radius", 2.3))
	_end_hitbox()
	_spawn_crack(global_position, 2.8)
	_spawn_dust(global_position, 2.0)
	# Onda do pouso: atinge quem estiver perto no chao
	for f in get_tree().get_nodes_in_group("fighter"):
		if f == self or not f.alive:
			continue
		var d := Vector2(f.global_position.x - global_position.x, f.global_position.z - global_position.z).length()
		if d <= radius and absf(f.global_position.y - global_position.y) < 1.6:
			var dir: Vector3 = f.global_position - global_position
			dir.y = 0
			dir = dir.normalized() if dir.length() > 0.05 else _facing_dir
			var data := {"angle": "flat", "elevation": 0.7, "hitstun_bonus": 6, "power_class": "strong", "hitstop_frames": 8}
			f.take_hit(self, dmg, 36.0, 0.4, data, dir)
			_move_connected = true
	for r in get_tree().get_nodes_in_group("refuge"):
		if Vector2(r.global_position.x - global_position.x, r.global_position.z - global_position.z).length() <= radius + 1.0:
			r.take_damage(dmg)
	state = State.LANDLAG
	_phase_t = float(m.get("landing_lag", 0.3))
	_move_id = ""
	_move = {}
	_play_clip("Jump_Land", 1.2)


# ------------------------------------------------------------------ receber golpe

func take_hit(attacker, dmg: float, bkb: float, kbg: float, hit_data: Dictionary, launch_dir: Vector3) -> void:
	if not alive or state == State.DEAD or state == State.RESPAWN:
		return
	if _is_invincible():
		return
	var power_class := String(hit_data.get("power_class", "weak"))
	var is_projectile := bool(hit_data.get("projectile", false))
	var attacker_pos: Vector3 = attacker.global_position if attacker != null else global_position - launch_dir
	# Parry: janela ao ativar a defesa
	if _in_parry_window() and _shield_blocks(attacker_pos):
		_parry_flash = 0.25
		_spawn_dust(global_position + Vector3(0, 1, 0), 0.6)
		if is_projectile:
			# Projetil aparado some (destruido pelo chamador via retorno visual)
			state = State.GROUND
			_shield_phase_t = 0.0
		else:
			if attacker != null:
				attacker._get_parried(self)
			state = State.GROUND
			_shield_phase_t = 0.0
		return
	# Escudo
	if _shield_blocks(attacker_pos):
		percent += 0.0
		shield_hp -= dmg * 1.2
		_shieldstun = CombatMath.shieldstun_frames(dmg) / 60.0
		_shield_regen_delay = 1.2
		state = State.SHIELDSTUN
		velocity.x = launch_dir.x * CombatMath.shield_pushback_units(dmg) * CombatMath.UNIT_TO_M
		velocity.z = launch_dir.z * CombatMath.shield_pushback_units(dmg) * CombatMath.UNIT_TO_M
		_hitlag = maxf(_hitlag, 0.04)
		if attacker != null:
			attacker._on_hit_shield()
		if shield_hp <= 0.0:
			_break_shield()
		return
	# Armadura: frames ativos de golpe com armadura so contra fracos
	if _has_armor() and power_class == "weak":
		percent += dmg
		essence = minf(100.0, essence + CombatMath.ESSENCE_GAIN_TAKEN * dmg)
		_hitlag = maxf(_hitlag, 0.05)
		velocity.x += launch_dir.x * 0.6
		velocity.z += launch_dir.z * 0.6
		_spawn_sparks_at(global_position + Vector3(0, 1.1, 0), 0.8)
		return
	# Solta o agarrão se estiver segurando alguem
	if state == State.GRAB and _grab_victim != null:
		_release_grab(false)
	percent += dmg
	essence = minf(100.0, essence + CombatMath.ESSENCE_GAIN_TAKEN * dmg)
	if essence >= 100.0 and not empowered:
		empowered = true
		essence = 0.0
		_update_empower_visual()
	var weight := float(mov.get("weight", 2.0))
	var kb := CombatMath.knockback_units(percent, dmg, weight, bkb, kbg)
	var elev := float(hit_data.get("elevation", 0.6))
	if String(hit_data.get("angle", "flat")) == "sakurai":
		elev = CombatMath.sakurai_elevation_rad(kb)
	# DI: analogico perpendicular ao lancamento inclina a trajetoria
	var di := _desired_dir()
	var perp := Vector3(-launch_dir.z, 0, launch_dir.x)
	var di_amount := 0.0
	if di.length() > 0.1:
		di_amount = di.normalized().dot(perp)
	var launch := Vector3(launch_dir.x * cos(elev), sin(elev), launch_dir.z * cos(elev)).normalized()
	if absf(di_amount) > 0.05:
		var axis := launch.cross(perp).normalized()
		launch = launch.rotated(axis, di_amount * CombatMath.DI_MAX_RAD)
	_launch_dir = launch
	_launch_speed = CombatMath.launch_speed_ms(kb)
	stat_max_launch = maxf(stat_max_launch, _launch_speed)
	velocity = launch * _launch_speed
	var hs := CombatMath.hitstun_frames(kb, int(hit_data.get("hitstun_bonus", 0)))
	_hitstun = hs / 60.0
	_tumble = kb >= CombatMath.TUMBLE_THRESHOLD_UNITS
	_bounce_once = bool(hit_data.get("bounce", false))
	_hit_from = attacker_pos
	_end_hitbox()
	_move_id = ""
	_move = {}
	_chain_step = 0
	chain_hits = 0
	_plunging = false
	state = State.HITSTUN
	var hitstop := float(hit_data.get("hitstop_frames", 3)) / 60.0
	_hitlag = maxf(_hitlag, maxf(0.03 + dmg * 0.0025, hitstop * 0.7))
	_play_clip("Hit_A", 1.2)
	if attacker != null:
		attacker._on_hit_landed(dmg)


func _has_armor() -> bool:
	if state != State.ATTACK or _phase != "active":
		return false
	if not bool(_move.get("armor", false)):
		return false
	var req := float(_move.get("armor_requires_charge", 0.0))
	if req > 0.0:
		var charge_max := float(_move.get("charge_max_frames", 0.5))
		return _charge / maxf(charge_max, 0.01) >= req
	return true


func _get_parried(defender) -> void:
	_end_hitbox()
	_move_id = ""
	_move = {}
	state = State.HITSTUN
	_hitstun = float(mov.get("parry_stun_frames", 0.43))
	_tumble = false
	var away: Vector3 = global_position - defender.global_position
	away.y = 0
	away = away.normalized() if away.length() > 0.05 else -_facing_dir
	velocity = away * 2.0
	_play_clip("Hit_A", 0.8)


func _on_hit_shield() -> void:
	_move_connected = true
	_chain_timer = 0.9


func _on_hit_landed(dmg: float) -> void:
	stat_damage_dealt += dmg


func _break_shield() -> void:
	shield_hp = 0.0
	_shield_broken_stun = CombatMath.frames_to_seconds(float(CombatMath.shield_break_frames(percent)))
	state = State.HITSTUN
	_hitstun = _shield_broken_stun
	_tumble = false
	velocity = Vector3.ZERO
	_play_clip("Hit_A", 0.6)
	# Espadachim: espada arrancada, dois joelhos no chao
	if is_swordsman:
		_set_sword_mode("dropped")


func _process_hitstun(delta: float) -> void:
	_hitstun -= delta
	if _shield_broken_stun > 0.0:
		_shield_broken_stun -= delta
		if _shield_broken_stun <= 0.0 and is_swordsman:
			_set_sword_mode("hand")
	# Decaimento do lancamento + gravidade
	var horiz := Vector3(velocity.x, 0, velocity.z)
	var sp := horiz.length()
	if sp > 0.0:
		var dec := CombatMath.LAUNCH_DECAY_UNITS * CombatMath.UNIT_TO_M * delta
		var nsp := maxf(sp - dec, 0.0)
		horiz = horiz.normalized() * nsp
		velocity.x = horiz.x
		velocity.z = horiz.z
	_apply_gravity(delta, false)
	move_and_slide()
	if is_on_floor():
		_land_from_hitstun()
		return
	if _hitstun <= 0.0:
		state = State.AIR
		_tumble = false
		return
	if _try_ledge_grab():
		return


# ------------------------------------------------------------------ agarrão

func _start_grab() -> void:
	state = State.GRAB
	_grab_phase = "startup"
	var g := mv("grab")
	_grab_t = float(g.get("startup", 0.12))
	velocity.x = 0.0
	velocity.z = 0.0
	_play_clip("Throw", 1.4)


func _process_grab(delta: float) -> void:
	velocity.y = -0.5
	move_and_slide()
	_grab_t -= delta
	var g := mv("grab")
	match _grab_phase:
		"startup":
			if _grab_t <= 0.0:
				_grab_phase = "active"
				_grab_t = float(g.get("active", 0.05))
				_try_grab_connect()
		"active":
			_try_grab_connect()
			if _grab_phase != "active":
				return
			if _grab_t <= 0.0:
				_grab_phase = "endlag"
				_grab_t = float(g.get("endlag", 0.3))
		"endlag":
			if _grab_t <= 0.0:
				state = State.GROUND
		"holding":
			_process_holding(delta)


func _try_grab_connect() -> void:
	var range_m := float(mov.get("grab_range", 1.3))
	var center := global_position + _facing_dir * (range_m * 0.7) + Vector3(0, 1.0, 0)
	for f in get_tree().get_nodes_in_group("fighter"):
		if f == self or not f.alive:
			continue
		if f._is_intangible() or f.state == State.LEDGE or f.state == State.GRABBED:
			continue
		var d: float = center.distance_to(f.global_position + Vector3(0, 1.0, 0))
		if d <= range_m * 0.75 + 0.4:
			_connect_grab(f)
			return


func _connect_grab(victim) -> void:
	_grab_victim = victim
	_grab_phase = "holding"
	_grab_hold = float(mov.get("grab_hold_base_frames", 0.65)) + victim.percent * 0.004
	_pummel_cd = 0.0
	victim._be_grabbed(self)
	_move_connected = true
	chain_hits += 1
	_chain_timer = 0.9


func _be_grabbed(grabber) -> void:
	_end_hitbox()
	_move_id = ""
	_move = {}
	_grabber = grabber
	state = State.GRABBED
	velocity = Vector3.ZERO
	_mash_prev.clear()
	_play_clip("Hit_A", 0.7)


func _process_holding(delta: float) -> void:
	if _grab_victim == null or not _grab_victim.alive:
		_release_grab(false)
		return
	_grab_hold -= delta
	_pummel_cd = maxf(0.0, _pummel_cd - delta)
	if _grab_hold <= 0.0:
		_release_grab(true)
		return
	if _consume("light") and _pummel_cd <= 0.0:
		_pummel_cd = 0.2
		var pdmg := float(mv("pummel").get("damage", 2.0))
		_grab_victim.percent += pdmg
		_grab_hold += 0.06
		essence = minf(100.0, essence + CombatMath.ESSENCE_GAIN_DEALT * pdmg)
		_play_clip("Throw", 1.8)
		return
	if in_attack_dir != "neutral":
		var tid := "throw_f"
		match in_attack_dir:
			"forward":
				tid = "throw_f"
			"back":
				tid = "throw_b"
			"up":
				tid = "throw_u"
			"down":
				tid = "throw_d"
		_do_throw(tid)


func _do_throw(throw_id: String) -> void:
	var victim = _grab_victim
	_grab_victim = null
	state = State.THROW
	_grab_phase = "throw"
	_grab_t = 0.3
	var t := mv(throw_id)
	var dmg := float(t.get("damage", 7.0))
	var angle := float(t.get("angle_deg", 40.0))
	var dir := _facing_dir
	if throw_id == "throw_b":
		dir = -_facing_dir
	var data := {"angle": "flat", "elevation": deg_to_rad(angle), "hitstun_bonus": 8, "power_class": "strong", "hitstop_frames": 5, "bounce": bool(t.get("bounce", false))}
	if throw_id == "throw_b":
		data["elevation"] = deg_to_rad(180.0 - angle)
	victim._grabber = null
	# Arremesso ignora escudo/armadura: aplica direto
	victim._apply_throw(self, dmg, float(t.get("kb_base", 32.0)), float(t.get("kb_scale", 0.6)), data, dir)
	essence = minf(100.0, essence + CombatMath.ESSENCE_GAIN_DEALT * dmg)
	if String(t.get("fx", "")) == "slam":
		_spawn_crack(global_position + _facing_dir * 1.1, 2.2)
		_spawn_dust(global_position + _facing_dir * 1.1, 1.4)
	_play_clip("Throw", 1.5)


func _apply_throw(attacker, dmg: float, bkb: float, kbg: float, hit_data: Dictionary, launch_dir: Vector3) -> void:
	percent += dmg
	var weight := float(mov.get("weight", 2.0))
	var kb := CombatMath.knockback_units(percent, dmg, weight, bkb, kbg)
	var elev := float(hit_data.get("elevation", 0.6))
	var launch := Vector3(launch_dir.x * cos(elev), sin(elev), launch_dir.z * cos(elev)).normalized()
	_launch_dir = launch
	_launch_speed = CombatMath.launch_speed_ms(kb)
	velocity = launch * _launch_speed
	_hitstun = float(CombatMath.hitstun_frames(kb, int(hit_data.get("hitstun_bonus", 0)))) / 60.0
	_tumble = kb >= CombatMath.TUMBLE_THRESHOLD_UNITS
	_bounce_once = bool(hit_data.get("bounce", false))
	state = State.HITSTUN
	_hitlag = maxf(_hitlag, 0.08)
	_play_clip("Hit_A", 1.2)


func _process_throw(delta: float) -> void:
	velocity.y = -0.5
	move_and_slide()
	_grab_t -= delta
	if _grab_t <= 0.0:
		state = State.GROUND


func _release_grab(escaped: bool) -> void:
	if _grab_victim != null:
		_grab_victim._grabber = null
		_grab_victim.state = State.GROUND
		if escaped:
			_grab_victim.velocity = -_facing_dir * 2.0
		_grab_victim = null
	state = State.LANDLAG
	_phase_t = 0.18


func _process_grabbed(delta: float) -> void:
	if _grabber == null or not _grabber.alive:
		state = State.GROUND
		return
	var hold_h := 1.5 if _grabber.is_swordsman else 1.0
	var target: Vector3 = _grabber.global_position + _grabber._facing_dir * 0.55 + Vector3(0, hold_h - 0.9, 0)
	global_position = target
	set_facing(-_grabber._facing_dir)
	velocity = Vector3.ZERO
	# Mash para escapar
	var mash := {"light": in_light, "heavy": in_heavy, "special": in_special, "jump": in_jump, "dash": in_dash, "shield": in_shield, "grab": in_grab}
	for key in mash:
		if mash[key] and not bool(_mash_prev.get(key, false)):
			_grabber._grab_hold -= 0.1
	_mash_prev = mash.duplicate()


# ------------------------------------------------------------------ borda (ledge)

func _try_ledge_grab() -> bool:
	if arena == null or _ledge_regrab_cd > 0.0:
		return false
	if velocity.y > 1.5:
		return false
	if state == State.HITSTUN and _hitstun > 0.0:
		return false
	var pos := global_position
	for seg in arena.ledge_segments():
		var a: Vector3 = seg["a"]
		var b: Vector3 = seg["b"]
		var inward: Vector3 = seg["inward"]
		var top_y := float(seg["top_y"])
		# Ponto mais proximo no segmento (XZ)
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ap := Vector2(pos.x - a.x, pos.z - a.z)
		var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var edge := Vector3(a.x + ab.x * t, top_y, a.z + ab.y * t)
		var rel := pos - edge
		var dist_xz := Vector2(rel.x, rel.z).length()
		if dist_xz > 0.9:
			continue
		if rel.dot(inward) > 0.1:
			continue # ja esta sobre a plataforma
		if pos.y > top_y + 0.15 or pos.y < top_y - 2.1:
			continue
		# Precisa estar olhando/movendo para dentro
		var toward := _facing_dir.dot(inward) > -0.25 or Vector3(velocity.x, 0, velocity.z).dot(inward) > -0.5
		if not toward:
			continue
		if not arena.ledge_point_free(edge, self):
			continue
		_grab_ledge(edge, inward, top_y)
		return true
	return false


func _grab_ledge(edge: Vector3, inward: Vector3, top_y: float) -> void:
	_end_hitbox()
	_move_id = ""
	_move = {}
	_plunging = false
	_ledge = {"edge": edge, "inward": inward, "top_y": top_y}
	arena.occupy_ledge(edge, self)
	global_position = edge - inward * 0.38 + Vector3(0, -1.55, 0)
	set_facing(inward)
	velocity = Vector3.ZERO
	_ledge_intangible = float(mov.get("ledge_intangible_frames", 0.33))
	_jumps_left = 1
	_air_dash_used = false
	_air_dodge_used = false
	_special_used_air = false
	state = State.LEDGE
	_play_clip("Idle", 0.5)


func _process_ledge(delta: float) -> void:
	_ledge_intangible = maxf(0.0, _ledge_intangible - delta)
	velocity = Vector3.ZERO
	var inward: Vector3 = _ledge["inward"]
	if _consume("jump") or in_attack_dir == "up":
		_release_ledge()
		velocity = inward * 2.4 + Vector3(0, float(mov.get("ledge_jump_velocity", 9.8)), 0)
		state = State.AIR
		_play_clip("Jump_Start", 1.3)
		return
	if _consume("light") or _consume("heavy"):
		_start_ledge_getup("attack")
		return
	if _consume("dash") or in_shield:
		_start_ledge_getup("roll")
		return
	if in_attack_dir == "down":
		_release_ledge()
		velocity = -inward * 1.2 + Vector3(0, -1.0, 0)
		_ledge_regrab_cd = 0.4
		state = State.AIR
		return
	var desired := _desired_dir()
	if desired.length() > 0.4 and desired.normalized().dot(inward) > 0.45:
		_start_ledge_getup("normal")
		return


func _start_ledge_getup(kind: String) -> void:
	_ledge_getup_kind = kind
	_ledge_getup_t = 0.0
	_ledge_from = global_position
	var inward: Vector3 = _ledge["inward"]
	var edge: Vector3 = _ledge["edge"]
	var dist := 1.3
	if kind == "roll":
		dist = 2.0
	elif kind == "attack":
		dist = 1.5
	_ledge_to = edge + inward * dist
	_ledge_to.y = float(_ledge["top_y"])
	state = State.LEDGE_GETUP
	if kind == "attack":
		_play_clip(String(mv("ledge_attack").get("clip", "Melee_1H_Attack_Slice_Horizontal")), 1.2)
	elif kind == "roll":
		_play_clip("Dodge_Forward", 1.0)
	else:
		_play_clip("Interact", 1.2)


func _process_ledge_getup(delta: float) -> void:
	_ledge_getup_t += delta
	var total := float(mov.get("ledge_getup_frames", 0.35))
	if _ledge_getup_kind == "roll":
		total = float(mov.get("ledge_roll_frames", 0.4))
	var frac := clampf(_ledge_getup_t / total, 0.0, 1.0)
	global_position = _ledge_from.lerp(_ledge_to, frac)
	if _ledge_getup_kind == "attack" and _ledge_getup_t >= total * 0.45 and _hitbox == null:
		_begin_hitbox(mv("ledge_attack"), "ledge_attack")
	if frac >= 1.0:
		_release_ledge()
		_end_hitbox()
		_jumps_left = 1
		_air_dash_used = false
		_air_dodge_used = false
		_special_used_air = false
		state = State.GROUND
		velocity = Vector3.ZERO


func _release_ledge() -> void:
	if arena != null:
		arena.release_ledge(self)
	_ledge = {}


# ------------------------------------------------------------------ knockdown / levantar

func _process_knockdown(delta: float) -> void:
	velocity = Vector3(0, -0.5, 0)
	move_and_slide()
	_kd_t -= delta
	if _consume("jump") or in_attack_dir == "up":
		_start_getup("normal")
		return
	if _consume("light") or _consume("heavy"):
		_start_getup("attack")
		return
	var desired := _desired_dir()
	if in_shield or desired.length() > 0.4:
		_start_getup("roll")
		return
	if _kd_t <= 0.0:
		_start_getup("normal")


func _start_getup(kind: String) -> void:
	_getup_kind = kind
	_getup_t = 0.0
	state = State.GETUP
	if kind == "attack":
		_play_clip(String(mv("getup_attack").get("clip", "Melee_1H_Attack_Slice_Diagonal")), 1.2)
	elif kind == "roll":
		_play_clip("Dodge_Forward", 1.0)
		var desired := _desired_dir()
		_dodge_dir = desired.normalized() if desired.length() > 0.1 else _facing_dir
	else:
		_play_clip("Lie_StandUp", 1.4)


func _process_getup(delta: float) -> void:
	_getup_t += delta
	var total := 0.32
	if _getup_kind == "tech":
		total = 0.17
	elif _getup_kind == "roll":
		total = 0.3
		velocity.x = _dodge_dir.x * 6.0
		velocity.z = _dodge_dir.z * 6.0
		velocity.y = -0.5
		move_and_slide()
	elif _getup_kind == "attack":
		var ga := mv("getup_attack")
		total = float(ga.get("startup", 0.15)) + float(ga.get("active", 0.07)) + float(ga.get("endlag", 0.25))
		if _getup_t >= float(ga.get("startup", 0.15)) and _hitbox == null and _getup_t < float(ga.get("startup", 0.15)) + float(ga.get("active", 0.07)):
			_begin_hitbox(ga, "getup_attack")
		if _getup_t >= float(ga.get("startup", 0.15)) + float(ga.get("active", 0.07)):
			_end_hitbox()
		velocity.y = -0.5
		move_and_slide()
	else:
		velocity.y = -0.5
		move_and_slide()
	if _getup_t >= total:
		_end_hitbox()
		state = State.GROUND


# ------------------------------------------------------------------ morte / respawn / anti-camper

func _update_anti_camper(delta: float) -> void:
	if arena == null or state == State.DEAD or state == State.RESPAWN:
		return
	# Anti-camper conta tempo fora da area da plataforma (horizontal)
	# ou abaixo dela; voar acima da plataforma nao pune.
	var on_platform := absf(global_position.x) <= 16.2 and absf(global_position.z) <= 16.2 and global_position.y > -0.5
	if on_platform:
		_off_platform_time = 0.0
		_camper_smoke.emitting = false
		return
	_off_platform_time += delta
	var grace := float(data.get("anti_camper", {}).get("grace_seconds", 3.0))
	if _off_platform_time > grace:
		var rate := float(data.get("anti_camper", {}).get("percent_per_second", 4.0))
		percent += rate * delta * (1.0 + (_off_platform_time - grace) * 0.15)
		_camper_smoke.emitting = true
	else:
		_camper_smoke.emitting = false


func check_ringout() -> bool:
	if arena == null or not alive:
		return false
	if arena.is_defeated(global_position):
		die()
		return true
	return false


func die() -> void:
	if state == State.GRAB and _grab_victim != null:
		_release_grab(false)
	if state == State.GRABBED and _grabber != null:
		_grabber._release_grab(false)
	_release_ledge()
	_end_hitbox()
	alive = false
	state = State.DEAD
	visible = false
	velocity = Vector3.ZERO
	if match_ref != null:
		match_ref.on_fighter_defeated(self)


func start_respawn(point: Vector3) -> void:
	_respawn_point = point
	_respawn_t = 0.7
	state = State.RESPAWN
	percent = 0.0
	essence = 0.0
	empowered = false
	_update_empower_visual()
	shield_hp = float(mov.get("shield_hp", 100.0))
	_hitstun = 0.0
	_tumble = false
	visible = true
	global_position = point
	velocity = Vector3.ZERO
	_play_clip("Jump_Idle", 1.0)


func _process_respawn(delta: float) -> void:
	_respawn_t -= delta
	velocity = Vector3.ZERO
	if _respawn_t <= 0.0:
		alive = true
		_respawn_invincible = 1.6
		state = State.AIR
		_jumps_left = 1
		_air_dash_used = false
		_air_dodge_used = false
		_special_used_air = false
		if opponent != null:
			set_facing(opponent.global_position - global_position)


# ------------------------------------------------------------------ visual

func _update_facing_visual(delta: float) -> void:
	if _model == null:
		return
	var target_yaw := atan2(_facing_dir.x, _facing_dir.z)
	var cur := _model.rotation.y
	var diff := wrapf(target_yaw - cur, -PI, PI)
	_model.rotation.y = cur + diff * clampf(delta * 14.0, 0.0, 1.0)


func _update_locomotion_clip() -> void:
	var sp := Vector3(velocity.x, 0, velocity.z).length()
	if sp < 0.3:
		_play_clip("Idle", 1.0)
	elif sp <= float(mov.get("walk_speed", 3.0)) + 0.4:
		_play_clip("Walking_A", clampf(sp / 3.0, 0.7, 1.4))
	else:
		_play_clip("Running_A", clampf(sp / 6.0, 0.8, 1.5))


func _update_air_clip() -> void:
	if velocity.y > 1.0:
		_play_clip("Jump_Start", 1.0)
	elif velocity.y < -2.0:
		_play_clip("Jump_Idle", 1.0)


func _update_shield_visual() -> void:
	var show := state == State.SHIELD or state == State.SHIELD_ENTER or state == State.SHIELDSTUN
	_shield_mesh.visible = show and not is_swordsman
	if _parry_flash > 0.0:
		_shield_mesh.visible = true
		_shield_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
	elif show:
		var frac := shield_hp / maxf(float(mov.get("shield_hp", 100.0)), 1.0)
		_shield_mat.albedo_color = Color(0.55, 0.75, 1.0, 0.15 + 0.25 * frac)
		_shield_mesh.scale = Vector3.ONE * (0.7 + 0.3 * frac)


func _update_empower_visual() -> void:
	if _sword_crystals != null:
		_sword_crystals.visible = empowered
	if _sword_blade_mat != null:
		if empowered:
			_sword_blade_mat.emission_enabled = true
			_sword_blade_mat.emission = Color(0.62, 0.25, 1.0)
			_sword_blade_mat.emission_energy_multiplier = 1.6
		else:
			_sword_blade_mat.emission_enabled = false


func _set_sword_mode(mode: String) -> void:
	if not is_swordsman or _sword_root == null or mode == _sword_mode:
		return
	# Guarda a pose atual no mundo p/ transicao suave
	_sword_from_pos = _sword_root.global_position
	_sword_from_quat = _sword_root.global_transform.basis.get_rotation_quaternion()
	_sword_mode = mode
	_sword_blend = 0.0
	if mode == "planted" or mode == "dropped":
		# Solta da mao: vira filho do lutador (posicao controlada)
		var wp := _sword_root.global_position
		var wq := _sword_root.global_transform.basis.get_rotation_quaternion()
		_sword_pivot.remove_child(_sword_root)
		add_child(_sword_root)
		_sword_root.global_position = wp
		_sword_root.global_transform.basis = Basis(wq)
		_sword_root.scale = Vector3.ONE * float(identity.get("model_scale", 0.82))
	elif mode == "hand":
		remove_child(_sword_root)
		_sword_pivot.add_child(_sword_root)
		_sword_root.position = Vector3.ZERO
		_sword_root.rotation = Vector3(PI / 2.0, 0, 0)
		_sword_root.scale = Vector3.ONE


func _update_sword(delta: float) -> void:
	if not is_swordsman or _sword_root == null:
		return
	# Modo desejado por estado
	var want := "hand"
	if state == State.SHIELD or state == State.SHIELD_ENTER or state == State.TAUNT:
		want = "planted"
	elif state == State.ATTACK and _move_id == "special_down" and _phase != "recovery":
		want = "planted"
	elif state == State.GETUP and _getup_kind == "normal":
		want = "planted"
	elif state == State.KNOCKDOWN:
		want = "dropped"
	elif state == State.HITSTUN and _shield_broken_stun > 0.0:
		want = "dropped"
	if want != _sword_mode:
		_set_sword_mode(want)
	if _sword_mode == "planted":
		var target := global_position + _facing_dir * 0.85 + Vector3(0, 1.62, 0)
		var q := Quaternion(Vector3.RIGHT, PI) * Quaternion(Vector3.UP, atan2(_facing_dir.x, _facing_dir.z))
		_sword_root.global_position = _sword_root.global_position.lerp(target, clampf(delta * 16.0, 0.0, 1.0))
		var cur_q := _sword_root.global_transform.basis.get_rotation_quaternion()
		_sword_root.global_transform.basis = Basis(cur_q.slerp(q, clampf(delta * 16.0, 0.0, 1.0)))
	elif _sword_mode == "dropped":
		var target := global_position + Vector3(0.5, 0.06, 0.3)
		_sword_root.global_position = _sword_root.global_position.lerp(target, clampf(delta * 10.0, 0.0, 1.0))
	# Pose do pivô na mao (arrasto, ombro, thrust)
	if _sword_mode == "hand" and _sword_pivot != null:
		var target_rot := Vector3.ZERO
		if state == State.GROUND:
			var sp := Vector3(velocity.x, 0, velocity.z).length()
			if sp > 0.3 and sp <= float(mov.get("walk_speed", 3.0)) + 0.4:
				target_rot = Vector3(deg_to_rad(115.0), 0, 0) # arrastando a lamina
			elif sp > float(mov.get("walk_speed", 3.0)) + 0.4:
				target_rot = Vector3(deg_to_rad(-35.0), 0, deg_to_rad(70.0)) # no ombro
		elif state == State.AIR and _phase == "thrust":
			# Espada pra cima: alinha o eixo da lamina (+Y) ao ceu
			var zax := _facing_dir.cross(Vector3.UP)
			if zax.length() < 0.05:
				zax = Vector3.RIGHT
			zax = zax.normalized()
			var xax := Vector3.UP.cross(zax).normalized()
			_sword_pivot.global_transform.basis = Basis(xax, Vector3.UP, zax)
			target_rot = _sword_pivot.rotation
		elif state == State.ATTACK and _phase == "charge":
			target_rot = Vector3(deg_to_rad(-60.0), 0, 0) # recolhida p/ o corte
		_sword_pivot.rotation = _sword_pivot.rotation.lerp(target_rot, clampf(delta * 12.0, 0.0, 1.0))
	# Fim do thrust do pulo duplo
	if _phase == "thrust":
		_phase_t -= delta
		if _phase_t <= 0.0:
			_end_hitbox()
			_phase = ""
			_move_id = ""
			_move = {}


func _blade_tip_world() -> Vector3:
	if _sword_root == null:
		return global_position + Vector3(0, 1, 0)
	return _sword_root.to_global(Vector3(0, 2.01, 0))


func _blade_base_world() -> Vector3:
	if _sword_root == null:
		return global_position + Vector3(0, 1, 0)
	return _sword_root.to_global(Vector3(0, 0.3, 0))


# ------------------------------------------------------------------ poses de identidade

func _process(_delta: float) -> void:
	_apply_poses(_delta)


func _pose_euler(bone: String, x: float, y: float, z: float) -> void:
	_pose[bone] = Quaternion.from_euler(Vector3(deg_to_rad(x), deg_to_rad(y), deg_to_rad(z)))


func _apply_poses(delta: float) -> void:
	if _skeleton == null:
		return
	_pose.clear()
	_pose_hips = Vector3.ZERO
	if is_swordsman:
		_swordsman_poses()
	# Interpola e aplica sobre o rest (depois da animacao do frame)
	var blend := clampf(delta * 14.0, 0.0, 1.0)
	for bone in _bone_idx:
		var target: Quaternion = _pose.get(bone, Quaternion.IDENTITY)
		var cur: Quaternion = _pose_cur.get(bone, Quaternion.IDENTITY)
		cur = cur.slerp(target, blend)
		_pose_cur[bone] = cur
		if cur.angle_to(Quaternion.IDENTITY) > 0.001:
			_skeleton.set_bone_pose_rotation(_bone_idx[bone], _bone_rest[bone] * cur)
	_pose_hips_cur = _pose_hips_cur.lerp(_pose_hips, blend)
	if _bone_idx.has("hips"):
		_skeleton.set_bone_pose_position(_bone_idx["hips"], _bone_rest_pos["hips"] + _pose_hips_cur)
	# Thrust do pulo duplo: realinha a espada pra cima apos a animacao
	if is_swordsman and state == State.AIR and _phase == "thrust" and _sword_pivot != null and _sword_mode == "hand":
		var zax := _facing_dir.cross(Vector3.UP)
		if zax.length() < 0.05:
			zax = Vector3.RIGHT
		zax = zax.normalized()
		var xax := Vector3.UP.cross(zax).normalized()
		_sword_pivot.global_transform.basis = Basis(xax, Vector3.UP, zax)


func _swordsman_poses() -> void:
	if state == State.SHIELD or state == State.SHIELD_ENTER:
		# Reverencia: um joelho no chao, cabeca abaixada, maos no pomo
		_pose_hips = Vector3(0, -0.5, 0)
		_pose_euler("upperleg.r", 95, 0, 0)
		_pose_euler("lowerleg.r", 115, 0, 0)
		_pose_euler("upperleg.l", -85, 0, 0)
		_pose_euler("lowerleg.l", 85, 0, 0)
		_pose_euler("spine", 22, 0, 0)
		_pose_euler("chest", 12, 0, 0)
		_pose_euler("head", 28, 0, 0)
		_pose_euler("upperarm.r", -55, 0, -10)
		_pose_euler("lowerarm.r", -25, 0, 0)
		_pose_euler("upperarm.l", -55, 0, 10)
		_pose_euler("lowerarm.l", -25, 0, 0)
	elif state == State.TAUNT:
		_pose_euler("spine", 18, 0, 0)
		_pose_euler("head", 24, 0, 0)
		_pose_euler("upperarm.r", -40, 0, 0)
		_pose_euler("upperarm.l", -40, 0, 0)
	elif state == State.HITSTUN and _shield_broken_stun > 0.0:
		# Quebra de escudo: dois joelhos, cabeca baixa
		_pose_hips = Vector3(0, -0.55, 0)
		_pose_euler("upperleg.r", 100, 0, 0)
		_pose_euler("lowerleg.r", 120, 0, 0)
		_pose_euler("upperleg.l", 100, 0, 0)
		_pose_euler("lowerleg.l", 120, 0, 0)
		_pose_euler("spine", 20, 0, 0)
		_pose_euler("head", 30, 0, 0)
	elif state == State.LEDGE:
		_pose_euler("upperarm.r", -165, 0, 0)
		_pose_euler("lowerarm.r", -15, 0, 0)
		_pose_hips = Vector3(0, -0.08, 0)
	elif state == State.GETUP and _getup_kind == "normal":
		# Levantar apoiado na espada cravada
		_pose_euler("upperarm.r", -70, 0, 0)
		_pose_euler("spine", 15, 0, 0)
	elif state == State.AIR and _phase == "thrust":
		_pose_euler("upperarm.r", -170, 0, 0)
		_pose_euler("upperarm.l", -150, 0, 0)
		_pose_euler("head", -12, 0, 0)
	elif state == State.DASH:
		# Ombro pra frente
		_pose_euler("spine", 18, 0, 0)
		_pose_euler("upperarm.r", 30, 0, -20)
		_pose_euler("head", -8, 0, 0)
	elif state == State.SKID:
		_pose_euler("spine", -12, 0, 0)
	elif state == State.GROUND:
		var sp := Vector3(velocity.x, 0, velocity.z).length()
		if sp > float(mov.get("walk_speed", 3.0)) + 0.4:
			_pose_euler("upperarm.r", -35, 0, -15) # segurando no ombro


# ------------------------------------------------------------------ FX

func _spawn_dust(pos: Vector3, scale_mult: float) -> void:
	_dust.global_position = pos + Vector3(0, 0.15, 0)
	_dust.scale_amount_min = 0.12 * scale_mult
	_dust.scale_amount_max = 0.3 * scale_mult
	_dust.restart()


func _spawn_crack(pos: Vector3, size_mult: float) -> void:
	var dec: MeshInstance3D = _cracks[_crack_i]
	_crack_i = (_crack_i + 1) % _cracks.size()
	dec.global_position = Vector3(pos.x, 0.03, pos.z)
	dec.scale = Vector3(size_mult, 1.0, size_mult)
	dec.rotation.y = randf() * TAU
	dec.visible = true
	dec.set_meta("fade", 6.0)


func _update_cracks(delta: float) -> void:
	for dec in _cracks:
		if not dec.visible:
			continue
		var fade := float(dec.get_meta("fade", 0.0)) - delta
		dec.set_meta("fade", fade)
		if fade <= 0.0:
			dec.visible = false
		elif fade < 1.5:
			var s := fade / 1.5
			dec.scale = Vector3(dec.scale.x * (0.98 + 0.02 * s), 1.0, dec.scale.z * (0.98 + 0.02 * s))


func _spawn_sparks_at(pos: Vector3, _intensity: float) -> void:
	_sparks.global_position = pos
	_sparks.emitting = true


func _update_sparks(_delta: float) -> void:
	var dragging := false
	if is_swordsman:
		if state == State.GROUND:
			var sp := Vector3(velocity.x, 0, velocity.z).length()
			dragging = sp > 0.4 and sp <= float(mov.get("walk_speed", 3.0)) + 0.4
		elif state == State.SKID:
			dragging = true
		elif state == State.ATTACK and _move_id == "special_side":
			dragging = true
	if dragging:
		_sparks.global_position = _blade_tip_world()
		_sparks.emitting = true
	elif _sparks.emitting and state != State.ATTACK:
		_sparks.emitting = false


func _update_trail(delta: float) -> void:
	var active := is_swordsman and state == State.ATTACK and (_phase == "active" or _phase == "startup")
	if active:
		_trail_pts.push_front([_blade_base_world(), _blade_tip_world()])
		while _trail_pts.size() > 9:
			_trail_pts.pop_back()
	else:
		if _trail_pts.size() > 0:
			_trail_pts.pop_back()
	if _trail_pts.size() < 2:
		_trail.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _trail_pts.size()
	for i in n:
		var pair: Array = _trail_pts[i]
		var alpha := 0.45 * (1.0 - float(i) / float(n))
		var col := Color(0.8, 0.88, 1.0, alpha)
		if empowered:
			col = Color(0.75, 0.45, 1.0, alpha)
		st.set_color(col)
		st.add_vertex(to_local(pair[0]))
		st.set_color(col)
		st.add_vertex(to_local(pair[1]))
	_trail.mesh = st.commit()


# ------------------------------------------------------------------ debug / testes

func is_hitstun() -> bool:
	return state == State.HITSTUN


func is_invincible() -> bool:
	return _is_invincible()


func is_dead_state() -> bool:
	return not alive or state == State.DEAD or state == State.RESPAWN


func set_model_visible(v: bool) -> void:
	# CameraRig esconde o modelo do jogador na primeira pessoa (L4)
	if _model != null:
		_model.visible = v
	if _sword_root != null:
		_sword_root.visible = v and _sword_mode != "dropped"


func face_toward_point(p: Vector3, _instant: bool) -> void:
	set_facing(p - global_position)


func add_essence(amount: float) -> void:
	essence = minf(100.0, essence + amount)
	if essence >= 100.0 and not empowered:
		empowered = true
		essence = 0.0
		_update_empower_visual()


func debug_launch(dir: Vector3, speed: float, hitstun_s: float) -> void:
	velocity = dir.normalized() * speed
	_hitstun = hitstun_s
	_tumble = true
	state = State.HITSTUN


var on_refuge: bool:
	get:
		if arena == null:
			return false
		for r in arena.refuges:
			if not r.broken and absf(global_position.x - r.global_position.x) < 1.8 and absf(global_position.z - r.global_position.z) < 1.8 and global_position.y > 0.7:
				return true
		return false

var on_platform: bool:
	get:
		return absf(global_position.x) <= 16.2 and absf(global_position.z) <= 16.2 and global_position.y > -0.5 and global_position.y < 0.6

var anticamp_warning: int:
	get:
		if _off_platform_time <= 0.0:
			return 0
		var grace := float(data.get("anti_camper", {}).get("grace_seconds", 3.0))
		return 2 if _off_platform_time > grace else 1


func debug_state() -> Dictionary:
	return {
		"char_id": char_id, "state": state, "percent": percent, "stocks": stocks,
		"essence": essence, "empowered": empowered, "alive": alive,
		"shield_hp": shield_hp, "move_id": _move_id, "phase": _phase,
		"chain_hits": chain_hits, "pos": global_position, "vel": velocity,
		"invincible": _is_invincible(), "hitstun": _hitstun,
	}


func debug_force_empowered() -> void:
	empowered = true
	essence = 0.0
	_update_empower_visual()


func debug_teleport(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO


func reset_for_match(spawn: Vector3, face_target: Vector3) -> void:
	debug_reset()
	stocks = 3
	stat_damage_dealt = 0.0
	stat_ringouts = 0
	stat_max_launch = 0.0
	global_position = spawn
	set_facing(face_target - spawn)
	_play_clip("Idle", 1.0)


func debug_reset() -> void:
	percent = 0.0
	essence = 0.0
	empowered = false
	_update_empower_visual()
	shield_hp = float(mov.get("shield_hp", 100.0))
	_hitstun = 0.0
	_hitlag = 0.0
	_tumble = false
	_end_hitbox()
	_move_id = ""
	_move = {}
	_release_ledge()
	if _grab_victim != null:
		_release_grab(false)
	_grabber = null
	_chain_step = 0
	chain_hits = 0
	_plunging = false
	_jumps_left = 1
	_air_jump_armed = true
	_air_dash_used = false
	_air_dodge_used = false
	_special_used_air = false
	_hitstun = 0.0
	_tumble = false
	alive = true
	visible = true
	state = State.GROUND
	velocity = Vector3.ZERO
	in_move = Vector2.ZERO
	in_attack_dir = "neutral"
	in_jump = false
	in_light = false
	in_heavy = false
	in_special = false
	in_shield = false
	in_dash = false
	in_grab = false
	in_taunt = false
	in_aiming = false
