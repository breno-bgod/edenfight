extends Node2D

# Smoke test da migracao M1 (Godot 3 -> 4.7).
# Roda headless: godot --headless --path . res://tests/SmokeM1.tscn
# Imprime linhas SMOKE PASS/FAIL e sai com codigo 0 (ok) ou 1 (falha).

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

func collect_files(dir_path: String, ext: String, out: Array):
	var dir = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name = dir.get_next()
	while name != "":
		if dir.current_is_dir():
			if name != ".godot" and name != ".git":
				collect_files(dir_path + "/" + name, ext, out)
		elif name.ends_with(ext):
			out.append(dir_path + "/" + name)
		name = dir.get_next()
	dir.list_dir_end()

func state_name(c) -> String:
	if c == null or c.currentState == null:
		return "<null>"
	return Globals.CharacterState.keys()[c.currentState]

func run_tests():
	# 1) Parse de todos os scripts
	var scripts = []
	collect_files("res://", ".gd", scripts)
	var script_fail = 0
	for p in scripts:
		var res = load(p)
		if res == null:
			script_fail += 1
			print("SMOKE FAIL: script nao carregou: ", p)
	check(script_fail == 0, "todos os %d scripts carregam (parse ok)" % scripts.size())

	# 2) Load de todas as cenas
	var scenes = []
	collect_files("res://", ".tscn", scenes)
	var scene_fail = 0
	for p in scenes:
		if p == "res://tests/SmokeM1.tscn":
			continue
		var res = load(p)
		if res == null:
			scene_fail += 1
			print("SMOKE FAIL: cena nao carregou: ", p)
	check(scene_fail == 0, "todas as %d cenas carregam" % scenes.size())

	# 3) CharacterSelect: botao do Sandbag + getter
	var select_scene = load("res://CharacterSelect/CharacterSelect.tscn").instantiate()
	add_child(select_scene)
	await wait_frames(5)
	var buttons = []
	_find_buttons(select_scene, buttons)
	check(buttons.size() >= 1, "CharacterSelect cria botoes de personagem (%d)" % buttons.size())
	if buttons.size() >= 1:
		var b = buttons[0]
		check(b.character == "Sandbag", "botao aponta para Sandbag (character=%s)" % str(b.character))
		check(b.characterDataGetter != null, "characterDataGetter do Sandbag instanciado")
		if b.characterDataGetter != null:
			check(b.characterDataGetter.get_character_name() == "Sandbag", "getter: nome Sandbag")
			check(b.characterDataGetter.get_character_icon() != null, "getter: icone carrega")
			check(b.characterDataGetter.get_instance_path() != null, "getter: cena do personagem carrega")
	select_scene.queue_free()
	await wait_frames(3)

	# 4) Stage1: spawn fallback (2 Sandbags), game start, dados de ataque
	var stage = load("res://Stages/Stage1.tscn").instantiate()
	add_child(stage)
	await wait_frames(10)
	var chars = stage.get("characterList")
	check(chars != null and chars.size() == 2, "Stage1 spawna 2 personagens (%s)" % str(chars.size() if chars != null else -1))
	if chars == null or chars.size() != 2:
		return
	# Nota: o fallback original do World.gd entrega os controles P1 ao
	# segundo personagem spawnado (quirk pre-existente, mantido). O teste
	# dirige quem tem os controles P1.
	# Auditoria: P1/P2 resolvidos pelos controles (o quirk de
	# controles trocados do fallback foi corrigido no World.gd)
	var p1 = chars[0] if chars[0].attack == "Attack1" else chars[1]
	var p2 = chars[1] if p1 == chars[0] else chars[0]
	check(p1.attackData != null and p1.attackData.has("JAB1_neutral"), "attackData do P1 carregado do JSON")
	if p1.attackData != null and p1.attackData.has("JAB1_neutral"):
		# Auditoria: P1 do fallback e o Knight (jab1 = 3.5 no JSON dele)
		check(abs(p1.attackData["JAB1_neutral"]["damage_1"] - 3.5) < 0.001, "JAB1_neutral damage_1 == 3.5 (JSON do Knight)")
		check(int(p1.attackData["JAB1_neutral"]["launchAngle_1"]) == 361, "JAB1_neutral launchAngle_1 == 361 (Sakurai)")

	# espera o game start (timer de 180 frames -> start_game -> GROUND)
	var waited = 0
	while (p1.currentState == null or p1.currentState == Globals.CharacterState.GAMESTART) and waited < 500:
		await wait_frames(10)
		waited += 10
	check(p1.currentState != Globals.CharacterState.GAMESTART, "game start conclui (estado=%s)" % state_name(p1))
	await wait_frames(30)
	check(p1.currentState == Globals.CharacterState.GROUND, "P1 pousa e fica em GROUND (estado=%s)" % state_name(p1))

	# 5) Movimento: andar para a direita
	var x0 = p1.global_position.x
	Input.action_press("Right1")
	await wait_frames(30)
	Input.action_release("Right1")
	check(p1.global_position.x > x0 + 20.0, "P1 anda para a direita (dx=%.1f)" % (p1.global_position.x - x0))
	await wait_frames(20)

	# 6) Pulo: sobe e pousa
	var y0 = p1.global_position.y
	Input.action_press("Jump1")
	await wait_frames(3)
	Input.action_release("Jump1")
	var min_y = y0
	var saw_air = false
	for i in 90:
		await wait_frames(1)
		min_y = min(min_y, p1.global_position.y)
		if p1.currentState == Globals.CharacterState.AIR:
			saw_air = true
	check(saw_air, "P1 entra em AIR ao pular")
	check(min_y < y0 - 30.0, "P1 sobe no pulo (dy=%.1f)" % (y0 - min_y))
	check(p1.currentState == Globals.CharacterState.GROUND, "P1 pousa de volta em GROUND")

	# 7) Ataque no chao (jab) sem alvo
	Input.action_press("Attack1")
	await wait_frames(3)
	Input.action_release("Attack1")
	var saw_attack = false
	for i in 40:
		await wait_frames(1)
		if p1.currentState == Globals.CharacterState.ATTACKGROUND:
			saw_attack = true
	check(saw_attack, "P1 entra em ATTACKGROUND ao atacar")
	await wait_frames(30)
	check(p1.currentState == Globals.CharacterState.GROUND, "P1 volta a GROUND apos o jab")

	# 8) Combate: jab acerta o P2 -> % sobe / hitstun
	# reposiciona os dois perto do centro do palco, longe das bordas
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
	# vira o P1 para a direita (turnaround leva alguns frames)
	Input.action_press("Right1")
	await wait_frames(15)
	Input.action_release("Right1")
	await wait_frames(15)
	# coloca o P2 logo a frente do P1, ja virado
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
	var hit = false
	for i in 60:
		await wait_frames(1)
		if p2.damagePercent > dmg0 or p2.currentState == Globals.CharacterState.HITSTUNGROUND or p2.currentState == Globals.CharacterState.HITSTUNAIR:
			hit = true
			break
	check(hit, "jab do P1 acerta o P2 (%% %.1f -> %.1f, estado P2=%s)" % [dmg0, p2.damagePercent, state_name(p2)])

	# 9) Escudo (espera o P1 voltar a GROUND apos o combate)
	var guard2 = 0
	while p1.currentState != Globals.CharacterState.GROUND and guard2 < 200:
		await wait_frames(5)
		guard2 += 5
	Input.action_press("Shield1")
	var saw_shield = false
	for i in 20:
		await wait_frames(1)
		if p1.currentState == Globals.CharacterState.SHIELD:
			saw_shield = true
	Input.action_release("Shield1")
	check(saw_shield, "P1 entra em SHIELD")
	Input.action_release("Shield1")
	await wait_frames(20)

	# 10) Especial no chao
	Input.action_press("Special1")
	await wait_frames(3)
	Input.action_release("Special1")
	var saw_special = false
	for i in 40:
		await wait_frames(1)
		if p1.currentState == Globals.CharacterState.SPECIALGROUND:
			saw_special = true
	check(saw_special, "P1 entra em SPECIALGROUND ao usar especial")
	var guard3 = 0
	while p1.currentState != Globals.CharacterState.GROUND and guard3 < 300:
		await wait_frames(5)
		guard3 += 5
	check(p1.currentState == Globals.CharacterState.GROUND, "P1 volta a GROUND apos o especial")

	stage.queue_free()
	await wait_frames(3)

	# 11) Fluxo da tela de selecao: Globals.setup_characters com stub
	var stub = StubChar.new()
	var spawned = Globals.setup_characters([stub])
	check(spawned.size() == 1, "setup_characters instancia 1 personagem")
	if spawned.size() == 1:
		var c = spawned[0]
		add_child(c)
		await wait_frames(5)
		check(c.characterName == "Sandbag", "personagem do fluxo de selecao e Sandbag")
		check(c.attackData != null and c.attackData.has("JAB1_neutral"), "attackData carrega no fluxo de selecao")
		check(c.up == "Up1" and c.attack == "Attack1", "controles P1 aplicados pelo fluxo de selecao")
		c.queue_free()
		await wait_frames(3)

func _find_buttons(node: Node, out: Array):
	if node.get_script() != null and node.get_script().resource_path == "res://CharacterSelect/CharacterButton.gd":
		out.append(node)
	for child in node.get_children():
		_find_buttons(child, out)
