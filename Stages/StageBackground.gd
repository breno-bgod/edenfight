extends Node2D

# Fundo do estagio 1 do Eden Fight: "Vale do Amanhecer" — ceu em
# gradiente, sol nascendo, montanhas, ilhas flutuantes e colinas,
# tudo desenhado por codigo (arte original nossa, sem copiar
# estagios de outros jogos). Camadas com parallax leve.
# Tambem aplica o acabamento visual do palco/plataformas (cor de
# pedra + faixa de luz no topo) para leitura clara das bordas.

var layers = []  # [Node2D, fator_parallax]
var cam_start = Vector2(612, 400)

func _ready():
	z_index = -100
	_build_sky()
	_build_sun()
	_build_mountains()
	_build_isles()
	_build_hills()
	_build_clouds()
	_dress_stage()

func _process(_delta):
	var cam = get_viewport().get_camera_2d()
	if cam == null:
		return
	for entry in layers:
		var node = entry[0]
		var f = entry[1]
		node.position = (cam.global_position - cam_start) * (1.0 - f)

func _layer(factor: float) -> Node2D:
	var n = Node2D.new()
	add_child(n)
	layers.append([n, factor])
	return n

func _poly(parent: Node2D, points: PackedVector2Array, color: Color) -> Polygon2D:
	var p = Polygon2D.new()
	p.polygon = points
	p.color = color
	parent.add_child(p)
	return p

func _circle(parent: Node2D, center: Vector2, radius: float, color: Color, squash := 1.0) -> Polygon2D:
	var pts = PackedVector2Array()
	for i in 28:
		var a = TAU * float(i) / 28.0
		pts.append(center + Vector2(cos(a) * radius, sin(a) * radius * squash))
	return _poly(parent, pts, color)

func _build_sky():
	var sky = _layer(0.05)
	# Gradiente em duas faixas: azul profundo -> meio -> laranja
	# (faixa unica deixava a tela quase toda laranja)
	var upper = Polygon2D.new()
	upper.polygon = PackedVector2Array([
		Vector2(-2800, -1800), Vector2(4000, -1800),
		Vector2(4000, -100), Vector2(-2800, -100),
	])
	upper.vertex_colors = PackedColorArray([
		Color(0.10, 0.20, 0.48), Color(0.10, 0.20, 0.48),
		Color(0.38, 0.42, 0.66), Color(0.38, 0.42, 0.66),
	])
	sky.add_child(upper)
	var p = Polygon2D.new()
	p.polygon = PackedVector2Array([
		Vector2(-2800, -100), Vector2(4000, -100),
		Vector2(4000, 520), Vector2(-2800, 520),
	])
	p.vertex_colors = PackedColorArray([
		Color(0.38, 0.42, 0.66), Color(0.38, 0.42, 0.66),
		Color(0.96, 0.62, 0.38), Color(0.96, 0.62, 0.38),
	])
	sky.add_child(p)
	var lower = Polygon2D.new()
	lower.polygon = PackedVector2Array([
		Vector2(-2800, 520), Vector2(4000, 520),
		Vector2(4000, 2100), Vector2(-2800, 2100),
	])
	lower.vertex_colors = PackedColorArray([
		Color(0.96, 0.62, 0.38), Color(0.96, 0.62, 0.38),
		Color(0.30, 0.26, 0.42), Color(0.30, 0.26, 0.42),
	])
	sky.add_child(lower)

func _build_sun():
	var sun = _layer(0.1)
	_circle(sun, Vector2(1650, -260), 230.0, Color(1.0, 0.8, 0.45, 0.22))
	_circle(sun, Vector2(1650, -260), 140.0, Color(1.0, 0.87, 0.55, 0.95))

func _build_mountains():
	# Duas cristas: longe (suave, picos baixos) + perto (mais escura)
	var m = _layer(0.3)
	_poly(m, PackedVector2Array([
		Vector2(-2800, 560), Vector2(-1900, 260), Vector2(-1400, 420),
		Vector2(-800, 210), Vector2(-250, 390), Vector2(350, 240),
		Vector2(900, 410), Vector2(1500, 270), Vector2(2100, 430),
		Vector2(2700, 300), Vector2(3400, 450), Vector2(4000, 560),
		Vector2(4000, 900), Vector2(-2800, 900),
	]), Color(0.34, 0.43, 0.64, 0.85))
	var near = _layer(0.45)
	_poly(near, PackedVector2Array([
		Vector2(-2800, 640), Vector2(-1700, 380), Vector2(-900, 520),
		Vector2(-100, 350), Vector2(700, 530), Vector2(1600, 390),
		Vector2(2400, 540), Vector2(3300, 410), Vector2(4000, 640),
		Vector2(4000, 1000), Vector2(-2800, 1000),
	]), Color(0.23, 0.34, 0.50, 0.9))

func _build_isles():
	var isles = _layer(0.45)
	_isle(isles, Vector2(-350, -520), 210.0)
	_isle(isles, Vector2(2050, -700), 260.0)
	_isle(isles, Vector2(750, -980), 170.0)

func _isle(parent: Node2D, center: Vector2, w: float):
	var top = Color(0.32, 0.52, 0.44, 0.95)
	var rock = Color(0.36, 0.30, 0.34, 0.95)
	_poly(parent, PackedVector2Array([
		center + Vector2(-w, 0), center + Vector2(w, 0),
		center + Vector2(w * 0.55, 26), center + Vector2(-w * 0.55, 26),
	]), top)
	_poly(parent, PackedVector2Array([
		center + Vector2(-w * 0.55, 26), center + Vector2(w * 0.55, 26),
		center + Vector2(0, w * 0.75),
	]), rock)
	# arvorezinha
	_poly(parent, PackedVector2Array([
		center + Vector2(-14, -46), center + Vector2(14, -46), center + Vector2(0, -84),
	]), Color(0.22, 0.45, 0.34, 0.95))

func _build_hills():
	var h = _layer(0.6)
	_poly(h, PackedVector2Array([
		Vector2(-2800, 900), Vector2(-1600, 520), Vector2(-600, 700),
		Vector2(400, 540), Vector2(1400, 720), Vector2(2400, 560),
		Vector2(3400, 730), Vector2(4000, 900), Vector2(4000, 1400),
		Vector2(-2800, 1400),
	]), Color(0.18, 0.40, 0.36, 0.95))

func _build_clouds():
	var c = _layer(0.2)
	_circle(c, Vector2(-600, -700), 190.0, Color(1, 1, 1, 0.30), 0.32)
	_circle(c, Vector2(300, -1050), 240.0, Color(1, 1, 1, 0.26), 0.30)
	_circle(c, Vector2(1400, -820), 170.0, Color(1, 1, 1, 0.30), 0.34)
	_circle(c, Vector2(2600, -1150), 260.0, Color(1, 1, 1, 0.24), 0.30)
	_circle(c, Vector2(-1500, -1200), 220.0, Color(1, 1, 1, 0.26), 0.32)

func _dress_stage():
	# Acabamento do palco principal e das plataformas (leitura de borda)
	var world = get_parent()
	var dress = Node2D.new()
	dress.z_index = 1
	# Coordenadas globais (sem herdar o offset do World)
	dress.top_level = true
	world.add_child(dress)
	var center_stage = world.get_node_or_null("CenterStage")
	if center_stage != null:
		var poly = center_stage.get_node_or_null("CollisionPolygon2D/Polygon2D")
		if poly != null:
			poly.color = Color(0.42, 0.38, 0.36)
		var top_y = 560.0
		var cx = 612.0
		_poly(dress, PackedVector2Array([
			Vector2(cx - 582, top_y - 3), Vector2(cx + 582, top_y - 3),
			Vector2(cx + 582, top_y + 5), Vector2(cx - 582, top_y + 5),
		]), Color(0.92, 0.80, 0.55))
	for plat_name in ["PlatformLeft", "PlatformTop", "PlatformRight"]:
		var plat = world.get_node_or_null(plat_name)
		if plat == null:
			continue
		# Esconde o sprite preto original e desenha a plataforma de
		# pedra com faixa de luz no topo (mesma leitura do palco)
		var stack = [plat]
		while !stack.is_empty():
			var n = stack.pop_back()
			if n is Sprite2D:
				n.visible = false
			for ch in n.get_children():
				stack.append(ch)
		var gp = plat.global_position
		_poly(dress, PackedVector2Array([
			Vector2(gp.x - 151, gp.y - 8), Vector2(gp.x + 151, gp.y - 8),
			Vector2(gp.x + 151, gp.y + 8), Vector2(gp.x - 151, gp.y + 8),
		]), Color(0.42, 0.38, 0.36))
		_poly(dress, PackedVector2Array([
			Vector2(gp.x - 151, gp.y - 8), Vector2(gp.x + 151, gp.y - 8),
			Vector2(gp.x + 151, gp.y - 3), Vector2(gp.x - 151, gp.y - 3),
		]), Color(0.92, 0.80, 0.55, 0.95))
