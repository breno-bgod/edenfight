extends CanvasLayer
# HUD3D — interface minima do Coliseu: % e stocks dos dois lutadores,
# barra de Essencia, nivel de camera, crosshair (nivel 4), indicador de
# rival fora da tela, aviso anti-camper, contagem, resultado, ajuda.

var match_ref = null

var _p1_name: Label
var _p1_percent: Label
var _p1_stocks: HBoxContainer
var _p1_essence: ColorRect
var _p1_essence_bg: ColorRect
var _p2_name: Label
var _p2_percent: Label
var _p2_stocks: HBoxContainer
var _p2_essence: ColorRect
var _cam_label: Label
var _timer_label: Label
var _center_label: Label
var _anticamp_label: Label
var _crosshair: Control
var _indicator: Control
var _result_panel: PanelContainer
var _result_title: Label
var _result_body: Label
var _help_panel: PanelContainer
var _select_panel: PanelContainer
var _select_label: Label
var _pause_label: Label
var _fov_label: Label
var _fov_t := 0.0
var _cpu_label: Label

const ESSENCE_W := 170.0


class Indicator:
	extends Control
	var angle := 0.0
	var dist_m := 0.0
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(16, 0), Vector2(-10, -10), Vector2(-5, 0), Vector2(-10, 10)])
		var rot := Transform2D(angle, Vector2.ZERO)
		var out := PackedVector2Array()
		for p in pts:
			out.append(rot * p)
		draw_colored_polygon(out, Color(1.0, 0.35, 0.3, 0.95))
		draw_polyline(out + PackedVector2Array([out[0]]), Color(0.1, 0.05, 0.05, 0.9), 2.0)


func _ready() -> void:
	layer = 10
	_build_panels()
	_build_center()
	_build_overlays()


func _lbl(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _panel_at(anchor: Vector2, offset: Vector2) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_TOP_LEFT)
	vb.anchor_left = anchor.x
	vb.anchor_right = anchor.x
	vb.anchor_top = anchor.y
	vb.anchor_bottom = anchor.y
	vb.offset_left = offset.x
	vb.offset_top = offset.y
	vb.offset_right = offset.x + 230
	vb.offset_bottom = offset.y + 130
	add_child(vb)
	return vb


func _stock_pips(parent: Container) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	for i in 3:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(16, 16)
		pip.color = Color(0.95, 0.8, 0.3)
		hb.add_child(pip)
	parent.add_child(hb)
	return hb


func _essence_bar(parent: Container) -> ColorRect:
	var bg := ColorRect.new()
	bg.custom_minimum_size = Vector2(ESSENCE_W, 10)
	bg.color = Color(0.12, 0.12, 0.14, 0.85)
	parent.add_child(bg)
	var fg := ColorRect.new()
	fg.custom_minimum_size = Vector2(0, 10)
	fg.color = Color(0.95, 0.75, 0.25)
	bg.add_child(fg)
	return fg


func _build_panels() -> void:
	# P1 (baixo-esquerda)
	var p1 := _panel_at(Vector2(0, 1), Vector2(28, -150))
	_p1_name = _lbl("KNIGHT", 20, Color(0.75, 0.85, 1.0))
	p1.add_child(_p1_name)
	_p1_percent = _lbl("0%", 46)
	p1.add_child(_p1_percent)
	_p1_stocks = _stock_pips(p1)
	_p1_essence = _essence_bar(p1)
	# P2/CPU (baixo-direita)
	var p2 := _panel_at(Vector2(1, 1), Vector2(-258, -150))
	_p2_name = _lbl("ROGUE (CPU)", 20, Color(1.0, 0.8, 0.75))
	_p2_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p2.add_child(_p2_name)
	_p2_percent = _lbl("0%", 46)
	_p2_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p2.add_child(_p2_percent)
	_p2_stocks = _stock_pips(p2)
	_p2_stocks.alignment = BoxContainer.ALIGNMENT_END
	_p2_essence = _essence_bar(p2)


func _build_center() -> void:
	_timer_label = _lbl("5:00", 26)
	_timer_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.offset_left = -80
	_timer_label.offset_right = 80
	_timer_label.offset_top = 10
	add_child(_timer_label)
	_cam_label = _lbl("CAMERA 2 - DINAMICA", 16, Color(0.85, 0.9, 1.0))
	_cam_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_cam_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cam_label.offset_left = -220
	_cam_label.offset_right = 220
	_cam_label.offset_top = 42
	add_child(_cam_label)
	_cpu_label = _lbl("", 14, Color(0.8, 0.8, 0.8))
	_cpu_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_cpu_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cpu_label.offset_left = -220
	_cpu_label.offset_right = 220
	_cpu_label.offset_top = 64
	add_child(_cpu_label)
	_center_label = _lbl("", 64, Color(1.0, 0.9, 0.4))
	_center_label.set_anchors_preset(Control.PRESET_CENTER)
	_center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center_label.offset_left = -300
	_center_label.offset_right = 300
	_center_label.offset_top = -60
	_center_label.offset_bottom = 60
	add_child(_center_label)
	_anticamp_label = _lbl("FORA DA PLATAFORMA!", 18, Color(1.0, 0.55, 0.3))
	_anticamp_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_anticamp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anticamp_label.offset_left = -200
	_anticamp_label.offset_right = 200
	_anticamp_label.offset_top = -190
	_anticamp_label.visible = false
	add_child(_anticamp_label)
	_fov_label = _lbl("", 16, Color(0.85, 0.9, 1.0))
	_fov_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_fov_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fov_label.offset_left = -160
	_fov_label.offset_right = 160
	_fov_label.offset_top = -60
	add_child(_fov_label)
	# Crosshair (nivel 4)
	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.visible = false
	var ch_mat := Color(1, 1, 1, 0.9)
	var h := ColorRect.new()
	h.color = ch_mat
	h.position = Vector2(-11, -1)
	h.size = Vector2(22, 2)
	_crosshair.add_child(h)
	var v := ColorRect.new()
	v.color = ch_mat
	v.position = Vector2(-1, -11)
	v.size = Vector2(2, 22)
	_crosshair.add_child(v)
	var dot := ColorRect.new()
	dot.color = Color(1.0, 0.4, 0.3, 0.95)
	dot.position = Vector2(-1.5, -1.5)
	dot.size = Vector2(3, 3)
	_crosshair.add_child(dot)
	add_child(_crosshair)
	# Indicador de rival fora da tela
	_indicator = Indicator.new()
	_indicator.visible = false
	_indicator.custom_minimum_size = Vector2(40, 40)
	add_child(_indicator)


func _build_overlays() -> void:
	_result_panel = PanelContainer.new()
	_result_panel.set_anchors_preset(Control.PRESET_CENTER)
	_result_panel.offset_left = -260
	_result_panel.offset_right = 260
	_result_panel.offset_top = -150
	_result_panel.offset_bottom = 150
	_result_panel.visible = false
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_result_title = _lbl("", 38, Color(1.0, 0.9, 0.4))
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_result_title)
	_result_body = _lbl("", 17)
	_result_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_result_body)
	var hint := _lbl("R: revanche   |   1 Espadachim Colossal  2 Arqueiro", 14, Color(0.8, 0.85, 0.9))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)
	_result_panel.add_child(vb)
	add_child(_result_panel)

	_help_panel = PanelContainer.new()
	_help_panel.set_anchors_preset(Control.PRESET_CENTER)
	_help_panel.offset_left = -330
	_help_panel.offset_right = 330
	_help_panel.offset_top = -250
	_help_panel.offset_bottom = 250
	_help_panel.visible = false
	var hv := VBoxContainer.new()
	var title := _lbl("COLISEU 3D — CONTROLES", 22, Color(1.0, 0.9, 0.4))
	hv.add_child(title)
	var body := _lbl("Mover: WASD / analogico esquerdo\nPular: Espaco / A   (2x = pulo duplo)\nLeve: J / X-quadrado  (□□□ = combo; direcao muda o golpe)\nForte: K / Y-triangulo  (segurar = carregar smash)\nEspecial: L / B-circulo  (direcao muda: frente/cima/baixo)\nDefesa: Shift / LB   (ativar no tempo certo = parry)\nEsquivas: defesa + direcao = rolamento; defesa + baixo = no lugar\nDash: E / RB   Agarrão: U / LT   Provocacao: T\nMira 1a pessoa (arqueiro): segurar F / RT\nCamera: C   Zoom: roda do mouse   FOV: [ ]\nCPU: F3 liga/desliga, F4 dificuldade\nPersonagem: 1 Espadachim Colossal, 2 Arqueiro\nPausa: P    Ajuda: H\n\nCameras: 1 Arena - 2 Dinamica - 3 Ombro - 4 Mira\nObjetivo: jogue o rival no chao da derrota (3 stocks).\nAgarre a borda para voltar; fora da plataforma o % sobe.", 15)
	hv.add_child(body)
	_help_panel.add_child(hv)
	add_child(_help_panel)

	_pause_label = _lbl("PAUSADO", 40, Color(1, 1, 1))
	_pause_label.set_anchors_preset(Control.PRESET_CENTER)
	_pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_label.offset_left = -200
	_pause_label.offset_right = 200
	_pause_label.offset_top = -30
	_pause_label.visible = false
	add_child(_pause_label)


func _percent_color(p: float) -> Color:
	if p < 50.0:
		return Color.WHITE
	if p < 100.0:
		return Color(1.0, 0.9, 0.45)
	if p < 150.0:
		return Color(1.0, 0.6, 0.3)
	return Color(1.0, 0.3, 0.25)


func _set_pips(hb: HBoxContainer, stocks: int) -> void:
	for i in hb.get_child_count():
		var pip := hb.get_child(i) as ColorRect
		pip.color = Color(0.95, 0.8, 0.3) if i < stocks else Color(0.25, 0.25, 0.28, 0.7)


func show_center_text(t: String) -> void:
	_center_label.text = t


func show_select(current: String, names: Dictionary) -> void:
	if _select_panel == null:
		_select_panel = PanelContainer.new()
		_select_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_select_panel.offset_left = -300
		_select_panel.offset_right = 300
		_select_panel.offset_top = -150
		_select_panel.offset_bottom = -60
		var vb := VBoxContainer.new()
		_select_label = _lbl("", 20, Color(1.0, 0.9, 0.4))
		_select_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(_select_label)
		_select_panel.add_child(vb)
		add_child(_select_panel)
	_select_panel.visible = true
	var lines: Array = []
	for key in ["espadachim", "arqueiro"]:
		var mark := ">> " if key == current else "   "
		var num := "1" if key == "espadachim" else "2"
		lines.append("%s%s — %s" % [mark, num, String(names.get(key, key))])
	_select_label.text = "ESCOLHA SEU LUTADOR\n" + "\n".join(lines)


func hide_select() -> void:
	if _select_panel != null:
		_select_panel.visible = false


func show_result(title: String, body: String) -> void:
	_result_title.text = title
	_result_body.text = body
	_result_panel.visible = true


func hide_result() -> void:
	_result_panel.visible = false


func toggle_help() -> void:
	_help_panel.visible = not _help_panel.visible


func set_paused(on: bool) -> void:
	_pause_label.visible = on


func flash_fov(fov: float) -> void:
	_fov_label.text = "FOV %d" % int(round(fov))
	_fov_t = 1.2


func _process(delta: float) -> void:
	if match_ref == null:
		return
	var p1 = match_ref.player_fighter
	var p2 = match_ref.cpu_fighter
	if p1 != null:
		_p1_name.text = p1.display_name.to_upper()
		_p1_percent.text = "%d%%" % int(round(p1.percent))
		_p1_percent.add_theme_color_override("font_color", _percent_color(p1.percent))
		_set_pips(_p1_stocks, p1.stocks)
		_p1_essence.custom_minimum_size.x = ESSENCE_W * (1.0 if p1.empowered else p1.essence / 100.0)
		_p1_essence.color = Color(1.0, 0.85, 0.2) if p1.empowered else Color(0.95, 0.75, 0.25)
		_anticamp_label.visible = p1.anticamp_warning > 0
		if p1.anticamp_warning == 1:
			_anticamp_label.text = "VOLTE PARA A PLATAFORMA..."
			_anticamp_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
		elif p1.anticamp_warning == 2:
			_anticamp_label.text = "FORA DA PLATAFORMA! % SUBINDO"
			_anticamp_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.3))
	if p2 != null:
		_p2_name.text = p2.display_name.to_upper() + " (CPU)"
		_p2_percent.text = "%d%%" % int(round(p2.percent))
		_p2_percent.add_theme_color_override("font_color", _percent_color(p2.percent))
		_set_pips(_p2_stocks, p2.stocks)
		_p2_essence.custom_minimum_size.x = ESSENCE_W * (1.0 if p2.empowered else p2.essence / 100.0)
		_p2_essence.color = Color(1.0, 0.85, 0.2) if p2.empowered else Color(0.95, 0.75, 0.25)
	var rig = match_ref.camera_rig
	if rig != null:
		var names := {1: "ARENA", 2: "DINAMICA", 3: "OMBRO", 4: "MIRA (1a PESSOA)"}
		_cam_label.text = "CAMERA %d - %s   zoom %d%%" % [rig.level, names.get(rig.level, ""), int(round(rig.zoom_factor * 100.0))]
		_crosshair.visible = rig.level == 4
		var ind: Dictionary = rig.rival_indicator()
		if bool(ind.get("show", false)) and rig.level >= 2:
			_indicator.visible = true
			_indicator.position = ind["pos"] - Vector2(20, 20)
			_indicator.angle = ind["angle"]
			_indicator.dist_m = ind["dist"]
			_indicator.queue_redraw()
		else:
			_indicator.visible = false
	_cpu_label.text = match_ref.cpu_status_text()
	var t: float = match_ref.time_left
	_timer_label.text = "%d:%02d" % [int(t) / 60, int(t) % 60]
	if _fov_t > 0.0:
		_fov_t -= delta
		if _fov_t <= 0.0:
			_fov_label.text = ""
