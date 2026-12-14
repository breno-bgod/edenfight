extends Node2D

# Probe de sensacao (feel) — etapa mecanicas/fisica do Eden Fight.
# Mede os valores atuais de movimento/combate para comparar com a
# referencia do genero e justificar o tuning. Saida: linhas "FEEL ...".
#   godot --headless --path . res://tests/ProbeFeel.tscn

var stage = null
var knight = null
var rogue = null
var center = Vector2(612, 520)
const GROUND = 0  # placeholder, usamos Globals.CharacterState

func out(name: String, value):
	print("FEEL ", name, "=", value)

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

func reset_pair(knight_pos = null, rogue_pos = null):
	release_all()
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

func _ready():
	await run()
	print("FEEL DONE")
	get_tree().quit(0)

func run():
	stage = load("res://Stages/Stage1.tscn").instantiate()
	add_child(stage)
	await wait_frames(10)
	var chars = stage.get("characterList")
	knight = chars[0]
	rogue = chars[1]
	await wait_state(knight, Globals.CharacterState.GROUND, 400)
	var gui = stage.get("gameplayGUI")
	if gui != null and gui.get("gameGUITimer") != null:
		gui.gameGUITimer.stop()
	await measure_locomotion(knight, "knight")
	await measure_locomotion(rogue, "rogue")
	await measure_jumps(knight, "knight")
	await measure_jumps(rogue, "rogue")
	await measure_air(knight, "knight")
	await measure_air(rogue, "rogue")
	await measure_landing()
	await measure_shield()
	await measure_dodges()
	await measure_ledge()
	await measure_knockback()
	await measure_buffer()
	await measure_grab_smash()
	await measure_respawn()
	await measure_recovery()
	await measure_meteor()
	await measure_tumble_control()
	await measure_essence_rate()

# --- locomocao: velocidades, arranque, parada, turnaround ---
func measure_locomotion(c, tag: String):
	await reset_pair(center + Vector2(-350, 0), center + Vector2(350, 0))
	# arranque: frames ate run cheio
	press(c, "right")
	var f = 0
	while absf(c.velocity.x) < c.runMaxSpeed - 1.0 and f < 120:
		await wait_frames(1)
		f += 1
	out(tag + ".run_startup_f", f)
	out(tag + ".run_speed", snappedf(absf(c.velocity.x), 0.1))
	# parada: solta e mede frames/distancia ate vx=0
	await wait_frames(20)
	var x0 = c.global_position.x
	release(c, "right")
	f = 0
	while absf(c.velocity.x) > 1.0 and f < 240:
		await wait_frames(1)
		f += 1
	out(tag + ".stop_frames", f)
	out(tag + ".stop_distance_px", snappedf(absf(c.global_position.x - x0), 0.1))
	# turnaround correndo (skid): corre 40f e inverte
	await reset_pair(center + Vector2(-350, 0), center + Vector2(350, 0))
	press(c, "right")
	await wait_frames(40)
	var vx_before = c.velocity.x
	press(c, "left")
	release(c, "right")
	f = 0
	var cross = -1
	while f < 240:
		await wait_frames(1)
		f += 1
		if cross < 0 and c.velocity.x <= 0.0:
			cross = f
		if c.velocity.x <= -c.runMaxSpeed + 1.0:
			break
	out(tag + ".turnaround_cross0_f", cross)
	out(tag + ".turnaround_full_f", f)
	out(tag + ".turnaround_vx_before", snappedf(vx_before, 0.1))
	release_all()
	# dashdance: inverte 8f apos comecar a correr
	await reset_pair(center + Vector2(-350, 0), center + Vector2(350, 0))
	press(c, "right")
	await wait_frames(8)
	press(c, "left")
	release(c, "right")
	f = 0
	while f < 120:
		await wait_frames(1)
		f += 1
		if c.velocity.x <= -c.runMaxSpeed + 1.0:
			break
	out(tag + ".dashdance_full_f", f)
	release_all()
	await wait_frames(10)

# --- pulos: squat, alturas, tempos ---
func measure_jump(c, tag: String, short: bool):
	await reset_pair()
	var y0 = c.global_position.y
	press(c, "jump")
	if short:
		await wait_frames(1)
		release(c, "jump")
	var squat = 0
	var apex_y = y0
	var apex_f = 0
	var total = 0
	var left_ground = false
	for i in 300:
		await wait_frames(1)
		total += 1
		if !left_ground:
			squat += 1
			if c.velocity.y < 0.0:
				left_ground = true
		if c.global_position.y < apex_y:
			apex_y = c.global_position.y
			apex_f = total
		if left_ground and c.currentState == Globals.CharacterState.GROUND:
			break
	release(c, "jump")
	var kind = "shorthop" if short else "fullhop"
	out(tag + "." + kind + "_squat_f", squat)
	out(tag + "." + kind + "_height_px", snappedf(y0 - apex_y, 0.1))
	out(tag + "." + kind + "_apex_f", apex_f)
	out(tag + "." + kind + "_airtime_f", total)

func measure_jumps(c, tag: String):
	await measure_jump(c, tag, false)
	await measure_jump(c, tag, true)
	# double jump: ganho de altura a partir do apex do full hop
	await reset_pair()
	var y0 = c.global_position.y
	press(c, "jump")
	var apex1 = y0
	for i in 120:
		await wait_frames(1)
		apex1 = minf(apex1, c.global_position.y)
		if c.velocity.y >= 0.0 and i > 5:
			break
	release(c, "jump")
	press(c, "jump")
	await wait_frames(2)
	release(c, "jump")
	var apex2 = apex1
	for i in 200:
		await wait_frames(1)
		apex2 = minf(apex2, c.global_position.y)
		if c.currentState == Globals.CharacterState.GROUND:
			break
	out(tag + ".doublejump_gain_px", snappedf(apex1 - apex2, 0.1))
	out(tag + ".doublejump_total_px", snappedf(y0 - apex2, 0.1))

# --- ar: drift, fast fall ---
func measure_air(c, tag: String):
	# drift: tempo ate velocidade aerea maxima a partir de 0
	await reset_pair()
	c.global_position = center + Vector2(0, -320)
	c.velocity = Vector2.ZERO
	c.change_state(Globals.CharacterState.AIR)
	await wait_frames(2)
	press(c, "right")
	var f = 0
	while absf(c.velocity.x) < c.airMaxSpeed - 1.0 and f < 240:
		await wait_frames(1)
		f += 1
	out(tag + ".airdrift_to_max_f", f)
	# parar o drift
	release(c, "right")
	f = 0
	var x0 = c.global_position.x
	while absf(c.velocity.x) > 5.0 and f < 300:
		await wait_frames(1)
		f += 1
	out(tag + ".airdrift_stop_f", f)
	out(tag + ".airdrift_stop_px", snappedf(absf(c.global_position.x - x0), 0.1))
	await wait_state(c, Globals.CharacterState.GROUND, 300)
	# fast fall: velocidade terminal normal vs FF
	await reset_pair()
	c.global_position = center + Vector2(0, -700)
	c.velocity = Vector2.ZERO
	c.change_state(Globals.CharacterState.AIR)
	var vmax = 0.0
	for i in 90:
		await wait_frames(1)
		vmax = maxf(vmax, c.velocity.y)
	out(tag + ".fall_speed_max", snappedf(vmax, 0.1))
	press(c, "down")
	f = 0
	var ffmax = 0.0
	while f < 120:
		await wait_frames(1)
		f += 1
		ffmax = maxf(ffmax, c.velocity.y)
		if c.velocity.y >= c.maxFallSpeedFastFall - 1.0:
			break
	out(tag + ".fastfall_to_max_f", f)
	out(tag + ".fastfall_speed_max", snappedf(ffmax, 0.1))
	release(c, "down")
	await wait_state(c, Globals.CharacterState.GROUND, 300)
	# fast fall segurando baixo desde a subida (buffer no apex?)
	await reset_pair()
	press(c, "jump")
	await wait_frames(4)
	press(c, "down")  # segura baixo ainda subindo
	release(c, "jump")
	var ff_engaged = false
	for i in 200:
		await wait_frames(1)
		if c.maxFallSpeed >= c.maxFallSpeedFastFall - 1.0:
			ff_engaged = true
			break
		if c.currentState == Globals.CharacterState.GROUND:
			break
	out(tag + ".fastfall_hold_from_rise", ff_engaged)
	release_all()
	await wait_state(c, Globals.CharacterState.GROUND, 200)

# --- landing lag ---
func measure_landing():
	# pouso vazio
	await reset_pair()
	press(knight, "jump")
	await wait_frames(6)
	release(knight, "jump")
	await wait_state(knight, Globals.CharacterState.AIR, 60)
	var landed = false
	var f = 0
	for i in 300:
		await wait_frames(1)
		if !landed and knight.currentState == Globals.CharacterState.GROUND:
			landed = true
		if landed:
			f += 1
			if !knight.disableInput:
				break
	out("landing.empty_f", f)
	# landing lag de aereos: executa o aereo alto, mede pouso->acionavel
	for move in ["nair", "fair", "bair", "upair", "dair"]:
		var lag = await measure_aerial_landing(move)
		out("landing." + move + "_f", lag)

func measure_aerial_landing(move: String) -> int:
	await reset_pair()
	knight.global_position = center + Vector2(0, -260)
	knight.velocity = Vector2.ZERO
	knight.change_state(Globals.CharacterState.AIR)
	await wait_frames(2)
	match move:
		"nair":
			press(knight, "attack")
		"fair":
			press(knight, "right")
			press(knight, "attack")
		"bair":
			press(knight, "left")
			press(knight, "attack")
		"upair":
			press(knight, "up")
			press(knight, "attack")
		"dair":
			press(knight, "down")
			press(knight, "attack")
	await wait_frames(2)
	release_all()
	var landed = false
	var f = 0
	for i in 400:
		await wait_frames(1)
		if !landed and knight.currentState == Globals.CharacterState.GROUND:
			landed = true
		if landed:
			f += 1
			if !knight.disableInput:
				break
	return f

# --- escudo ---
func measure_shield():
	# startup: aperta escudo e recebe jab com atrasos variados
	for delay in [0, 1, 2, 3, 5]:
		await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
		press(rogue, "shield")
		await wait_frames(delay)
		var dmg0 = rogue.damagePercent
		press(knight, "attack")
		await wait_frames(2)
		release(knight, "attack")
		var blocked = true
		for i in 90:
			await wait_frames(1)
			if rogue.damagePercent > dmg0:
				blocked = false
				break
		out("shield.block_at_delay_" + str(delay), blocked)
		release_all()
		await wait_frames(15)
	# shieldstun apos fsmash bloqueado + shield drop
	await reset_pair(center + Vector2(-24, 0), center + Vector2(24, 0))
	press(rogue, "shield")
	await wait_state(rogue, Globals.CharacterState.SHIELD, 60)
	press(knight, "right")
	press(knight, "attack")
	await wait_frames(3)
	release(knight, "attack")
	release(knight, "right")
	var f = 0
	var in_stun = false
	for i in 200:
		await wait_frames(1)
		if rogue.currentState == Globals.CharacterState.SHIELDSTUN:
			in_stun = true
			f += 1
		elif in_stun:
			break
	out("shield.shieldstun_fsmash_f", f)
	# shield drop: solta e mede ate acionavel
	release(rogue, "shield")
	f = 0
	for i in 120:
		await wait_frames(1)
		f += 1
		if rogue.currentState == Globals.CharacterState.GROUND and !rogue.disableInput:
			break
	out("shield.drop_f", f)
	# tempo para quebrar segurando
	await reset_pair()
	press(rogue, "shield")
	await wait_state(rogue, Globals.CharacterState.SHIELD, 60)
	f = 0
	for i in 600:
		await wait_frames(1)
		f += 1
		if rogue.currentState == Globals.CharacterState.SHIELDBREAK:
			break
	out("shield.hold_break_f", f)
	# duracao do shield break (tonto)
	f = 0
	for i in 900:
		await wait_frames(1)
		f += 1
		if rogue.currentState == Globals.CharacterState.GROUND and !rogue.disableInput:
			break
	out("shield.break_stun_f", f)
	release_all()

# --- dodges ---
func measure_dodges():
	# spot dodge: total e janela de intangibilidade (hit test)
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	press(rogue, "shield")
	await wait_state(rogue, Globals.CharacterState.SHIELD, 60)
	press(rogue, "down")
	await wait_frames(2)
	release(rogue, "down")
	var f = 0
	for i in 120:
		await wait_frames(1)
		f += 1
		if rogue.currentState == Globals.CharacterState.GROUND and !rogue.disableInput:
			break
	out("dodge.spot_total_f", f)
	release_all()
	# roll: total + distancia
	await reset_pair(center + Vector2(-200, 0), center + Vector2(200, 0))
	press(rogue, "shield")
	await wait_state(rogue, Globals.CharacterState.SHIELD, 60)
	var x0 = rogue.global_position.x
	press(rogue, "right")
	await wait_frames(2)
	release(rogue, "right")
	f = 0
	for i in 160:
		await wait_frames(1)
		f += 1
		if rogue.currentState == Globals.CharacterState.GROUND and !rogue.disableInput:
			break
	out("dodge.roll_total_f", f)
	out("dodge.roll_distance_px", snappedf(absf(rogue.global_position.x - x0), 0.1))
	release_all()
	# air dodge neutro e direcional: total
	for dir_name in ["neutral", "right"]:
		await reset_pair()
		rogue.global_position = center + Vector2(0, -300)
		rogue.velocity = Vector2.ZERO
		rogue.change_state(Globals.CharacterState.AIR)
		await wait_frames(2)
		if dir_name == "right":
			press(rogue, "right")
		press(rogue, "shield")
		await wait_frames(2)
		release(rogue, "shield")
		f = 0
		for i in 200:
			await wait_frames(1)
			f += 1
			if rogue.currentState == Globals.CharacterState.AIR:
				break
		out("dodge.air_" + dir_name + "_total_f", f)
		release_all()
		await wait_state(rogue, Globals.CharacterState.GROUND, 300)

# --- borda ---
func measure_ledge():
	for opt in ["normal", "attack", "roll", "jump"]:
		await reset_pair()
		rogue.global_position = Vector2(1250, 560)
		rogue.velocity = Vector2(-200, 0)
		rogue.change_state(Globals.CharacterState.AIR)
		var got = await wait_state(rogue, Globals.CharacterState.EDGE, 120)
		if !got:
			out("ledge." + opt + "_f", -1)
			continue
		match opt:
			"normal":
				press(rogue, "left")
			"attack":
				press(rogue, "attack")
			"roll":
				press(rogue, "shield")
			"jump":
				press(rogue, "jump")
		await wait_frames(2)
		release_all()
		var f = 0
		for i in 300:
			await wait_frames(1)
			f += 1
			if opt == "jump":
				if rogue.currentState == Globals.CharacterState.AIR:
					break
			elif rogue.currentState == Globals.CharacterState.GROUND and !rogue.disableInput:
				break
		out("ledge." + opt + "_f", f)
		await wait_state(rogue, Globals.CharacterState.GROUND, 300)
	# invencibilidade de borda a 0% e 100%
	for pct in [0, 100]:
		await reset_pair()
		rogue.damagePercent = float(pct)
		rogue.global_position = Vector2(1250, 560)
		rogue.velocity = Vector2(-200, 0)
		rogue.change_state(Globals.CharacterState.AIR)
		var got = await wait_state(rogue, Globals.CharacterState.EDGE, 120)
		if got:
			out("ledge.invinc_" + str(pct), snappedf(rogue.state.invincibilityTimer.get_time_left() * 60.0, 0.1))
		else:
			out("ledge.invinc_" + str(pct), -1)
		await wait_state(rogue, Globals.CharacterState.GROUND, 400)

# --- knockback: curva, distancia, hitstun, KO vertical ---
func measure_knockback():
	var data = knight.attackData["FSMASH_neutral"]
	for pct in [0, 50, 100, 150]:
		await reset_pair(center + Vector2(-60, 0), center + Vector2(0, 0))
		rogue.damagePercent = float(pct)
		rogue.is_attacked_calculations(data["damage_1"], data["hitStun_1"], deg_to_rad(data["launchAngle_1"]), false, data["launchVelocity_1"], data["launchVelocityWeight_1"], data["knockBackGrowth_1"] / 100.0, knight.global_position)
		rogue.is_attacked_handler(10, knight)
		var x0 = rogue.global_position.x
		var max_x = x0
		var stun_f = 0
		var max_vy = 0.0
		for i in 400:
			await wait_frames(1)
			max_x = maxf(max_x, rogue.global_position.x)
			max_vy = maxf(max_vy, rogue.velocity.y)
			if rogue.currentState == Globals.CharacterState.HITSTUNAIR or rogue.currentState == Globals.CharacterState.HITSTUNGROUND:
				stun_f += 1
			if rogue.currentState == Globals.CharacterState.GROUND and i > 30:
				break
			if rogue.global_position.y > 1000.0 and i > 30:
				break
		out("kb.fsmash_" + str(pct) + "_travel_px", snappedf(max_x - x0, 0.1))
		out("kb.fsmash_" + str(pct) + "_hitstun_f", stun_f)
		out("kb.fsmash_" + str(pct) + "_maxfall_vy", snappedf(max_vy, 0.1))
	# KO vertical (upsmash no centro)
	var udata = knight.attackData["UPSMASH_neutral"]
	var ko_v = 999
	for pct in [60, 80, 100, 120, 140, 160]:
		await reset_pair(center + Vector2(-40, 0), center + Vector2(0, 0))
		rogue.damagePercent = float(pct)
		rogue.is_attacked_calculations(udata["damage_1"], udata["hitStun_1"], deg_to_rad(udata["launchAngle_1"]), false, udata["launchVelocity_1"], udata["launchVelocityWeight_1"], udata["knockBackGrowth_1"] / 100.0, knight.global_position)
		rogue.is_attacked_handler(10, knight)
		var min_y = rogue.global_position.y
		for i in 300:
			await wait_frames(1)
			min_y = minf(min_y, rogue.global_position.y)
			if min_y < -590.0:
				break
			if rogue.currentState == Globals.CharacterState.GROUND and i > 30:
				break
		if min_y < -590.0:
			ko_v = pct
			break
	out("kb.upsmash_ko_pct", ko_v)

# --- buffer ---
func measure_buffer():
	# press de ataque X frames antes do pouso: o aereo/ataque sai?
	for lead in [20, 14, 10, 6, 3]:
		await reset_pair()
		press(knight, "jump")
		await wait_frames(6)
		release(knight, "jump")
		await wait_state(knight, Globals.CharacterState.AIR, 60)
		# espera ate faltarem ~lead frames para pousar (aprox. pela altura/velocidade)
		var guard = 0
		while guard < 300:
			await wait_frames(1)
			guard += 1
			var frames_left = 999.0
			if knight.velocity.y > 10.0:
				frames_left = (520.0 - knight.global_position.y) / (knight.velocity.y / 60.0)
			if frames_left <= float(lead):
				break
		press(knight, "attack")
		await wait_frames(2)
		release(knight, "attack")
		var acted = false
		for i in 120:
			await wait_frames(1)
			if knight.currentState == Globals.CharacterState.ATTACKAIR or knight.currentState == Globals.CharacterState.ATTACKGROUND:
				acted = true
				break
			if knight.currentState == Globals.CharacterState.GROUND and !knight.disableInput and i > 10:
				break
		out("buffer.landing_lead_" + str(lead), acted)
		await wait_state(knight, Globals.CharacterState.GROUND, 200)
	# buffer durante a recuperacao do jab: aperta com frames_left = X
	for left in [16, 12, 9, 5]:
		await reset_pair(center + Vector2(-300, 0), center + Vector2(300, 0))
		press(knight, "attack")
		await wait_frames(2)
		release(knight, "attack")
		var guard = 0
		while guard < 200:
			await wait_frames(1)
			guard += 1
			if knight.state != null and knight.state.current_animation_frames_left() <= left:
				break
		press(knight, "attack")
		await wait_frames(2)
		release(knight, "attack")
		var chained = false
		for i in 90:
			await wait_frames(1)
			if knight.currentAttack == Globals.CharacterAnimations.JAB2:
				chained = true
				break
			if knight.currentState == Globals.CharacterState.GROUND and !knight.disableInput and i > 5:
				break
		out("buffer.jab_chain_left_" + str(left), chained)
		await wait_state(knight, Globals.CharacterState.GROUND, 150)

# --- grab e smash charge ---
func measure_grab_smash():
	# startup do grab (press -> INGRAB a queima-roupa)
	await reset_pair(center + Vector2(-16, 0), center + Vector2(16, 0))
	press(knight, "grab")
	var f = 0
	for i in 90:
		await wait_frames(1)
		f += 1
		if rogue.currentState == Globals.CharacterState.INGRAB:
			break
	out("grab.startup_f", f)
	release(knight, "grab")
	await wait_state(rogue, Globals.CharacterState.GROUND, 300)
	await wait_state(knight, Globals.CharacterState.GROUND, 150)
	# whiff do grab: total ate acionavel
	await reset_pair(center + Vector2(-300, 0), center + Vector2(300, 0))
	press(knight, "grab")
	await wait_frames(2)
	release(knight, "grab")
	f = 0
	for i in 160:
		await wait_frames(1)
		f += 1
		if knight.currentState == Globals.CharacterState.GROUND and !knight.disableInput:
			break
	out("grab.whiff_total_f", f)
	# smash charge: multiplicador por tempo de carga
	for hold in [0, 30, 60, 90, 150]:
		await reset_pair(center + Vector2(-24, 0), center + Vector2(24, 0))
		var dmg0 = rogue.damagePercent
		press(knight, "right")
		press(knight, "attack")
		await wait_frames(2)
		release(knight, "attack")
		release(knight, "right")
		# segura ataque para carregar: re-press e segura
		if hold > 0:
			press(knight, "attack")
			await wait_frames(hold)
			release(knight, "attack")
		var dmg = 0.0
		for i in 200:
			await wait_frames(1)
			if rogue.damagePercent > dmg0:
				dmg = rogue.damagePercent - dmg0
				break
		out("smash.charge_" + str(hold) + "_dmg", snappedf(dmg, 0.1))
		await wait_state(knight, Globals.CharacterState.GROUND, 150)
		await wait_state(rogue, Globals.CharacterState.GROUND, 200)

# --- respawn ---
func measure_respawn():
	await reset_pair()
	rogue.global_position = Vector2(center.x, 1450)
	var f = 0
	var actionable = false
	for i in 400:
		await wait_frames(1)
		f += 1
		if rogue.currentState == Globals.CharacterState.RESPAWN and !rogue.disableInput:
			actionable = true
			break
	out("respawn.to_actionable_f", f)
	# invencibilidade apos sair da plataforma (hit test)
	press(rogue, "down")
	await wait_frames(2)
	release(rogue, "down")
	await wait_state(rogue, Globals.CharacterState.GROUND, 400)
	# espera longa na plataforma: fica vulneravel antes de sair?
	await reset_pair()
	rogue.global_position = Vector2(center.x, 1450)
	await wait_state(rogue, Globals.CharacterState.RESPAWN, 120)
	var vulnerable_at = -1
	for i in 600:
		await wait_frames(1)
		var hurt_disabled = true
		for s in rogue.hurtBox.get_children():
			if !s.disabled:
				hurt_disabled = false
		if !hurt_disabled and rogue.currentState == Globals.CharacterState.RESPAWN:
			vulnerable_at = i
			break
		if rogue.currentState != Globals.CharacterState.RESPAWN:
			break
	out("respawn.vulnerable_on_platform_at_f", vulnerable_at)
	await wait_state(rogue, Globals.CharacterState.GROUND, 500)

# --- recovery ---
func measure_recovery():
	# Rogue fora do palco a direita, caindo: DJ + upspecial alcanca a borda?
	for start in [Vector2(1250, 700), Vector2(1350, 900), Vector2(1200, 1000)]:
		await reset_pair()
		rogue.global_position = start
		rogue.velocity = Vector2(0, 300)
		rogue.change_state(Globals.CharacterState.AIR)
		await wait_frames(3)
		# DJ em direcao ao palco
		press(rogue, "left")
		press(rogue, "jump")
		await wait_frames(3)
		release(rogue, "jump")
		await wait_frames(18)
		# upspecial
		press(rogue, "up")
		press(rogue, "special")
		await wait_frames(3)
		release(rogue, "special")
		release(rogue, "up")
		var got = await wait_state(rogue, Globals.CharacterState.EDGE, 200)
		out("recovery.from_" + str(int(start.x)) + "_" + str(int(start.y)), got)
		release_all()
		await wait_state(rogue, Globals.CharacterState.GROUND, 400)

# --- meteor (dair) ---
func measure_meteor():
	var data = knight.attackData["DAIR_neutral"]
	out("meteor.dair_angle", data["launchAngle_1"])
	for pct in [0, 40, 80]:
		await reset_pair(center + Vector2(-40, 0), center + Vector2(0, 0))
		rogue.damagePercent = float(pct)
		rogue.is_attacked_calculations(data["damage_1"], data["hitStun_1"], deg_to_rad(data["launchAngle_1"]), false, data["launchVelocity_1"], data["launchVelocityWeight_1"], data["knockBackGrowth_1"] / 100.0, knight.global_position)
		rogue.is_attacked_handler(10, knight)
		var ko = false
		for i in 300:
			await wait_frames(1)
			if rogue.global_position.y > 1240.0:
				ko = true
				break
			if rogue.currentState == Globals.CharacterState.GROUND and i > 30:
				break
		out("meteor.dair_ko_" + str(pct), ko)

# --- controle pos-hitstun (tumble) ---
func measure_tumble_control():
	await reset_pair(center + Vector2(-60, 0), center + Vector2(0, 0))
	rogue.damagePercent = 80.0
	var data = knight.attackData["FSMASH_neutral"]
	rogue.is_attacked_calculations(data["damage_1"], data["hitStun_1"], deg_to_rad(data["launchAngle_1"]), false, data["launchVelocity_1"], data["launchVelocityWeight_1"], data["knockBackGrowth_1"] / 100.0, knight.global_position)
	rogue.is_attacked_handler(10, knight)
	# espera o hitstun acabar (disableInput false) ainda no ar
	var f = 0
	for i in 400:
		await wait_frames(1)
		if !rogue.disableInput and rogue.currentState == Globals.CharacterState.HITSTUNAIR:
			break
	# drift de volta: tempo ate -airMaxSpeed*0.9
	rogue.velocity.x = 0
	press(rogue, "left")
	f = 0
	while f < 200:
		await wait_frames(1)
		f += 1
		if rogue.velocity.x <= -rogue.airMaxSpeed * 0.9:
			break
	out("tumble.drift_to_max_f", f)
	# airdodge a partir do tumble?
	release(rogue, "left")
	var can_dodge = false
	if rogue.currentState == Globals.CharacterState.HITSTUNAIR:
		press(rogue, "shield")
		await wait_frames(3)
		release(rogue, "shield")
		can_dodge = rogue.currentState == Globals.CharacterState.AIRDODGE
	out("tumble.can_airdodge", can_dodge)
	release_all()
	await wait_state(rogue, Globals.CharacterState.GROUND, 400)

# --- Essencia: taxa de enchimento ---
func measure_essence_rate():
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	var jabs = 0
	for i in 40:
		press(knight, "attack")
		await wait_frames(2)
		release(knight, "attack")
		jabs += 1
		await wait_state(knight, Globals.CharacterState.GROUND, 120)
		await wait_state(rogue, Globals.CharacterState.GROUND, 200)
		rogue.global_position = knight.global_position + Vector2(42, 0)
		rogue.velocity = Vector2.ZERO
		rogue.face_toward_x(knight.global_position.x, true)
		await wait_frames(3)
		if knight.essence >= 100.0:
			break
	out("essence.jabs_to_full", jabs)
	out("essence.knight_value", snappedf(knight.essence, 0.1))
