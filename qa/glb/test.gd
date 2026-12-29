extends SceneTree

func _initialize():
	call_deferred("verify_all")

func verify_all():
	var failed := false
	for name in ["Kovi", "Nim"]:
		var path := "res://WAGORA-%s-animated.glb" % name
		var scene = load(path)
		if scene == null or !(scene is PackedScene):
			printerr("LOAD_FAILED ", name)
			failed = true
			continue
		var instance: Node = (scene as PackedScene).instantiate()
		root.add_child(instance)
		var skeletons: Array[Node] = instance.find_children("*", "Skeleton3D", true, false)
		var players: Array[Node] = instance.find_children("*", "AnimationPlayer", true, false)
		var meshes: Array[Node] = instance.find_children("*", "MeshInstance3D", true, false)
		if skeletons.size() != 1 or players.size() != 1 or meshes.size() < 1:
			printerr("STRUCTURE_FAILED ", name, " skeletons=",skeletons.size()," players=",players.size()," meshes=",meshes.size())
			failed = true
			instance.queue_free()
			continue
		var player: AnimationPlayer = players[0]
		var skel: Skeleton3D = skeletons[0]
		var clips = player.get_animation_list()
		var checked := 0
		for clip in clips:
			if clip == "RESET": continue
			var animation = player.get_animation(clip)
			if animation.length <= 0.1 or animation.get_track_count()==0:
				printerr("CLIP_FAILED ", name, ":", clip)
				failed = true
				continue
			player.play(clip)
			player.advance(animation.length*0.37)
			checked += 1
			# Every animated bone must have a finite pose.
			for i in skel.get_bone_count():
				var x = skel.get_bone_pose(i)
				if !x.origin.is_finite() or !x.basis.is_finite():
					printerr("NONFINITE_BONE ", name, ":",clip)
					failed = true
			player.stop()
		print("PASS ", name, " bones=",skel.get_bone_count()," meshes=",meshes.size()," anims=",checked," clips=",clips)
		if checked != 16: failed = true
		instance.queue_free()
	quit(1 if failed else 0)
