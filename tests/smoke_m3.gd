extends Node2D

# Smoke test M3 — auditoria de jogabilidade do Eden Fight.
# Cada check corresponde a uma correcao/adiacao da auditoria e
# falharia antes dela. Roda headless:
#   godot --headless --path . res://tests/SmokeM3.tscn

var failures = 0
var stage = null
var knight = null  # P1
var rogue = null   # P2
var center = Vector2(612, 520)

func check(cond: bool, msg: String):
	if cond:
		print("SMOKE PASS: ", msg)
	else:
		failures += 1
		print("SMOKE FAIL: ", msg)

func wait_frames(n: int):
	for i in n:
		await get_tree().physics_frame

func state_name(c) -> String:
	if c == null or c.currentState == null:
		return "<null>"
	return Globals.CharacterState.keys()[c.currentState]

func press(c, what: String):
	Input.action_press(c.get(what))

func release(c, what: String):
	Input.action_release(c.get(what))

func release_all():
	for a in ["Right1","Left1","Up1","Down1","Jump1","Attack1","Shield1","Grab1","Special1","Right2","Left2","Up2","Down2","Jump2","Attack2","Shield2","Grab2","Special2"]:
		Input.action_release(a)

func wait_state(c, st, max_frames: int) -> bool:
	var guard = 0
	while c.currentState != st and guard < max_frames:
		await wait_frames(1)
		guard += 1
	return c.currentState == st

func reset_pair(knight_pos = null, rogue_pos = null):
	release_all()
	# quebra grabs em andamento (senao o teleport nao move o agarrado)
	for c in [knight, rogue]:
		if c.grabbedCharacter != null:
			c.grabbedCharacter.on_grab_release()
			c.grabbedCharacter = null
	knight.stocks = 99
	rogue.stocks = 99
	knight.damagePercent = 0.0
	rogue.damagePercent = 0.0
	knight.essence = 0.0
	rogue.essence = 0.0
	# limpa invencibilidade residual (ex.: ledge) entre testes
	for c in [knight, rogue]:
		c.bufferInvincibilityFrames = 0
		c.enable_disable_hurtboxes(true)
		if c.state != null and c.state.invincibilityTimer != null:
			c.state.invincibilityTimer.stop()
	knight.staleQueue.clear()
	rogue.staleQueue.clear()
	knight.characterShield.shieldHealth = 50.0
	rogue.characterShield.shieldHealth = 50.0
	knight.global_position = knight_pos if knight_pos != null else center + Vector2(-120, 0)
	rogue.global_position = rogue_pos if rogue_pos != null else center + Vector2(120, 0)
	knight.velocity = Vector2.ZERO
	rogue.velocity = Vector2.ZERO
	knight.face_toward_x(center.x, true)
	rogue.face_toward_x(center.x, true)
	await wait_state(knight, Globals.CharacterState.GROUND, 400)
	await wait_state(rogue, Globals.CharacterState.GROUND, 400)
	await wait_frames(5)

func do_jab(attacker, victim) -> float:
	# Um jab1 isolado; retorna o dano causado
	var dmg0 = victim.damagePercent
	press(attacker, "attack")
	await wait_frames(2)
	release(attacker, "attack")
	for i in 90:
		await wait_frames(1)
		if victim.damagePercent > dmg0:
			break
	await wait_state(attacker, Globals.CharacterState.GROUND, 120)
	await wait_state(victim, Globals.CharacterState.GROUND, 200)
	await wait_frames(3)
	return victim.damagePercent - dmg0

func measure_hitstun(attacker, victim) -> int:
	press(attacker, "attack")
	await wait_frames(2)
	release(attacker, "attack")
	var frames = 0
	var started = false
	for i in 240:
		await wait_frames(1)
		if victim.currentState == Globals.CharacterState.HITSTUNAIR or victim.currentState == Globals.CharacterState.HITSTUNGROUND:
			started = true
			frames += 1
		elif started:
			break
	return frames

func _ready():
	await run_tests()
	print("SMOKE DONE failures=", failures)
	get_tree().quit(1 if failures > 0 else 0)

func run_tests():
	stage = load("res://Stages/Stage1.tscn").instantiate()
	add_child(stage)
	await wait_frames(10)
	var chars = stage.get("characterList")
	knight = chars[0]
	rogue = chars[1]

	# --- 1) Controles, stocks e facing no spawn ---
	check(knight.attack == "Attack1" and rogue.attack == "Attack2", "controles nao trocados (Knight=P1, Rogue=P2)")
	check(knight.stocks == 3 and rogue.stocks == 3, "stocks padrao = 3 (Knight=%d Rogue=%d)" % [knight.stocks, rogue.stocks])
	check(knight.global_position.x < rogue.global_position.x, "Knight nasce a esquerda, Rogue a direita")
	check(knight.currentMoveDirection == Globals.MoveDirection.RIGHT, "Knight nasce virado para a direita (de frente para a rival)")
	check(rogue.currentMoveDirection == Globals.MoveDirection.LEFT, "Rogue nasce virada para a esquerda (de frente para o rival)")
	check(absf(knight.visual3d.model_yaw_degrees() - 90.0) < 6.0, "modelo 3D do Knight olha para +X (yaw=%.1f)" % knight.visual3d.model_yaw_degrees())
	check(absf(rogue.visual3d.model_yaw_degrees() + 90.0) < 6.0, "modelo 3D da Rogue olha para -X (yaw=%.1f)" % rogue.visual3d.model_yaw_degrees())

	# --- 2) Teclado completo do P1 ---
	for action in ["Shield1", "Grab1", "Special1", "Start1", "Attack1", "Jump1"]:
		var has_key = false
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				has_key = true
		check(has_key, "P1 tem tecla para %s" % action)

	# espera game start
	await wait_state(knight, Globals.CharacterState.GROUND, 400)
	await wait_state(rogue, Globals.CharacterState.GROUND, 200)
	var gui = stage.get("gameplayGUI")
	if gui != null and gui.get("gameGUITimer") != null:
		gui.gameGUITimer.stop()
	await reset_pair()

	# --- 3) Identidades distintas via dados ---
	check(knight.weight == 2.6 and rogue.weight == 1.5, "pesos distintos (Knight 2.6, Rogue 1.5)")
	check(knight.runMaxSpeed == 520 and rogue.runMaxSpeed == 720, "velocidades distintas (Knight 520, Rogue 720)")
	check(absf(knight.attackData["JAB1_neutral"]["damage_1"] - 3.5) < 0.01, "frame data Knight: jab1=3.5")
	check(absf(rogue.attackData["JAB1_neutral"]["damage_1"] - 2.0) < 0.01, "frame data Rogue: jab1=2.0")
	check(knight.visualModelPath.ends_with("Knight.glb") and rogue.visualModelPath.ends_with("Rogue.glb"), "modelos 3D distintos por personagem")
	check(rogue.visual3d.resolve_clip("jab3") == "Melee_1H_Attack_Stab", "override de clip da Rogue (jab3=Stab)")
	check(knight.attackData.has("JAB3_neutral"), "JAB3 existe no JSON (combo completo)")

	# --- 4) Pulos: chao + 1 aereo ---
	await reset_pair()
	press(knight, "jump")
	await wait_frames(10)
	release(knight, "jump")
	await wait_state(knight, Globals.CharacterState.AIR, 60)
	var air_jumps = 0
	for attempt in 2:
		var guard = 0
		while knight.velocity.y < -120.0 and guard < 120:
			await wait_frames(1)
			guard += 1
		press(knight, "jump")
		await wait_frames(3)
		release(knight, "jump")
		await wait_frames(2)
		if knight.velocity.y < -400.0:
			air_jumps += 1
		await wait_frames(10)
	check(air_jumps == 1, "exatamente 1 pulo aereo (medido=%d)" % air_jumps)
	await wait_state(knight, Globals.CharacterState.GROUND, 200)

	# --- 5) Jab acerta UMA vez (anti-retrigger) ---
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	var jab_dmg = await do_jab(knight, rogue)
	check(absf(jab_dmg - 3.5) < 0.01, "jab1 causa exatamente 3.5 (medido=%.2f, antes 30.0)" % jab_dmg)

	# --- 6) Combo jab1->jab2->jab3 ---
	await reset_pair(center + Vector2(-18, 0), center + Vector2(18, 0))
	var combo_total = 0.0
	var dmg0 = rogue.damagePercent
	# mash com ritmo de combo: cada press cai na janela de buffer
	# (10f finais da animacao anterior, contando o hitlag)
	# Mecanicas/fisica: press guiado pelos frames restantes da animacao
	# (os waits fixos quebravam com a compressao de timers do headless).
	press(knight, "attack")
	await wait_frames(2)
	release(knight, "attack")
	for step in 2:
		var guard = 0
		while guard < 120:
			await wait_frames(1)
			guard += 1
			if knight.state != null and knight.state.current_animation_frames_left() <= 9:
				break
		press(knight, "attack")
		await wait_frames(2)
		release(knight, "attack")
	await wait_frames(40)
	combo_total = rogue.damagePercent - dmg0
	check(combo_total > 14.0, "combo de 3 jabs conecta (total=%.1f, esperado ~16)" % combo_total)
	await wait_state(knight, Globals.CharacterState.GROUND, 150)
	await wait_state(rogue, Globals.CharacterState.GROUND, 200)

	# --- 7) Hitstun escala com a % ---
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	var stun0 = await measure_hitstun(knight, rogue)
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	rogue.damagePercent = 100.0
	var stun100 = await measure_hitstun(knight, rogue)
	check(stun0 >= 20 and stun0 <= 34, "hitstun do jab a 0%% ~17f+hitlag (medido=%d)" % stun0)
	check(stun100 > 100, "hitstun do jab a 100%% escala (medido=%d)" % stun100)

	# --- 8) Hitlag escala com o dano ---
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	var jab_freeze = await measure_freeze(knight, rogue, false)
	await reset_pair(center + Vector2(-30, 0), center + Vector2(30, 0))
	var smash_freeze = await measure_freeze(knight, rogue, true)
	check(smash_freeze > jab_freeze + 4, "hitlag do fsmash (%df) > jab (%df)" % [smash_freeze, jab_freeze])

	# --- 9) Staleness ---
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	var first = await do_jab(knight, rogue)
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	knight.staleQueue = [Globals.CharacterAnimations.JAB1, Globals.CharacterAnimations.JAB1]
	var third = await do_jab(knight, rogue)
	check(absf(third - 3.5 * 0.84) < 0.06, "staleness: 3o jab = 3.5*0.84 (medido=%.2f)" % third)

	# --- 10) Momentum aereo preservado ---
	await reset_pair()
	knight.global_position = center + Vector2(0, -300)
	knight.velocity = Vector2(1500, 0)
	knight.change_state(Globals.CharacterState.AIR)
	await wait_frames(12)
	check(knight.velocity.x > 1200.0, "momentum de 1500 preservado apos 12f (vx=%.0f, antes ~417)" % knight.velocity.x)
	await wait_state(knight, Globals.CharacterState.GROUND, 300)

	# --- 11) Pulo correndo preserva momentum ---
	await reset_pair(center + Vector2(-300, 0), center + Vector2(300, 0))
	press(knight, "right")
	await wait_frames(30)
	var run_vx = knight.velocity.x
	press(knight, "jump")
	await wait_frames(5)
	release(knight, "jump")
	check(run_vx > 450.0, "run do Knight = 520 (medido=%.0f)" % run_vx)
	check(knight.velocity.x > 400.0, "pulo correndo mantem o momentum (run=%.0f, no pulo=%.0f)" % [run_vx, knight.velocity.x])
	release(knight, "right")
	await wait_state(knight, Globals.CharacterState.GROUND, 200)

	# --- 12) DI perpendicular muda a trajetoria ---
	var ang_none = await measure_di_angle(Vector2.ZERO)
	var ang_up = await measure_di_angle(Vector2(0, -1))
	var ang_down = await measure_di_angle(Vector2(0, 1))
	check(ang_up > ang_none + 4.0 and ang_down < ang_none - 4.0, "DI gira o lancamento (up=%.1f none=%.1f down=%.1f graus)" % [ang_up, ang_none, ang_down])

	# --- 13) Crouch reduz knockback ---
	var kb_stand = await measure_launch_speed(false)
	var kb_crouch = await measure_launch_speed(true)
	check(kb_crouch > 0.0 and kb_crouch < kb_stand * 0.9, "crouch reduz KB (em pe=%.0f, agachado=%.0f)" % [kb_stand, kb_crouch])

	# --- 14) Escudo: pushback escala, sem dano ---
	await reset_pair(center + Vector2(-20, 0), center + Vector2(20, 0))
	press(rogue, "shield")
	var shield_up = await wait_state(rogue, Globals.CharacterState.SHIELD, 60)
	print("DEBUG shield_up=", shield_up, " rogueState=", rogue.currentState)
	var sh0 = rogue.characterShield.shieldHealth
	var rdmg0 = rogue.damagePercent
	press(knight, "right")
	press(knight, "attack")
	await wait_frames(3)
	release(knight, "attack")
	release(knight, "right")
	var push_vx = 0.0
	for i in 90:
		await wait_frames(1)
		push_vx = maxf(push_vx, absf(rogue.velocity.x))
		if i % 15 == 0:
			print("DEBUG shield f=", i, " rogueState=", rogue.currentState, " dmg=", rogue.damagePercent, " sh=", rogue.characterShield.shieldHealth)
	check(rogue.damagePercent == rdmg0, "escudo bloqueia o dano")
	check(rogue.characterShield.shieldHealth < sh0 - 5.0, "escudo perde vida ao bloquear (%.1f -> %.1f)" % [sh0, rogue.characterShield.shieldHealth])
	check(push_vx >= 550.0, "pushback do fsmash no escudo escala (vx=%.0f, antes fixo 400)" % push_vx)
	release(rogue, "shield")
	await wait_frames(20)

	# --- 15) Grab: mash encurta; throw lanca ---
	var grab_no_mash = await measure_grab_duration(false)
	var grab_mash = await measure_grab_duration(true)
	check(grab_mash < grab_no_mash - 8, "mash encurta o grab (sem=%df, com=%df)" % [grab_no_mash, grab_mash])
	await reset_pair(center + Vector2(-16, 0), center + Vector2(16, 0))
	var tdmg0 = rogue.damagePercent
	press(knight, "grab")
	await wait_frames(3)
	release(knight, "grab")
	await wait_state(rogue, Globals.CharacterState.INGRAB, 90)
	press(knight, "right")
	await wait_frames(3)
	release(knight, "right")
	var thrown = false
	for i in 120:
		await wait_frames(1)
		if rogue.currentState == Globals.CharacterState.HITSTUNAIR:
			thrown = true
			break
	check(thrown and rogue.damagePercent > tdmg0 + 8.0, "fthrow lanca e causa dano (+%.1f)" % (rogue.damagePercent - tdmg0))
	await wait_state(rogue, Globals.CharacterState.GROUND, 300)

	# --- 16) Borda: grab + subida ---
	await reset_pair()
	rogue.global_position = Vector2(1250, 560)
	rogue.velocity = Vector2(-200, 0)
	rogue.change_state(Globals.CharacterState.AIR)
	var got_edge = await wait_state(rogue, Globals.CharacterState.EDGE, 120)
	check(got_edge, "Rogue agarra a borda (estado=%s)" % state_name(rogue))
	if got_edge:
		press(rogue, "up")
		await wait_frames(3)
		release(rogue, "up")
		var back = await wait_state(rogue, Globals.CharacterState.GROUND, 200)
		check(back and rogue.global_position.x < 1193.0, "subida de borda devolve ao palco (x=%.0f)" % rogue.global_position.x)

	# --- 17) Projeteis ---
	await reset_pair(center + Vector2(-200, 0), center + Vector2(200, 0))
	var pdmg0 = rogue.damagePercent
	print("DEBUG nspecial Kstate=", knight.currentState, " onSolid=", knight.onSolidGround, " disableInput=", knight.disableInput)
	press(knight, "special")
	await wait_frames(3)
	release(knight, "special")
	var fireball_seen = false
	var fireball_hit = false
	for i in 150:
		await wait_frames(1)
		for node in stage.get_children():
			if node.is_in_group("Projectile"):
				fireball_seen = true
		if i % 15 == 0:
			print("DEBUG nspecial f=", i, " Kstate=", knight.currentState, " Katk=", knight.currentAttack, " anim=", knight.animationPlayer.current_animation, " spawned=", knight.projectileSpawnedThisSpecial, " disableInput=", knight.disableInput)
		if rogue.damagePercent > pdmg0:
			fireball_hit = true
			break
	check(fireball_seen, "nspecial do Knight spawna projetil (FireBall)")
	check(fireball_hit, "FireBall acerta a Rogue (+%.1f)" % (rogue.damagePercent - pdmg0))
	await reset_pair(center + Vector2(-200, 0), center + Vector2(200, 0))
	var kdmg0 = knight.damagePercent
	press(rogue, "special")
	await wait_frames(3)
	release(rogue, "special")
	var arrow_hit = false
	for i in 150:
		await wait_frames(1)
		if knight.damagePercent > kdmg0:
			arrow_hit = true
			break
	check(arrow_hit, "nspecial da Rogue acerta o Knight (Arrow, +%.1f)" % (knight.damagePercent - kdmg0))

	# --- 18) Essencia ---
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	await do_jab(knight, rogue)
	check(absf(knight.essence - 3.5) < 0.05, "Essencia: jab enche 3.5 (medido=%.2f; taxa afinada 0.8->1.0 na etapa mecanicas)" % knight.essence)
	await reset_pair(center + Vector2(-200, 0), center + Vector2(200, 0))
	knight.essence = 100.0
	var edmg0 = rogue.damagePercent
	press(knight, "special")
	await wait_frames(3)
	release(knight, "special")
	var empowered_seen = false
	var empowered_dmg = 0.0
	for i in 180:
		await wait_frames(1)
		if knight.essenceEmpowered:
			empowered_seen = true
		if rogue.damagePercent > edmg0:
			empowered_dmg = rogue.damagePercent - edmg0
			break
	var fb_file = FileAccess.open("res://Projectiles/FireBall/FireBallAttacks.json", FileAccess.READ)
	var fb_base = float(JSON.parse_string(fb_file.get_as_text())["SHOOT_neutral"]["damage_1"])
	fb_file.close()
	check(empowered_seen and knight.essence == 0.0, "Essencia cheia potencializa o especial e esvazia")
	check(empowered_dmg > fb_base * 1.3, "projetil potencializado causa x1.5 (medido=%.1f, base=%.1f)" % [empowered_dmg, fb_base])
	Globals.eden_essence_enabled = false
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	await do_jab(knight, rogue)
	check(knight.essence == 0.0, "flag desligada: Essencia nao enche")
	Globals.eden_essence_enabled = true

	# --- 19) KO% do fsmash (simulacao fisica direta) ---
	var ko_pct = await measure_ko_percent()
	check(ko_pct >= 65 and ko_pct <= 110, "fsmash do Knight mata a Rogue no centro a %d%% (faixa do genero)" % ko_pct)

	# --- 20) Camera enquadra extremos + remove_target ---
	await reset_pair(Vector2(120, 520), Vector2(1100, 520))
	await wait_frames(90)
	var cam = get_viewport().get_camera_2d()
	var k_screen = (knight.global_position - cam.global_position) * cam.zoom + Vector2(640, 360)
	var r_screen = (rogue.global_position - cam.global_position) * cam.zoom + Vector2(640, 360)
	check(k_screen.x > -20 and k_screen.x < 1300 and r_screen.x > -20 and r_screen.x < 1300, "camera mantem os dois na tela nos extremos (K=%.0f R=%.0f zoom=%.2f)" % [k_screen.x, r_screen.x, cam.zoom.x])
	var targets_before = cam.targets.size()
	cam.remove_target(rogue)
	check(cam.targets.size() == targets_before - 1, "remove_target funciona (erase)")
	cam.add_target(rogue)

	# --- 21) Respawn: facing para o centro + resets ---
	await reset_pair()
	var stocks_before = rogue.stocks
	rogue.global_position = Vector2(center.x, 1450)
	var respawned = await wait_state(rogue, Globals.CharacterState.RESPAWN, 120)
	check(respawned, "KO leva ao RESPAWN")
	if respawned:
		await wait_frames(5)
		check(rogue.currentMoveDirection == Globals.MoveDirection.LEFT, "respawn nasce virado para o centro (LEFT vindo da direita)")
		check(absf(rogue.visual3d.model_yaw_degrees() + 90.0) < 6.0, "modelo 3D acompanha no respawn (yaw=%.1f)" % rogue.visual3d.model_yaw_degrees())
		check(rogue.stocks == stocks_before - 1 and rogue.damagePercent == 0.0, "respawn consome stock e zera a %")
	press(rogue, "down")
	await wait_frames(3)
	release(rogue, "down")
	await wait_state(rogue, Globals.CharacterState.GROUND, 400)

	# --- 22) Visual3D: escala, foot sliding, punho ---
	var aabb_h = model_aabb_height(knight)
	var height_px = aabb_h * 52.2
	check(height_px > 110.0 and height_px < 145.0, "altura do modelo na tela ~128px (medido=%.0f)" % height_px)
	await reset_pair(center + Vector2(-300, 0), center + Vector2(300, 0))
	press(knight, "right")
	await wait_frames(25)
	var ap3d = knight.visual3d.get_visual_animation_player()
	var stance_speed = ap3d.speed_scale * 2.99 * 52.2
	var slide_err = absf(stance_speed - absf(knight.velocity.x)) / maxf(absf(knight.velocity.x), 1.0)
	check(knight.visual3d.current_clip_name() == "Running_A" and slide_err < 0.12, "foot sliding do Knight <12%% (erro=%.1f%%, clip=%s)" % [slide_err * 100.0, knight.visual3d.current_clip_name()])
	release(knight, "right")
	var fist_frame = await measure_fist_frame(knight)
	check(fist_frame >= 5.0 and fist_frame <= 17.0, "pico do punho dentro da janela ativa do jab1 (frame=%.1f de 5.5-16.4)" % fist_frame)

	# --- 23) Pausa ---
	var overlay = null
	for child in stage.get_children():
		if child.get_script() != null and str(child.get_script().resource_path).ends_with("PauseOverlay.gd"):
			overlay = child
	check(overlay != null, "overlay de pausa presente")
	if overlay != null:
		var ev = InputEventAction.new()
		ev.action = "Start1"
		ev.pressed = true
		overlay._unhandled_input(ev)
		check(get_tree().paused, "Start pausa o jogo")
		overlay._unhandled_input(ev)
		check(!get_tree().paused, "Start retoma o jogo")

	# --- 24) Timer encerra a partida (antes do fluxo: o fluxo troca de cena) ---
	await test_timer()

	# --- 25) Fluxo completo: 3 KOs -> game set (ultimo: troca de cena) ---
	await test_full_flow()

func measure_freeze(attacker, victim, smash: bool) -> int:
	var dmg0 = victim.damagePercent
	if smash:
		press(attacker, "right")
		press(attacker, "attack")
		await wait_frames(3)
		release(attacker, "attack")
		release(attacker, "right")
	else:
		press(attacker, "attack")
		await wait_frames(2)
		release(attacker, "attack")
	var freeze = 0
	var last_pos = -1.0
	var hit = false
	for i in 160:
		await wait_frames(1)
		if victim.damagePercent > dmg0 and !hit:
			hit = true
			last_pos = attacker.animationPlayer.current_animation_position
			continue
		if hit:
			var pos = attacker.animationPlayer.current_animation_position
			if absf(pos - last_pos) < 0.0001:
				freeze += 1
			else:
				break
			last_pos = pos
	await wait_state(attacker, Globals.CharacterState.GROUND, 150)
	await wait_state(victim, Globals.CharacterState.GROUND, 250)
	return freeze

func measure_di_angle(di: Vector2) -> float:
	await reset_pair(center + Vector2(-20, 0), center + Vector2(20, 0))
	rogue.damagePercent = 60.0
	var dmg0 = rogue.damagePercent
	press(knight, "right")
	press(knight, "attack")
	await wait_frames(3)
	release(knight, "attack")
	release(knight, "right")
	var angle = 0.0
	var di_applied = false
	for i in 160:
		await wait_frames(1)
		if rogue.damagePercent > dmg0 and !di_applied:
			# DI entra durante o hitlag (janela de 19f do fsmash);
			# apertar antes faria a Rogue pular/agachar e errar o golpe
			di_applied = true
			if di.y < 0:
				press(rogue, "up")
			elif di.y > 0:
				press(rogue, "down")
		if rogue.currentState == Globals.CharacterState.HITSTUNAIR and rogue.velocity.length() > 100.0:
			angle = rad_to_deg(atan2(-rogue.velocity.y, rogue.velocity.x))
			break
	release_all()
	await wait_state(rogue, Globals.CharacterState.GROUND, 300)
	await wait_state(knight, Globals.CharacterState.GROUND, 150)
	return angle

func measure_launch_speed(crouch: bool) -> float:
	for attempt in 2:
		await reset_pair(center + Vector2(-30, 0), center + Vector2(30, 0))
		rogue.damagePercent = 50.0
		if crouch:
			press(rogue, "down")
			await wait_state(rogue, Globals.CharacterState.CROUCH, 60)
		press(knight, "right")
		press(knight, "attack")
		await wait_frames(3)
		release(knight, "attack")
		release(knight, "right")
		var speed = 0.0
		for i in 120:
			await wait_frames(1)
			if rogue.attackedCalculatedVelocity > 10.0 and rogue.currentState == Globals.CharacterState.HITSTUNAIR:
				speed = rogue.attackedCalculatedVelocity
				break
		release_all()
		await wait_state(rogue, Globals.CharacterState.GROUND, 300)
		await wait_state(knight, Globals.CharacterState.GROUND, 150)
		if speed > 0.0:
			return speed
	return 0.0

func measure_grab_duration(mash: bool) -> int:
	await reset_pair(center + Vector2(-16, 0), center + Vector2(16, 0))
	rogue.damagePercent = 50.0
	press(knight, "grab")
	await wait_frames(3)
	release(knight, "grab")
	var grabbed = await wait_state(rogue, Globals.CharacterState.INGRAB, 90)
	if !grabbed:
		return 999
	var frames = 0
	for i in 400:
		await wait_frames(1)
		frames += 1
		if mash and i % 3 == 0:
			press(rogue, "attack")
			await wait_frames(1)
			release(rogue, "attack")
			frames += 1
		if rogue.currentState != Globals.CharacterState.INGRAB:
			break
	release_all()
	await wait_state(knight, Globals.CharacterState.GROUND, 150)
	await wait_state(rogue, Globals.CharacterState.GROUND, 200)
	return frames

func measure_ko_percent() -> int:
	# KO% do genero = cruzar a blast zone lateral/superior. Cair
	# depois da borda sem recovery nao conta (no jogo real o
	# personagem volta com double jump + up special).
	var data = knight.attackData["FSMASH_neutral"]
	for pct in [50, 60, 70, 80, 90, 100, 110, 120]:
		await reset_pair(center + Vector2(-60, 0), center + Vector2(0, 0))
		rogue.damagePercent = float(pct)
		rogue.is_attacked_calculations(data["damage_1"], data["hitStun_1"], deg_to_rad(data["launchAngle_1"]), false, data["launchVelocity_1"], data["launchVelocityWeight_1"], data["knockBackGrowth_1"] / 100.0, knight.global_position)
		rogue.is_attacked_handler(10, knight)
		var ko = false
		var max_x = rogue.global_position.x
		var min_y = rogue.global_position.y
		for i in 300:
			await wait_frames(1)
			max_x = maxf(max_x, rogue.global_position.x)
			min_y = minf(min_y, rogue.global_position.y)
			if max_x > 2100.0 or min_y < -400.0:
				ko = true
				break
			if rogue.currentState == Globals.CharacterState.GROUND and i > 30:
				break
			if rogue.global_position.y > 900.0 and i > 30:
				break
		if ko:
			return pct
	return 999

func model_aabb_height(c) -> float:
	var root = c.visual3d.get_model_root()
	var total = AABB()
	var first = true
	var stack = [root]
	while !stack.is_empty():
		var n = stack.pop_back()
		if n is MeshInstance3D:
			var a = n.global_transform * n.get_aabb()
			if first:
				total = a
				first = false
			else:
				total = total.merge(a)
		for ch in n.get_children():
			stack.append(ch)
	return total.size.y

func measure_fist_frame(c) -> float:
	# Amostra o osso hand.r no Punch_A e converte o pico de extensao
	# para frames de gameplay do jab1 (com offset de fase e speed map)
	var ap3d = c.visual3d.get_visual_animation_player()
	var skel = c.visual3d.get_model_root().find_child("Skeleton3D", true, false)
	var idx = skel.find_bone("hand.r")
	var anim = ap3d.get_animation("kaykit/Melee_Unarmed_Attack_Punch_A")
	var length = anim.length
	ap3d.play("kaykit/Melee_Unarmed_Attack_Punch_A")
	var best_t = 0.0
	var best_z = -999.0
	for i in 61:
		var t = length * float(i) / 60.0
		ap3d.seek(t, true)
		var z = skel.get_bone_global_pose(idx).origin.z
		if z > best_z:
			best_z = z
			best_t = t
	var gp_len = c.animationPlayer.get_animation("jab1").length
	var speed = length / gp_len * c.animSpeedMap.get("jab1", 1.0)
	return (best_t - 0.06) / speed * 60.0

func test_full_flow():
	# Mesma partida: 3 KOs na Rogue -> DEFEAT -> game set chamado.
	# Nao observamos a ResultScreen: o SceneSwitcher troca a cena e
	# libera este no de teste; provamos o game set pelo estado global
	# (ranking preenchido + slow-motion) dentro da janela de 30f.
	knight.stocks = 3
	rogue.stocks = 3
	await reset_pair()
	knight.stocks = 3
	rogue.stocks = 3
	for ko in 3:
		rogue.global_position = Vector2(center.x, 1450)
		await wait_frames(10)
		if ko < 2:
			await wait_state(rogue, Globals.CharacterState.RESPAWN, 120)
			# espera a descida da plataforma terminar (input liberado)
			var guard = 0
			while rogue.disableInput and guard < 300:
				await wait_frames(1)
				guard += 1
			press(rogue, "down")
			await wait_frames(3)
			release(rogue, "down")
			await wait_state(rogue, Globals.CharacterState.GROUND, 400)
	var defeated = await wait_state(rogue, Globals.CharacterState.DEFEAT, 120)
	check(defeated, "fluxo: 3o KO derrota a Rogue")
	var gameset = false
	for i in 25:
		await wait_frames(1)
		if Globals.characterRanking.size() >= 2 and Engine.time_scale < 1.0:
			gameset = true
			break
	check(gameset, "fluxo: game set chamado (ranking=%d, time_scale=%.2f)" % [Globals.characterRanking.size(), Engine.time_scale])

func test_timer():
	# Mesma partida: relogio zera com stocks iguais -> menor % vence
	await reset_pair()
	knight.stocks = 3
	rogue.stocks = 3
	rogue.damagePercent = 80.0
	knight.damagePercent = 10.0
	var gui = stage.get("gameplayGUI")
	gui.set_timer(30)  # 0.5s
	var decided = false
	for i in 240:
		await wait_frames(1)
		if rogue.currentState == Globals.CharacterState.DEFEAT:
			decided = true
			break
	check(decided, "timer: tempo esgotado decide pelo menor % (Rogue 80% perde)")
	# on_time_up chama game_set (slow-motion + troca de cena em 30f);
	# cancela a troca e restaura para o fluxo seguir no mesmo estagio
	if gui.gameSetTimer != null:
		gui.gameSetTimer.stop()
	Engine.set_time_scale(1.0)
	Globals.characterRanking.clear()
	Globals.gameSetDone = false
	rogue.change_state(Globals.CharacterState.GROUND)
	knight.change_state(Globals.CharacterState.GROUND)
	await wait_frames(10)
