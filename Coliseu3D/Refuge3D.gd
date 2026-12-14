extends StaticBody3D
# Refuge3D — refugio do coliseu: pedra/bloco elevado onde o lutador
# lancado pousa para respirar e reorganizar. Tem integridade: golpes e
# impactos de lutadores lancados quebram o refugio. Restaura apos 25s
# ou quando um stock e perdido (a arena chama restore()).

const MAX_HP := 60.0
const RESTORE_TIME := 25.0

var hp := MAX_HP
var broken := false

var _mesh: MeshInstance3D
var _top_mesh: MeshInstance3D
var _pedestal: Node3D
var _shape: CollisionShape3D
var _hurtbox: Area3D
var _mat: StandardMaterial3D
var _base_color := Color(0.42, 0.38, 0.34)
var _flash_t := 0.0
var _restore_t := 0.0
var _impact_cd := 0.0
var _debris: Array = []


func build(size: Vector3, top_y: float) -> void:
	# Corpo: caixa do chao da derrota (y=-2.5) ate o topo
	var height := top_y + 2.5
	collision_layer = 1
	collision_mask = 0
	add_to_group("refuge")
	set_meta("refuge", self)
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size.x, height, size.z)
	_shape.shape = box
	_shape.position = Vector3(0, top_y - height / 2.0, 0)
	add_child(_shape)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = _base_color
	_mat.roughness = 0.95
	_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, height, size.z)
	_mesh.mesh = bm
	_mesh.material_override = _mat
	_mesh.position = _shape.position
	add_child(_mesh)
	# Tampa mais clara para ler o pouso
	_top_mesh = MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(size.x + 0.15, 0.12, size.z + 0.15)
	_top_mesh.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.62, 0.58, 0.5)
	tmat.roughness = 0.9
	_top_mesh.material_override = tmat
	_top_mesh.position = Vector3(0, top_y + 0.03, 0)
	add_child(_top_mesh)
	# Hurtbox (recebe golpes e flechas)
	_hurtbox = Area3D.new()
	_hurtbox.collision_layer = 4
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	_hurtbox.monitorable = true
	_hurtbox.add_to_group("refuge_hurtbox")
	_hurtbox.set_meta("refuge", self)
	var hs := CollisionShape3D.new()
	var hb := BoxShape3D.new()
	# Hurtbox sobe acima do topo para golpes de quem esta sobre o
	# refugio conectarem (quebrar o refugio de cima e intuitivo)
	hb.size = Vector3(size.x + 0.3, height + 1.2, size.z + 0.3)
	hs.shape = hb
	hs.position = _shape.position + Vector3(0, 0.45, 0)
	_hurtbox.add_child(hs)
	add_child(_hurtbox)


func take_damage(amount: float) -> void:
	if broken:
		return
	hp -= amount
	_flash_t = 0.12
	if hp <= 0.0:
		_break()


func take_impact(amount: float) -> void:
	if broken or _impact_cd > 0.0:
		return
	_impact_cd = 0.35
	take_damage(amount)


func _break() -> void:
	broken = true
	hp = 0.0
	_restore_t = RESTORE_TIME
	_shape.set_deferred("disabled", true)
	_hurtbox.set_deferred("monitorable", false)
	_mesh.visible = false
	_top_mesh.visible = false
	if _pedestal:
		_pedestal.visible = false
	_spawn_debris()


func attach_pedestal(scene: PackedScene) -> void:
	# Arte de Velora: pedestal de pedra veste o refugio (colisoes iguais).
	_pedestal = scene.instantiate()
	_pedestal.position = Vector3(0, -2.5, 0)
	add_child(_pedestal)
	_mesh.visible = false
	_top_mesh.visible = false
	if broken:
		_pedestal.visible = false


func restore() -> void:
	if not broken:
		hp = MAX_HP
		return
	broken = false
	hp = MAX_HP
	_shape.set_deferred("disabled", false)
	_hurtbox.set_deferred("monitorable", true)
	if _pedestal:
		_pedestal.visible = true
	else:
		_mesh.visible = true
		_top_mesh.visible = true


func _spawn_debris() -> void:
	for i in 6:
		var d := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var s := randf_range(0.25, 0.55)
		bm.size = Vector3.ONE * s
		d.mesh = bm
		d.material_override = _mat
		d.position = Vector3(randf_range(-1.0, 1.0), 0.6, randf_range(-1.0, 1.0))
		add_child(d)
		_debris.append({"node": d, "vel": Vector3(randf_range(-3.0, 3.0), randf_range(2.0, 5.0), randf_range(-3.0, 3.0)), "life": 0.9, "rot": Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))})


func _process(delta: float) -> void:
	_impact_cd = maxf(0.0, _impact_cd - delta)
	if _flash_t > 0.0:
		_flash_t -= delta
		_mat.albedo_color = _base_color.lerp(Color(1.0, 0.5, 0.35), clampf(_flash_t / 0.12, 0.0, 1.0))
	else:
		# Escurece conforme perde integridade (leitura visual do dano)
		var f := clampf(hp / MAX_HP, 0.0, 1.0)
		_mat.albedo_color = _base_color * (0.55 + 0.45 * f)
	if broken:
		_restore_t -= delta
		if _restore_t <= 0.0:
			restore()
	for i in range(_debris.size() - 1, -1, -1):
		var d: Dictionary = _debris[i]
		d["life"] -= delta
		var node: MeshInstance3D = d["node"]
		if d["life"] <= 0.0:
			node.queue_free()
			_debris.remove_at(i)
			continue
		d["vel"].y -= 18.0 * delta
		node.position += d["vel"] * delta
		node.rotation += d["rot"] * delta
		node.scale = Vector3.ONE * clampf(d["life"] / 0.9, 0.05, 1.0)
