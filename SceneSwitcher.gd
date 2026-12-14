extends Node


var loader
var wait_frames
var time_max = 100 # msec
var current_scene = null

var characterSelect = "res://CharacterSelect/CharacterSelect.tscn"
var resultScreen = "res://Results/ResultScreen.tscn"
var smashScene = ""

func _ready():
	var root = get_tree().get_root()
	current_scene = root.get_child(root.get_child_count() - 1)

func goto_scene(path):
	# Godot 4: load_threaded_request retorna um Error (int), nao um loader.
	# O codigo original (Godot 3) chamava loader.poll() e quebrava a cada
	# frame ao fim da partida. Aqui guardamos o caminho e consultamos o
	# status com load_threaded_get_status.
	var err = ResourceLoader.load_threaded_request(path)
	if err != OK: # check for errors
#		show_error()
		return
	loader = path
	set_process(true)

	current_scene.queue_free() # get rid of the old scene

	# start your "loading..." animation
#	get_node("animation").play("loading")

	wait_frames = 1

func _process(time):
	if loader == null:
		# no need to process anymore
		set_process(false)
		return

	if wait_frames > 0: # wait for frames to let the "loading" animation show up
		wait_frames -= 1
		return

	var progress = []
	var status = ResourceLoader.load_threaded_get_status(loader, progress)
	if status == ResourceLoader.THREAD_LOAD_LOADED: # Finished loading.
		var resource = ResourceLoader.load_threaded_get(loader)
		loader = null
		set_new_scene(resource)
	elif status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		pass # update_progress(progress[0]) se um dia houver tela de loading
	else: # error during loading
		loader = null
		set_process(false)

func update_progress(progress_value = 0.0):
	# Auditoria: guard — sem no "animation"/"progress" ou sem animacao
	# atual, isto spamava "AnimationPlayer has no current animation".
	if !has_node("progress") or !has_node("animation"):
		return
	var progress = progress_value
	get_node("progress").set_progress(progress)
	var anim = get_node("animation")
	if anim.current_animation == "":
		return
	var length = anim.get_current_animation_length()
	if length <= 0:
		return
	anim.seek(progress * length, true)

func set_new_scene(scene_resource):
	current_scene = scene_resource.instantiate()
	get_node("/root").add_child(current_scene)


func _deferred_goto_scene(path):
	current_scene.free()

	var s = ResourceLoader.load(path)

	current_scene = s.instantiate()

	get_tree().get_root().add_child(current_scene)

	get_tree().set_current_scene(current_scene)
