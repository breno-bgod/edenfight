extends CanvasLayer

# Pausa da partida (auditoria: build apresentavel nao pode ter becos
# sem saida). Start1/Start2/Esc alterna; com a pausa aberta, Q volta
# para a selecao de personagens.

var panel: PanelContainer

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 50
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var label = Label.new()
	label.text = "PAUSADO\n\nStart / Esc — voltar ao jogo\nQ — sair para a selecao de personagens"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	panel.add_child(label)
	panel.visible = false
	add_child(panel)

func _unhandled_input(event):
	if event.is_action_pressed("Start1") or event.is_action_pressed("Start2") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE):
		get_tree().paused = !get_tree().paused
		panel.visible = get_tree().paused
		get_viewport().set_input_as_handled()
	elif get_tree().paused and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
		get_tree().paused = false
		Engine.set_time_scale(1.0)
		SceneSwitcher.goto_scene(SceneSwitcher.characterSelect)
		get_viewport().set_input_as_handled()
