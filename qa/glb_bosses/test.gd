extends SceneTree
func _initialize():
	call_deferred("verify")
func verify():
	var failed := false
	var count := 0
	var clips_total := 0
	var bones_total := 0
	for file in DirAccess.get_files_at("res://"):
		if not file.ends_with("-animated.glb"): continue
		var loaded = load("res://"+file)
		if not loaded is PackedScene:
			printerr("LOAD_FAILED ",file)
			failed = true
			continue
		var inst: Node = loaded.instantiate()
		root.add_child(inst)
		var ss: Array[Node] = inst.find_children("*","Skeleton3D",true,false)
		var ps: Array[Node] = inst.find_children("*","AnimationPlayer",true,false)
		if ss.size()!=1 or ps.size()!=1:
			printerr("STRUCTURE_FAILED ",file)
			failed=true
			inst.free()
			continue
		var sk: Skeleton3D = ss[0]
		var pl: AnimationPlayer = ps[0]
		var clips := 0
		var moving := 0
		for clip in pl.get_animation_list():
			if clip=="RESET": continue
			var a: Animation = pl.get_animation(clip)
			if a.length<=0.1 or a.get_track_count()==0:
				failed=true
				printerr("BAD_CLIP ",clip)
				continue
			pl.play(clip)
			pl.seek(a.length*0.19,true)
			var before: Array[Transform3D]=[]
			for i in sk.get_bone_count(): before.append(sk.get_bone_pose(i))
			pl.seek(a.length*0.57,true)
			var motion := false
			for i in sk.get_bone_count():
				var x: Transform3D = sk.get_bone_pose(i)
				if not x.origin.is_finite() or not x.basis.is_finite(): failed=true
				if not x.is_equal_approx(before[i]): motion=true
			if motion: moving+=1
			else:
				printerr("STATIC_CLIP ",clip)
				failed=true
			clips+=1
			pl.stop()
		if clips!=14 or moving!=14 or sk.find_bone("Socket_Impact")<0 or sk.find_bone("Socket_Aura")<0:
			failed=true
		count+=1
		clips_total+=clips
		bones_total+=sk.get_bone_count()
		print("BOSS PASS ",file," bones=",sk.get_bone_count()," clips=",clips," moving=",moving)
		inst.free()
	print("BOSS SUMMARY models=",count," clips=",clips_total," bones=",bones_total," failed=",failed)
	quit(1 if failed or count!=10 or clips_total!=140 else 0)
