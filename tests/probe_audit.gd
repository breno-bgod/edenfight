extends Node2D

# Probe de auditoria de jogabilidade (etapa auditoria-jogabilidade).
# Mede sistemas do genero platform fighter com numeros executaveis.
# Roda headless: godot --headless --path . res://tests/ProbeAudit.tscn
# Saida: linhas "PROBE nome: valor". Nao e um teste pass/fail; e medicao.

var stage = null
var a = null # personagem A (spawn 0)
var b = null # personagem B (spawn 1)
var center = Vector2.ZERO

func wait_frames(n: int):
	for i in n:
		await get_tree().physics_frame

func state_name(c) -> String:
	if c == null or c.currentState == null:
		return "<null>"
	return Globals.CharacterState.keys()[c.currentState]

func press(c, action_name: String, strength := 1.0):
	Input.action_press(c.get(action_name), strength)

func release(c, action_name: String):
	Input.action_release(c.get(action_name))

func release_all(c):
	for an in ["up", "down", "left", "right", "jump", "attack", "shield", "grab", "special"]:
		Input.action_release(c.get(an))

func reset_pair():
	release_all(a)
	release_all(b)
	# espera sair de respawn/defeat antes de reposicionar
	var guard_r = 0
	while (a.currentState == Globals.CharacterState.RESPAWN or b.currentState == Globals.CharacterState.RESPAWN) and guard_r < 600:
		await wait_frames(5)
		guard_r += 5
	a.global_position = center + Vector2(-140, -60)
	b.global_position = center + Vector2(140, -60)
	a.velocity = Vector2.ZERO
	b.velocity = Vector2.ZERO
	a.damagePercent = 0.0
	b.damagePercent = 0.0
	a.characterGUI.set_damage_percent(0.0)
	b.characterGUI.set_damage_percent(0.0)
	if a.currentState != Globals.CharacterState.GROUND:
		a.change_state(Globals.CharacterState.GROUND)
	if b.currentState != Globals.CharacterState.GROUND:
		b.change_state(Globals.CharacterState.GROUND)
	await wait_frames(40)

func wait_state(c, st, max_frames := 240) -> int:
	var n = 0
	while c.currentState != st and n < max_frames:
		await wait_frames(1)
		n += 1
	return n

func face(c, dir: int):
	# dir: 1 direita, -1 esquerda
	if dir > 0 and c.currentMoveDirection != Globals.MoveDirection.RIGHT:
		press(c, "right")
		await wait_frames(12)
		release(c, "right")
		await wait_frames(12)
	elif dir < 0 and c.currentMoveDirection != Globals.MoveDirection.LEFT:
		press(c, "left")
		await wait_frames(12)
		release(c, "left")
		await wait_frames(12)

func _ready():
	await run()
	print("PROBE DONE")
	get_tree().quit(0)

func run():
	stage = load("res://Stages/Stage1.tscn").instantiate()
	add_child(stage)
	await wait_frames(10)
	var chars = stage.get("characterList")
	a = chars[0]
	b = chars[1]
	# stocks altos: a partida nao pode acabar no meio das medicoes
	a.stocks = 99
	b.stocks = 99
	a.characterGUI.set_stocks(99)
	b.characterGUI.set_stocks(99)
	var spawns = stage.get_node("SpawnPoints").get_children()
	for s in spawns:
		center += s.global_position
	center /= max(spawns.size(), 1)
	print("PROBE center: ", center)
	print("PROBE controls A: attack=", a.attack, " jump=", a.jump, " shield=", a.shield)
	print("PROBE controls B: attack=", b.attack, " jump=", b.jump, " shield=", b.shield)
	print("PROBE stocks A=", a.stocks, " B=", b.stocks)

	# --- geometria do estagio ---
	var cs = stage.get_node("CenterStage")
	for ch in cs.get_children():
		if ch is CollisionShape2D and ch.shape is RectangleShape2D:
			var e = ch.shape.extents
			print("PROBE centerstage shape extents=", e, " global_pos=", ch.global_position, " top_y=", ch.global_position.y - e.y, " x_range=", ch.global_position.x - e.x, "..", ch.global_position.x + e.x)
	for pname in ["PlatformLeft", "PlatformTop", "PlatformRight"]:
		var p = stage.get_node(pname)
		print("PROBE platform ", pname, " global=", p.global_position)
	var bz = stage.get_node("BlastZones")
	for ch in bz.get_children():
		if ch is CollisionShape2D and ch.shape is RectangleShape2D:
			var e2 = ch.shape.extents
			print("PROBE blastzone ", ch.name, " pos=", ch.global_position, " extents=", e2, " inner_x=", ch.global_position.x + e2.x if ch.global_position.x < center.x else ch.global_position.x - e2.x, " inner_y=", ch.global_position.y + e2.y if ch.global_position.y < center.y else ch.global_position.y - e2.y)

	# --- personagem: colisao e animacoes ---
	var col = a.get_node_or_null("CollisionShape2D")
	if col == null:
		for ch in a.get_children():
			if ch is CollisionShape2D:
				col = ch
	if col != null and col.shape is RectangleShape2D:
		print("PROBE char collision extents=", col.shape.extents, " scale=", a.scale, " height_px=", col.shape.extents.y * 2 * a.scale.y)
	var ap = a.animationPlayer
	for an in ["jab1", "jab2", "jab3", "ftilt", "fsmash", "nair", "fair", "dair", "upair", "bair", "dash_attack", "run", "walk", "jump", "doublejump", "freefall", "landinglagnormal", "shield", "roll", "spotdodge", "airdodge_neutral", "grab", "fthrow", "neutralspecial", "upspecial", "hurt", "tumble"]:
		var anim = ap.get_animation(an)
		if anim != null:
			print("PROBE anim ", an, " len_f=", snappedf(anim.length * 60.0, 0.1))
		else:
			print("PROBE anim ", an, " MISSING")
	# janela ativa da hitbox do jab1 (tracks de disabled nas shapes)
	var jab = ap.get_animation("jab1")
	if jab != null:
		for t in jab.get_track_count():
			var path = str(jab.track_get_path(t))
			if path.contains("HitBox") and path.contains("disabled"):
				var keys = []
				for k in jab.track_get_key_count(t):
					keys.append(str(snappedf(jab.track_get_key_time(t, k) * 60.0, 0.1)) + ":" + str(jab.track_get_key_value(t, k)))
				print("PROBE jab1 hitbox track ", path, " keys=", keys)

	# espera game start
	var waited = 0
	while (a.currentState == null or a.currentState == Globals.CharacterState.GAMESTART) and waited < 500:
		await wait_frames(10)
		waited += 10
	await wait_frames(30)

	# --- InputMap: P1 tem teclado completo? ---
	for act in ["Shield1", "Grab1", "Special1", "Start1", "Attack1", "Jump1"]:
		var has_key = false
		for ev in InputMap.action_get_events(act):
			if ev is InputEventKey:
				has_key = true
		print("PROBE inputmap ", act, " has_keyboard=", has_key)

	# --- movimento: velocidade de corrida ---
	await reset_pair()
	var x0 = a.global_position.x
	press(a, "right")
	await wait_frames(20)
	var run_vx = a.velocity.x
	await wait_frames(20)
	release(a, "right")
	print("PROBE run velocity.x=", run_vx, " dx40f=", a.global_position.x - x0)

	# --- pulo curto vs alto ---
	await reset_pair()
	var y0 = a.global_position.y
	press(a, "jump")
	await wait_frames(2)
	release(a, "jump")
	var min_y = y0
	for i in 80:
		await wait_frames(1)
		min_y = min(min_y, a.global_position.y)
	print("PROBE shorthop height=", y0 - min_y)
	await reset_pair()
	y0 = a.global_position.y
	press(a, "jump")
	await wait_frames(30)
	release(a, "jump")
	min_y = y0
	for i in 80:
		await wait_frames(1)
		min_y = min(min_y, a.global_position.y)
	print("PROBE fullhop height=", y0 - min_y)

	# --- quantos pulos aereos? ---
	await reset_pair()
	press(a, "jump")
	await wait_frames(20)
	release(a, "jump")
	await wait_frames(20)
	var air_jumps = 0
	var last_y = a.global_position.y
	for j in 12:
		press(a, "jump")
		await wait_frames(3)
		release(a, "jump")
		var rose = false
		for i in 12:
			await wait_frames(1)
			if a.velocity.y < -100:
				rose = true
		if rose:
			air_jumps += 1
		else:
			break
	print("PROBE air_jumps_possiveis=", air_jumps, " availabelJumps=", a.availabelJumps)

	# --- fast fall ---
	await reset_pair()
	press(a, "jump")
	await wait_frames(30)
	release(a, "jump")
	# espera apex
	var guard = 0
	while a.velocity.y < 0 and guard < 120:
		await wait_frames(1)
		guard += 1
	var fall_frames_slow = 0
	while a.currentState == Globals.CharacterState.AIR and fall_frames_slow < 300:
		await wait_frames(1)
		fall_frames_slow += 1
	print("PROBE fall_frames_normal=", fall_frames_slow, " maxFallSpeed=", a.maxFallSpeed)
	await reset_pair()
	press(a, "jump")
	await wait_frames(30)
	release(a, "jump")
	guard = 0
	while a.velocity.y < 0 and guard < 120:
		await wait_frames(1)
		guard += 1
	press(a, "down")
	await wait_frames(2)
	release(a, "down")
	var fall_frames_fast = 0
	while a.currentState == Globals.CharacterState.AIR and fall_frames_fast < 300:
		await wait_frames(1)
		fall_frames_fast += 1
	print("PROBE fall_frames_fastfall=", fall_frames_fast, " maxFallSpeed_apos=", a.maxFallSpeed)

	# --- momentum apos launch (clamp aereo?) ---
	await reset_pair()
	a.global_position = center + Vector2(0, -300)
	a.change_state(Globals.CharacterState.AIR)
	await wait_frames(2)
	a.velocity = Vector2(1200, -200)
	await wait_frames(2)
	print("PROBE momentum vx_apos_2f=", a.velocity.x)
	await wait_frames(10)
	print("PROBE momentum vx_apos_12f=", a.velocity.x)

	# --- jab: hitstun a 0% e a 100%, hitlag ---
	for pct in [0.0, 100.0]:
		await reset_pair()
		b.damagePercent = pct
		b.global_position = a.global_position + Vector2(42, 0)
		await wait_frames(5)
		var dmg0 = b.damagePercent
		press(a, "attack")
		await wait_frames(2)
		release(a, "attack")
		var hit_frame = -1
		var stun_frames = 0
		var freeze_frames = 0
		var prev_pos = b.global_position
		for i in 120:
			await wait_frames(1)
			if hit_frame < 0 and b.damagePercent > dmg0:
				hit_frame = i
			if hit_frame >= 0:
				if b.currentState == Globals.CharacterState.HITSTUNAIR or b.currentState == Globals.CharacterState.HITSTUNGROUND:
					stun_frames += 1
					if b.global_position.distance_to(prev_pos) < 0.01:
						freeze_frames += 1
				elif stun_frames > 0:
					break
			prev_pos = b.global_position
		print("PROBE jab pct=", pct, " dmg=", b.damagePercent - dmg0, " hitstun_frames=", stun_frames, " freeze_frames=", freeze_frames, " launch_vx=", b.velocity.x)

	# --- DI: trajetoria com DI perpendicular vs sem DI ---
	for di in [Vector2.ZERO, Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		await reset_pair()
		b.damagePercent = 60.0
		b.global_position = a.global_position + Vector2(42, 0)
		await wait_frames(5)
		# ftilt (launchAngle 361 = sakurai, quase horizontal)
		press(a, "right")
		await wait_frames(2)
		press(a, "attack")
		await wait_frames(2)
		release(a, "attack")
		release(a, "right")
		if di.x < 0:
			press(b, "left")
		elif di.x > 0:
			press(b, "right")
		if di.y < 0:
			press(b, "up")
		elif di.y > 0:
			press(b, "down")
		var ang = null
		for i in 40:
			await wait_frames(1)
			if b.currentState == Globals.CharacterState.HITSTUNAIR and b.velocity.length() > 50:
				ang = snappedf(rad_to_deg(atan2(b.velocity.y, b.velocity.x)), 0.1)
				break
		release_all(b)
		print("PROBE DI input=", di, " launch_angle_deg=", ang)

	# --- KO%: fsmash do centro ---
	for pct in [40.0, 60.0, 80.0, 100.0, 120.0, 150.0]:
		await reset_pair()
		b.damagePercent = pct
		b.global_position = a.global_position + Vector2(60, 0)
		await wait_frames(5)
		var stocks0 = b.stocks
		# fsmash: direcao + ataque (bufferedSmash)
		press(a, "right")
		await wait_frames(2)
		press(a, "attack")
		await wait_frames(3)
		release(a, "attack")
		release(a, "right")
		var ko = false
		for i in 240:
			await wait_frames(1)
			if b.stocks < stocks0 or b.currentState == Globals.CharacterState.RESPAWN or b.currentState == Globals.CharacterState.DEFEAT:
				ko = true
				break
		print("PROBE fsmash_ko pct=", pct, " ko=", ko, " b_pos=", b.global_position, " b_state=", state_name(b))
		if ko:
			break

	# --- escudo: tempo ate quebrar segurando, shieldstun, dano de escudo ---
	await reset_pair()
	press(b, "shield")
	await wait_state(b, Globals.CharacterState.SHIELD, 60)
	var hold_frames = 0
	while b.currentState == Globals.CharacterState.SHIELD and hold_frames < 900:
		await wait_frames(1)
		hold_frames += 1
	print("PROBE shield_hold_frames_ate_quebrar=", hold_frames, " estado=", state_name(b))
	release(b, "shield")
	await reset_pair()
	press(b, "shield")
	await wait_state(b, Globals.CharacterState.SHIELD, 60)
	b.global_position = a.global_position + Vector2(42, 0)
	await wait_frames(3)
	var sh0 = b.characterShield.shieldHealth
	press(a, "attack")
	await wait_frames(2)
	release(a, "attack")
	var shieldstun_frames = 0
	for i in 90:
		await wait_frames(1)
		if b.currentState == Globals.CharacterState.SHIELDSTUN:
			shieldstun_frames += 1
	print("PROBE shield_jab shieldHealth ", sh0, "->", b.characterShield.shieldHealth, " shieldstun_frames=", shieldstun_frames, " b_pct=", b.damagePercent)
	release(b, "shield")

	# --- grab + fthrow ---
	await reset_pair()
	b.global_position = a.global_position + Vector2(42, 0)
	await wait_frames(5)
	press(a, "grab")
	await wait_frames(3)
	release(a, "grab")
	var grabbed = false
	for i in 60:
		await wait_frames(1)
		if b.currentState == Globals.CharacterState.INGRAB:
			grabbed = true
			break
	print("PROBE grab conectou=", grabbed, " a_state=", state_name(a))
	if grabbed:
		press(a, "right")
		await wait_frames(3)
		release(a, "right")
		var thrown = false
		for i in 120:
			await wait_frames(1)
			if b.currentState == Globals.CharacterState.HITSTUNAIR:
				thrown = true
				break
		print("PROBE fthrow lancou=", thrown, " b_pct=", b.damagePercent, " b_v=", b.velocity)

	# --- borda: pegar e subir (normal) ---
	await reset_pair()
	# coloca A fora do palco, a esquerda, caindo em direcao a borda
	a.global_position = Vector2(center.x - 330, center.y - 120)
	a.velocity = Vector2.ZERO
	a.change_state(Globals.CharacterState.AIR)
	press(a, "right")
	var got_edge = false
	for i in 180:
		await wait_frames(1)
		if a.currentState == Globals.CharacterState.EDGE:
			got_edge = true
			break
	release(a, "right")
	print("PROBE ledge_grab=", got_edge, " a_state=", state_name(a), " a_pos=", a.global_position)
	if got_edge:
		var inv = a.state.invincibilityTimer.get_time_left() * 60.0 if a.state.get("invincibilityTimer") != null else -1
		print("PROBE ledge_invincibility_frames_restantes=", snappedf(inv, 0.1))
		press(a, "right")
		await wait_frames(3)
		release(a, "right")
		var up_ok = false
		for i in 180:
			await wait_frames(1)
			if a.currentState == Globals.CharacterState.GROUND:
				up_ok = true
				break
		print("PROBE ledge_getup_normal chegou_ao_palco=", up_ok, " a_pos=", a.global_position)

	# --- projétil: nspecial spawna algo? ---
	await reset_pair()
	var before = stage.get_child_count()
	press(a, "special")
	await wait_frames(3)
	release(a, "special")
	var proj_found = false
	for i in 90:
		await wait_frames(1)
		for ch in stage.get_children():
			if ch.is_in_group("Projectile"):
				proj_found = true
	print("PROBE nspecial spawna_projetil=", proj_found, " children antes=", before, " depois=", stage.get_child_count())

	# --- landing lag: nair e dair ---
	for mv in ["nair", "dair"]:
		await reset_pair()
		a.global_position = center + Vector2(0, -260)
		a.change_state(Globals.CharacterState.AIR)
		await wait_frames(3)
		if mv == "dair":
			press(a, "down")
		press(a, "attack")
		await wait_frames(2)
		release(a, "attack")
		release(a, "down")
		var lag_frames = 0
		var landed = false
		for i in 300:
			await wait_frames(1)
			if a.currentState == Globals.CharacterState.GROUND:
				landed = true
				if a.state.get("inLandingLag"):
					lag_frames += 1
				elif lag_frames > 0:
					break
		print("PROBE landinglag ", mv, " frames=", lag_frames, " pousou=", landed)

	# --- airdodge: i-frames (jab durante airdodge nao causa dano?) ---
	await reset_pair()
	a.global_position = center + Vector2(0, -200)
	a.change_state(Globals.CharacterState.AIR)
	b.global_position = a.global_position + Vector2(-42, 0)
	b.change_state(Globals.CharacterState.AIR)
	await wait_frames(3)
	press(a, "shield")
	await wait_frames(2)
	release(a, "shield")
	var in_ad = await wait_state(a, Globals.CharacterState.AIRDODGE, 30)
	press(b, "attack")
	await wait_frames(2)
	release(b, "attack")
	var dmg_before = a.damagePercent
	await wait_frames(40)
	print("PROBE airdodge entrou=", in_ad < 30, " dano_durante=", a.damagePercent - dmg_before, " a_state=", state_name(a))

	# --- camera: extremos do palco ---
	await reset_pair()
	a.global_position = Vector2(center.x - 320, center.y - 60)
	b.global_position = Vector2(center.x + 320, center.y - 60)
	await wait_frames(90)
	var cam = stage.get_node("MultiTargetCamera")
	var vp = get_viewport_rect().size
	var half = vp * 0.5 / cam.zoom
	var a_in = abs(a.global_position.x - cam.global_position.x) <= half.x and abs(a.global_position.y - cam.global_position.y) <= half.y
	var b_in = abs(b.global_position.x - cam.global_position.x) <= half.x and abs(b.global_position.y - cam.global_position.y) <= half.y
	print("PROBE camera zoom=", cam.zoom, " pos=", cam.global_position, " A_na_tela=", a_in, " B_na_tela=", b_in, " viewport=", vp)
	# drift: alvos parados, camera estabiliza?
	var cam_p0 = cam.global_position
	await wait_frames(120)
	print("PROBE camera drift_120f=", cam.global_position - cam_p0)
	# remove_target
	cam.remove_target(a)
	print("PROBE camera remove_target ok, targets=", cam.targets.size())

	# --- timer: timeout encerra a partida? ---
	var gui = stage.get_node("GameplayGUI")
	print("PROBE gui timer timeout conectado=", gui.gameGUITimer.timeout.get_connections().size())
	print("PROBE gui timer time_left=", gui.gameGUITimer.get_time_left())

	# --- respawn: KO -> stocks, invencibilidade ---
	await reset_pair()
	var st0 = b.stocks
	b.global_position = Vector2(center.x, center.y + 1400)
	var respawned = false
	for i in 300:
		await wait_frames(1)
		if b.currentState == Globals.CharacterState.RESPAWN:
			respawned = true
			break
		if b.currentState == Globals.CharacterState.DEFEAT:
			break
	print("PROBE respawn entrou=", respawned, " stocks ", st0, "->", b.stocks, " estado=", state_name(b))

	# --- Visual3D: escala, clipping, foot sliding, fist timing ---
	await reset_pair()
	var v3 = a.get("visual3d")
	if v3 != null:
		var cam3 = v3.get_side_camera()
		var knight = v3.get_model_root().get_child(0).get_child(0)
		var skel = knight.find_child("Skeleton3D", true, false)
		print("PROBE visual3d camera_size=", cam3.size, " camera_y=", cam3.position.y, " viewport=", v3.get_subviewport().size, " msaa=", v3.get_subviewport().msaa_3d)
		if skel != null:
			print("PROBE visual3d bones=", skel.get_bone_count())
			# altura do modelo: osso head + foot
			var head_i = skel.find_bone("head")
			var foot_i = skel.find_bone("foot.l")
			if head_i >= 0 and foot_i >= 0:
				var head_y = skel.get_bone_global_pose(head_i).origin.y
				var foot_y = skel.get_bone_global_pose(foot_i).origin.y
				print("PROBE visual3d head_y=", snappedf(head_y, 0.01), " foot_y=", snappedf(foot_y, 0.01), " altura_aprox=", snappedf(head_y - foot_y + 0.25, 0.01))
		# foot sliding: velocidade do pe durante stance no run vs velocidade do corpo
		press(a, "right")
		await wait_frames(30)
		var body_vx = a.velocity.x
		var foot_speeds = []
		var prev_foot = null
		var prev_t = 0.0
		for i in 30:
			await wait_frames(1)
			if skel != null:
				var fi = skel.find_bone("foot.l")
				var fp = skel.get_bone_global_pose(fi).origin
				# converte para px de tela: viewport 256 = CAMERA_SIZE m; sprite 128px na tela
				var px_per_m = 128.0 / cam3.size
				if prev_foot != null and fp.y < 0.12:
					foot_speeds.append(abs(fp.x - prev_foot.x) * px_per_m * 60.0)
				prev_foot = fp
		release(a, "right")
		if foot_speeds.size() > 0:
			var avg = 0.0
			for s in foot_speeds:
				avg += s
			avg /= foot_speeds.size()
			print("PROBE footslide body_vx=", body_vx, " foot_stance_speed_px_s=", snappedf(avg, 1.0), " amostras=", foot_speeds.size())
		# fist timing: extensao maxima da mao no clip Punch_A
		var ap3 = v3.get_visual_animation_player()
		var punch = ap3.get_animation("kaykit/Melee_Unarmed_Attack_Punch_A")
		if punch != null and skel != null:
			ap3.play("kaykit/Melee_Unarmed_Attack_Punch_A")
			ap3.speed_scale = 1.0
			var hand_i = skel.find_bone("hand.r")
			var max_ext = -999.0
			var max_t = 0.0
			var steps = 40
			for s in steps:
				var t = punch.length * float(s) / float(steps)
				ap3.seek(t, true)
				var hp = skel.get_bone_global_pose(hand_i).origin
				# extensao para frente = -z local do modelo (frente +Z apos yaw; usa x do osso no espaco do esqueleto)
				if hp.z > max_ext:
					max_ext = hp.z
					max_t = t
			print("PROBE fist punch_len=", snappedf(punch.length, 0.01), " extensao_maxima_em_t=", snappedf(max_t, 0.01), " fracao=", snappedf(max_t / punch.length, 0.01))
	else:
		print("PROBE visual3d ausente")

	# --- custo CPU: frame time com/sem visual3d ---
	var ms_on = await measure_frame_ms(180)
	print("PROBE frametime_visual3d_on avg_ms=", snappedf(ms_on[0], 2.0), " p95_ms=", snappedf(ms_on[1], 2.0))
	if a.get("visual3d") != null:
		a.visual3d.queue_free()
		b.visual3d.queue_free()
		await wait_frames(5)
		var ms_off = await measure_frame_ms(180)
		print("PROBE frametime_visual3d_off avg_ms=", snappedf(ms_off[0], 2.0), " p95_ms=", snappedf(ms_off[1], 2.0))

func measure_frame_ms(frames: int) -> Array:
	OS.low_processor_usage_mode_sleep_usec = 0
	for i in 30:
		await get_tree().process_frame
	var ms = []
	var last = Time.get_ticks_usec()
	for i in frames:
		await get_tree().process_frame
		var now = Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		last = now
	ms.sort()
	var avg = 0.0
	for v in ms:
		avg += v / ms.size()
	return [avg, ms[int(ms.size() * 0.95)]]
