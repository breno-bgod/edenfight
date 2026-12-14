extends Camera2D

# Camera multi-alvo do Eden Fight.
# Auditoria de jogabilidade (2026-12-14) corrigiu:
# - zoom invertido (afastava quando os lutadores se aproximavam e
#   aproximava quando se afastavam, perdendo-os da tela);
# - drift de Vector2(1,1) por frame;
# - remove_target com API do Godot 3 (remove -> erase);
# - usa global_position e atualiza o tamanho da tela a cada frame.

@export var move_speed = 0.12  # velocidade de perseguicao da posicao
@export var zoom_speed = 0.08  # velocidade de perseguicao do zoom
@export var min_zoom = 0.4    # zoom minimo (mais afastado)
@export var max_zoom = 1.6    # zoom maximo (mais perto)
@export var margin = Vector2(420, 320)  # folga ao redor dos alvos

var targets = []  # Array of targets to be tracked.

func setup_multitarget_camera(characterList):
	for character in characterList:
		add_target(character)
	make_current()
	add_target(Globals.centerStage)

func _process(_delta):
	if targets.is_empty():
		return
	var screen_size = get_viewport_rect().size
	# Centro entre os alvos
	var p = Vector2.ZERO
	for target in targets:
		p += target.global_position
	p /= targets.size()
	global_position = global_position.lerp(p, move_speed)
	# Retangulo que contem todos os alvos + margem
	var r = Rect2(global_position, Vector2.ONE)
	for target in targets:
		r = r.expand(target.global_position)
	r = r.grow_individual(margin.x, margin.y, margin.x, margin.y)
	# Zoom para caber o retangulo na tela: zoom = tela / retangulo
	var z: float
	if r.size.x > r.size.y * screen_size.aspect():
		z = clampf(screen_size.x / r.size.x, min_zoom, max_zoom)
	else:
		z = clampf(screen_size.y / r.size.y, min_zoom, max_zoom)
	zoom = zoom.lerp(Vector2.ONE * z, zoom_speed)

func add_target(t):
	if not t in targets:
		targets.append(t)

func remove_target(t):
	targets.erase(t)
