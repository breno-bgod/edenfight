extends Node3D
# SmokeColiseu — Coliseu 3D com template universal (Biblioteca de
# Golpes) e Espadachim Colossal x Arqueiro: movimento, pulos, dash,
# freio, queda rapida, esquivas, escudo/parry/direcional, borda,
# knockdown/tech/levantar, agarrão, combos 1/2/5/10, armadura,
# forte destroi flecha, fsmash KO 70-80%, Despertado x1.5, cameras,
# mira FP, anti-camper, refugio, CPU, fim de partida.
# Saida: "SMOKECOLISEU PASS/FAIL ..." e codigo de saida.

const CombatMath = preload("res://Coliseu3D/CombatMath3D.gd")

# Estados (espelho do enum do Fighter3D)
const ST_GROUND := 0
const ST_AIR := 1
const ST_ATTACK := 2
const ST_HITSTUN := 3
const ST_SHIELD := 4
const ST_DODGE := 8
const ST_LEDGE := 9
const ST_KNOCKDOWN := 11
const ST_GETUP := 12
const ST_GRABBED := 14
const ST_SKID := 17

var failures := 0
var match_ref = null
var p1 = null
var p2 = null
var rig = null


func check(cond: bool, msg: String) -> void:
	if cond:
		print("SMOKECOLISEU PASS ", msg)
	else:
		failures += 1
		print("SMOKECOLISEU FAIL ", msg)


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func clear_inputs(f) -> void:
	f.in_move_world = true
	f.in_move = Vector2.ZERO
	f.in_attack_dir = "neutral"
	f.in_aiming = false
	f.in_jump = false
	f.in_light = false
	f.in_heavy = false
	f.in_special = false
	f.in_shield = false
	f.in_dash = false
	f.in_grab = false
	f.in_taunt = false


func press(f, action: String, hold_frames: int = 2) -> void:
	f.set("in_" + action, true)
	await frames(hold_frames)
	f.set("in_" + action, false)
	await frames(1)


func set_dir(f, dir: String) -> void:
	f.in_attack_dir = dir


func place(f, pos: Vector3, face_pos: Vector3) -> void:
	f.debug_reset()
	f.global_position = pos
	f.velocity = Vector3.ZERO
	f.set_facing(face_pos - pos)
	clear_inputs(f)
	await frames(3)


func wait_grounded(f, max_frames: int = 180) -> bool:
	var g := 0
	while not f.is_on_floor() and g < max_frames:
		await frames(1)
		g += 1
	return f.is_on_floor()


func wait_state(f, st: int, max_frames: int = 120) -> bool:
	var g := 0
	while f.state != st and g < max_frames:
		await frames(1)
		g += 1
	return f.state == st


func reset_pair() -> void:
	match_ref.start_match()
	match_ref._countdown = 0.05
	await frames(6)
	clear_inputs(p1)
	clear_inputs(p2)
	await wait_grounded(p1)
	await wait_grounded(p2)
	await frames(3)


func cpu_off() -> void:
	match_ref.cpu_controller.set_physics_process(false)
	match_ref.cpu_controller.set_process(false)
	match_ref.player_input.set_process(false)


func _ready() -> void:
	await run()
	print("SMOKECOLISEU DONE failures=", failures)
	get_tree().quit(1 if failures > 0 else 0)


func run() -> void:
	# --- Matematica portada (valores medidos da base 2.5D) ---
	var kb := CombatMath.knockback_units(110.0, 20.0, 1.5, 34.0, 0.34)
	check(absf(kb - 369.0) < 3.0, "formula KB: fsmash pesado a 110%% = %.0f unidades (esperado ~369)" % kb)
	check(CombatMath.hitstun_frames(369.0, 0) == 147, "hitstun 0.4*KB-1 = 147f")
	check(absf(CombatMath.sakurai_elevation_rad(300.0) - PI / 4.0) < 0.01, "angulo Sakurai satura em 45 graus")
	check(CombatMath.shieldstun_frames(20.0) == 18, "shieldstun floor(dano*0.8+2) = 18f")

	# --- Setup: Espadachim Colossal x Arqueiro ---
	match_ref = load("res://Coliseu3D/Coliseu3D.tscn").instantiate()
	add_child(match_ref)
	await frames(8)
	p1 = match_ref.player_fighter
	p2 = match_ref.cpu_fighter
	rig = match_ref.camera_rig
	cpu_off()
	await reset_pair()
	check(p1.char_id == "espadachim" and p2.char_id == "arqueiro", "setup: P1 Espadachim Colossal x CPU Arqueiro")
	check(p1._sword_root != null, "espada colossal anexada ao rig")
	check(p1.clip_exists("Melee_2H_Attack_Chop") and p2.clip_exists("Ranged_Magic_Shoot"), "clipes KayKit carregados")

	# --- Movimento + freio de arrasto ---
	var start_x: float = p1.global_position.x
	p1.in_move = Vector2(1, 0)
	await frames(30)
	var ran: float = p1.global_position.x - start_x
	check(ran > 1.5, "movimento: correu %.2fm em 0.5s (tanque 4.3 m/s)" % ran)
	p1.in_move = Vector2.ZERO
	var saw_skid := false
	for i in 8:
		await frames(1)
		if p1.state == ST_SKID:
			saw_skid = true
	check(saw_skid, "freio de arrasto: SKID ao soltar correndo")
	await frames(15)

	# --- Pulo + pulo duplo + queda rapida ---
	await place(p1, Vector3(-8, 0.1, 0), Vector3(0, 0, 0))
	await wait_grounded(p1)
	await press(p1, "jump")
	var max_y := 0.0
	for i in 18:
		await frames(1)
		max_y = maxf(max_y, p1.global_position.y)
	check(max_y > 0.8, "pulo: altura %.2fm" % max_y)
	var y_before_dj: float = p1.global_position.y
	await press(p1, "jump")
	var rose := false
	for i in 14:
		await frames(1)
		if p1.global_position.y > y_before_dj + 0.35:
			rose = true
	check(rose, "pulo duplo: subiu de novo no ar")
	# Queda rapida: puxar para baixo caindo
	var guard := 0
	while p1.velocity.y > -1.0 and guard < 90:
		await frames(1)
		guard += 1
	set_dir(p1, "down")
	var max_fall := 0.0
	for i in 30:
		await frames(1)
		max_fall = maxf(max_fall, -p1.velocity.y)
		if p1.is_on_floor():
			break
	check(max_fall > 13.0, "queda rapida: %.1f m/s (cap normal 11.5)" % max_fall)
	set_dir(p1, "neutral")
	await wait_grounded(p1, 180)

	# --- Pulo duplo acerta acima (thrust da espada) ---
	await place(p1, Vector3(0, 0.1, 0), Vector3(1, 0, 0))
	await place(p2, Vector3(0.3, 2.6, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	p2.percent = 0.0
	await press(p1, "jump")
	await frames(12)
	await press(p1, "jump")
	await frames(25)
	check(p2.percent >= 6.0, "pulo duplo: thrust acertou acima (%%=%.1f)" % p2.percent)
	await wait_grounded(p1, 180)
	await wait_grounded(p2, 180)

	# --- Dash de ombro atordoa ---
	await place(p1, Vector3(-4, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	p2.percent = 0.0
	p1.in_move = Vector2(1, 0)
	await press(p1, "dash")
	var dash_speed := 0.0
	var stunned := false
	for i in 40:
		await frames(1)
		dash_speed = maxf(dash_speed, Vector2(p1.velocity.x, p1.velocity.z).length())
		if p2.state == ST_HITSTUN and p2._hitstun > 0.3:
			stunned = true
	p1.in_move = Vector2.ZERO
	check(dash_speed > 9.0, "dash: velocidade %.1f m/s" % dash_speed)
	check(stunned and p2.percent >= 5.0, "dash de ombro: atordoou (%%=%.1f, hitstun longo)" % p2.percent)
	await frames(40)

	# --- Dano % sobe (jab) ---
	await place(p1, Vector3(-1.3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	p2.percent = 0.0
	await press(p1, "light")
	await frames(30)
	check(p2.percent >= 3.9, "leve acerta: %% do rival = %.1f" % p2.percent)

	# --- Escudo bloqueia + pushback ---
	await place(p1, Vector3(-1.3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	p2.percent = 0.0
	p2.in_shield = true
	await frames(8)
	var p2_pos_before: Vector3 = p2.global_position
	await press(p1, "light")
	await frames(30)
	var pushed: float = p2.global_position.distance_to(p2_pos_before)
	check(p2.percent == 0.0, "escudo bloqueia: %% continua 0")
	check(pushed > 0.08, "pushback do escudo: rival deslizou %.2fm" % pushed)
	p2.in_shield = false
	await frames(15)

	# --- Escudo direcional: bloqueia frente, apanha atras ---
	await place(p1, Vector3(0, 0.1, 0), Vector3(1, 0, 0))
	await place(p2, Vector3(5, 0.1, 0), Vector3(0, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p1.percent = 0.0
	p1.in_shield = true
	await frames(14) # reverencia pronta (12f)
	check(p1._sword_mode == "planted", "reverencia: espada cravada no escudo")
	set_dir(p2, "neutral")
	await press(p2, "special")
	await frames(40)
	check(p1.percent == 0.0, "escudo direcional: flecha pela frente bloqueada")
	await place(p2, Vector3(-5, 0.1, 0), Vector3(0, 0, 0))
	await wait_grounded(p2)
	set_dir(p2, "neutral")
	await press(p2, "special")
	await frames(40)
	check(p1.percent > 0.0, "escudo direcional: flecha por tras acerta (%%=%.1f)" % p1.percent)
	p1.in_shield = false
	await frames(20)

	# --- Esquivas com invencibilidade ---
	# Rolamento
	await place(p1, Vector3(-1.3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 0.0
	p2.in_move = Vector2(1, 0)
	p2.in_shield = true
	await frames(2)
	await press(p1, "light")
	await frames(30)
	check(p2.percent == 0.0, "rolamento: invencivel durante o roll")
	p2.in_shield = false
	p2.in_move = Vector2.ZERO
	await frames(20)
	# Esquiva no lugar
	await place(p1, Vector3(-1.3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	p2.percent = 0.0
	set_dir(p2, "down")
	p2.in_shield = true
	await frames(2)
	await press(p1, "light")
	await frames(30)
	check(p2.percent == 0.0, "esquiva no lugar: invencivel")
	p2.in_shield = false
	set_dir(p2, "neutral")
	await frames(20)
	# Esquiva aerea (1 por tempo no ar)
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p2)
	await press(p2, "jump")
	await frames(6)
	p2.in_shield = true
	await frames(3)
	var air_dodge_ok: bool = p2.state == ST_DODGE and p2._is_invincible()
	check(air_dodge_ok, "esquiva aerea: ativa e invencivel")
	p2.in_shield = false
	await frames(30)
	p2.in_shield = true
	await frames(3)
	check(p2.state != ST_DODGE, "esquiva aerea: so 1 por tempo no ar")
	p2.in_shield = false
	await wait_grounded(p2, 180)

	# --- Parry abre contra-ataque ---
	await place(p1, Vector3(-1.3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p1.percent = 0.0
	p2.percent = 0.0
	p1.in_light = true
	await frames(7)
	p1.in_light = false
	p2.in_shield = true # entra na janela de parry (4f) quando o jab chega
	await frames(4)
	p2.in_shield = false
	var parried: bool = p1.state == ST_HITSTUN and p1._hitstun > 0.25
	check(parried, "parry: atacante atordoado (hitstun %.2fs)" % p1._hitstun)
	check(p2.percent == 0.0, "parry: defensor sem dano")
	set_dir(p2, "neutral")
	await press(p2, "light")
	await frames(20)
	check(p1.percent > 0.0, "parry: contra-ataque conecta (%%=%.1f)" % p1.percent)
	await frames(40)

	# --- Borda: agarrar + 4 subidas + ocupacao ---
	await place(p1, Vector3(16.7, -0.4, 0), Vector3(0, 0, 0))
	p1.velocity = Vector3(-2.5, -0.5, 0)
	p1.state = ST_AIR
	var grabbed := await wait_state(p1, ST_LEDGE, 40)
	check(grabbed, "borda: agarrou a borda da plataforma")
	# Ocupacao: rival nao agarra o mesmo ponto
	await place(p2, Vector3(16.7, -0.4, 0.3), Vector3(0, 0, 0))
	p2.velocity = Vector3(-2.5, -0.5, 0)
	p2.state = ST_AIR
	await frames(18)
	check(p2.state != ST_LEDGE, "borda: ocupacao impede segundo lutador")
	await place(p2, Vector3(0, 0.1, 0), Vector3(1, 0, 0))
	# Subida normal
	p1.in_move = Vector2(-1, 0)
	var up_normal := await wait_state(p1, ST_GROUND, 60)
	check(up_normal and p1.global_position.x < 16.2, "borda: subida normal volta a plataforma")
	p1.in_move = Vector2.ZERO
	await frames(10)
	# Subida rolando
	await place(p1, Vector3(16.7, -0.4, 0), Vector3(0, 0, 0))
	p1.velocity = Vector3(-2.5, -0.5, 0)
	p1.state = ST_AIR
	await wait_state(p1, ST_LEDGE, 40)
	await press(p1, "dash")
	var up_roll := await wait_state(p1, ST_GROUND, 60)
	check(up_roll and p1.global_position.x < 15.2, "borda: subida rolando entra fundo (x=%.1f)" % p1.global_position.x)
	await frames(10)
	# Subida pulando
	await place(p1, Vector3(16.7, -0.4, 0), Vector3(0, 0, 0))
	p1.velocity = Vector3(-2.5, -0.5, 0)
	p1.state = ST_AIR
	await wait_state(p1, ST_LEDGE, 40)
	await press(p1, "jump")
	var up_jump := false
	for i in 12:
		await frames(1)
		if p1.state == ST_AIR and p1.velocity.y > 3.0:
			up_jump = true
	check(up_jump, "borda: subida pulando")
	await wait_grounded(p1, 180)
	# Subida atacando
	await place(p2, Vector3(14.6, 0.1, 0), Vector3(20, 0, 0))
	await place(p1, Vector3(16.7, -0.4, 0), Vector3(0, 0, 0))
	p1.velocity = Vector3(-2.5, -0.5, 0)
	p1.state = ST_AIR
	await wait_state(p1, ST_LEDGE, 40)
	p2.percent = 0.0
	await press(p1, "light")
	await frames(45)
	check(p2.percent > 0.0, "borda: subida atacando acerta (%%=%.1f)" % p2.percent)
	await frames(20)

	# --- Knockdown / tech / levantar atacando ---
	await place(p1, Vector3(-1.5, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 40.0
	p2.debug_launch(Vector3(0.2, 0.98, 0).normalized(), 8.0, 1.4)
	guard = 0
	while p2.global_position.y < 1.0 and guard < 60:
		await frames(1)
		guard += 1
	guard = 0
	while p2.global_position.y > 0.6 and guard < 120:
		await frames(1)
		guard += 1
	await press(p2, "shield", 3) # tech
	var teched := false
	for i in 30:
		await frames(1)
		if p2.state == ST_GETUP or p2.state == ST_GROUND:
			teched = true
		if p2.state == ST_KNOCKDOWN:
			teched = false
			break
	check(teched, "tech: levantou ao tocar o chao (sem knockdown)")
	await frames(20)
	# Sem tech: knockdown -> levantar atacando
	await place(p1, Vector3(-1.5, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p2)
	p2.percent = 40.0
	p2.debug_launch(Vector3(0.2, 0.98, 0).normalized(), 8.0, 1.4)
	var knocked := await wait_state(p2, ST_KNOCKDOWN, 160)
	check(knocked, "knockdown: caiu deitado sem tech")
	p1.percent = 0.0
	await press(p2, "light")
	await frames(40)
	check(p1.percent > 0.0, "levantar atacando: acerta (%%=%.1f)" % p1.percent)
	await frames(30)

	# --- Agarrão completo: agarrar, soco, arremesso, mash escapa ---
	await place(p1, Vector3(-1.1, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 0.0
	await press(p1, "grab")
	var grabbed_ok := await wait_state(p2, ST_GRABBED, 30)
	check(grabbed_ok, "agarrão: conectou")
	await press(p1, "light")
	await frames(10)
	check(p2.percent >= 1.9, "agarrão: soco +2%% (%%=%.1f)" % p2.percent)
	set_dir(p1, "forward")
	await frames(6)
	set_dir(p1, "neutral")
	var thrown := false
	for i in 20:
		await frames(1)
		if p2.state == ST_HITSTUN and p2.velocity.length() > 3.0:
			thrown = true
	check(thrown and p2.percent >= 10.0, "agarrão: arremesso frontal lanca (%%=%.1f)" % p2.percent)
	await wait_grounded(p2, 200)
	await frames(30)
	# Mash escapa
	await place(p1, Vector3(-1.1, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	await press(p1, "grab")
	await wait_state(p2, ST_GRABBED, 30)
	for i in 8:
		await press(p2, "light", 1)
		await frames(2)
	var escaped: bool = p2.state != ST_GRABBED
	check(escaped, "agarrão: mash escapa antes do arremesso")
	await frames(20)

	# --- Combo 1: jab1 -> jab2 -> jab3 (0%) ---
	await place(p1, Vector3(-1.3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 0.0
	p1.chain_hits = 0
	set_dir(p1, "neutral")
	await press(p1, "light")
	await frames(12)
	await press(p1, "light")
	await frames(14)
	await press(p1, "light")
	await frames(40)
	check(p1.chain_hits >= 3, "combo 1: cadeia □□□ conectou (%d hits)" % p1.chain_hits)
	check(absf(p2.percent - 15.0) < 1.0, "combo 1: dano total 15 (%%=%.1f)" % p2.percent)
	await frames(30)

	# --- Combo 2: jab1 -> jab2 -> fsmash (40%) ---
	await place(p1, Vector3(-1.3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 40.0
	p1.chain_hits = 0
	set_dir(p1, "neutral")
	await press(p1, "light")
	await frames(12)
	await press(p1, "light")
	await frames(14)
	set_dir(p1, "forward")
	await press(p1, "heavy")
	var c2_launched := false
	for i in 60:
		await frames(1)
		if p2.velocity.length() > 8.0:
			c2_launched = true
	check(p1.chain_hits >= 3 and c2_launched, "combo 2: jab,jab,fsmash lanca (%d hits)" % p1.chain_hits)
	set_dir(p1, "neutral")
	await wait_grounded(p2, 240)
	await frames(20)

	# --- Combo 5: dash -> dash attack -> fsmash (30%) ---
	await place(p1, Vector3(-4.5, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 30.0
	p1.chain_hits = 0
	p1.in_move = Vector2(1, 0)
	await press(p1, "dash")
	await frames(6)
	await press(p1, "light")
	await frames(20)
	set_dir(p1, "forward")
	await press(p1, "heavy")
	var c5 := false
	for i in 70:
		await frames(1)
		if p2.velocity.length() > 8.0:
			c5 = true
	check(p1.chain_hits >= 2 and c5, "combo 5: dash, dash attack, fsmash (%d hits)" % p1.chain_hits)
	p1.in_move = Vector2.ZERO
	set_dir(p1, "neutral")
	await wait_grounded(p2, 240)
	await frames(20)

	# --- Combo 10: pulo -> dash aereo -> fair -> aereo forte (20%, ar-ar) ---
	await place(p1, Vector3(-2.4, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(2.6, 8.0, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	p2.percent = 20.0
	p1.chain_hits = 0
	p1.in_move = Vector2(1, 0)
	await press(p1, "jump")
	await frames(12)
	await press(p1, "jump") # pulo duplo p/ altura do combo aereo
	await frames(6)
	await press(p1, "dash")
	await frames(2)
	set_dir(p1, "forward")
	await press(p1, "light")
	await frames(15)
	await press(p1, "heavy")
	await frames(55)
	check(p1.chain_hits >= 2, "combo 10: dash aereo, fair, aereo forte (%d hits)" % p1.chain_hits)
	check(p2.percent > 28.0, "combo 10: dano somou (%%=%.1f)" % p2.percent)
	p1.in_move = Vector2.ZERO
	set_dir(p1, "neutral")
	await wait_grounded(p1, 200)
	await wait_grounded(p2, 200)
	await frames(20)

	# --- Armadura: fraco nao interrompe, forte interrompe ---
	await place(p1, Vector3(0, 0.1, 0), Vector3(1, 0, 0))
	await place(p2, Vector3(-5, 0.1, 0), Vector3(0, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p1.percent = 0.0
	p2.percent = 0.0
	set_dir(p1, "forward")
	await press(p1, "heavy") # fsmash (armadura nos ativos), de costas p/ o arqueiro
	guard = 0
	while not (p1._phase == "startup" and p1._phase_t < 0.25) and guard < 80:
		await frames(1)
		guard += 1
	set_dir(p2, "neutral")
	await press(p2, "special") # flecha fraca chega nas costas durante os ativos
	await frames(22)
	check(p1.percent >= 7.5 and p1.state == ST_ATTACK, "armadura: flecha fraca acertou mas fsmash continua (P1 %%=%.1f)" % p1.percent)
	await frames(40)
	set_dir(p1, "neutral")
	# Forte interrompe
	await place(p1, Vector3(-1.5, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(1.3, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p1.percent = 0.0
	set_dir(p1, "down")
	await press(p1, "special")
	guard = 0
	while not (p1._phase == "startup" and p1._phase_t < 0.12) and guard < 60:
		await frames(1)
		guard += 1
	set_dir(p2, "down")
	await press(p2, "heavy") # dsmash forte do arqueiro chega nos ativos
	var interrupted := false
	for i in 35:
		await frames(1)
		if p1.state == ST_HITSTUN:
			interrupted = true
	check(interrupted, "armadura: golpe forte interrompe")
	set_dir(p1, "neutral")
	set_dir(p2, "neutral")
	await frames(40)

	# --- Forte destroi flecha ---
	await place(p1, Vector3(-1.7, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(1.7, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p1.percent = 0.0
	set_dir(p1, "forward")
	await press(p1, "heavy") # fsmash
	guard = 0
	while not (p1._phase == "startup" and p1._phase_t < 0.16) and guard < 80:
		await frames(1)
		guard += 1
	set_dir(p2, "neutral")
	await press(p2, "special") # flecha chega durante os ativos do fsmash
	await frames(45)
	check(p1.percent == 0.0, "forte destroi flecha: espadachim sem dano")
	set_dir(p1, "neutral")
	await frames(30)

	# --- fsmash KO 70-80% do centro; sobrevive a 60% ---
	await place(p1, Vector3(-1.3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 60.0
	set_dir(p1, "forward")
	await press(p1, "heavy")
	var max_speed := 0.0
	var max_travel := 0.0
	for i in 100:
		await frames(1)
		max_speed = maxf(max_speed, p2.velocity.length())
		max_travel = maxf(max_travel, p2.global_position.x)
	check(max_speed > 8.0, "knockback: velocidade de lancamento %.1f m/s" % max_speed)
	check(max_travel > 3.0, "knockback: rival viajou %.1fm" % max_travel)
	await wait_grounded(p2, 240)
	await frames(10)
	check(p2.stocks == 3, "fsmash a 60%% do centro: sobrevive")
	await place(p1, Vector3(-1.3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 75.0
	set_dir(p1, "forward")
	await press(p1, "heavy")
	guard = 0
	while p2.stocks == 3 and guard < 300:
		await frames(1)
		guard += 1
	check(p2.stocks == 2, "fsmash a 75%% do centro: KO (stocks 3 -> %d)" % p2.stocks)
	set_dir(p1, "neutral")

	# --- Respawn invencivel ---
	guard = 0
	while p2.is_dead_state() and guard < 240:
		await frames(1)
		guard += 1
	await frames(5)
	check(Vector2(p2.global_position.x, p2.global_position.z).length() < 4.0, "respawn no centro")
	await place(p1, p2.global_position + Vector3(-1.3, 0, 0), p2.global_position)
	await wait_grounded(p1)
	p2.percent = 0.0
	await press(p1, "light")
	await frames(25)
	check(p2.percent == 0.0, "respawn invencivel: golpe nao registra %%")
	guard = 0
	while p2.is_invincible() and guard < 300:
		await frames(1)
		guard += 1
	await place(p1, p2.global_position + Vector3(-1.3, 0, 0), p2.global_position)
	await wait_grounded(p1)
	await press(p1, "light")
	await frames(25)
	check(p2.percent > 0.0, "apos a invencibilidade o golpe registra (%%=%.1f)" % p2.percent)
	await frames(20)

	# --- Smash carregado bate mais ---
	await place(p1, Vector3(-1.3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p2.percent = 0.0
	set_dir(p1, "forward")
	await press(p1, "heavy", 30) # segura 0.5s de carga
	await frames(50)
	check(p2.percent > 25.0, "smash carregado: dano %.1f > 22 sem carga" % p2.percent)
	set_dir(p1, "neutral")
	await wait_grounded(p2, 200)
	await frames(20)

	# --- Essencia / Despertado: onda colossal x1.5 ---
	await place(p1, Vector3(-3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(0, 0.1, 0), Vector3(-1, 0, 0))
	await wait_grounded(p1)
	await wait_grounded(p2)
	p1.add_essence(100.0)
	check(p1.empowered, "essencia cheia: Despertado armado")
	p2.percent = 0.0
	set_dir(p1, "neutral")
	await press(p1, "special")
	await frames(60)
	check(absf(p2.percent - 24.0) < 0.7, "Despertado: onda colossal 16 x1.5 = 24 (%%=%.1f)" % p2.percent)
	check(not p1.empowered, "Despertado consumido apos o especial")
	await wait_grounded(p2, 200)
	await frames(20)

	# --- Cameras 1 -> 2 -> 3 -> 4 ---
	await place(p1, Vector3(-3, 0.1, 0), Vector3(0, 0, 0))
	await place(p2, Vector3(3, 0.1, 0), Vector3(0, 0, 0))
	await wait_grounded(p1)
	rig.set_level(1)
	await frames(50)
	var d1: float = rig.camera_distance_to_player()
	rig.set_level(2)
	await frames(50)
	var d2: float = rig.camera_distance_to_player()
	rig.set_level(3)
	await frames(50)
	var d3: float = rig.camera_distance_to_player()
	check(d1 > d2 and d2 > d3, "cameras: distancias L1 %.1f > L2 %.1f > L3 %.1f" % [d1, d2, d3])
	rig.set_aiming(true)
	await frames(30)
	var head: Vector3 = p1.global_position + Vector3(0, 1.62, 0)
	var fp_dist: float = rig.get_camera().global_position.distance_to(head)
	check(rig.level == 4 and fp_dist < 0.6, "camera 4 (mira FP): nos olhos (dist %.2fm)" % fp_dist)
	check(match_ref.hud._crosshair.visible, "crosshair visivel no nivel 4")
	rig.set_aiming(false)
	await frames(20)
	check(rig.level == 3, "soltar a mira volta ao nivel anterior (3)")

	# --- Mira FP acerta flecha (P1 Arqueiro) ---
	match_ref.set_player_character("arqueiro")
	await frames(8)
	p1 = match_ref.player_fighter
	p2 = match_ref.cpu_fighter
	cpu_off()
	await reset_pair()
	check(p1.char_id == "arqueiro" and p2.char_id == "espadachim", "troca: P1 Arqueiro x CPU Espadachim")
	await place(p1, Vector3(-6, 0.1, 0), Vector3(6, 0, 0))
	await place(p2, Vector3(6, 0.1, 0), Vector3(-6, 0, 0))
	await wait_grounded(p1)
	p2.percent = 0.0
	rig.set_aiming(true)
	var from_head: Vector3 = p1.global_position + Vector3(0, 1.62, 0)
	var to_chest: Vector3 = p2.global_position + Vector3(0, 1.2, 0)
	var aim_dir: Vector3 = (to_chest - from_head).normalized()
	rig._aim_yaw = atan2(aim_dir.x, aim_dir.z)
	rig._aim_pitch = asin(clampf(aim_dir.y, -1.0, 1.0))
	p1.in_aiming = true
	p1.in_aim_dir = rig.get_aim_dir()
	await press(p1, "special")
	await frames(50)
	check(p2.percent >= 7.5, "mira FP: flecha acertou (%%=%.1f)" % p2.percent)
	rig.set_aiming(false)
	p1.in_aiming = false

	# --- Anti-camper sobre refugio ---
	var refuge = match_ref.arena.refuges[0]
	await place(p1, refuge.global_position + Vector3(0, 1.15, 0), Vector3.ZERO)
	await frames(20)
	check(p1.on_refuge, "anti-camper: pousou no refugio")
	p1.percent = 0.0
	await frames(260)
	check(p1.percent >= 1.0 and p1.anticamp_warning == 2, "anti-camper: %% subiu para %.0f fora da plataforma" % p1.percent)
	await place(p1, Vector3(0, 0.1, 0), Vector3(1, 0, 0))
	await frames(20)
	check(p1.anticamp_warning == 0, "anti-camper: aviso limpa ao voltar a plataforma")

	# --- Refugio quebra com golpes ---
	var refuge2 = match_ref.arena.refuges[1]
	var rpos: Vector3 = refuge2.global_position
	await place(p1, rpos + Vector3(0, 1.15, 0), rpos + Vector3(3, 0, 3))
	await wait_grounded(p1)
	await frames(10)
	var hits := 0
	var saw_broken := false
	while not saw_broken and hits < 8:
		set_dir(p1, "down")
		await press(p1, "heavy") # dsmash corpo a corpo no refugio
		for i in 55:
			await frames(1)
			if refuge2.broken:
				saw_broken = true
				break
		hits += 1
		if not saw_broken and not p1.on_refuge:
			await place(p1, rpos + Vector3(0, 1.15, 0), rpos + Vector3(3, 0, 3))
			await wait_grounded(p1)
	check(saw_broken, "refugio quebra apos %d pesados" % hits)
	set_dir(p1, "neutral")

	# --- CPU espadachim se recupera (borda/pulo) ---
	match_ref.cpu_controller.set_physics_process(true)
	match_ref.cpu_controller.set_process(true)
	match_ref.cpu_controller.difficulty = 1
	await place(p2, Vector3(14.5, 0.1, 14.5), Vector3(0, 0, 0))
	await wait_grounded(p2)
	p2.percent = 30.0
	p2.debug_launch(Vector3(0.66, 0.55, 0.66).normalized(), 12.5, 0.9)
	var recovered := false
	guard = 0
	while guard < 600:
		await frames(1)
		guard += 1
		if p2.on_platform:
			recovered = true
			break
		if p2.stocks < 3:
			break
	check(recovered and p2.stocks == 3, "CPU espadachim se recupera: voltou sem perder stock")
	cpu_off()
	clear_inputs(p2)

	# --- Fim de partida ---
	match_ref.set_player_character("espadachim")
	await frames(8)
	p1 = match_ref.player_fighter
	p2 = match_ref.cpu_fighter
	cpu_off()
	await reset_pair()
	p2.stocks = 1
	await place(p1, Vector3(13.7, 0.1, 0), Vector3(20, 0, 0))
	await place(p2, Vector3(15, 0.1, 0), Vector3(0, 0, 0))
	await wait_grounded(p1)
	p2.percent = 130.0
	set_dir(p1, "forward")
	await press(p1, "heavy")
	guard = 0
	while not match_ref.match_over and guard < 300:
		await frames(1)
		guard += 1
	check(match_ref.match_over and match_ref._winner == p1, "fim de partida: Espadachim vence por stocks")
	check(match_ref.hud._result_panel.visible, "tela de resultado visivel")
