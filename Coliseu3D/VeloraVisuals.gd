extends Node3D
# VeloraVisuals — arte do Coliseu de Velora sobre o blockout (fase 2 + passe
# de acabamento v2). Nao altera colisoes: apenas veste a arena
# (Arena3D.set_blockout_visible(false)).
# Desenho de luz (paleta do Breno): lua fria como luz principal, fogo quente
# dos braseiros, cristais roxos como acento, estandartes das casas.
# Luzes dinamicas: 1 lua (Arena3D, sombras) + 1 preenchimento + 1 rim +
# 1 spot central + 4 omni de braseiro + 4 omni de cristal = 12.
# Publico: MultiMesh (corpos + cabecas) com balanco por shader; desligavel
# via ProjectSettings "velora/crowd_enabled" (padrao ligado).

const PlatformScene = preload("res://Coliseu3D/assets/platform.gltf")
const FloorScene = preload("res://Coliseu3D/assets/lower_floor.gltf")
const StandsScene = preload("res://Coliseu3D/assets/stands.gltf")
const StatueScene = preload("res://Coliseu3D/assets/statue.gltf")
const StatueSwordScene = preload("res://Coliseu3D/assets/statue_sword.gltf")
const BannerScene = preload("res://Coliseu3D/assets/banner.gltf")
const CrystalScene = preload("res://Coliseu3D/assets/crystal.gltf")
const BrazierScene = preload("res://Coliseu3D/assets/brazier.gltf")
const PillarScene = preload("res://Coliseu3D/assets/pillar_broken.gltf")
const Pillar2Scene = preload("res://Coliseu3D/assets/pillar_broken2.gltf")
const IslandScene = preload("res://Coliseu3D/assets/island.gltf")
const RingScene = preload("res://Coliseu3D/assets/ring_broken.gltf")
const PedestalScene = preload("res://Coliseu3D/assets/refuge_pedestal.gltf")
const SpectatorBodyScene = preload("res://Coliseu3D/assets/spectator_body.gltf")
const SpectatorHeadScene = preload("res://Coliseu3D/assets/spectator_head.gltf")
const FlameTex = preload("res://Coliseu3D/assets/tex/flame.png")
const BannerTextures = [
	preload("res://Coliseu3D/assets/tex/banner_aldric.png"),
	preload("res://Coliseu3D/assets/tex/banner_varn.png"),
	preload("res://Coliseu3D/assets/tex/banner_brynjar.png"),
]

var _brazier_lights: Array = []
var _islands: Array = []
var _ring: Node3D
var _time := 0.0
var dynamic_light_count := 0

const BANNER_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform float phase = 0.0;
void vertex() {
	float hang = 1.0 - UV.y;
	VERTEX.x += sin(TIME * 1.6 + UV.y * 3.0 + phase) * 0.07 * hang;
	VERTEX.z += cos(TIME * 1.15 + UV.y * 2.0 + phase) * 0.05 * hang;
}
void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb;
	ROUGHNESS = 0.95;
}
"""

const SKY_SHADER := """
shader_type sky;
uniform vec3 zenith : source_color = vec3(0.03, 0.05, 0.16);
uniform vec3 mid_col : source_color = vec3(0.14, 0.10, 0.32);
uniform vec3 horizon_col : source_color = vec3(0.30, 0.18, 0.38);
uniform vec3 moon_dir = vec3(0.4, 0.6, -0.6);
uniform vec3 moon_color : source_color = vec3(0.85, 0.90, 1.0);

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash13(vec3(i, 0.0));
	float b = hash13(vec3(i + vec2(1.0, 0.0), 0.0));
	float c = hash13(vec3(i + vec2(0.0, 1.0), 0.0));
	float d = hash13(vec3(i + vec2(1.0, 1.0), 0.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.55;
	}
	return v;
}
void sky() {
	float h = clamp(EYEDIR.y, -1.0, 1.0);
	vec3 col = mix(horizon_col, mid_col, smoothstep(-0.02, 0.28, h));
	col = mix(col, zenith, smoothstep(0.22, 0.70, h));
	col = mix(col, vec3(0.05, 0.04, 0.08), smoothstep(0.0, 0.25, -h));
	vec3 md = normalize(moon_dir);
	vec2 d = normalize(EYEDIR.xz + vec2(0.0001));
	vec2 m = normalize(md.xz);
	float az = pow(max(dot(d, m) * 0.5 + 0.5, 0.0), 3.0);
	col += vec3(0.34, 0.17, 0.07) * az * exp(-abs(h) * 5.5);
	float mdot = dot(EYEDIR, md);
	// nuvens crepusculares em deriva lenta
	vec2 cuv = EYEDIR.xz / (abs(h) + 0.18);
	float cl = fbm(cuv * 1.35 + vec2(TIME * 0.006, TIME * 0.002));
	float cloud = smoothstep(0.46, 0.72, cl) * smoothstep(-0.01, 0.14, h);
	vec3 cloud_col = mix(vec3(0.07, 0.05, 0.15), vec3(0.34, 0.22, 0.44), cl);
	cloud_col += moon_color * pow(max(mdot, 0.0), 6.0) * 0.12;
	// estrelas fracas (antes das nuvens)
	vec3 cell = floor(EYEDIR * 220.0);
	float hs = hash13(cell);
	float star = step(0.9975, hs) * smoothstep(0.08, 0.35, h);
	star *= 0.75 + 0.25 * sin(TIME * 2.0 + hs * 60.0);
	col += vec3(0.9, 0.92, 1.0) * star * (1.0 - cloud);
	col = mix(col, cloud_col, cloud * 0.8);
	// lua: disco + halo
	col += moon_color * (smoothstep(0.99935, 0.99965, mdot) * 3.2);
	col += moon_color * pow(max(mdot, 0.0), 220.0) * 0.30;
	col += moon_color * pow(max(mdot, 0.0), 16.0) * 0.07;
	COLOR = col;
}
"""

const CROWD_SHADER := """
shader_type spatial;
void vertex() {
	float phase = dot(MODEL_MATRIX[3].xz, vec2(1.71, 2.33));
	VERTEX.y += sin(TIME * 1.35 + phase) * 0.022;
	VERTEX.x += sin(TIME * 0.9 + phase * 1.3) * 0.012;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.95;
}
"""


func setup(arena: Node3D) -> void:
	arena.set_blockout_visible(false)
	_tune_environment(arena)
	_add(PlatformScene, Vector3.ZERO)
	_add(FloorScene, Vector3.ZERO)
	_build_stands()
	_build_statues()
	_build_banners()
	_build_braziers()
	_build_crystals()
	_build_pillars()
	_build_islands()
	_build_ring()
	_build_lights()
	if ProjectSettings.get_setting("velora/crowd_enabled", true):
		_build_crowd()
	for refuge in arena.refuges:
		refuge.attach_pedestal(PedestalScene)


func _process(delta: float) -> void:
	_time += delta
	for i in _brazier_lights.size():
		var l: OmniLight3D = _brazier_lights[i]
		l.light_energy = 2.4 + sin(_time * 11.0 + float(i) * 1.7) * 0.26 + sin(_time * 23.0 + float(i)) * 0.14
	for entry in _islands:
		var node: Node3D = entry[0]
		node.position.y = entry[1] + sin(_time * 0.22 + entry[2]) * 0.8
		node.rotation.y += delta * 0.01
	if _ring:
		_ring.rotation.y += delta * 0.02


func _add(scene: PackedScene, pos: Vector3, scale_v := Vector3.ONE, yaw := 0.0) -> Node3D:
	var n: Node3D = scene.instantiate()
	n.position = pos
	n.scale = scale_v
	n.rotation.y = yaw
	add_child(n)
	return n


func _set_vis_range(node: Node, end: float) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).visibility_range_end = end
	for c in node.get_children():
		_set_vis_range(c, end)


func _set_shadow(node: Node, mode: GeometryInstance3D.ShadowCastingSetting) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = mode
	for c in node.get_children():
		_set_shadow(c, mode)


func _face_outward(node: Node3D, pos: Vector3) -> void:
	var outward := Vector3(pos.x, 0, pos.z).normalized()
	node.global_transform = Transform3D(Basis.looking_at(outward, Vector3.UP), pos)


func _face_center(node: Node3D, pos: Vector3) -> void:
	node.global_transform = Transform3D(Basis.looking_at(-Vector3(pos.x, 0, pos.z).normalized(), Vector3.UP), pos)


func _find_world_env(node: Node) -> WorldEnvironment:
	if node is WorldEnvironment:
		return node
	for c in node.get_children():
		var r := _find_world_env(c)
		if r:
			return r
	return null


func _tune_environment(arena: Node3D) -> void:
	var we := _find_world_env(arena)
	if we == null or we.environment == null:
		return
	var env := we.environment
	var shader := Shader.new()
	shader.code = SKY_SHADER
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = shader
	var moon := arena.get_node_or_null("MoonLight") as DirectionalLight3D
	if moon:
		moon.light_energy = 1.55
		moon.light_color = Color(0.75, 0.84, 1.0)
		var to_moon := moon.global_transform.basis.z.normalized()
		sky_mat.set_shader_parameter("moon_dir", to_moon)
	env.sky.sky_material = sky_mat
	env.ambient_light_energy = 0.68
	env.fog_light_color = Color(0.16, 0.15, 0.26)
	env.fog_density = 0.0009
	env.fog_sky_affect = 0.3
	env.glow_intensity = 0.55
	env.glow_strength = 1.15
	env.glow_bloom = 0.10


func _build_stands() -> void:
	for i in 12:
		var a := TAU * float(i) / 12.0
		var pos := Vector3(cos(a) * 39.5, -2.5, sin(a) * 39.5)
		var s := _add(StandsScene, pos)
		_face_outward(s, pos)
		_set_vis_range(s, 115.0)


func _build_statues() -> void:
	for i in 6:
		var a := TAU * float(i) / 6.0 + PI / 6.0
		var pos := Vector3(cos(a) * 46.4, 1.15, sin(a) * 46.4)
		var scene: PackedScene = StatueScene if i % 2 == 0 else StatueSwordScene
		var s := _add(scene, pos, Vector3.ONE * 2.0)
		_face_center(s, pos)
		_set_vis_range(s, 115.0)


func _build_banners() -> void:
	var shader := Shader.new()
	shader.code = BANNER_SHADER
	for i in 8:
		var a := TAU * float(i) / 8.0 + PI / 8.0
		var pos := Vector3(cos(a) * 50.6, 11.2, sin(a) * 50.6)
		var b := _add(BannerScene, pos, Vector3.ONE * 3.0)
		_face_center(b, pos)
		_set_vis_range(b, 110.0)
		_set_shadow(b, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var cloth := _find_mesh(b, "Pano")
		if cloth:
			var m := ShaderMaterial.new()
			m.shader = shader
			m.set_shader_parameter("albedo_tex", BannerTextures[i % 3])
			m.set_shader_parameter("phase", float(i) * 0.9)
			cloth.material_override = m


func _find_mesh(node: Node, mesh_name: String) -> MeshInstance3D:
	if node is MeshInstance3D and node.name == mesh_name:
		return node
	for c in node.get_children():
		var r := _find_mesh(c, mesh_name)
		if r:
			return r
	return null


func _build_braziers() -> void:
	var spots := [Vector3(20.5, -2.5, 0), Vector3(-20.5, -2.5, 0), Vector3(0, -2.5, 20.5), Vector3(0, -2.5, -20.5)]
	for i in spots.size():
		_add(BrazierScene, spots[i], Vector3.ONE * 1.15)
		var fire_y: float = spots[i].y + 1.62
		var particles := GPUParticles3D.new()
		particles.amount = 26
		particles.lifetime = 0.75
		particles.position = Vector3(spots[i].x, fire_y, spots[i].z)
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 16.0
		pm.initial_velocity_min = 1.3
		pm.initial_velocity_max = 2.0
		pm.gravity = Vector3(0, 0.8, 0)
		pm.damping_min = 0.3
		pm.damping_max = 0.6
		pm.scale_min = 0.7
		pm.scale_max = 1.2
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1.0, 0.75, 0.3, 0.95))
		ramp.add_point(0.55, Color(1.0, 0.42, 0.08, 0.8))
		ramp.set_color(1, Color(0.6, 0.08, 0.02, 0.0))
		var ramp_tex := GradientTexture1D.new()
		ramp_tex.gradient = ramp
		pm.color_ramp = ramp_tex
		var scale_curve := Curve.new()
		scale_curve.add_point(Vector2(0, 0.55))
		scale_curve.add_point(Vector2(0.4, 0.5))
		scale_curve.add_point(Vector2(1, 0.08))
		var scale_tex := CurveTexture.new()
		scale_tex.curve = scale_curve
		pm.scale_curve = scale_tex
		particles.process_material = pm
		var quad := QuadMesh.new()
		quad.size = Vector2(0.6, 0.6)
		var qmat := StandardMaterial3D.new()
		qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		qmat.albedo_texture = FlameTex
		qmat.vertex_color_use_as_albedo = true
		quad.material = qmat
		particles.draw_pass_1 = quad
		add_child(particles)
		var light := OmniLight3D.new()
		light.position = Vector3(spots[i].x, fire_y + 0.35, spots[i].z)
		light.light_color = Color(1.0, 0.52, 0.18)
		light.light_energy = 2.4
		light.omni_range = 12.0
		light.omni_attenuation = 1.2
		add_child(light)
		_brazier_lights.append(light)
		dynamic_light_count += 1


func _build_crystals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1403
	var corners := [Vector3(23.5, -2.5, 23.5), Vector3(-23.5, -2.5, 23.5), Vector3(-23.5, -2.5, -23.5), Vector3(23.5, -2.5, -23.5)]
	for i in corners.size():
		var c := _add(CrystalScene, corners[i], Vector3(2.4, 3.1, 2.4), rng.randf_range(0, TAU))
		_set_shadow(c, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var light := OmniLight3D.new()
		light.position = corners[i] + Vector3(0, 1.6, 0)
		light.light_color = Color(0.62, 0.3, 1.0)
		light.light_energy = 2.6
		light.omni_range = 14.0
		light.omni_attenuation = 1.2
		add_child(light)
		dynamic_light_count += 1
	for i in 4:
		var a := TAU * float(i) / 4.0
		var c := _add(CrystalScene, Vector3(cos(a) * 34.0, -2.5, sin(a) * 34.0), Vector3(1.6, 2.2, 1.6), rng.randf_range(0, TAU))
		_set_shadow(c, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var proto: Node3D = CrystalScene.instantiate()
	var mesh_inst := _find_mesh(proto, "crystal")
	if mesh_inst == null:
		proto.queue_free()
		return
	var mesh := mesh_inst.mesh
	proto.queue_free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var avoid := [Vector2(19.5, 19.5), Vector2(-19.5, 19.5), Vector2(-19.5, -19.5), Vector2(19.5, -19.5),
		Vector2(20.5, 0), Vector2(-20.5, 0), Vector2(0, 20.5), Vector2(0, -20.5),
		Vector2(23.5, 23.5), Vector2(-23.5, 23.5), Vector2(-23.5, -23.5), Vector2(23.5, -23.5)]
	var transforms: Array = []
	var guard := 0
	while transforms.size() < 80 and guard < 4000:
		guard += 1
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(18.0, 36.5)
		var p := Vector2(cos(a) * r, sin(a) * r)
		if absf(p.x) < 17.5 and absf(p.y) < 17.5:
			continue
		var bad := false
		for av in avoid:
			if p.distance_to(av) < 2.6:
				bad = true
				break
		if bad:
			continue
		var s := rng.randf_range(0.25, 0.7)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(s, s * rng.randf_range(1.0, 1.5), s))
		transforms.append(Transform3D(basis, Vector3(p.x, -2.5 + 0.3 * s, p.y)))
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _build_pillars() -> void:
	var spots := [Vector3(30, -2.5, 12), Vector3(-30, -2.5, -12), Vector3(12, -2.5, -30), Vector3(-12, -2.5, 30)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in spots.size():
		var scene: PackedScene = PillarScene if i % 2 == 0 else Pillar2Scene
		var p := _add(scene, spots[i], Vector3.ONE, rng.randf_range(0, TAU))
		_set_vis_range(p, 95.0)


func _build_islands() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for i in 5:
		var a := TAU * float(i) / 5.0 + 0.5
		var r := rng.randf_range(56.0, 76.0)
		var y := rng.randf_range(16.0, 29.0)
		var pos := Vector3(cos(a) * r, y, sin(a) * r)
		var island := _add(IslandScene, pos, Vector3.ONE * rng.randf_range(1.6, 2.6), rng.randf_range(0, TAU))
		_set_shadow(island, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		_set_vis_range(island, 175.0)
		_islands.append([island, y, rng.randf_range(0, TAU)])


func _build_ring() -> void:
	_ring = _add(RingScene, Vector3(0, 27, 0), Vector3.ONE * 1.7)
	_ring.rotation_degrees = Vector3(16, 0, 6)
	_set_shadow(_ring, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_set_vis_range(_ring, 175.0)


func _build_lights() -> void:
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35, 140, 0)
	fill.light_color = Color(0.5, 0.55, 0.95)
	fill.light_energy = 0.35
	fill.shadow_enabled = false
	add_child(fill)
	dynamic_light_count += 1
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-42, 168, 0)
	rim.light_color = Color(0.65, 0.5, 1.0)
	rim.light_energy = 0.6
	rim.shadow_enabled = false
	add_child(rim)
	dynamic_light_count += 1
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 19, 0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.light_color = Color(1.0, 0.92, 0.82)
	spot.light_energy = 0.95
	spot.spot_range = 32.0
	spot.spot_angle = 40.0
	spot.shadow_enabled = false
	add_child(spot)
	dynamic_light_count += 1
	dynamic_light_count += 1  # lua (Arena3D)


func _build_crowd() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var body_proto: Node3D = SpectatorBodyScene.instantiate()
	var body_mesh := _find_mesh(body_proto, "SpectatorBody").mesh
	body_proto.queue_free()
	var head_proto: Node3D = SpectatorHeadScene.instantiate()
	var head_mesh := _find_mesh(head_proto, "SpectatorHead").mesh
	head_proto.queue_free()
	var transforms: Array = []
	var body_colors: Array = []
	var head_colors: Array = []
	# fileiras das arquibancadas (espelham build_stands do Blender):
	# [profundidade, topo do assento] no espaco local da secao
	var rows: Array = []
	for i in 5:
		rows.append([1.15 + i * 1.05, 0.66 + i * 0.62])
	for i in 4:
		rows.append([8.2 + i * 1.05, 4.16 + i * 0.62])
	var palette := [Color(0.45, 0.16, 0.18), Color(0.16, 0.24, 0.42), Color(0.30, 0.34, 0.22),
		Color(0.42, 0.32, 0.18), Color(0.26, 0.18, 0.34), Color(0.5, 0.42, 0.34),
		Color(0.18, 0.30, 0.30), Color(0.38, 0.22, 0.14)]
	var skins := [Color(0.85, 0.66, 0.5), Color(0.72, 0.52, 0.38), Color(0.55, 0.38, 0.26),
		Color(0.92, 0.76, 0.62), Color(0.42, 0.29, 0.2)]
	for s in 12:
		var a := TAU * float(s) / 12.0
		var pos := Vector3(cos(a) * 39.5, -2.5, sin(a) * 39.5)
		var outward := Vector3(pos.x, 0, pos.z).normalized()
		var basis := Basis.looking_at(outward, Vector3.UP)
		var xform := Transform3D(basis, pos)
		var has_statue := s % 2 == 1  # estatuas nos centros das secoes impares
		for row in rows:
			var depth: float = row[0]
			var seat_top: float = row[1]
			var x := -7.4
			while x < 7.4:
				x += rng.randf_range(0.75, 1.05)
				if rng.randf() > 0.62:
					continue
				if has_statue and absf(x) < 2.3 and depth > 4.6 and depth < 9.4:
					continue
				var local := Vector3(x + rng.randf_range(-0.12, 0.12), seat_top, -depth)
				var world := xform * local
				var yaw := rng.randf_range(-0.18, 0.18)
				var sc := rng.randf_range(0.92, 1.05)
				var b := basis * Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc)
				transforms.append(Transform3D(b, world))
				body_colors.append(palette[rng.randi() % palette.size()])
				head_colors.append(skins[rng.randi() % skins.size()])
	var shader := Shader.new()
	shader.code = CROWD_SHADER
	var head_offset := Transform3D(Basis.IDENTITY, Vector3(0, 1.12, 0))
	for pair in [[body_mesh, body_colors, false], [head_mesh, head_colors, true]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = pair[0]
		mm.instance_count = transforms.size()
		for i in transforms.size():
			var t: Transform3D = transforms[i]
			if pair[2]:
				t = t * head_offset
			mm.set_instance_transform(i, t)
			mm.set_instance_color(i, pair[1][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 100.0
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mmi.material_override = mat
		add_child(mmi)
	print("CROWD instances=", transforms.size())
