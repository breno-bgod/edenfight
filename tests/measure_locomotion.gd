extends Node3D

# Mede a velocidade nativa (m/s do modelo) dos clips de locomocao:
# durante a fase de apoio (pe no chao), o pe viaja para tras em relacao
# ao corpo; velocidade nativa = viagem do apoio / duracao do apoio.

func _ready():
	var knight = load("res://Characters/Placeholder3D/Knight.glb").instantiate()
	add_child(knight)
	var ap = AnimationPlayer.new()
	knight.add_child(ap)
	ap.add_animation_library("kaykit", load("res://Characters/Placeholder3D/kaykit_clips.tres"))
	var skel = knight.find_child("Skeleton3D", true, false)
	for clip in ["Running_A", "Walking_A", "Walking_Backwards"]:
		var anim = ap.get_animation("kaykit/" + clip)
		var length = anim.length
		ap.play("kaykit/" + clip)
		ap.speed_scale = 1.0
		var samples = {}
		for bone_name in ["foot.l", "foot.r"]:
			var idx = skel.find_bone(bone_name)
			var pts = []
			var steps = 120
			for i in steps + 1:
				var t = length * float(i) / steps
				ap.seek(t, true)
				var pos = skel.get_bone_global_pose(idx).origin
				pts.append(Vector2(t, pos.z))
				pts.append(Vector2(-pos.y, 0)) # placeholder removido abaixo
				pts.pop_back()
			# apoio: pe perto do chao (y minimo + 15% da amplitude)
			var ys = []
			for i in steps + 1:
				var t = length * float(i) / steps
				ap.seek(t, true)
				ys.append(skel.get_bone_global_pose(idx).origin.y)
			var ymin = ys.min()
			var ymax = ys.max()
			var thresh = ymin + (ymax - ymin) * 0.2
			# maior trecho continuo em apoio
			var best = Vector2.ZERO
			var start = -1
			for i in steps + 2:
				var in_stance = i <= steps and ys[i] <= thresh
				if in_stance and start < 0:
					start = i
				if !in_stance and start >= 0:
					var z0 = pts[start].y
					var z1 = pts[i - 1].y
					var travel = absf(z1 - z0)
					var dur = length * float(i - 1 - start) / steps
					if dur > 0.01 and travel / dur > best.x:
						best = Vector2(travel / dur, travel)
					start = -1
			samples[bone_name] = best
		print("MEASURE ", clip, " len=", length, " foot.l speed=", samples["foot.l"].x, " foot.r speed=", samples["foot.r"].x)
	print("MEASURE DONE")
	get_tree().quit(0)
