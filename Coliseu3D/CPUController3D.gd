extends Node
# CPUController3D — oponente de CPU do Coliseu (joga com Espadachim e
# Arqueiro). Escreve as entradas in_* do lutador (mesma interface do
# jogador), incluindo in_attack_dir e in_move_world. Dificuldade por
# tempo de reacao: 20/11/6 frames (facil/normal/dificil).

var fighter = null
var opponent = null
var arena = null
var difficulty := 1 # 0 facil, 1 normal, 2 dificil

var _react := 0.0
var _plan_t := 0.0
var _action := ""
var _action_t := 0.0
var _rng := RandomNumberGenerator.new()
var _hold := {}

const REACTION := [0.34, 0.19, 0.1]


func setup(p_fighter, p_opponent, p_arena, p_difficulty: int) -> void:
	fighter = p_fighter
	opponent = p_opponent
	arena = p_arena
	difficulty = p_difficulty
	_rng.randomize()


func _physics_process(delta: float) -> void:
	if fighter == null or opponent == null or not fighter.alive:
		return
	_react -= delta
	_action_t -= delta
	_clear_inputs()
	# Segura botoes por alguns frames (carga de smash etc.)
	for key in _hold.keys():
		_hold[key] -= delta
		if _hold[key] <= 0.0:
			_hold.erase(key)
	_apply_hold()
	# Recuperacao tem prioridade maxima
	if _needs_recovery():
		_recover(delta)
		return
	if fighter.state == FighterState.LEDGE:
		_ledge_choice()
		return
	if fighter.state == FighterState.KNOCKDOWN:
		if _rng.randf() < 0.5:
			fighter.in_light = true
		else:
			fighter.in_jump = true
		return
	if fighter.state == FighterState.GRAB:
		fighter.in_attack_dir = ["forward", "up", "down"][_rng.randi() % 3]
		if _rng.randf() < 0.4:
			fighter.in_light = true
		return
	if fighter.state == FighterState.GRABBED:
		fighter.in_light = _rng.randf() < 0.7
		fighter.in_jump = _rng.randf() < 0.5
		return
	# Defesa reativa (parry/escudo/esquiva) conforme dificuldade
	if _react <= 0.0 and _opponent_threatening():
		_react = REACTION[difficulty]
		var roll := _rng.randf()
		if roll < 0.45:
			fighter.in_shield = true
			_hold["shield"] = 0.25
			return
		elif roll < 0.6:
			fighter.in_shield = true
			fighter.in_attack_dir = "down"
			_hold["shield"] = 0.1
			return
		elif roll < 0.75:
			fighter.in_dash = true
			_set_move_dir(-_to_opponent())
			return
	if _action_t > 0.0:
		_execute_action(delta)
		return
	_plan()


class FighterState:
	const GROUND := 0
	const AIR := 1
	const ATTACK := 2
	const HITSTUN := 3
	const SHIELD := 4
	const SHIELD_ENTER := 5
	const SHIELDSTUN := 6
	const DASH := 7
	const DODGE := 8
	const LEDGE := 9
	const LEDGE_GETUP := 10
	const KNOCKDOWN := 11
	const GETUP := 12
	const GRAB := 13
	const GRABBED := 14
	const THROW := 15
	const LANDLAG := 16
	const SKID := 17
	const TAUNT := 18
	const DEAD := 19
	const RESPAWN := 20


func _clear_inputs() -> void:
	fighter.in_jump = false
	fighter.in_light = false
	fighter.in_heavy = false
	fighter.in_special = false
	fighter.in_shield = false
	fighter.in_dash = false
	fighter.in_grab = false
	fighter.in_taunt = false
	fighter.in_aiming = false
	fighter.in_move = Vector2.ZERO
	fighter.in_move_world = true
	fighter.in_attack_dir = "neutral"


func _apply_hold() -> void:
	if _hold.has("shield"):
		fighter.in_shield = true
	if _hold.has("heavy"):
		fighter.in_heavy = true
	if _hold.has("special"):
		fighter.in_special = true


func _set_move_dir(dir: Vector3) -> void:
	fighter.in_move = Vector2(dir.x, dir.z)


func _to_opponent() -> Vector3:
	var d: Vector3 = opponent.global_position - fighter.global_position
	d.y = 0
	return d.normalized() if d.length() > 0.05 else fighter.facing_dir()


func _dist() -> float:
	return fighter.global_position.distance_to(opponent.global_position)


func _needs_recovery() -> bool:
	if fighter.state != FighterState.AIR and fighter.state != FighterState.HITSTUN:
		return false
	var p: Vector3 = fighter.global_position
	var outside := absf(p.x) > 15.5 or absf(p.z) > 15.5
	return outside or p.y < -0.5


func _recover(_delta: float) -> void:
	var p: Vector3 = fighter.global_position
	# Mira a borda mais proxima / centro
	var target := Vector3(clampf(p.x, -15.0, 15.0), 0, clampf(p.z, -15.0, 15.0))
	var dir: Vector3 = target - p
	dir.y = 0
	if dir.length() > 0.1:
		dir = dir.normalized()
	_set_move_dir(dir)
	fighter.set_facing(dir)
	if fighter.state == FighterState.AIR:
		if fighter.velocity.y < -2.0:
			if fighter._jumps_left > 0:
				fighter.in_jump = true
			else:
				fighter.in_special = true
				fighter.in_attack_dir = "up"


func _ledge_choice() -> void:
	var r := _rng.randf()
	if r < 0.35:
		fighter.in_light = true
	elif r < 0.6:
		fighter.in_jump = true
	elif r < 0.8:
		fighter.in_dash = true
	else:
		var inward: Vector3 = fighter._ledge.get("inward", Vector3.ZERO)
		_set_move_dir(inward)


func _opponent_threatening() -> bool:
	if opponent.state == FighterState.ATTACK and _dist() < 3.2:
		return true
	# Flecha a caminho
	for a in get_tree().get_nodes_in_group("arrow"):
		if a.owner_fighter == opponent:
			var to_me: Vector3 = fighter.global_position - a.global_position
			if a.velocity.normalized().dot(to_me.normalized()) > 0.85 and to_me.length() < 9.0:
				return true
	return false


func _plan() -> void:
	var d := _dist()
	var swordsman: bool = fighter.is_swordsman
	if swordsman:
		if d > 5.0:
			_action = "approach"
			_action_t = 0.5
		elif d > 2.2:
			var r := _rng.randf()
			if r < 0.45:
				_action = "shoulder_dash"
			elif r < 0.7:
				_action = "charge_slash"
			else:
				_action = "approach"
			_action_t = 0.4
		else:
			var r := _rng.randf()
			if opponent.percent > 62.0 and r < 0.4:
				_action = "fsmash"
				_hold["heavy"] = 0.25
			elif r < 0.55:
				_action = "jab_chain"
			elif r < 0.7:
				_action = "grab"
			elif r < 0.85:
				_action = "planted_wave"
			else:
				_action = "shield_exit"
			_action_t = 0.45
	else:
		if d < 2.4:
			var r := _rng.randf()
			if r < 0.4:
				_action = "roll_away"
			elif r < 0.7:
				_action = "jab_chain"
			else:
				_action = "dash_shot"
			_action_t = 0.35
		elif d < 7.0:
			var r := _rng.randf()
			if r < 0.5:
				_action = "arrow"
			elif r < 0.75:
				_action = "charged_arrow"
				_hold["heavy"] = 0.3
			else:
				_action = "approach"
			_action_t = 0.4
		else:
			_action = "arrow"
			_action_t = 0.3
	_execute_action(0.0)


func _execute_action(_delta: float) -> void:
	var to_opp := _to_opponent()
	match _action:
		"approach":
			_set_move_dir(to_opp)
			fighter.set_facing(to_opp)
		"shoulder_dash":
			_set_move_dir(to_opp)
			fighter.set_facing(to_opp)
			fighter.in_dash = true
			_action_t = 0.0
		"charge_slash":
			fighter.set_facing(to_opp)
			_set_move_dir(to_opp)
			fighter.in_special = true
			_hold["special"] = 0.45
			_action_t = 0.0
		"jab_chain":
			fighter.set_facing(to_opp)
			fighter.in_light = true
			fighter.in_attack_dir = "neutral"
		"fsmash":
			fighter.set_facing(to_opp)
			fighter.in_heavy = true
			fighter.in_attack_dir = "forward"
		"grab":
			fighter.set_facing(to_opp)
			fighter.in_grab = true
			_action_t = 0.0
		"planted_wave":
			fighter.set_facing(to_opp)
			fighter.in_special = true
			fighter.in_attack_dir = "down"
			_action_t = 0.0
		"shield_exit":
			fighter.set_facing(to_opp)
			fighter.in_shield = true
			_hold["shield"] = 0.2
			_hold["heavy"] = 0.3
			fighter.in_attack_dir = "up"
			_action_t = 0.0
		"arrow":
			fighter.set_facing(to_opp)
			fighter.in_special = true
			fighter.in_attack_dir = "neutral"
			_action_t = 0.0
		"charged_arrow":
			fighter.set_facing(to_opp)
			fighter.in_heavy = true
			fighter.in_attack_dir = "forward"
		"dash_shot":
			fighter.set_facing(to_opp)
			fighter.in_special = true
			fighter.in_attack_dir = "forward"
			_action_t = 0.0
		"roll_away":
			_set_move_dir(-to_opp)
			fighter.in_shield = true
			_action_t = 0.0
