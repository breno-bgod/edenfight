extends Area3D
# Arrow3D — flecha do arqueiro (Rogue) no Coliseu 3D.
# Movimento manual com varredura por raycast (sem tunelamento a 42 m/s),
# queda leve por gravidade, acerta hurtboxes e refugios, e e destruida
# pela investida Despertada do Knight (regra da base 2.5D).

const CombatMath = preload("res://Coliseu3D/CombatMath3D.gd")

var owner_fighter = null
var velocity := Vector3.ZERO
var damage := 8.0
var bkb := 40.0
var kbg := 0.30
var hitstun_bonus := 0
var _life := 2.5
var _done := false


func setup(p_owner, dir: Vector3, speed: float, p_damage: float, p_bkb: float, p_kbg: float, p_bonus: int) -> void:
	owner_fighter = p_owner
	velocity = dir.normalized() * speed
	damage = p_damage
	bkb = p_bkb
	kbg = p_kbg
	hitstun_bonus = p_bonus


func _ready() -> void:
	collision_layer = 16 # layer 5
	collision_mask = 1 | 4 | 8 # mundo (corpos), hurtboxes, hitboxes
	monitoring = true
	monitorable = false
	add_to_group("projectile")
	var shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.16
	shape.shape = sph
	add_child(shape)
	# Visual simples: haste fina + ponta
	var shaft := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.02
	cyl.bottom_radius = 0.02
	cyl.height = 0.7
	cyl.radial_segments = 6
	shaft.mesh = cyl
	shaft.rotation_degrees = Vector3(90, 0, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.38, 0.2)
	shaft.material_override = mat
	add_child(shaft)
	var tip := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.05
	cone.height = 0.16
	cone.radial_segments = 6
	tip.mesh = cone
	tip.rotation_degrees = Vector3(90, 0, 0)
	tip.position = Vector3(0, 0, -0.4)
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.85, 0.85, 0.9)
	tip.material_override = tmat
	add_child(tip)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_orient()


func _physics_process(delta: float) -> void:
	if _done:
		return
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	velocity.y -= 5.0 * delta
	var from := global_position
	var to := from + velocity * delta
	# Varredura: raycast do passo para nao atravessar alvos finos
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 4, [get_rid()])
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit["position"]
		_resolve_hit(hit["collider"])
		return
	global_position = to
	_orient()


func _orient() -> void:
	if velocity.length() > 0.1:
		var target := global_position + velocity
		if global_position.distance_to(target) > 0.01:
			look_at(target, Vector3.UP)


func _resolve_hit(collider: Object) -> void:
	if _done:
		return
	if collider is Area3D:
		_on_area_entered(collider)
	elif collider != null:
		_done = true
		queue_free()


func _on_body_entered(_body: Node3D) -> void:
	if _done:
		return
	_done = true
	queue_free()


func _on_area_entered(area: Area3D) -> void:
	if _done:
		return
	# Regra da biblioteca (S5): golpes fortes destroem projeteis fracos.
	# A hitbox ativa de golpe forte carrega a meta destroys_projectiles.
	if area.is_in_group("hitbox") and bool(area.get_meta("destroys_projectiles", false)):
		_done = true
		queue_free()
		return
	if area.is_in_group("refuge_hurtbox"):
		var refuge = area.get_meta("refuge")
		if refuge != null:
			refuge.take_damage(damage)
		_done = true
		queue_free()
		return
	if not area.is_in_group("hurtbox"):
		return
	var victim = area.get_meta("fighter")
	if victim == null or victim == owner_fighter or not victim.alive:
		return
	_done = true
	var dir := velocity.normalized()
	var elev := clampf(asin(clampf(dir.y, -1.0, 1.0)), deg_to_rad(5.0), deg_to_rad(40.0))
	var data := {"angle": "flat", "elevation": elev, "hitstun_bonus": hitstun_bonus, "power_class": "weak", "projectile": true}
	victim.take_hit(owner_fighter, damage, bkb, kbg, data, dir)
	queue_free()
