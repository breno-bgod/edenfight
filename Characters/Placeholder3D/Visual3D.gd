extends Node2D
# Visual3D — visual 2.5D do Eden Fight (M2 PoC).
#
# Arquitetura: a fisica, as hitboxes e o frame data continuam 100% 2D
# (CharacterBody2D + AnimationPlayer de gameplay do Character.tscn, intactos).
# Este no apenas ESPELHA o visual: um SubViewport transparente renderiza um
# personagem 3D riggado (placeholder KayKit CC0) com camera ortografica
# lateral, e um Sprite2D mostra essa textura sobre o personagem.
#
# Sincronizacao: o AnimationPlayer de gameplay e a fonte da verdade.
# - animation_started troca o clip 3D mapeado;
# - a velocidade do clip 3D e escalada para durar exatamente o mesmo tempo
#   da animacao de gameplay (clip_len / gameplay_len * speed_scale), entao
#   ataques terminam junto e o fluxo animation_finished -> fim do ataque
#   nao muda;
# - hitlag (pause/resume do State.gd e os pause() diretos do Character.gd)
#   e espelhado por polling a cada frame de fisica, com correcao de drift;
# - virar de lado gira o MODELO 3D (yaw +-90 graus, com transicao suave),
#   nunca escala negativa no visual 3D. O espelhamento das hitboxes
#   (Character.mirror_areas) continua como na M1.
#
# Troca de placeholder pelos personagens do Breno: substituir Knight.glb por
# um GLB com esqueleto compativel (ou remapear os clips) e ajustar MAP abaixo.
# Ver docs/m2-poc-3d.md.

const KNIGHT_SCENE = preload("res://Characters/Placeholder3D/Knight.glb")
const CLIPS_LIB = preload("res://Characters/Placeholder3D/kaykit_clips.tres")
const LIB_NAME = "kaykit"

const VIEWPORT_SIZE = 256
# Auditoria: enquadramento recalculado a partir da altura real do
# modelo (Knight ~2,45m com elmo). Antes: camera 2.5m centrada em
# 0.82 cortava o elmo (topo em 2.07m) e o modelo saia menor que o
# placeholder. Agora: 2.9m centrada em 1.22 -> modelo inteiro
# visivel com ~128px na tela e pes no chao do sprite.
const SPRITE_SCALE = 0.296
const CAMERA_SIZE = 2.9 # altura ortografica em metros
const CAMERA_Y = 1.22
const PX_PER_M = 52.2 # px globais por metro do modelo (256*0.296*2/2.9)
# Velocidades nativas dos clips de locomocao (medidas por osso do pe
# em tests/measure_locomotion.gd) para sincronizar sem foot sliding.
const NATIVE_CLIP_SPEED = {"Running_A": 2.99, "Walking_A": 0.79, "Walking_Backwards": 0.86}
# Avanco de fase por clip: alinha a extensao maxima do punho com o
# inicio da janela ativa da hitbox (Punch_A: pico em t=0.52s de 1.17s).
const CLIP_PHASE_OFFSET = {"Melee_Unarmed_Attack_Punch_A": 0.06}
const TURN_RATE = 18.0 # rapidez da virada do modelo (lerp angular por segundo)
const DRIFT_TOLERANCE = 0.06 # segundos de dessincronia tolerados antes do seek

# Animacao de gameplay (nome chamado pelos estados) -> clip KayKit 3D.
# Todo nome conhecido da biblioteca do Character.tscn esta mapeado; nomes
# desconhecidos caem no FALLBACK_CLIP com aviso unico (nunca quebra).
const FALLBACK_CLIP = "Idle_A"
const MAP = {
	"idle": "Idle_A",
	"walk": "Walking_A",
	"run": "Running_A",
	"crouch": "Crouching",
	"turnaround_fast": "Walking_Backwards",
	"turnaround_slow": "Walking_Backwards",
	"jump": "Jump_Start",
	"doublejump": "Jump_Full_Short",
	"backflip": "Jump_Full_Short",
	"freefall": "Jump_Idle",
	"helpless": "Jump_Idle",
	"landinglagnormal": "Jump_Land",
	"jab1": "Melee_Unarmed_Attack_Punch_A",
	"jab2": "Melee_Unarmed_Attack_Punch_A",
	"jab3": "Melee_Unarmed_Attack_Kick",
	"ftilt": "Melee_1H_Attack_Slice_Horizontal",
	"dtilt": "Melee_Unarmed_Attack_Kick",
	"uptilt": "Melee_1H_Attack_Chop",
	"dash_attack": "Melee_1H_Attack_Jump_Chop",
	"fsmash": "Melee_2H_Attack_Slice",
	"fsmash1": "Melee_2H_Attack_Slice",
	"fsmash2": "Melee_2H_Attack_Slice",
	"fsmash3": "Melee_2H_Attack_Spin",
	"dsmash": "Melee_2H_Attack_Spinning",
	"dsmash1": "Melee_2H_Attack_Spinning",
	"dsmash2": "Melee_2H_Attack_Spinning",
	"dsmash3": "Melee_2H_Attack_Spinning",
	"upsmash": "Melee_2H_Attack_Chop",
	"upsmash1": "Melee_2H_Attack_Chop",
	"upsmash2": "Melee_2H_Attack_Chop",
	"upsmash3": "Melee_1H_Attack_Jump_Chop",
	"nair": "Melee_2H_Attack_Spin",
	"fair": "Melee_1H_Attack_Slice_Diagonal",
	"bair": "Melee_Unarmed_Attack_Kick",
	"dair": "Melee_1H_Attack_Jump_Chop",
	"upair": "Melee_2H_Attack_Chop",
	"neutralspecial": "Ranged_Magic_Shoot",
	"neutralspecial_": "Ranged_Magic_Shoot",
	"sidespecial": "Melee_1H_Attack_Slice_Diagonal",
	"upspecial": "Jump_Full_Long",
	"downspecial": "Ranged_Magic_Summon",
	"downspecial (copy)": "Ranged_Magic_Summon",
	"grab": "Interact",
	"grabjab": "Melee_Unarmed_Attack_Punch_A",
	"fthrow": "Throw",
	"bthrow": "Throw",
	"uthrow": "Throw",
	"dthrow": "Throw",
	"throw_item_forward": "Throw",
	"throw_item_up": "Throw",
	"throw_item_down": "Throw",
	"shield": "Melee_Blocking",
	"shielddrop": "Melee_Block",
	"shieldBreakStart": "Hit_B",
	"shieldBreakGroundLoop": "Idle_B",
	"shieldBreakAirLoop": "Jump_Idle",
	"shieldBreakLanding": "Jump_Land",
	"spotdodge": "Dodge_Backward",
	"roll": "Dodge_Forward",
	"airdodge_neutral": "Dodge_Forward",
	"airdodge_directional": "Dodge_Forward",
	"counter": "Melee_Block_Attack",
	"hurt": "Hit_A",
	"hurt_short": "Hit_A",
	"hurtTransition": "Hit_B",
	"tumble": "Jump_Idle",
	"ingrab": "Hit_B",
	"rebound": "Dodge_Backward",
	"techground": "Jump_Land",
	"techair": "Jump_Land",
	"techroll": "Dodge_Forward",
	"normal_getup": "Lie_StandUp",
	"attack_getup": "Lie_StandUp",
	"roll_getup": "Dodge_Forward",
	"jump_getup": "Jump_Start",
	"ledgeAttack_getup": "Melee_1H_Attack_Slice_Horizontal",
	"edgeSnap": "Interact",
	"gamestart": "Spawn_Ground",
	"victory": "Cheering",
	"lose": "Death_A",
	"loseloop": "Lie_Idle",
	"cancel_charge": "Idle_A",
}

# Animacoes em que o modelo gira no eixo da camera (flip), alem do clip.
const SPIN_ANIMS = ["tumble", "backflip", "doublejump"]

var _character = null
var _gameplay_ap: AnimationPlayer = null
var _sprite2d_ref: AnimatedSprite2D = null

var _viewport: SubViewport = null
var _sprite: Sprite2D = null
var _model_root: Node3D = null
var _spin_root: Node3D = null
var _ap3d: AnimationPlayer = null
var _camera: Camera3D = null

var _current_clip = ""
var _gp_name = ""
var _gp_finished = false
var _warned_unmapped = {}
var _yaw = PI / 2.0

func setup(character_ref, gameplay_ap_ref: AnimationPlayer, sprite_ref: AnimatedSprite2D):
	_character = character_ref
	_gameplay_ap = gameplay_ap_ref
	_sprite2d_ref = sprite_ref
	_build()
	if _gameplay_ap != null:
		if not _gameplay_ap.animation_started.is_connected(_on_gameplay_animation_started):
			_gameplay_ap.animation_started.connect(_on_gameplay_animation_started)
		if not _gameplay_ap.animation_finished.is_connected(_on_gameplay_animation_finished):
			_gameplay_ap.animation_finished.connect(_on_gameplay_animation_finished)
		# Estado inicial (o autoplay "idle" pode ter comecado antes do setup)
		var initial = _gameplay_ap.current_animation
		if initial == "":
			initial = _gameplay_ap.assigned_animation
		if initial != "":
			_gp_name = initial
			_switch_to(initial)

func _build():
	# --- SubViewport 3D transparente ---
	_viewport = SubViewport.new()
	_viewport.name = "SubViewport3D"
	_viewport.size = Vector2i(VIEWPORT_SIZE, VIEWPORT_SIZE)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.handle_input_locally = false
	_viewport.msaa_3d = Viewport.MSAA_2X
	add_child(_viewport)

	var world = Node3D.new()
	world.name = "World3D"
	_viewport.add_child(world)

	var env_node = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.7
	env_node.environment = env
	world.add_child(env_node)

	var light = DirectionalLight3D.new()
	light.name = "KeyLight"
	light.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	light.light_energy = 1.15
	light.shadow_enabled = false
	world.add_child(light)

	_camera = Camera3D.new()
	_camera.name = "SideCamera"
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = CAMERA_SIZE
	_camera.position = Vector3(0.0, CAMERA_Y, 5.0)
	_camera.near = 0.05
	_camera.far = 20.0
	_camera.current = true
	world.add_child(_camera)

	_model_root = Node3D.new()
	_model_root.name = "ModelRoot"
	world.add_child(_model_root)

	_spin_root = Node3D.new()
	_spin_root.name = "SpinRoot"
	# Auditoria: modelo/escala vem do personagem (identidade via dados)
	var model_scale = _character.visualModelScale if _character != null else 1.0
	_spin_root.position = Vector3(0.0, 1.0 * model_scale, 0.0) # gira em torno do centro do corpo
	_model_root.add_child(_spin_root)

	var model_scene = load(_character.visualModelPath) if _character != null and _character.visualModelPath != "" else KNIGHT_SCENE
	var knight = model_scene.instantiate()
	knight.name = "Model"
	knight.position = Vector3(0.0, -1.0 * model_scale, 0.0)
	knight.scale = Vector3.ONE * model_scale
	_spin_root.add_child(knight)

	_ap3d = AnimationPlayer.new()
	_ap3d.name = "AnimationPlayer3D"
	_ap3d.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	knight.add_child(_ap3d)
	_ap3d.add_animation_library(LIB_NAME, CLIPS_LIB)
	_ap3d.play(LIB_NAME + "/" + FALLBACK_CLIP)
	_current_clip = FALLBACK_CLIP

	# --- Sprite2D que mostra o viewport sobre o personagem ---
	_sprite = Sprite2D.new()
	_sprite.name = "Visual3DSprite"
	_sprite.texture = _viewport.get_texture()
	_sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_sprite)

# ---------------- API publica (testes / integracao) ----------------

func resolve_clip(gameplay_name: String) -> String:
	# Identidade: overrides de clip do personagem vencem o MAP base
	if _character != null and _character.visualClipOverrides.has(gameplay_name):
		return _character.visualClipOverrides[gameplay_name]
	if MAP.has(gameplay_name):
		return MAP[gameplay_name]
	if not _warned_unmapped.has(gameplay_name):
		_warned_unmapped[gameplay_name] = true
		push_warning("Visual3D: animacao sem mapeamento 3D: '%s' (usando %s)" % [gameplay_name, FALLBACK_CLIP])
	return FALLBACK_CLIP

# Forca o visual para a animacao de gameplay indicada. Retorna o clip 3D usado.
func play_for(gameplay_name: String) -> String:
	_gp_name = gameplay_name
	_gp_finished = false
	_switch_to(gameplay_name)
	return _current_clip

func current_clip_name() -> String:
	return _current_clip

func current_gameplay_anim() -> String:
	return _gp_name

func model_yaw_degrees() -> float:
	return rad_to_deg(_model_root.rotation.y) if _model_root != null else 0.0

func get_subviewport() -> SubViewport:
	return _viewport

func get_sprite() -> Sprite2D:
	return _sprite

func get_model_root() -> Node3D:
	return _model_root

func get_visual_animation_player() -> AnimationPlayer:
	return _ap3d

func get_side_camera() -> Camera3D:
	return _camera

func mapped_clip_names() -> Array:
	var out = []
	for k in MAP.keys():
		if not out.has(MAP[k]):
			out.append(MAP[k])
	return out

# ---------------- Sincronizacao ----------------

func _on_gameplay_animation_started(anim_name: String):
	_gp_name = anim_name
	_gp_finished = false
	_switch_to(anim_name)

func _on_gameplay_animation_finished(anim_name: String):
	if anim_name == _gp_name:
		_gp_finished = true

func _switch_to(gameplay_name: String):
	if _ap3d == null:
		return
	var clip = resolve_clip(gameplay_name)
	_current_clip = clip
	_ap3d.play(LIB_NAME + "/" + clip)
	_update_speed_scale()
	_seek_proportional()

func _gp_length() -> float:
	if _gameplay_ap == null or _gp_name == "":
		return 0.0
	var a = _gameplay_ap.get_animation(_gp_name)
	return a.length if a != null else 0.0

func _clip_length() -> float:
	if _ap3d == null or _current_clip == "":
		return 0.0
	var a = _ap3d.get_animation(LIB_NAME + "/" + _current_clip)
	return a.length if a != null else 0.0

func _clip_loops() -> bool:
	if _ap3d == null or _current_clip == "":
		return false
	var a = _ap3d.get_animation(LIB_NAME + "/" + _current_clip)
	return a != null and a.loop_mode == Animation.LOOP_LINEAR

func _update_speed_scale():
	# Auditoria: locomocao sincroniza com a velocidade do corpo
	# (mata o foot sliding); o resto sincroniza com a duracao do
	# gameplay (hitbox continua sendo a fonte da verdade).
	if _current_clip in NATIVE_CLIP_SPEED and _character != null:
		var v = absf(_character.velocity.x)
		if v > 5.0:
			_ap3d.speed_scale = clampf(v / (NATIVE_CLIP_SPEED[_current_clip] * PX_PER_M), 0.5, 3.4)
			return
	var gl = _gp_length()
	var cl = _clip_length()
	if gl > 0.001 and cl > 0.001 and _gameplay_ap != null:
		_ap3d.speed_scale = cl / gl * _gameplay_ap.speed_scale

func _expected_clip_pos() -> float:
	var gl = _gp_length()
	var cl = _clip_length()
	if gl <= 0.001 or cl <= 0.001 or _gameplay_ap == null:
		return 0.0
	var gp_pos = _gameplay_ap.current_animation_position
	var expected = gp_pos / gl * cl
	# Avanco de fase: punho chega junto com a janela ativa da hitbox
	expected += CLIP_PHASE_OFFSET.get(_current_clip, 0.0)
	if _clip_loops():
		expected = fmod(expected, cl)
	else:
		expected = clampf(expected, 0.0, cl)
	return expected

func _seek_proportional():
	if _ap3d == null or _current_clip == "":
		return
	_ap3d.seek(_expected_clip_pos(), true)

func _drift_correct():
	if _ap3d == null or _current_clip == "":
		return
	# Locomocao roda livre na velocidade do corpo (sem seek de drift)
	if _current_clip in NATIVE_CLIP_SPEED:
		return
	var expected = _expected_clip_pos()
	var actual = _ap3d.current_animation_position
	var diff = absf(actual - expected)
	if _clip_loops():
		var cl = _clip_length()
		if cl > 0.001:
			diff = minf(diff, absf(cl - diff))
	if diff > DRIFT_TOLERANCE:
		_ap3d.seek(expected, true)

func _physics_process(delta):
	if _ap3d == null or _gameplay_ap == null:
		return
	_sync_facing(delta)
	_sync_spin()
	# Walk rapido vira corrida visual (o clip de andar nao acompanha
	# 260+ px/s sem deslizar); volta para Walking_A ao desacelerar.
	if _gp_name == "walk" and _character != null:
		var desired = "Running_A" if absf(_character.velocity.x) > 180.0 else "Walking_A"
		if desired != _current_clip:
			_current_clip = desired
			_ap3d.play(LIB_NAME + "/" + desired)
	# Nome autoritativo enquanto toca
	if _gameplay_ap.is_playing():
		var now = _gameplay_ap.current_animation
		if now != "" and now != _gp_name:
			_gp_name = now
			_gp_finished = false
			_switch_to(now)
	if _gp_name == "":
		if _ap3d.is_playing():
			_ap3d.pause()
		return
	_update_speed_scale()
	if _gameplay_ap.is_playing():
		if not _ap3d.is_playing():
			_ap3d.play(LIB_NAME + "/" + _current_clip)
			_seek_proportional()
		else:
			_drift_correct()
	elif _gp_finished:
		# Gameplay terminou (ex.: idle one-shot aguardando o estado re-tocar):
		# clips em loop continuam livres; one-shots seguram o ultimo frame.
		if _clip_loops():
			if not _ap3d.is_playing():
				_ap3d.play(LIB_NAME + "/" + _current_clip)
		else:
			if _ap3d.is_playing():
				_ap3d.pause()
	else:
		# Pausado no meio (hitlag / charge / hurt step): espelha a pausa.
		if _ap3d.is_playing():
			_ap3d.pause()

func _sync_facing(delta):
	if _character == null or _model_root == null:
		return
	# MoveDirection: RIGHT = modelo de frente para +X (yaw +90), LEFT = -90.
	var target = PI / 2.0
	if _character.currentMoveDirection == Globals.MoveDirection.LEFT:
		target = -PI / 2.0
	_yaw = lerp_angle(_yaw, target, minf(1.0, delta * TURN_RATE))
	_model_root.rotation.y = _yaw

# Auditoria: spawn/respawn alinham o modelo na hora (sem giro tardio
# passando pela camera — o "efeito fileira" que o Breno viu).
func snap_facing():
	if _character == null or _model_root == null:
		return
	_yaw = -PI / 2.0 if _character.currentMoveDirection == Globals.MoveDirection.LEFT else PI / 2.0
	_model_root.rotation.y = _yaw

# Essencia: especial potencializado ganha brilho dourado + particulas
var _empowered = false
var _particles: CPUParticles2D = null

func set_empowered(on: bool):
	_empowered = on
	if on:
		if _particles == null:
			_particles = CPUParticles2D.new()
			_particles.amount = 28
			_particles.lifetime = 0.55
			_particles.one_shot = true
			_particles.explosiveness = 0.9
			_particles.direction = Vector2(0, -1)
			_particles.spread = 70.0
			_particles.initial_velocity_min = 60.0
			_particles.initial_velocity_max = 160.0
			_particles.gravity = Vector2(0, -60)
			_particles.scale_amount_min = 2.0
			_particles.scale_amount_max = 4.0
			_particles.color = Color(1.0, 0.82, 0.3)
			_particles.position = Vector2(0, -20)
			add_child(_particles)
		_particles.restart()

func _sync_spin():
	if _spin_root == null:
		return
	if _gp_name in SPIN_ANIMS:
		var gl = _gp_length()
		if gl > 0.001 and _gameplay_ap != null and _gameplay_ap.current_animation != "":
			var progress = clampf(_gameplay_ap.current_animation_position / gl, 0.0, 1.0)
			var facing_sign = 1.0
			if _character != null and _character.currentMoveDirection == Globals.MoveDirection.LEFT:
				facing_sign = -1.0
			_spin_root.rotation.z = -facing_sign * TAU * progress
			return
	_spin_root.rotation.z = 0.0

func _process(_delta):
	_mirror_sprite_transform()

# O AnimatedSprite2D (oculto no modo 3D) continua recebendo as tracks de
# posicao/rotacao/modulate das animacoes de gameplay; o sprite 3D copia
# esse transform para preservar os deslocamentos autorados (ex.: agachar,
# dair). O flip horizontal do pai (mirror_areas) e cancelado aqui porque
# quem vira o personagem e a rotacao Y do modelo 3D.
func _mirror_sprite_transform():
	if _sprite == null or _sprite2d_ref == null or _character == null:
		return
	_sprite.position = _sprite2d_ref.position
	_sprite.rotation = _sprite2d_ref.rotation
	# Tint do personagem; dourado quando o especial esta potencializado
	var tint = Color(1.25, 1.05, 0.55) if _empowered else _character.visualTint
	_sprite.modulate = _sprite2d_ref.modulate * tint
	_sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE) * _sprite2d_ref.scale
	# O Character espelha com apply_scale(-1,1); no Godot 4 isso se decompoe
	# como rotacao PI + scale (2,-2), entao o sinal de scale.x nao serve.
	# O determinante do transform global diz se ha espelhamento.
	var parent_mirrored = _character.global_transform.determinant() < 0.0
	_sprite.flip_h = _sprite2d_ref.flip_h != parent_mirrored
	_sprite.flip_v = _sprite2d_ref.flip_v
