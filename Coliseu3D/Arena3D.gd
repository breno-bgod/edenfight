extends Node3D
# Arena3D — blockout do coliseu de Velora (prototipo S0.5).
# Plataforma quadrada principal 32x32m (topo y=0; espaco para 3v3),
# chao da derrota em y=-2.5, 4 refugios alem dos cantos (topo y=1.0,
# quebram com dano), muro circular afastado (r=38) para grandiosidade.
# As colisoes daqui sao a verdade do gameplay; a arte de Velora
# (VeloraVisuals) veste este blockout sem mudar colisoes.

const RefugeScript = preload("res://Coliseu3D/Refuge3D.gd")

const PLATFORM_HALF := 16.0
const DEFEAT_Y := -2.5
const REFUGE_OFFSET := 19.5
const REFUGE_TOP := 1.0
const WALL_RADIUS := 38.0

var refuges: Array = []
var spawn_p1 := Vector3(-11, 0.1, 0)
var spawn_p2 := Vector3(11, 0.1, 0)
var _blockout_meshes: Array = []


func _ready() -> void:
	_build_environment()
	_build_platform()
	_build_defeat_floor()
	_build_refuges()
	_build_walls()


func set_blockout_visible(v: bool) -> void:
	for m in _blockout_meshes:
		m.visible = v


func _mat(color: Color, roughness: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _track(mesh: MeshInstance3D) -> MeshInstance3D:
	_blockout_meshes.append(mesh)
	return mesh


func _build_environment() -> void:
	# Luz principal fria (lua/crepusculo) — desenho de luz de Velora:
	# lua azulada com sombras, ambiente azul-esverdeado, fogo quente
	# dos braseiros e acentos roxos dos cristais (VeloraVisuals).
	var sun := DirectionalLight3D.new()
	sun.name = "MoonLight"
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = Color(0.72, 0.82, 1.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	add_child(sun)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.07, 0.12, 0.28)
	sky_mat.sky_horizon_color = Color(0.38, 0.42, 0.58)
	sky_mat.ground_bottom_color = Color(0.08, 0.07, 0.1)
	sky_mat.ground_horizon_color = Color(0.3, 0.3, 0.36)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.fog_enabled = true
	env.fog_light_color = Color(0.42, 0.46, 0.6)
	env.fog_density = 0.0035
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_strength = 0.9
	env.glow_bloom = 0.08
	env_node.environment = env
	add_child(env_node)


func _build_platform() -> void:
	var body := StaticBody3D.new()
	body.name = "Platform"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("platform")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(PLATFORM_HALF * 2.0, 1.2, PLATFORM_HALF * 2.0)
	shape.shape = box
	shape.position = Vector3(0, -0.6, 0)
	body.add_child(shape)
	add_child(body)
	# Blockout visual (substituido pela arte de Velora)
	var slab := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(PLATFORM_HALF * 2.0, 2.5, PLATFORM_HALF * 2.0)
	slab.mesh = sm
	slab.material_override = _mat(Color(0.55, 0.52, 0.48))
	slab.position = Vector3(0, -1.25, 0)
	add_child(_track(slab))
	var top := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(PLATFORM_HALF * 2.0, 0.08, PLATFORM_HALF * 2.0)
	top.mesh = tm
	top.material_override = _mat(Color(0.72, 0.69, 0.64), 0.85)
	top.position = Vector3(0, -0.02, 0)
	add_child(_track(top))
	# Moldura da borda (leitura do limite)
	var rim_mat := _mat(Color(0.6, 0.25, 0.2), 0.8)
	for i in 4:
		var rim := MeshInstance3D.new()
		var rm := BoxMesh.new()
		var horiz := i % 2 == 0
		rm.size = Vector3(PLATFORM_HALF * 2.0 + 0.3, 0.1, 0.35) if horiz else Vector3(0.35, 0.1, PLATFORM_HALF * 2.0 + 0.3)
		rim.mesh = rm
		rim.material_override = rim_mat
		var s := PLATFORM_HALF if i < 2 else -PLATFORM_HALF
		rim.position = Vector3(0, 0.04, s) if horiz else Vector3(s, 0.04, 0)
		add_child(_track(rim))


func _build_defeat_floor() -> void:
	var body := StaticBody3D.new()
	body.name = "DefeatFloor"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("defeat_floor")
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = WALL_RADIUS
	cyl.height = 0.5
	shape.shape = cyl
	shape.position = Vector3(0, DEFEAT_Y - 0.25, 0)
	body.add_child(shape)
	add_child(body)
	var mesh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = WALL_RADIUS
	cm.bottom_radius = WALL_RADIUS
	cm.height = 0.5
	cm.radial_segments = 48
	mesh.mesh = cm
	mesh.material_override = _mat(Color(0.32, 0.16, 0.13), 1.0)
	mesh.position = Vector3(0, DEFEAT_Y - 0.25, 0)
	add_child(_track(mesh))


func _build_refuges() -> void:
	var signs := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for i in signs.size():
		var refuge = RefugeScript.new()
		refuge.name = "Refuge%d" % (i + 1)
		refuge.position = Vector3(signs[i].x * REFUGE_OFFSET, 0, signs[i].y * REFUGE_OFFSET)
		refuge.rotation.y = atan2(signs[i].x, signs[i].y)
		add_child(refuge)
		refuge.build(Vector3(3.4, 0, 3.4), REFUGE_TOP)
		refuges.append(refuge)


func _build_walls() -> void:
	var segments := 36
	var wall_mat := _mat(Color(0.48, 0.45, 0.42))
	for i in segments:
		var a := TAU * float(i) / float(segments)
		var pos := Vector3(cos(a) * WALL_RADIUS, 0, sin(a) * WALL_RADIUS)
		var body := StaticBody3D.new()
		body.name = "Wall%d" % i
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = pos
		body.rotation.y = -a + PI / 2.0
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(7.0, 12.0, 1.2)
		shape.shape = box
		shape.position = Vector3(0, 3.5, 0)
		body.add_child(shape)
		add_child(body)
		var mesh := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(7.0, 12.0, 1.2)
		mesh.mesh = bm
		mesh.material_override = wall_mat
		mesh.position = Vector3(0, 3.5, 0)
		body.add_child(_track(mesh))


func restore_refuges() -> void:
	for r in refuges:
		r.restore()


func nearest_refuge_top(from: Vector3) -> Vector3:
	var best := Vector3.ZERO
	var best_d := INF
	for r in refuges:
		if r.broken:
			continue
		var top: Vector3 = r.global_position + Vector3(0, REFUGE_TOP, 0)
		var d := from.distance_to(top)
		if d < best_d:
			best_d = d
			best = top
	return best


# ------------------------------------------------------------------ bordas (ledge)
# Segmentos de borda agarráveis: as 4 bordas da plataforma e as 4 de
# cada refugio. Cada segmento: {a, b (pontos do topo), top_y, inward}.
# A ocupacao e por ponto: um lutador por ponto (raio de 1.2m).

var _ledge_occupants := {} # chave "x,z" arredondado -> fighter


func is_defeated(pos: Vector3) -> bool:
	# Zona de derrota: abaixo do alcance da borda (-2.1) e acima do
	# chao da derrota (-2.5), onde o lutador pousaria.
	return pos.y <= DEFEAT_Y + 0.3


func ledge_segments() -> Array:
	var segs: Array = []
	var h := PLATFORM_HALF
	segs.append({"a": Vector3(-h, 0, -h), "b": Vector3(h, 0, -h), "top_y": 0.0, "inward": Vector3(0, 0, 1)})
	segs.append({"a": Vector3(h, 0, -h), "b": Vector3(h, 0, h), "top_y": 0.0, "inward": Vector3(-1, 0, 0)})
	segs.append({"a": Vector3(h, 0, h), "b": Vector3(-h, 0, h), "top_y": 0.0, "inward": Vector3(0, 0, -1)})
	segs.append({"a": Vector3(-h, 0, h), "b": Vector3(-h, 0, -h), "top_y": 0.0, "inward": Vector3(1, 0, 0)})
	for r in refuges:
		if r.broken:
			continue
		var c: Vector3 = r.global_position
		var s := 1.7
		var t := REFUGE_TOP
		segs.append({"a": c + Vector3(-s, t, -s), "b": c + Vector3(s, t, -s), "top_y": t, "inward": Vector3(0, 0, 1)})
		segs.append({"a": c + Vector3(s, t, -s), "b": c + Vector3(s, t, s), "top_y": t, "inward": Vector3(-1, 0, 0)})
		segs.append({"a": c + Vector3(s, t, s), "b": c + Vector3(-s, t, s), "top_y": t, "inward": Vector3(0, 0, -1)})
		segs.append({"a": c + Vector3(-s, t, s), "b": c + Vector3(-s, t, -s), "top_y": t, "inward": Vector3(1, 0, 0)})
	return segs


func _ledge_key(p: Vector3) -> String:
	return "%d,%d" % [int(round(p.x * 2.0)), int(round(p.z * 2.0))]


func ledge_point_free(p: Vector3, fighter) -> bool:
	for key in _ledge_occupants:
		var occ = _ledge_occupants[key]
		if occ == fighter or occ == null:
			continue
		var parts: PackedStringArray = key.split(",")
		var op := Vector3(float(parts[0]) / 2.0, p.y, float(parts[1]) / 2.0)
		if Vector2(op.x, op.z).distance_to(Vector2(p.x, p.z)) < 1.2:
			return false
	return true


func occupy_ledge(p: Vector3, fighter) -> void:
	release_ledge(fighter)
	_ledge_occupants[_ledge_key(p)] = fighter


func release_ledge(fighter) -> void:
	var keys := _ledge_occupants.keys()
	for key in keys:
		if _ledge_occupants[key] == fighter:
			_ledge_occupants.erase(key)
