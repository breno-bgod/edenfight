extends Node3D
# Match3D — partida do Coliseu 3D (Duelo de Candidatos 1v1).
# Monta arena, lutadores, camera, HUD e controladores; cuida da
# selecao de personagem (1 = Espadachim Colossal, 2 = Arqueiro),
# contagem, cronometro, ring-outs, respawn, resultado e revanche.
# Cena: Coliseu3D/Coliseu3D.tscn (rode com F6 no editor).

const ArenaScript = preload("res://Coliseu3D/Arena3D.gd")
const VeloraScript = preload("res://Coliseu3D/VeloraVisuals.gd")
const FighterScript = preload("res://Coliseu3D/Fighter3D.gd")
const CameraRigScript = preload("res://Coliseu3D/CameraRig3D.gd")
const CPUControllerScript = preload("res://Coliseu3D/CPUController3D.gd")
const PlayerInputScript = preload("res://Coliseu3D/PlayerInput3D.gd")
const HUDScript = preload("res://Coliseu3D/HUD3D.gd")

const MATCH_TIME := 300.0
const CHAR_NAMES := {"espadachim": "Espadachim Colossal", "arqueiro": "Arqueiro"}

var arena = null
var player_fighter = null
var cpu_fighter = null
var camera_rig = null
var hud = null
var cpu_controller = null
var player_input = null

var player_char := "espadachim"
var time_left := MATCH_TIME
var match_over := false
var paused := false
var _countdown := 0.0
var _countdown_step := -1
var _winner = null
var _respawn_timers := {}
var _center_clear_t := 0.0


func _ready() -> void:
	arena = ArenaScript.new()
	arena.name = "Arena"
	add_child(arena)
	var velora = VeloraScript.new()
	velora.name = "VeloraVisuals"
	add_child(velora)
	velora.setup(arena)
	camera_rig = CameraRigScript.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	hud = HUDScript.new()
	hud.name = "HUD"
	hud.match_ref = self
	add_child(hud)
	player_input = PlayerInputScript.new()
	player_input.name = "PlayerInput"
	add_child(player_input)
	cpu_controller = CPUControllerScript.new()
	cpu_controller.name = "CPUController"
	add_child(cpu_controller)
	_spawn_fighters()
	start_match()


func _spawn_fighters() -> void:
	if player_fighter != null:
		player_fighter.queue_free()
	if cpu_fighter != null:
		cpu_fighter.queue_free()
	player_fighter = FighterScript.new()
	player_fighter.name = "PlayerFighter"
	add_child(player_fighter)
	player_fighter.setup(arena, player_char, self)
	cpu_fighter = FighterScript.new()
	cpu_fighter.name = "CPUFighter"
	add_child(cpu_fighter)
	cpu_fighter.setup(arena, "arqueiro" if player_char == "espadachim" else "espadachim", self)
	player_fighter.opponent = cpu_fighter
	cpu_fighter.opponent = player_fighter
	player_input.setup(player_fighter, self)
	cpu_controller.setup(cpu_fighter, player_fighter, arena, 1)
	camera_rig.setup(player_fighter, cpu_fighter)


func start_match() -> void:
	match_over = false
	_winner = null
	time_left = MATCH_TIME
	_respawn_timers.clear()
	player_fighter.reset_for_match(arena.spawn_p1, arena.spawn_p2)
	cpu_fighter.reset_for_match(arena.spawn_p2, arena.spawn_p1)
	player_fighter.control_locked = true
	cpu_fighter.control_locked = true
	arena.restore_refuges()
	hud.hide_result()
	_countdown = 2.4
	_countdown_step = -1


func _physics_process(delta: float) -> void:
	if paused:
		return
	_center_clear_t = maxf(0.0, _center_clear_t - delta)
	if _center_clear_t <= 0.0 and _countdown <= 0.0 and not match_over:
		hud.show_center_text("")
	if _countdown > 0.0:
		_countdown -= delta
		var step := int(ceil(_countdown / 0.8))
		if step != _countdown_step:
			_countdown_step = step
			hud.show_center_text(str(step) if step > 0 else "")
		hud.show_select(player_char, CHAR_NAMES)
		if _countdown <= 0.0:
			hud.hide_select()
			hud.show_center_text("LUTEM!")
			_center_clear_t = 0.7
			player_fighter.control_locked = false
			cpu_fighter.control_locked = false
		return
	if not match_over:
		time_left -= delta
		if time_left <= 0.0:
			time_left = 0.0
			_decide_by_time()
	# Ring-outs e respawns
	for f in [player_fighter, cpu_fighter]:
		if f.alive:
			f.check_ringout()
		if _respawn_timers.has(f):
			_respawn_timers[f] -= delta
			if _respawn_timers[f] <= 0.0:
				_respawn_timers.erase(f)
				f.start_respawn(Vector3(0, 4.5, 0))
	# Mira em primeira pessoa segue o input do jogador (arqueiro)
	if camera_rig != null and player_input != null and player_fighter.char_id == "arqueiro":
		camera_rig.set_aiming(player_input.aiming)


func _decide_by_time() -> void:
	var winner = null
	if player_fighter.stocks != cpu_fighter.stocks:
		winner = player_fighter if player_fighter.stocks > cpu_fighter.stocks else cpu_fighter
	elif not is_equal_approx(player_fighter.percent, cpu_fighter.percent):
		winner = player_fighter if player_fighter.percent < cpu_fighter.percent else cpu_fighter
	_end_match(winner, "Tempo esgotado")


# ------------------------------------------------------------------ eventos dos lutadores

func on_fighter_defeated(fighter) -> void:
	fighter.stat_ringouts += 1
	arena.restore_refuges()
	fighter.stocks -= 1
	if fighter.stocks <= 0:
		var winner = cpu_fighter if fighter == player_fighter else player_fighter
		_end_match(winner, "Stocks esgotados")
		return
	if not match_over:
		hud.show_center_text("RING-OUT!")
		_center_clear_t = 0.8
	_respawn_timers[fighter] = 1.1


func _end_match(winner, reason: String) -> void:
	if match_over:
		return
	match_over = true
	_winner = winner
	player_fighter.control_locked = true
	cpu_fighter.control_locked = true
	hud.show_center_text("")
	var title := "EMPATE"
	if winner != null:
		title = "%s VENCE!" % winner.display_name.to_upper()
	var body := "%s\n\nDano causado — %s: %d | %s: %d\nRing-outs — %s: %d | %s: %d\nMaior lancamento: %.1f m/s\n\nR = revanche | 1/2 = trocar de personagem" % [
		reason,
		player_fighter.display_name, int(round(player_fighter.stat_damage_dealt)),
		cpu_fighter.display_name, int(round(cpu_fighter.stat_damage_dealt)),
		player_fighter.display_name, player_fighter.stat_ringouts,
		cpu_fighter.display_name, cpu_fighter.stat_ringouts,
		maxf(player_fighter.stat_max_launch, cpu_fighter.stat_max_launch),
	]
	hud.show_result(title, body)
	if winner != null and winner.alive:
		winner._play_clip("Cheering")


# ------------------------------------------------------------------ camera (para PlayerInput/Fighter)

func camera_relative_dir(move: Vector2) -> Vector3:
	var yaw := camera_yaw()
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := fwd.cross(Vector3.UP).normalized()
	var d := right * move.x + fwd * move.y
	if d.length() > 1.0:
		d = d.normalized()
	return d


func camera_yaw() -> float:
	return camera_rig.get_move_yaw() if camera_rig != null else 0.0


func aim_direction() -> Vector3:
	return camera_rig.get_aim_dir() if camera_rig != null else Vector3(1, 0, 0)


# ------------------------------------------------------------------ comandos

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				set_player_character("espadachim")
			KEY_2:
				set_player_character("arqueiro")
			KEY_R:
				request_rematch()
			KEY_P, KEY_ESCAPE:
				toggle_pause()
			KEY_H:
				toggle_help()
			KEY_F3:
				toggle_cpu()
			KEY_F4:
				cycle_difficulty()
			KEY_C:
				camera_rig.cycle_level()
			KEY_BRACKETLEFT:
				camera_rig.adjust_fov(-5.0)
				on_fov_changed(camera_rig.fov)
			KEY_BRACKETRIGHT:
				camera_rig.adjust_fov(5.0)
				on_fov_changed(camera_rig.fov)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_rig.zoom_by(1.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_rig.zoom_by(-1.0)
	if event is InputEventMouseMotion and player_input != null and player_input.aiming:
		camera_rig.orbit_by(-event.relative.x * 0.004, -event.relative.y * 0.004)


func request_rematch() -> void:
	if match_over:
		start_match()


func set_player_character(char_id: String) -> void:
	if char_id == player_char:
		return
	player_char = char_id
	_spawn_fighters()
	start_match()


func toggle_cpu() -> void:
	cpu_controller.set_process(not cpu_controller.is_processing())
	cpu_controller.set_physics_process(not cpu_controller.is_physics_processing())
	if not cpu_controller.is_physics_processing():
		cpu_fighter.in_move_world = true
		cpu_fighter.in_move = Vector2.ZERO
		cpu_fighter.in_jump = false
		cpu_fighter.in_light = false
		cpu_fighter.in_heavy = false
		cpu_fighter.in_special = false
		cpu_fighter.in_shield = false
		cpu_fighter.in_dash = false
		cpu_fighter.in_grab = false


func cycle_difficulty() -> void:
	cpu_controller.difficulty = (cpu_controller.difficulty + 1) % 3


func cpu_status_text() -> String:
	if not cpu_controller.is_physics_processing():
		return "CPU desligada (F3 liga) — treino"
	var names := ["Facil", "Normal", "Dificil"]
	return "CPU: %s (F4 troca, F3 desliga)" % names[cpu_controller.difficulty]


func toggle_help() -> void:
	hud.toggle_help()


func toggle_pause() -> void:
	paused = not paused
	get_tree().paused = paused
	hud.set_paused(paused)


func on_fov_changed(fov: float) -> void:
	hud.flash_fov(fov)
