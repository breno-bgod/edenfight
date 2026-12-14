extends Node2D

# Probe 2 de sensacao — corrige medicoes contaminadas do probe 1
# (borda do palco, pouso no meio da medicao, escudo segurado, etc.).
# Saida: linhas "FEEL2 ...".

var stage = null
var knight = null
var rogue = null
var center = Vector2(612, 520)

func out(name: String, value):
	print("FEEL2 ", name, "=", value)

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
		c.disabledEdgeGrab = false
		if c.edgeRegrabTimer != null:
			c.edgeRegrabTimer.stop()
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
	print("FEEL2 DONE")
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
	await measure_rogue_locomotion()
	await measure_air_drift(knight, "knight")
	await measure_air_drift(rogue, "rogue")
	await measure_fastfall(knight, "knight")
	await measure_fastfall(rogue, "rogue")
	await measure_dodges()
	await measure_ledge_attack()
	await measure_true_hitstun()
	await measure_upsmash_ko()
	await measure_recovery()
	await measure_dair_landing()
	await measure_essence_combos()
	await measure_di()
	await measure_grab()

# Rogue corre para a ESQUERDA (centro do palco), sem cair da borda
func measure_rogue_locomotion():
	await reset_pair(center + Vector2(-350, 0), center + Vector2(350, 0))
	press(rogue, "left")
	var f = 0
	while absf(rogue.velocity.x) < rogue.runMaxSpeed - 1.0 and f < 120:
		await wait_frames(1)
		f += 1
	out("rogue.run_startup_f", f)
	await wait_frames(20)
	var x0 = rogue.global_position.x
	release(rogue, "left")
	f = 0
	while absf(rogue.velocity.x) > 1.0 and f < 240:
		await wait_frames(1)
		f += 1
	out("rogue.stop_frames", f)
	out("rogue.stop_distance_px", snappedf(absf(rogue.global_position.x - x0), 0.1))
	# turnaround
	await reset_pair(center + Vector2(-350, 0), center + Vector2(350, 0))
	press(rogue, "left")
	await wait_frames(40)
	press(rogue, "right")
	release(rogue, "left")
	f = 0
	var cross = -1
	while f < 240:
		await wait_frames(1)
		f += 1
		if cross < 0 and rogue.velocity.x >= 0.0:
			cross = f
		if rogue.velocity.x >= rogue.runMaxSpeed - 1.0:
			break
	out("rogue.turnaround_cross0_f", cross)
	out("rogue.turnaround_full_f", f)
	release_all()
	await wait_frames(10)

func measure_air_drift(c, tag: String):
	await reset_pair()
	c.global_position = Vector2(450, -650)
	c.velocity = Vector2.ZERO
	c.change_state(Globals.CharacterState.AIR)
	await wait_frames(2)
	press(c, "right")
	var f = 0
	while absf(c.velocity.x) < c.airMaxSpeed - 1.0 and f < 240:
		await wait_frames(1)
		f += 1
	out(tag + ".airdrift_to_max_f", f)
	release(c, "right")
	f = 0
	var x0 = c.global_position.x
	var landed = false
	while absf(c.velocity.x) > 5.0 and f < 300:
		await wait_frames(1)
		f += 1
		if c.currentState == Globals.CharacterState.GROUND:
			landed = true
			break
	out(tag + ".airdrift_stop_f", f)
	out(tag + ".airdrift_stop_px", snappedf(absf(c.global_position.x - x0), 0.1))
	out(tag + ".airdrift_stop_landed", landed)
	await wait_state(c, Globals.CharacterState.GROUND, 300)

func measure_fastfall(c, tag: String):
	await reset_pair()
	c.global_position = Vector2(450, -650)
	c.velocity = Vector2.ZERO
	c.change_state(Globals.CharacterState.AIR)
	# espera estar caindo
	var guard = 0
	while c.velocity.y < 200.0 and guard < 120:
		await wait_frames(1)
		guard += 1
	press(c, "down")
	var f = 0
	var vmax = 0.0
	while f < 120:
		await wait_frames(1)
		f += 1
		vmax = maxf(vmax, c.velocity.y)
		if c.velocity.y >= c.maxFallSpeedFastFall - 1.0:
			break
		if c.currentState == Globals.CharacterState.GROUND:
			break
	out(tag + ".fastfall_to_max_f", f)
	out(tag + ".fastfall_speed_max", snappedf(vmax, 0.1))
	release(c, "down")
	await wait_state(c, Globals.CharacterState.GROUND, 300)

func measure_dodges():
	# spot dodge: total + janela de intangibilidade
	await reset_pair(center + Vector2(-200, 0), center + Vector2(200, 0))
	press(rogue, "shield")
	await wait_state(rogue, Globals.CharacterState.SHIELD, 60)
	press(rogue, "down")
	await wait_frames(2)
	release(rogue, "down")
	release(rogue, "shield")
	var f = 0
	var intang_start = -1
	var intang_end = -1
	for i in 160:
		await wait_frames(1)
		f += 1
		if hurtboxes_disabled(rogue):
			if intang_start < 0:
				intang_start = f
			intang_end = f
		if rogue.currentState == Globals.CharacterState.GROUND and !rogue.disableInput and f > 5:
			break
	out("dodge.spot_total_f", f)
	out("dodge.spot_intang", str(intang_start) + "-" + str(intang_end))
	# roll: total + intangibilidade + distancia
	await reset_pair(center + Vector2(-200, 0), center + Vector2(200, 0))
	press(rogue, "shield")
	await wait_state(rogue, Globals.CharacterState.SHIELD, 60)
	var x0 = rogue.global_position.x
	press(rogue, "right")
	await wait_frames(2)
	release(rogue, "right")
	release(rogue, "shield")
	f = 0
	intang_start = -1
	intang_end = -1
	for i in 160:
		await wait_frames(1)
		f += 1
		if hurtboxes_disabled(rogue):
			if intang_start < 0:
				intang_start = f
			intang_end = f
		if rogue.currentState == Globals.CharacterState.GROUND and !rogue.disableInput and f > 5:
			break
	out("dodge.roll_total_f", f)
	out("dodge.roll_intang", str(intang_start) + "-" + str(intang_end))
	out("dodge.roll_distance_px", snappedf(absf(rogue.global_position.x - x0), 0.1))
	# air dodge neutro e direcional, de bem alto
	for dir_name in ["neutral", "right"]:
		await reset_pair()
		rogue.global_position = Vector2(450, -500)
		rogue.velocity = Vector2.ZERO
		rogue.change_state(Globals.CharacterState.AIR)
		await wait_frames(2)
		if dir_name == "right":
			press(rogue, "right")
		press(rogue, "shield")
		await wait_frames(2)
		release(rogue, "shield")
		f = 0
		intang_start = -1
		intang_end = -1
		var back_to_air = -1
		for i in 260:
			await wait_frames(1)
			f += 1
			if hurtboxes_disabled(rogue):
				if intang_start < 0:
					intang_start = f
				intang_end = f
			if back_to_air < 0 and rogue.currentState == Globals.CharacterState.AIR and f > 5:
				back_to_air = f
				break
			if rogue.currentState == Globals.CharacterState.GROUND:
				break
		out("dodge.air_" + dir_name + "_total_f", back_to_air)
		out("dodge.air_" + dir_name + "_intang", str(intang_start) + "-" + str(intang_end))
		release_all()
		await wait_state(rogue, Globals.CharacterState.GROUND, 300)
	# landing lag do air dodge
	await reset_pair()
	rogue.global_position = Vector2(450, -120)
	rogue.velocity = Vector2.ZERO
	rogue.change_state(Globals.CharacterState.AIR)
	await wait_frames(2)
	press(rogue, "shield")
	await wait_frames(2)
	release(rogue, "shield")
	var landed = false
	f = 0
	for i in 300:
		await wait_frames(1)
		if !landed and rogue.currentState == Globals.CharacterState.GROUND:
			landed = true
		if landed:
			f += 1
			if !rogue.disableInput:
				break
	out("dodge.air_landing_lag_f", f)

func measure_ledge_attack():
	await reset_pair()
	rogue.global_position = Vector2(1250, 560)
	rogue.velocity = Vector2(-200, 0)
	rogue.change_state(Globals.CharacterState.AIR)
	var got = await wait_state(rogue, Globals.CharacterState.EDGE, 120)
	out("ledge.attack_grabbed", got)
	if got:
		press(rogue, "attack")
		await wait_frames(2)
		release(rogue, "attack")
		var f = 0
		var intang_start = -1
		var intang_end = -1
		for i in 300:
			await wait_frames(1)
			f += 1
			if hurtboxes_disabled(rogue):
				if intang_start < 0:
					intang_start = f
				intang_end = f
			if rogue.currentState == Globals.CharacterState.GROUND and !rogue.disableInput and f > 5:
				break
		out("ledge.attack_f", f)
		out("ledge.attack_intang", str(intang_start) + "-" + str(intang_end))
	await wait_state(rogue, Globals.CharacterState.GROUND, 300)

func measure_true_hitstun():
	var data = knight.attackData["FSMASH_neutral"]
	for pct in [0, 50, 100]:
		await reset_pair(center + Vector2(-60, 0), center + Vector2(0, 0))
		rogue.damagePercent = float(pct)
		rogue.is_attacked_calculations(data["damage_1"], data["hitStun_1"], deg_to_rad(data["launchAngle_1"]), false, data["launchVelocity_1"], data["launchVelocityWeight_1"], data["knockBackGrowth_1"] / 100.0, knight.global_position)
		rogue.is_attacked_handler(10, knight)
		var stun = 0
		var saw_disabled = false
		for i in 400:
			await wait_frames(1)
			if rogue.disableInput:
				saw_disabled = true
				stun += 1
			elif saw_disabled:
				break
			if rogue.currentState == Globals.CharacterState.GROUND and i > 40:
				break
		out("kb.fsmash_" + str(pct) + "_true_hitstun_f", stun)

func measure_upsmash_ko():
	var udata = knight.attackData["UPSMASH_neutral"]
	var ko_v = 999
	for pct in [60, 80, 100, 120, 140]:
		await reset_pair(Vector2(310, 520), Vector2(350, 520))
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
		out("kb.upsmash_min_y_" + str(pct), snappedf(min_y, 0.1))
		if min_y < -590.0:
			ko_v = pct
			break
	out("kb.upsmash_ko_pct", ko_v)

func measure_recovery():
	# perfil do upspecial: sobe quanto?
	await reset_pair()
	rogue.global_position = Vector2(450, 200)
	rogue.velocity = Vector2.ZERO
	rogue.change_state(Globals.CharacterState.AIR)
	await wait_frames(2)
	var y0 = rogue.global_position.y
	press(rogue, "up")
	press(rogue, "special")
	await wait_frames(3)
	release(rogue, "special")
	release(rogue, "up")
	var min_y = y0
	var max_rise_speed = 0.0
	for i in 160:
		await wait_frames(1)
		min_y = minf(min_y, rogue.global_position.y)
		max_rise_speed = minf(max_rise_speed, rogue.velocity.y)
		if rogue.currentState == Globals.CharacterState.GROUND:
			break
	out("recovery.upspecial_rise_px", snappedf(y0 - min_y, 0.1))
	out("recovery.upspecial_max_vy", snappedf(max_rise_speed, 0.1))
	# recovery completa de 3 pontos
	for start in [Vector2(1250, 700), Vector2(1350, 900), Vector2(1200, 1000)]:
		await reset_pair()
		rogue.global_position = start
		rogue.velocity = Vector2(0, 300)
		rogue.change_state(Globals.CharacterState.AIR)
		await wait_frames(3)
		press(rogue, "left")
		press(rogue, "jump")
		await wait_frames(3)
		release(rogue, "jump")
		var dj_y = rogue.global_position.y
		await wait_frames(20)
		press(rogue, "up")
		press(rogue, "special")
		await wait_frames(3)
		release(rogue, "special")
		release(rogue, "up")
		var got = await wait_state(rogue, Globals.CharacterState.EDGE, 240)
		out("recovery.from_" + str(int(start.x)) + "_" + str(int(start.y)), got)
		release_all()
		await wait_state(rogue, Globals.CharacterState.GROUND, 400)

func measure_dair_landing():
	await reset_pair()
	knight.global_position = center + Vector2(0, -260)
	knight.velocity = Vector2.ZERO
	knight.change_state(Globals.CharacterState.AIR)
	await wait_frames(2)
	press(knight, "down")
	press(knight, "attack")
	await wait_frames(2)
	release_all()
	var timeline = []
	var landed = false
	var f = 0
	for i in 300:
		await wait_frames(1)
		if !landed and knight.currentState == Globals.CharacterState.GROUND:
			landed = true
			out("dair.applyLandingLag_at_land", str(knight.applyLandingLag))
		if landed:
			f += 1
			timeline.append(str(f) + ":" + str(knight.disableInput) + "/" + str(knight.state.inLandingLag))
			if !knight.disableInput and !knight.state.inLandingLag:
				break
	out("dair.landing_timeline", ",".join(timeline.slice(0, 25)))
	out("dair.landing_total_f", f)

func measure_essence_combos():
	await reset_pair(center + Vector2(-21, 0), center + Vector2(21, 0))
	var combos = 0
	for i in 20:
		# combo completo de jab: 3 presses espaçados
		for j in 3:
			press(knight, "attack")
			await wait_frames(2)
			release(knight, "attack")
			await wait_frames(14)
		combos += 1
		await wait_state(knight, Globals.CharacterState.GROUND, 120)
		await wait_state(rogue, Globals.CharacterState.GROUND, 250)
		rogue.global_position = knight.global_position + Vector2(42, 0)
		rogue.velocity = Vector2.ZERO
		rogue.face_toward_x(knight.global_position.x, true)
		await wait_frames(3)
		if knight.essence >= 100.0:
			break
	out("essence.full_jab_combos_to_full", combos)
	out("essence.knight_value", snappedf(knight.essence, 0.1))

func measure_di():
	# DI diagonal maximo: fsmash com input diagonal (cima+esquerda)
	var data = knight.attackData["FSMASH_neutral"]
	for mode in ["none", "up", "diag"]:
		await reset_pair(center + Vector2(-60, 0), center + Vector2(0, 0))
		rogue.damagePercent = 60.0
		rogue.is_attacked_calculations(data["damage_1"], data["hitStun_1"], deg_to_rad(data["launchAngle_1"]), false, data["launchVelocity_1"], data["launchVelocityWeight_1"], data["knockBackGrowth_1"] / 100.0, knight.global_position)
		if mode == "up":
			press(rogue, "up")
		elif mode == "diag":
			press(rogue, "up")
			press(rogue, "left")
		rogue.is_attacked_handler(10, knight)
		var angle = 0.0
		for i in 60:
			await wait_frames(1)
			if rogue.velocity.length() > 100.0:
				angle = rad_to_deg(atan2(-rogue.velocity.y, rogue.velocity.x))
				break
		out("di." + mode + "_angle_deg", snappedf(angle, 0.1))
		release_all()
		await wait_state(rogue, Globals.CharacterState.GROUND, 300)

func measure_grab():
	await reset_pair(center + Vector2(-15, 0), center + Vector2(15, 0))
	press(knight, "grab")
	var f = 0
	for i in 90:
		await wait_frames(1)
		f += 1
		if rogue.currentState == Globals.CharacterState.INGRAB:
			break
	out("grab.startup_pointblank_f", f)
	release(knight, "grab")
	await wait_state(rogue, Globals.CharacterState.GROUND, 300)
	await wait_state(knight, Globals.CharacterState.GROUND, 150)
