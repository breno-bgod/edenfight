extends Area3D
# Wave3D — onda colossal do Despertado do Espadachim: onda de
# Ressonancia que viaja rente ao chao da plataforma, destroi flechas
# (golpe forte) e lanca quem estiver no caminho. Morre na borda da
# plataforma ou apos a vida util.

const CombatMath = preload("res://Coliseu3D/CombatMath3D.gd")

var owner_fighter = null
var velocity := Vector3.ZERO
var damage := 16.0
var bkb := 44.0
var kbg := 0.5
var _life := 1.6
var _done := false
var _hit_ids := {}
var _mesh: MeshInstance3D
var _t := 0.0


func setup(p_owner, dir: Vector3, speed: float, p_damage: float, p_bkb: float, p_kbg: float) -> void:
	owner_fighter = p_owner
	velocity = Vector3(dir.x, 0, dir.z).normalized() * speed
	damage = p_damage
	bkb = p_bkb
	kbg = p_kbg


func _ready() -> void:
	collision_layer = 16 # layer 5 (projetil)
	collision_mask = 1 | 4 | 16 # mundo, hurtboxes, projeteis
	monitoring = true
	monitorable = true
	add_to_group("projectile")
	add_to_group("wave")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.5, 1.7, 0.7)
	shape.shape = box
	shape.position = Vector3(0, 0.85, 0)
	add_child(shape)
	_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.3, 2.0, 0.8)
	_mesh.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.4, 1.0, 0.75)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(0.62, 0.25, 1.0)
	mat.emission_energy_multiplier = 2.4
	_mesh.material_override = mat
	_mesh.position = Vector3(0, 0.85, 0)
	add_child(_mesh)
	var light := OmniLight3D.new()
	light.light_color = Color(0.62, 0.3, 1.0)
	light.light_energy = 1.6
	light.omni_range = 5.0
	light.position = Vector3(0, 1.0, 0)
	add_child(light)
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	rotation.y = atan2(velocity.x, velocity.z)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_life -= delta
	_t += delta
	if _life <= 0.0:
		queue_free()
		return
	# Pulsa e segue rente ao topo da plataforma (y=0); morre fora dela
	var pos := global_position + velocity * delta
	if absf(pos.x) > 17.5 or absf(pos.z) > 17.5:
		queue_free()
		return
	pos.y = 0.0
	global_position = pos
	var s := 1.0 + 0.12 * sin(_t * 22.0)
	_mesh.scale = Vector3(s, 1.0 + 0.2 * sin(_t * 17.0), 1.0)


func _on_body_entered(_body: Node3D) -> void:
	pass # a onda atravessa o cenario baixo; so morre na borda/tempo


func _on_area_entered(area: Area3D) -> void:
	if _done:
		return
	if area.is_in_group("projectile") and area != self:
		# Onda forte apaga projetil fraco
		area.queue_free()
		return
	if area.is_in_group("refuge_hurtbox"):
		var refuge = area.get_meta("refuge")
		if refuge != null and not _hit_ids.has(refuge.get_instance_id()):
			_hit_ids[refuge.get_instance_id()] = true
			refuge.take_damage(damage)
		return
	if not area.is_in_group("hurtbox"):
		return
	var victim = area.get_meta("fighter")
	if victim == null or victim == owner_fighter or not victim.alive:
		return
	if _hit_ids.has(victim.get_instance_id()):
		return
	_hit_ids[victim.get_instance_id()] = true
	var data := {"angle": "flat", "elevation": 0.62, "hitstun_bonus": 0, "power_class": "strong", "projectile": true}
	victim.take_hit(owner_fighter, damage, bkb, kbg, data, velocity.normalized())
