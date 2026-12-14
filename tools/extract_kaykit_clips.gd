extends SceneTree
# Extrai os clips KayKit (Rig_Medium) usados pelo visual 3D da M2 para uma
# AnimationLibrary unica: Characters/Placeholder3D/kaykit_clips.tres
#
# Uso (Godot 4.7, headless):
#   1. Copie os GLBs de animacao do zip KayKit-CharacterAnimations-Free-1.1
#      (Animations/gltf/Rig_Medium/*.glb) para Characters/Placeholder3D/source_anims/
#   2. godot --headless --path . --import
#   3. godot --headless --path . --script res://tools/extract_kaykit_clips.gd
#
# Os GLBs-fonte nao sao versionados (ficam nos zips CC0 originais); a
# biblioteca .tres gerada e o que o jogo carrega. Licencas em
# Characters/Placeholder3D/LICENSE-KayKit-*.txt (CC0, Kay Lousberg).

const SOURCE_DIR = "res://Characters/Placeholder3D/source_anims"
const OUT_PATH = "res://Characters/Placeholder3D/kaykit_clips.tres"

# arquivo-fonte -> clips aproveitados
const WANTED = {
	"Rig_Medium_MovementBasic.glb": ["Walking_A", "Running_A", "Jump_Start", "Jump_Idle", "Jump_Land", "Jump_Full_Short", "Jump_Full_Long"],
	"Rig_Medium_MovementAdvanced.glb": ["Crouching", "Dodge_Forward", "Dodge_Backward", "Walking_Backwards"],
	"Rig_Medium_CombatMelee.glb": ["Melee_Unarmed_Attack_Punch_A", "Melee_Unarmed_Attack_Kick", "Melee_Unarmed_Idle", "Melee_1H_Attack_Slice_Horizontal", "Melee_1H_Attack_Slice_Diagonal", "Melee_1H_Attack_Chop", "Melee_1H_Attack_Stab", "Melee_1H_Attack_Jump_Chop", "Melee_2H_Attack_Slice", "Melee_2H_Attack_Chop", "Melee_2H_Attack_Spin", "Melee_2H_Attack_Spinning", "Melee_Block", "Melee_Blocking", "Melee_Block_Attack"],
	"Rig_Medium_CombatRanged.glb": ["Ranged_Magic_Shoot", "Ranged_Magic_Spellcasting", "Ranged_Magic_Summon", "Ranged_Magic_Raise"],
	"Rig_Medium_General.glb": ["Idle_A", "Idle_B", "Hit_A", "Hit_B", "Death_A", "Spawn_Ground", "Spawn_Air", "Throw", "PickUp", "Interact", "Use_Item"],
	"Rig_Medium_Simulation.glb": ["Lie_StandUp", "Lie_Idle", "Cheering", "Waving"],
}

const LOOPING = ["Idle_A", "Idle_B", "Walking_A", "Running_A", "Walking_Backwards", "Jump_Idle", "Crouching", "Melee_Blocking", "Melee_Unarmed_Idle", "Lie_Idle"]

func _init():
	var lib = AnimationLibrary.new()
	var total = 0
	var missing = []
	for file_name in WANTED.keys():
		var path = SOURCE_DIR + "/" + file_name
		var scene = load(path)
		if scene == null:
			missing.append(path)
			continue
		var inst = scene.instantiate()
		var ap = inst.find_child("AnimationPlayer", true, false)
		if ap == null:
			missing.append(path + " (sem AnimationPlayer)")
			continue
		for clip_name in WANTED[file_name]:
			if not ap.has_animation(clip_name):
				missing.append(file_name + ":" + clip_name)
				continue
			var anim = ap.get_animation(clip_name).duplicate()
			anim.loop_mode = Animation.LOOP_LINEAR if clip_name in LOOPING else Animation.LOOP_NONE
			_strip_root_motion_xz(anim)
			lib.add_animation(clip_name, anim)
			total += 1
			print("CLIP OK ", clip_name, " len=", snappedf(anim.length, 0.01), " loop=", anim.loop_mode, " tracks=", anim.get_track_count())
		inst.free()
	if missing.size() > 0:
		for m in missing:
			printerr("CLIP MISSING: ", m)
		quit(1)
		return
	var err = ResourceSaver.save(lib, OUT_PATH)
	print("EXTRACT DONE clips=", total, " save_err=", err, " out=", OUT_PATH)
	quit(0 if err == OK else 1)

# Garante animacao "in-place": zera X/Z das chaves de posicao do osso root
# (o deslocamento no plano e da fisica 2D; o modelo 3D nao pode derivar no
# viewport). Y (bob vertical) e preservado.
func _strip_root_motion_xz(anim: Animation):
	for t in anim.get_track_count():
		if anim.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		var p = str(anim.track_get_path(t))
		if not p.ends_with(":root"):
			continue
		for k in anim.track_get_key_count(t):
			var v: Vector3 = anim.track_get_key_value(t, k)
			anim.track_set_key_value(t, k, Vector3(0.0, v.y, 0.0))
		print("  root-motion XZ zerado em ", anim.resource_name, " track ", t)
