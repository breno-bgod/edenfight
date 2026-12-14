extends Node2D

# Laboratorio de mecanicas do Eden Fight (etapa mecanicas/fisica).
# Ferramentas de teste para medir sensacao com numeros:
#   F1 = visualizador de hitbox/hurtbox (circulos em tempo real)
#   F2 = painel de laboratorio (frame do golpe, % e lancamento do ultimo hit)
#   F3 = CPU de teste no jogador 2 (liga/desliga)
# Tudo desligado por padrao; nao interfere no jogo normal.

var hitboxViewer = false
var labText = false
var cpuEnabled = false
var cpuNode = null
var drawnShapes = 0

var _layer: CanvasLayer
var _label: Label
var _hint: Label

func _ready():
	z_index = 1000
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_label = Label.new()
	_label.position = Vector2(12, 44)
	_label.add_theme_font_size_override("font_size", 15)
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	_label.visible = false
	_layer.add_child(_label)
	_hint = Label.new()
	_hint.position = Vector2(12, 12)
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_hint.add_theme_constant_override("shadow_offset_x", 1)
	_hint.add_theme_constant_override("shadow_offset_y", 1)
	_hint.text = "LAB: F1 hitboxes | F2 dados | F3 CPU"
	_hint.visible = false
	_layer.add_child(_hint)
	if Globals.cpu_enabled:
		set_cpu(true)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and !event.echo:
		match event.keycode:
			KEY_F1:
				set_hitbox_viewer(!hitboxViewer)
			KEY_F2:
				set_lab_text(!labText)
			KEY_F3:
				set_cpu(!cpuEnabled)

func set_hitbox_viewer(on: bool):
	hitboxViewer = on
	_hint.visible = hitboxViewer or labText or cpuEnabled
	queue_redraw()

func set_lab_text(on: bool):
	labText = on
	_label.visible = on
	_hint.visible = hitboxViewer or labText or cpuEnabled

func set_cpu(on: bool):
	cpuEnabled = on
	Globals.cpu_enabled = on
	_hint.visible = hitboxViewer or labText or cpuEnabled
	if on and cpuNode == null:
		var stage = Globals.currentStage
		if stage != null and stage.characterList.size() >= 2:
			cpuNode = preload("res://Stages/CpuController.gd").new()
			add_child(cpuNode)
			cpuNode.setup(stage.characterList[1], stage.characterList[0])
			cpuNode.set_difficulty(Globals.cpu_difficulty)
	elif !on and cpuNode != null:
		cpuNode.shutdown()
		cpuNode.queue_free()
		cpuNode = null

func _physics_process(_delta):
	if hitboxViewer:
		queue_redraw()
	if labText:
		_label.text = _lab_text()

func _lab_text() -> String:
	var lines = []
	for c in Globals.charactersInGame:
		if !is_instance_valid(c):
			continue
		var frame_now = Engine.get_physics_frames()
		var atk_frame = frame_now - c.labAttackStartFrame
		var phase = "-"
		if c.labAttackLengthFrames > 0 and atk_frame <= c.labAttackLengthFrames:
			phase = "ativo" if _any_hitbox_active(c) else ("startup" if atk_frame < c.labAttackLengthFrames * 0.4 else "recovery")
		lines.append("%s [%s] %%=%.1f ess=%.0f vel=(%.0f,%.0f)" % [
			c.characterName, Globals.CharacterState.keys()[c.currentState],
			c.damagePercent, c.essence, c.velocity.x, c.velocity.y])
		lines.append("  golpe: %s f=%d/%d %s | ultimo hit: %%=%.1f lanc=%.0f px/s" % [
			c.labAttackName, mini(atk_frame, c.labAttackLengthFrames), c.labAttackLengthFrames, phase,
			c.labLastHitPercent, c.labLastHitLaunchSpeed])
	return "\n".join(lines)

func _any_hitbox_active(c) -> bool:
	var hb = c.get_node_or_null("AnimatedSprite2D/HitBoxes")
	if hb == null:
		return false
	for area in hb.get_children():
		for shape in area.get_children():
			if shape is CollisionShape2D and !shape.disabled:
				return true
	return false

func _draw():
	drawnShapes = 0
	if !hitboxViewer:
		return
	for c in Globals.charactersInGame:
		if is_instance_valid(c):
			_draw_character_boxes(c)
	for p in get_tree().get_nodes_in_group("Projectile"):
		_draw_projectile_boxes(p)

func _draw_character_boxes(c):
	# Hurtboxes: verde = vulneravel, azul = intangivel/desligada
	if c.hurtBox != null:
		for shape in c.hurtBox.get_children():
			if shape is CollisionShape2D and shape.shape is CircleShape2D:
				var col = Color(0.3, 0.5, 1.0, 0.9) if shape.disabled else Color(0.2, 1.0, 0.3, 0.9)
				draw_arc(to_local(shape.global_position), shape.shape.radius * shape.global_scale.x, 0, TAU, 24, col, 2.0)
				drawnShapes += 1
	# Hitboxes ativas: vermelho (forte) / rosa (fraco) / roxo (grab)
	var hb = c.get_node_or_null("AnimatedSprite2D/HitBoxes")
	if hb == null:
		return
	for area in hb.get_children():
		for shape in area.get_children():
			if shape is CollisionShape2D and !shape.disabled and shape.shape is CircleShape2D:
				var col = Color(1.0, 0.15, 0.15, 0.55)
				if area.name.contains("Sweet"):
					col = Color(1.0, 0.4, 0.4, 0.55)
				elif area.name.contains("Sour"):
					col = Color(1.0, 0.65, 0.65, 0.45)
				elif area.name.contains("Special"):
					col = Color(0.8, 0.3, 1.0, 0.55)
				var r = shape.shape.radius * shape.global_scale.x
				draw_circle(to_local(shape.global_position), r, col)
				draw_arc(to_local(shape.global_position), r, 0, TAU, 24, Color(1, 1, 1, 0.8), 1.5)
				drawnShapes += 1

func _draw_projectile_boxes(p):
	var hb = p.get_node_or_null("AnimatedSprite2D/HitBoxes")
	if hb == null:
		return
	for area in hb.get_children():
		for shape in area.get_children():
			if shape is CollisionShape2D and !shape.disabled and shape.shape is CircleShape2D:
				var r = shape.shape.radius * shape.global_scale.x
				draw_circle(to_local(shape.global_position), r, Color(1.0, 0.6, 0.1, 0.55))
				drawnShapes += 1
