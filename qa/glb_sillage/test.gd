extends SceneTree
func _initialize():
	call_deferred("verify")
func verify():
	var scene = load("res://WAGORA-Sillage-animated.glb")
	if not scene is PackedScene:
		printerr("LOAD_FAILED")
		quit(1)
		return
	var instance: Node = scene.instantiate()
	root.add_child(instance)
	var skeletons: Array[Node] = instance.find_children("*","Skeleton3D",true,false)
	var players: Array[Node] = instance.find_children("*","AnimationPlayer",true,false)
	if skeletons.size()!=1 or players.size()!=1:
		printerr("STRUCTURE_FAILED")
		quit(1)
		return
	var s: Skeleton3D = skeletons[0]
	var p: AnimationPlayer = players[0]
	var failed := false
	for b in ["Socket_Kovi","Socket_Nim","Socket_Camera","Socket_Headlight","Socket_Front_Attach","Socket_Rear_Attach","Wheel_Front_L","Wheel_Front_R","Wheel_Rear_L","Wheel_Rear_R"]:
		if s.find_bone(b)<0:
			printerr("MISSING ",b)
			failed=true
	var n := 0
	for clip in p.get_animation_list():
		if clip=="RESET": continue
		var anim = p.get_animation(clip)
		if anim.length<=0.1 or anim.get_track_count()==0: failed=true
		p.play(clip)
		p.advance(anim.length*0.37)
		for i in s.get_bone_count():
			var x=s.get_bone_pose(i)
			if not x.origin.is_finite() or not x.basis.is_finite(): failed=true
		p.stop()
		n+=1
	p.play("Sillage_Roll_Cruise")
	p.seek(0.15,true)
	var r1: Quaternion = s.get_bone_pose_rotation(s.find_bone("Wheel_Front_L"))
	p.seek(0.45,true)
	var r2: Quaternion = s.get_bone_pose_rotation(s.find_bone("Wheel_Front_L"))
	var wheel_moved := absf(r1.dot(r2))<0.999
	print("SILLAGE CHECK: ",n," clips, ",s.get_bone_count()," bones, wheel motion=",wheel_moved)
	quit(1 if failed or n!=15 or not wheel_moved else 0)
