extends Node2D

# SmokeMec — etapa mecanicas/fisica do Eden Fight.
# Checks medidos de cada tuning/sistema: short hop, fast fall, buffer,
# DI, investida do Bruto (+ Despertado atravessando projetil), KO%,
# recovery com upspecial, respawn invencivel, airdodge do tumble,
# subidas de borda, hitbox viewer e CPU de teste.
# Saida: "SMOKEMEC PASS/FAIL ..." e codigo de saida.

var failures = 0
var stage = null
var bruto = null
var rogue = null
var knight = null
var center = Vector2(612, 520)

func check(cond: bool, msg: String):
	if cond:
		print("SMOKEMEC PASS ", msg)
	else:
		failures += 1
		print("SMOKEMEC FAIL ", msg)

func wait_frames(n: int):
	for i in n:
		await get_tree().physics_frame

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

func hurtboxes_disabled(c) -> bool:
	for s in c.hurtBox.get_children():
		if !s.disabled:
			return false
	return true

func reset_pair(a, b, a_pos = null, b_pos = null):
	release_all()
	for c in [a, b]:
		if c.grabbedCharacter != null:
			c.grabbedCharacter.on_grab_release()
			c.grabbedCharacter = null
	a.stocks = 99
	b.stocks = 99
	a.damagePercent = 0.0
	b.damagePercent = 0.0
	a.essence = 0.0
	b.essence = 0.0
	for c in [a, b]:
		c.bufferInvincibilityFrames = 0
		c.enable_disable_hurtboxes(true)
		c.disabledEdgeGrab = false
		if c.edgeRegrabTimer != null:
			c.edgeRegrabTimer.stop()
		if c.state != null and c.state.invincibilityTimer != null:
			c.state.invincibilityTimer.stop()
	a.staleQueue.clear()
	b.staleQueue.clear()
	for c in [a, b]:
		c.jabCount = 0
		c.bufferedSmashAttack = null
		c.smashAttack = null
	a.characterShield.shieldHealth = 50.0
	b.characterShield.shieldHealth = 50.0
	a.global_position = a_pos if a_pos != null else center + Vector2(-120, 0)
	b.global_position = b_pos if b_pos != null else center + Vector2(120, 0)
	a.velocity = Vector2.ZERO
	b.velocity = Vector2.ZERO
	a.face_toward_x(center.x, true)
	b.face_toward_x(center.x, true)
	await wait_state(a, Globals.CharacterState.GROUND, 400)
	await wait_state(b, Globals.CharacterState.GROUND, 400)
	await wait_frames(5)

func _ready():
	await run()
	print("SMOKEMEC DONE failures=", failures)
	get_tree().quit(1 if failures > 0 else 0)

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
	knight = load("res://Characters/Knight/Knight.tscn").instantiate()
	knight.characterName = "Knight"
	setup_character(knight, Globals.controlsP1, 1)

	await test_short_hop(bruto, "Bruto")
	await test_short_hop(rogue, "Rogue")
	await test_fastfall_hold(bruto, "Bruto")
	await test_stop_frames(bruto, "Bruto")
	await test_buffer()
	await test_di()
	await test_bruto_charge()
	await test_bruto_awakened()
	await test_ko_percents()
	await test_recovery()
	await test_respawn_invincible()
	await test_tumble_airdodge()
	await test_meteor()
	await test_ledge_getups()
	await test_airdodge_distance()
	await test_hitbox_viewer()
	await test_cpu()

func measure_hop(c, short: bool) -> float:
	await reset_pair(bruto, rogue)
	var y0 = c.global_position.y
	press(c, "jump")
	if short:
		await wait_frames(1)
		release(c, "jump")
	var apex = y0
	for i in 200:
		await wait_frames(1)
		apex = minf(apex, c.global_position.y)
		if c.currentState == Globals.CharacterState.GROUND and i > 10:
			break
	release(c, "jump")
	return y0 - apex

func test_short_hop(c, tag: String):
	var fh = await measure_hop(c, false)
	var sh = await measure_hop(c, true)
	var ratio = sh / fh if fh > 0 else 0.0
	check(ratio >= 0.5 and ratio <= 0.7, "%s short hop/full hop = %.2f (SH=%.0fpx FH=%.0fpx, genero 0.55-0.65)" % [tag, ratio, sh, fh])

func test_fastfall_hold(c, tag: String):
	await reset_pair(bruto, rogue)
	press(c, "jump")
	await wait_frames(4)
	press(c, "down")
	release(c, "jump")
	var engaged = false
	for i in 120:
		await wait_frames(1)
		if c.maxFallSpeed >= c.maxFallSpeedFastFall - 1.0:
			engaged = true
			break
		if c.currentState == Globals.CharacterState.GROUND:
			break
	check(engaged, "%s fast fall segurando baixo desde a subida engaja no apex" % tag)
	release_all()
	await wait_state(c, Globals.CharacterState.GROUND, 200)

func test_stop_frames(c, tag: String):
	await reset_pair(bruto, rogue, center + Vector2(-350, 0), center + Vector2(350, 0))
	press(c, "right")
	await wait_frames(30)
	release(c, "right")
	var f = 0
	while absf(c.velocity.x) > 1.0 and f < 120:
		await wait_frames(1)
		f += 1
	check(f <= 16, "%s para de correr em %df (genero: skid curto)" % [tag, f])

func test_buffer():
	# Buffer de jab: aperta com 9f restantes -> jab2 encadeia
	await reset_pair(bruto, rogue, center + Vector2(-300, 0), center + Vector2(300, 0))
	press(bruto, "attack")
	await wait_frames(2)
	release(bruto, "attack")
	var guard = 0
	while guard < 120:
		await wait_frames(1)
		guard += 1
		if bruto.state != null and bruto.state.current_animation_frames_left() <= 9:
			break
	press(bruto, "attack")
	await wait_frames(2)
	release(bruto, "attack")
	var chained = false
	for i in 60:
		await wait_frames(1)
		if bruto.currentAttack == Globals.CharacterAnimations.JAB2:
			chained = true
			break
	check(chained, "buffer: jab2 encadeia com press a 9f do fim (janela do genero)")

func test_di():
	var data = bruto.attackData["FSMASH_neutral"]
	var angles = {}
	for mode in ["none", "diag"]:
		await reset_pair(bruto, rogue, center + Vector2(-60, 0), center + Vector2(0, 0))
		rogue.damagePercent = 60.0
		rogue.is_attacked_calculations(data["damage_1"], data["hitStun_1"], deg_to_rad(data["launchAngle_1"]), false, data["launchVelocity_1"], data["launchVelocityWeight_1"], data["knockBackGrowth_1"] / 100.0, bruto.global_position)
		if mode == "diag":
			press(rogue, "up")
			press(rogue, "left")
		rogue.is_attacked_handler(10, bruto)
		var angle = 0.0
		for i in 60:
			await wait_frames(1)
			if rogue.velocity.length() > 100.0:
				angle = rad_to_deg(atan2(-rogue.velocity.y, rogue.velocity.x))
				break
		angles[mode] = angle
		release_all()
		await wait_state(rogue, Globals.CharacterState.GROUND, 300)
	var delta = angles["diag"] - angles["none"]
	check(delta >= 8.5, "DI diagonal desvia %.1f graus (genero: max 9.74)" % delta)

func do_charge(c, dir_action: String) -> Dictionary:
	# Executa a investida e mede distancia, frame ativo e dano
	var x0 = c.global_position.x
	var active_frame = -1
	var start_frame = Engine.get_physics_frames()
	press(c, dir_action)
	press(c, "special")
	await wait_frames(4)
	release(c, "special")
	release(c, dir_action)
	var dmg0 = rogue.damagePercent
	var hit_frame = -1
	for i in 120:
		await wait_frames(1)
		if active_frame < 0 and _any_hitbox(c):
			active_frame = Engine.get_physics_frames() - start_frame
		if hit_frame < 0 and rogue.damagePercent > dmg0:
			hit_frame = Engine.get_physics_frames() - start_frame
		if c.currentState == Globals.CharacterState.GROUND and !c.disableInput and i > 10:
			break
	return {
		"distance": absf(c.global_position.x - x0),
		"active_frame": active_frame,
		"damage": rogue.damagePercent - dmg0,
		"hit_frame": hit_frame,
	}

func _any_hitbox(c) -> bool:
	var hb = c.get_node_or_null("AnimatedSprite2D/HitBoxes")
	if hb == null:
		return false
	for area in hb.get_children():
		for shape in area.get_children():
			if shape is CollisionShape2D and !shape.disabled:
				return true
	return false

func test_bruto_charge():
	# Distancia sem alvo
	await reset_pair(bruto, rogue, center + Vector2(-250, 0), center + Vector2(350, 0))
	var r = await do_charge(bruto, "right")
	check(r.distance >= 150.0 and r.distance <= 320.0, "Bruto investida percorre %.0fpx" % r.distance)
	check(r.active_frame >= 5 and r.active_frame <= 11, "Bruto investida ativa no frame %d (startup ~6f)" % r.active_frame)
	# Dano com alvo no caminho
	await reset_pair(bruto, rogue, center + Vector2(-160, 0), center + Vector2(-40, 0))
	r = await do_charge(bruto, "right")
	check(r.damage >= 9.5 and r.damage <= 12.5, "Bruto investida causa %.1f de dano (esperado 11)" % r.damage)

func test_bruto_awakened():
	# Rogue (P2) dispara a flecha; Bruto Despertado atravessa o projetil
	await reset_pair(bruto, rogue, center + Vector2(-260, 0), center + Vector2(140, 0))
	bruto.essence = 100.0
	press(rogue, "special")
	await wait_frames(3)
	release(rogue, "special")
	# espera a flecha existir e estar a caminho
	var arrow_seen = false
	for i in 60:
		await wait_frames(1)
		if get_tree().get_nodes_in_group("Projectile").size() > 0:
			arrow_seen = true
			break
	check(arrow_seen, "flecha da Rogue em voo antes da investida")
	for i in 90:
		await wait_frames(1)
		var arrows = get_tree().get_nodes_in_group("Projectile")
		if arrows.is_empty() or arrows[0].global_position.x < 640.0:
			break
	var bruto_hp0 = bruto.damagePercent
	var r = await do_charge(bruto, "right")
	var projectiles_left = get_tree().get_nodes_in_group("Projectile").size()
	for i in 120:
		if projectiles_left == 0:
			break
		await wait_frames(1)
		projectiles_left = get_tree().get_nodes_in_group("Projectile").size()
	check(bruto.damagePercent <= bruto_hp0 + 0.01, "Bruto Despertado atravessa o projetil sem dano (dano sofrido=%.1f)" % (bruto.damagePercent - bruto_hp0))
	check(projectiles_left == 0, "projetil destruido ao atravessar (restam %d)" % projectiles_left)
	check(r.distance >= 230.0, "investida Despertada mais longa: %.0fpx" % r.distance)

func measure_ko(attacker, victim, move: String) -> int:
	var data = attacker.attackData[move]
	for pct in [50, 60, 70, 80, 90, 100, 110, 120, 130, 140]:
		await reset_pair(bruto, rogue, center + Vector2(-60, 0), center + Vector2(0, 0))
		victim.damagePercent = float(pct)
		victim.is_attacked_calculations(data["damage_1"], data["hitStun_1"], deg_to_rad(data["launchAngle_1"]), false, data["launchVelocity_1"], data["launchVelocityWeight_1"], data["knockBackGrowth_1"] / 100.0, attacker.global_position)
		victim.is_attacked_handler(10, attacker)
		var ko = false
		var max_x = victim.global_position.x
		var min_y = victim.global_position.y
		for i in 300:
			await wait_frames(1)
			max_x = maxf(max_x, victim.global_position.x)
			min_y = minf(min_y, victim.global_position.y)
			if max_x > 2100.0 or min_y < -400.0:
				ko = true
				break
			if victim.currentState == Globals.CharacterState.GROUND and i > 30:
				break
			if victim.global_position.y > 900.0 and i > 30:
				break
		if ko:
			return pct
	return 999

func test_ko_percents():
	var ko_bruto = await measure_ko(bruto, rogue, "FSMASH_neutral")
	check(ko_bruto >= 75 and ko_bruto <= 105, "fsmash do Bruto mata a Rogue no centro a %d%% (faixa 85-95 ideal)" % ko_bruto)
	var ko_up = await measure_ko(bruto, rogue, "UPSMASH_neutral")
	check(ko_up >= 85 and ko_up <= 125, "upsmash do Bruto mata a Rogue a %d%% (genero ~100-120)" % ko_up)

func test_recovery():
	await reset_pair(bruto, rogue)
	rogue.global_position = Vector2(1350, 900)
	rogue.velocity = Vector2(0, 300)
	rogue.change_state(Globals.CharacterState.AIR)
	await wait_frames(3)
	press(rogue, "left")
	press(rogue, "jump")
	await wait_frames(3)
	release(rogue, "jump")
	await wait_frames(20)
	press(rogue, "up")
	press(rogue, "special")
	await wait_frames(3)
	release(rogue, "special")
	release(rogue, "up")
	var got = await wait_state(rogue, Globals.CharacterState.EDGE, 240)
	check(got, "Rogue recupera de (1350,900) com double jump + upspecial")
	release_all()
	await wait_state(rogue, Globals.CharacterState.GROUND, 400)

func test_respawn_invincible():
	await reset_pair(bruto, rogue)
	rogue.global_position = Vector2(center.x, 1450)
	await wait_state(rogue, Globals.CharacterState.RESPAWN, 120)
	var still_invincible = false
	for i in 400:
		await wait_frames(1)
		if i == 320:
			still_invincible = hurtboxes_disabled(rogue) and rogue.currentState == Globals.CharacterState.RESPAWN
			break
	check(still_invincible, "respawn: invencivel durante toda a plataforma (frame 320)")
	await wait_state(rogue, Globals.CharacterState.GROUND, 500)

func test_tumble_airdodge():
	await reset_pair(bruto, rogue, center + Vector2(-60, 0), center + Vector2(0, 0))
	rogue.global_position = Vector2(450, -300)
	rogue.velocity = Vector2.ZERO
	rogue.change_state(Globals.CharacterState.AIR)
	await wait_frames(2)
	rogue.damagePercent = 20.0
	var data = bruto.attackData["UPSMASH_neutral"]
	rogue.is_attacked_calculations(data["damage_1"], data["hitStun_1"], deg_to_rad(data["launchAngle_1"]), false, data["launchVelocity_1"], data["launchVelocityWeight_1"], data["knockBackGrowth_1"] / 100.0, bruto.global_position)
	rogue.is_attacked_handler(10, bruto)
	var dodged = false
	for i in 300:
		await wait_frames(1)
		if !rogue.disableInput and rogue.currentState == Globals.CharacterState.HITSTUNAIR:
			press(rogue, "shield")
			await wait_frames(3)
			release(rogue, "shield")
			dodged = rogue.currentState == Globals.CharacterState.AIRDODGE
			break
		if rogue.currentState == Globals.CharacterState.GROUND and i > 30:
			break
	check(dodged, "airdodge a partir do tumble (pos-hitstun) funciona")
	await wait_state(rogue, Globals.CharacterState.GROUND, 400)

func test_meteor():
	# Dair do Bruto e meteor (85 graus): fora do palco, mata a 40%
	await reset_pair(bruto, rogue)
	rogue.global_position = Vector2(1250, 520)  # alem da borda real (1190; CenterStage tem scale 1.3)
	rogue.velocity = Vector2.ZERO
	rogue.change_state(Globals.CharacterState.AIR)
	await wait_frames(2)
	rogue.damagePercent = 40.0
	var data = bruto.attackData["DAIR_neutral"]
	rogue.is_attacked_calculations(data["damage_1"], data["hitStun_1"], deg_to_rad(data["launchAngle_1"]), false, data["launchVelocity_1"], data["launchVelocityWeight_1"], data["knockBackGrowth_1"] / 100.0, bruto.global_position)
	rogue.is_attacked_handler(10, bruto)
	var ko = false
	var stocks0 = rogue.stocks
	for i in 200:
		await wait_frames(1)
		if rogue.global_position.y > 1240.0 or rogue.stocks < stocks0 or rogue.currentState == Globals.CharacterState.RESPAWN:
			ko = true
			break
		if rogue.currentState == Globals.CharacterState.GROUND and i > 20:
			break
	check(ko, "dair meteor do Bruto mata fora do palco a 40%")
	await wait_state(rogue, Globals.CharacterState.GROUND, 500)

func test_ledge_getups():
	var results = {}
	for opt in ["normal", "roll", "attack"]:
		await reset_pair(bruto, rogue)
		rogue.global_position = Vector2(1250, 560)
		rogue.velocity = Vector2(-200, 0)
		rogue.change_state(Globals.CharacterState.AIR)
		var got = await wait_state(rogue, Globals.CharacterState.EDGE, 120)
		if !got:
			results[opt] = -1
			continue
		match opt:
			"normal":
				press(rogue, "left")
			"roll":
				press(rogue, "shield")
			"attack":
				press(rogue, "attack")
		await wait_frames(2)
		release_all()
		var f = 0
		var saw_intang = false
		for i in 300:
			await wait_frames(1)
			f += 1
			if hurtboxes_disabled(rogue):
				saw_intang = true
			if rogue.currentState == Globals.CharacterState.GROUND and !rogue.disableInput and f > 5:
				break
		results[opt] = f
		results[opt + "_intang"] = saw_intang
		await wait_state(rogue, Globals.CharacterState.GROUND, 300)
	check(results.normal >= 28 and results.normal <= 44, "subida normal de borda: %df (genero 34f)" % results.normal)
	check(results.roll >= 38 and results.roll <= 58, "subida com roll: %df (genero 45f)" % results.roll)
	check(results.attack >= 40 and results.attack <= 62, "subida com ataque: %df (genero 55f)" % results.attack)
	check(results.attack_intang, "subida com ataque tem intangibilidade")

func test_airdodge_distance():
	await reset_pair(bruto, rogue)
	rogue.global_position = Vector2(450, -300)
	rogue.velocity = Vector2.ZERO
	rogue.change_state(Globals.CharacterState.AIR)
	await wait_frames(2)
	var x0 = rogue.global_position.x
	press(rogue, "right")
	press(rogue, "shield")
	await wait_frames(2)
	release(rogue, "shield")
	release(rogue, "right")
	for i in 120:
		await wait_frames(1)
		if rogue.currentState == Globals.CharacterState.AIR and i > 10:
			break
	var dist = absf(rogue.global_position.x - x0)
	check(dist >= 80.0 and dist <= 340.0, "airdodge direcional percorre %.0fpx (genero ~175px)" % dist)
	await wait_state(rogue, Globals.CharacterState.GROUND, 300)

func test_hitbox_viewer():
	var overlay = null
	for child in stage.get_children():
		if child.has_method("set_hitbox_viewer"):
			overlay = child
			break
	check(overlay != null, "LabOverlay presente no palco")
	if overlay == null:
		return
	overlay.set_hitbox_viewer(true)
	await wait_frames(4)
	check(overlay.drawnShapes > 0, "hitbox viewer ligado desenha %d formas" % overlay.drawnShapes)
	overlay.set_hitbox_viewer(false)
	await wait_frames(3)
	check(overlay.drawnShapes == 0, "hitbox viewer desligado nao desenha")

func test_cpu():
	var overlay = null
	for child in stage.get_children():
		if child.has_method("set_cpu"):
			overlay = child
			break
	if overlay == null:
		check(false, "CPU: overlay nao encontrado")
		return
	await reset_pair(bruto, rogue, center + Vector2(-200, 0), center + Vector2(200, 0))
	overlay.set_cpu(true)
	# Bruto parado: a CPU (Rogue) deve aproximar e acertar golpes
	var cpu_hit = false
	for i in 1200:
		await wait_frames(1)
		if bruto.damagePercent > 0.0:
			cpu_hit = true
			break
	check(cpu_hit, "CPU aproxima e acerta o oponente parado (dano=%.1f)" % bruto.damagePercent)
	# Recovery da CPU: lancada para fora, deve voltar sem morrer
	await reset_pair(bruto, rogue)
	rogue.stocks = 3
	rogue.global_position = Vector2(1250, 700)
	rogue.velocity = Vector2(200, 200)
	rogue.change_state(Globals.CharacterState.AIR)
	var recovered = false
	for i in 400:
		await wait_frames(1)
		if rogue.currentState == Globals.CharacterState.EDGE or rogue.currentState == Globals.CharacterState.GROUND:
			recovered = true
			break
		if rogue.currentState == Globals.CharacterState.RESPAWN:
			break
	check(recovered and rogue.stocks == 3, "CPU se recupera de um lancamento (stocks=%d)" % rogue.stocks)
	overlay.set_cpu(false)
