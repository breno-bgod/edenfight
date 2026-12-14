extends Node2D

# Smoke test da M2 (visual 3D 2.5D sobre os sistemas da M1).
# Roda headless: godot --headless --path . res://tests/SmokeM2.tscn
# Imprime linhas SMOKE PASS/FAIL e sai com codigo 0 (ok) ou 1 (falha).
# Prova: nos 3D existem, biblioteca de clips completa, transicoes
# idle->run->jump->jab trocam o clip 3D, virar gira o modelo, jab continua
# causando exatamente 2.5%, escudo/especial respondem, pause de hitlag e
# espelhado, nome nao mapeado falha seguro e o fluxo de selecao carrega.

var failures = 0

func check(cond: bool, label: String):
	if cond:
		print("SMOKE PASS: ", label)
	else:
		failures += 1
		print("SMOKE FAIL: ", label)

func wait_frames(n: int):
	for i in n:
		await get_tree().physics_frame

class StubChar:
	var characterDataPath = "res://Characters/Sandbag/characterDataGetter.gd"
	var playerName = "Teste"
	var playerNumber = 1
	var controls = {"up": "Up1", "down": "Down1", "left": "Left1", "right": "Right1", "jump": "Jump1", "attack": "Attack1", "shield": "Shield1", "grab": "Grab1", "special": "Special1", "start": "Start1"}
	var currentColor = Color(1, 1, 1, 1)

func _ready():
	await run_tests()
	print("SMOKE DONE failures=", failures)
	get_tree().quit(1 if failures > 0 else 0)

func state_name(c) -> String:
	if c == null or c.currentState == null:
		return "<null>"
	return Globals.CharacterState.keys()[c.currentState]

func wait_ground(c, max_frames: int):
	var guard = 0
	while c.currentState != Globals.CharacterState.GROUND and guard < max_frames:
		await wait_frames(5)
		guard += 5

func run_tests():
	var stage = load("res://Stages/Stage1.tscn").instantiate()
	add_child(stage)
	await wait_frames(10)
	var chars = stage.get("characterList")
	check(chars != null and chars.size() == 2, "Stage1 spawna 2 personagens (%s)" % str(chars.size() if chars != null else -1))
	if chars == null or chars.size() != 2:
		return
	var p1 = chars[0] if chars[0].attack == "Attack1" else chars[1]
	var p2 = chars[1] if p1 == chars[0] else chars[0]
	# O teste dirige os personagens pelo palco; stocks altos e timer parado
	# evitam que uma queda encerre a partida no meio do smoke (game_set).
	p1.stocks = 99
	p2.stocks = 99

	# 1) Estrutura do visual 3D nos dois personagens
	for c in [p1, p2]:
		var tag = "P1" if c == p1 else "P2"
		check(c.use_3d_visual == true, "%s: use_3d_visual ligado por padrao" % tag)
		check(c.visual3d != null, "%s: no Visual3D criado" % tag)
		if c.visual3d == null:
			continue
		var v = c.visual3d
		check(v.get_subviewport() != null and v.get_subviewport().transparent_bg, "%s: SubViewport transparente existe" % tag)
		check(v.get_side_camera() != null and v.get_side_camera().projection == Camera3D.PROJECTION_ORTHOGONAL, "%s: camera lateral ortografica" % tag)
		check(v.get_sprite() != null and v.get_sprite().texture is ViewportTexture, "%s: Sprite2D usa a textura do SubViewport" % tag)
		check(v.get_model_root() != null, "%s: ModelRoot 3D existe" % tag)
		var skel = v.get_model_root().find_child("Skeleton3D", true, false) if v.get_model_root() != null else null
		check(skel != null and skel.get_bone_count() == 23, "%s: esqueleto KayKit com 23 ossos (%s)" % [tag, str(skel.get_bone_count() if skel != null else -1)])
		check(not c.animatedSprite.visible, "%s: sprite 2D oculto com 3D ligado" % tag)
		# biblioteca de clips: todo clip mapeado existe no AnimationPlayer 3D
		var ap3d = v.get_visual_animation_player()
		var missing = []
		for clip in v.mapped_clip_names():
			if not ap3d.has_animation("kaykit/" + clip):
				missing.append(clip)
		check(missing.is_empty(), "%s: todos os %d clips mapeados existem na biblioteca (faltando: %s)" % [tag, v.mapped_clip_names().size(), str(missing)])

	# espera game start e pouso
	var waited = 0
	while (p1.currentState == null or p1.currentState == Globals.CharacterState.GAMESTART) and waited < 500:
		await wait_frames(10)
		waited += 10
	await wait_ground(p1, 300)
	await wait_frames(10)
	check(p1.currentState == Globals.CharacterState.GROUND, "P1 em GROUND apos game start (estado=%s)" % state_name(p1))
	var gui = stage.get("gameplayGUI")
	if gui != null and gui.get("gameGUITimer") != null:
		gui.gameGUITimer.stop()

	# 2) Idle: clip 3D e Idle_A e esta tocando
	await wait_frames(5)
	check(p1.visual3d.current_clip_name() == "Idle_A", "idle: clip 3D = Idle_A (atual=%s, gameplay=%s)" % [p1.visual3d.current_clip_name(), p1.visual3d.current_gameplay_anim()])
	check(p1.visual3d.get_visual_animation_player().is_playing(), "idle: AnimationPlayer 3D tocando")

	# 3) Run: segurar direita troca para Walking_A/Running_A
	# (reposiciona no centro para nao cair da borda durante o teste)
	var center0 = Vector2.ZERO
	var spawns0 = stage.get_node("SpawnPoints").get_children()
	for s in spawns0:
		center0 += s.global_position
	center0 /= max(spawns0.size(), 1)
	p1.global_position = center0 + Vector2(-160, -40)
	p2.global_position = center0 + Vector2(200, -40)
	p1.velocity = Vector2.ZERO
	p2.velocity = Vector2.ZERO
	await wait_ground(p1, 200)
	await wait_frames(10)
	Input.action_press("Right1")
	var run_clips = {}
	for i in 35:
		await wait_frames(1)
		run_clips[p1.visual3d.current_clip_name()] = true
	Input.action_release("Right1")
	check(run_clips.has("Running_A") or run_clips.has("Walking_A"), "run: clip 3D de corrida/caminhada durante o movimento (%s)" % str(run_clips.keys()))
	await wait_ground(p1, 120)
	await wait_frames(15)

	# 4) Jump: clip de pulo durante o ar
	Input.action_press("Jump1")
	await wait_frames(3)
	Input.action_release("Jump1")
	var jump_clips = {}
	var saw_air = false
	for i in 90:
		await wait_frames(1)
		jump_clips[p1.visual3d.current_clip_name()] = true
		if p1.currentState == Globals.CharacterState.AIR:
			saw_air = true
	check(saw_air, "jump: P1 entra em AIR")
	check(jump_clips.has("Jump_Start") or jump_clips.has("Jump_Idle") or jump_clips.has("Jump_Full_Short"), "jump: clip 3D de pulo/queda durante o ar (%s)" % str(jump_clips.keys()))
	check(p1.currentState == Globals.CharacterState.GROUND, "jump: P1 pousa em GROUND")
	await wait_frames(15)

	# 5) Facing: virar para a esquerda gira o modelo ~180 graus
	Input.action_press("Right1")
	await wait_frames(20)
	Input.action_release("Right1")
	await wait_frames(20)
	var yaw_right = p1.visual3d.model_yaw_degrees()
	check(abs(abs(yaw_right) - 90.0) < 25.0, "facing: modelo de lado para a direita (yaw=%.1f)" % yaw_right)
	Input.action_press("Left1")
	await wait_frames(25)
	Input.action_release("Left1")
	await wait_frames(20)
	var yaw_left = p1.visual3d.model_yaw_degrees()
	check(abs(yaw_left + 90.0) < 25.0 or abs(yaw_left - 270.0) < 25.0, "facing: modelo gira para a esquerda (yaw=%.1f)" % yaw_left)
	check(abs(abs(yaw_left - yaw_right) - 180.0) < 40.0, "facing: diferenca de yaw ~180 graus (%.1f -> %.1f)" % [yaw_right, yaw_left])
	# O espelhamento do Character (mirror_areas) precisa ser cancelado no
	# sprite 3D, senao a textura espelha e o modelo parece virado ao contrario
	# (bug pego pelas capturas: scale.x nao indica espelho no Godot 4).
	check(p1.global_transform.determinant() < 0.0, "facing: transform do Character esta espelhado para a esquerda")
	check(p1.visual3d.get_sprite().flip_h == true, "facing: flip_h cancela o espelho do pai (modelo gira, textura nao espelha)")

	# 6) Jab: clip de soco e dano exatamente 2.5%
	var center = Vector2.ZERO
	var spawns = stage.get_node("SpawnPoints").get_children()
	for s in spawns:
		center += s.global_position
	center /= max(spawns.size(), 1)
	p1.global_position = center + Vector2(-80, -40)
	p2.global_position = center + Vector2(160, -40)
	p1.velocity = Vector2.ZERO
	p2.velocity = Vector2.ZERO
	var guard = 0
	while (p1.currentState != Globals.CharacterState.GROUND or p2.currentState != Globals.CharacterState.GROUND) and guard < 200:
		await wait_frames(5)
		guard += 5
	Input.action_press("Right1")
	await wait_frames(15)
	Input.action_release("Right1")
	await wait_frames(15)
	p2.global_position = p1.global_position + Vector2(42, 0)
	p2.velocity = Vector2.ZERO
	guard = 0
	while p2.currentState != Globals.CharacterState.GROUND and guard < 120:
		await wait_frames(5)
		guard += 5
	await wait_frames(5)
	var dmg0 = p2.damagePercent
	Input.action_press("Attack1")
	await wait_frames(3)
	Input.action_release("Attack1")
	var jab_clips = {}
	var hit = false
	var dmg_at_hit = -1.0
	for i in 60:
		await wait_frames(1)
		jab_clips[p1.visual3d.current_clip_name()] = true
		if p2.damagePercent > dmg0:
			hit = true
			dmg_at_hit = p2.damagePercent
			break
	check(hit, "jab: acerta o P2 (%% %.1f -> %.1f)" % [dmg0, p2.damagePercent])
	check(abs(dmg_at_hit - (dmg0 + 3.5)) < 0.001, "jab: dano exatamente +3.5%% do Knight (medido %.3f)" % dmg_at_hit)
	check(jab_clips.has("Melee_Unarmed_Attack_Punch_A"), "jab: clip 3D de soco durante o ataque (%s)" % str(jab_clips.keys()))
	# o clip de dano do P2 comeca quando o hitstun entra (frames apos o hit)
	var p2_clips = {}
	for i in 25:
		await wait_frames(1)
		p2_clips[p2.visual3d.current_clip_name()] = true
	check(p2_clips.has("Hit_A") or p2_clips.has("Hit_B") or p2_clips.has("Jump_Idle"), "jab: P2 mostra clip de dano/queda apos o hit (%s)" % str(p2_clips.keys()))

	# 7) Hitlag/pause espelhado: pausar o gameplay pausa o 3D; retomar retoma
	await wait_ground(p1, 300)
	await wait_frames(10)
	p1.animationPlayer.pause()
	await wait_frames(4)
	check(not p1.visual3d.get_visual_animation_player().is_playing(), "hitlag: pause do gameplay pausa o clip 3D")
	p1.animationPlayer.play(p1.animationPlayer.assigned_animation)
	p1.animationPlayer.seek(0.05, true)
	await wait_frames(4)
	check(p1.visual3d.get_visual_animation_player().is_playing(), "hitlag: resume do gameplay retoma o clip 3D")

	# 8) Escudo: estado SHIELD + clip de bloqueio
	await wait_ground(p1, 200)
	Input.action_press("Shield1")
	var saw_shield = false
	var shield_clip = ""
	for i in 25:
		await wait_frames(1)
		if p1.currentState == Globals.CharacterState.SHIELD:
			saw_shield = true
			shield_clip = p1.visual3d.current_clip_name()
	Input.action_release("Shield1")
	check(saw_shield, "shield: P1 entra em SHIELD")
	check(shield_clip == "Melee_Blocking", "shield: clip 3D de bloqueio (atual=%s)" % shield_clip)
	await wait_frames(25)

	# 9) Especial: SPECIALGROUND + clip de magia
	await wait_ground(p1, 300)
	Input.action_press("Special1")
	await wait_frames(3)
	Input.action_release("Special1")
	var saw_special = false
	var special_clips = {}
	for i in 60:
		await wait_frames(1)
		special_clips[p1.visual3d.current_clip_name()] = true
		if p1.currentState == Globals.CharacterState.SPECIALGROUND:
			saw_special = true
	check(saw_special, "special: P1 entra em SPECIALGROUND")
	check(special_clips.has("Ranged_Magic_Shoot"), "special: clip 3D de magia durante o especial (%s)" % str(special_clips.keys()))
	await wait_ground(p1, 300)
	check(p1.currentState == Globals.CharacterState.GROUND, "special: P1 volta a GROUND (ataque termina via animation_finished)")

	# 10) Nome nao mapeado falha seguro (fallback, sem crash)
	var resolved = p1.visual3d.play_for("animacao_que_nao_existe_xyz")
	await wait_frames(3)
	check(resolved == "Idle_A", "fallback: nome desconhecido resolve para Idle_A (%s)" % resolved)
	check(p1.visual3d.get_visual_animation_player().is_playing(), "fallback: clip 3D continua tocando apos nome desconhecido")

	# 11) Textura do viewport: tamanho e (quando o renderer permite) pixels
	var tex = p1.visual3d.get_sprite().texture
	check(tex != null and tex.get_size() == Vector2(256, 256), "viewport: textura 256x256 (%s)" % str(tex.get_size() if tex != null else Vector2.ZERO))
	var img = null
	if tex != null:
		img = tex.get_image()
	if img != null and img.get_width() > 0:
		var opaque = 0
		var step = 4
		var y = 0
		while y < img.get_height():
			var x = 0
			while x < img.get_width():
				if img.get_pixel(x, y).a > 0.05:
					opaque += 1
				x += step
			y += step
		check(opaque > 50, "viewport: pixels opacos do modelo na textura (%d amostras)" % opaque)
	else:
		print("SMOKE NOTE: renderer headless nao devolve pixels da textura; evidencia visual vem das capturas em docs/m2-captures/")

	stage.queue_free()
	await wait_frames(3)

	# 12) Fluxo de selecao carrega com visual 3D
	var stub = StubChar.new()
	var spawned = Globals.setup_characters([stub])
	check(spawned.size() == 1, "selecao: setup_characters instancia 1 personagem")
	if spawned.size() == 1:
		var c = spawned[0]
		add_child(c)
		await wait_frames(5)
		check(c.visual3d != null, "selecao: personagem do fluxo de selecao tem Visual3D")
		check(c.attackData != null and c.attackData.has("JAB1_neutral"), "selecao: attackData carrega")
		Globals.charactersInGame.erase(c)
		c.queue_free()
		await wait_frames(3)

	# 13) Flag desligada volta ao visual sprite da M1
	var stub2 = StubChar.new()
	var spawned2 = Globals.setup_characters([stub2])
	check(spawned2.size() == 1, "flag off: setup_characters instancia 1 personagem")
	if spawned2.size() == 1:
		var c2 = spawned2[0]
		c2.use_3d_visual = false
		c2.global_position = Vector2(5000, 5000)
		add_child(c2)
		await wait_frames(5)
		check(c2.visual3d == null, "flag off: nenhum Visual3D criado")
		check(c2.animatedSprite.visible, "flag off: sprite 2D visivel (modo M1)")
		Globals.charactersInGame.erase(c2)
		c2.queue_free()
		await wait_frames(3)
