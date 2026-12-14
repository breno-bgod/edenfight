extends Node

# CPU de teste do Eden Fight (etapa mecanicas/fisica).
# Oponente simples para testar mecanicas sozinho: aproxima/recua por
# faixa de distancia, jab/tilt/smash por alcance, escudo ocasional,
# recovery basico (drift + double jump + upspecial) e DI para o palco.
# Base do modo arcade futuro. Dificuldade por constantes:
# tempo de reacao (frames), taxa de erro e chance de escudo.

var cpu = null
var opponent = null

var reactionFrames = 11
var mistakeRate = 0.15
var shieldChance = 0.35

var _tick = 0
var _held = {}          # acao -> frames restantes segurando
var _press_queue = []   # [acao, atraso_frames]
var _shield_hold = 0
var _ledge_wait = -1
var _combo_step = 0
var _combo_timer = 0
var _rng = RandomNumberGenerator.new()

const STAGE_LEFT = 30.0
const STAGE_RIGHT = 1186.0
const STAGE_TOP = 448.0
const STAGE_CENTER = 608.0

func setup(cpu_character, opponent_character):
	cpu = cpu_character
	opponent = opponent_character
	_rng.randomize()

func set_difficulty(level: int):
	match level:
		0:
			reactionFrames = 20
			mistakeRate = 0.30
			shieldChance = 0.15
		2:
			reactionFrames = 6
			mistakeRate = 0.05
			shieldChance = 0.55
		_:
			reactionFrames = 11
			mistakeRate = 0.15
			shieldChance = 0.35

func shutdown():
	_release_all()

func _physics_process(_delta):
	if cpu == null or opponent == null or !is_instance_valid(cpu) or !is_instance_valid(opponent):
		return
	_process_holds()
	_process_queue()
	_tick += 1
	# Recovery e DI rodam todo frame (precisam de precisao)
	if _is_offstage() or cpu.currentState == Globals.CharacterState.HITSTUNAIR:
		_recovery_and_di()
		return
	if cpu.currentState == Globals.CharacterState.EDGE:
		_ledge_logic()
		return
	_ledge_wait = -1
	if _combo_timer > 0:
		_combo_timer -= 1
		if _combo_timer == 0 and _combo_step > 0:
			_tap("attack")
			_combo_step -= 1
			if _combo_step > 0:
				_combo_timer = 12
	if _shield_hold > 0:
		_shield_hold -= 1
		if _shield_hold == 0:
			_release("shield")
		return
	if _tick % reactionFrames != 0:
		return
	_decide()

func _decide():
	if _rng.randf() < mistakeRate:
		return
	var dx = opponent.global_position.x - cpu.global_position.x
	var adx = absf(dx)
	var dir = "right" if dx > 0 else "left"
	var grounded = cpu.currentState == Globals.CharacterState.GROUND
	# Escudo ocasional contra ataque proximo
	var opp_attacking = opponent.currentState in [
		Globals.CharacterState.ATTACKGROUND, Globals.CharacterState.ATTACKAIR,
		Globals.CharacterState.SPECIALGROUND, Globals.CharacterState.SPECIALAIR]
	if grounded and opp_attacking and adx < 150.0 and _rng.randf() < shieldChance:
		_hold("shield", _rng.randi_range(14, 26))
		_shield_hold = _held["shield"]
		return
	if !grounded:
		# No ar sobre o palco: deriva para o oponente e ataca perto
		_hold(dir, reactionFrames + 2)
		if adx < 90.0 and absf(opponent.global_position.y - cpu.global_position.y) < 80.0:
			_tap("attack")
		return
	# Chao: faixas de distancia
	if opponent.damagePercent >= 75.0 and adx < 95.0:
		_fsmash(dir)
	elif adx < 58.0:
		# Jab (as vezes combo completo)
		_tap("attack")
		if _rng.randf() < 0.5:
			_combo_step = 2
			_combo_timer = 12
	elif adx < 120.0:
		_ftilt(dir)
	elif adx < 200.0:
		if _rng.randf() < 0.35:
			_hold(dir, 16)
			_press_queue.append(["attack", 10])  # dash attack
		else:
			_hold(dir, reactionFrames + 4)
	else:
		_hold(dir, reactionFrames + 4)

func _is_offstage() -> bool:
	return cpu.global_position.x < STAGE_LEFT - 10.0 or cpu.global_position.x > STAGE_RIGHT + 10.0 or cpu.global_position.y > STAGE_TOP + 140.0

func _recovery_and_di():
	var toward_center = "right" if cpu.global_position.x < STAGE_CENTER else "left"
	_hold(toward_center, 3)
	# DI: lancado para fora, segura para o palco e para cima
	if cpu.currentState == Globals.CharacterState.HITSTUNAIR and cpu.disableInput:
		_hold("up", 3)
		return
	if cpu.currentState == Globals.CharacterState.EDGE or cpu.currentState == Globals.CharacterState.EDGEGETUP:
		return
	var ledge_x = STAGE_LEFT if cpu.global_position.x < STAGE_CENTER else STAGE_RIGHT
	var below_ledge = cpu.global_position.y > STAGE_TOP + 30.0
	# Double jump quando caindo abaixo da altura da borda
	if cpu.velocity.y > 120.0 and below_ledge and cpu.jumpCount < cpu.availabelJumps:
		_tap("jump")
		return
	# Upspecial quando abaixo da borda e perto na horizontal
	if below_ledge and cpu.jumpCount >= cpu.availabelJumps and absf(cpu.global_position.x - ledge_x) < 300.0:
		_press_queue.append(["up", 0])
		_press_queue.append(["special", 1])
		_press_queue.append(["_release_up", 4])

func _ledge_logic():
	if _ledge_wait < 0:
		_ledge_wait = _rng.randi_range(18, 48)
		return
	_ledge_wait -= 1
	if _ledge_wait > 0:
		return
	_ledge_wait = -1
	var toward_stage = "right" if cpu.global_position.x < STAGE_CENTER else "left"
	var roll = _rng.randf()
	if roll < 0.40:
		_tap(toward_stage)          # subida normal
	elif roll < 0.65:
		_tap("shield")              # subida com roll
	elif roll < 0.85:
		_tap("attack")              # subida com ataque
	else:
		_tap("jump")                # subida com pulo

# --- entrada simulada (mesmas acoes que um jogador usaria) ---

func _action(what: String) -> String:
	return cpu.get(what)

func _tap(what: String):
	Input.action_press(_action(what))
	_press_queue.append(["_release_" + what, 2])

func _hold(what: String, frames: int):
	Input.action_press(_action(what))
	_held[what] = frames

func _release(what: String):
	Input.action_release(_action(what))
	_held.erase(what)

func _release_all():
	for what in ["left", "right", "up", "down", "jump", "attack", "shield", "grab", "special"]:
		if cpu != null:
			Input.action_release(_action(what))
	_held.clear()
	_press_queue.clear()

func _process_holds():
	var done = []
	for what in _held:
		_held[what] -= 1
		if _held[what] <= 0:
			done.append(what)
	for what in done:
		_release(what)

func _process_queue():
	var i = 0
	while i < _press_queue.size():
		var item = _press_queue[i]
		if item[1] > 0:
			item[1] -= 1
			i += 1
		else:
			_press_queue.remove_at(i)
			var what = item[0]
			if what.begins_with("_release_"):
				_release(what.substr(9))
			else:
				_tap(what)

func _fsmash(dir: String):
	# Direcao + ataque no mesmo frame = smash
	Input.action_press(_action(dir))
	Input.action_press(_action("attack"))
	_press_queue.append(["_release_attack", 3])
	_press_queue.append(["_release_" + dir, 4])

func _ftilt(dir: String):
	# Segura a direcao alem da janela de smash, depois ataca = tilt
	_hold(dir, 14)
	_press_queue.append(["attack", 7])
