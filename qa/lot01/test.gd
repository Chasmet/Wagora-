extends SceneTree
var errors: int = 0
var count: int = 0
var clips: int = 0
func collect(node:Node, cls:String) -> Node:
	if node.is_class(cls): return node
	for child in node.get_children():
		var result=collect(child,cls)
		if result!=null:return result
	return null
func pose(s:Skeleton3D)->Array[Transform3D]:
	var out:Array[Transform3D]=[]
	for i in range(s.get_bone_count()):
		out.append(s.get_bone_pose(i))
	return out
func run_test():
	var files=DirAccess.get_files_at("res://models")
	for f in files:
		if not f.ends_with(".glb"):continue
		var packed=load("res://models/"+f) as PackedScene
		if packed==null:
			errors+=1
			print("FAIL import ",f)
			continue
		var model=packed.instantiate()
		root.add_child(model)
		var sk=collect(model,"Skeleton3D") as Skeleton3D
		var pl=collect(model,"AnimationPlayer") as AnimationPlayer
		if sk==null or pl==null:
			errors+=1
			print("FAIL missing skeleton/player ",f)
			model.queue_free()
			continue
		var expected=8 if f.contains("Ennemi") else (4 if f.contains("Coffre") else 3)
		var checked=0
		for a in pl.get_animation_list():
			if a=="RESET":continue
			var anim=pl.get_animation(a)
			pl.play(a)
			pl.seek(0.0,true)
			pl.advance(0)
			var start=pose(sk)
			var moving=false
			for fract in [0.19,0.43,0.71,0.96]:
				pl.seek(anim.length*fract,true)
				pl.advance(0)
				var pp=pose(sk)
				for i in range(pp.size()):
					if not pp[i].is_finite():
						errors+=1
					if not start[i].is_equal_approx(pp[i]):
						moving=true
			if not moving:
				errors+=1
				print("FAIL static clip ",f," ",a)
			checked+=1
			clips+=1
		if expected!=checked:
			print("FAIL expected ",expected," actual ",checked," ",f)
			errors+=1
		print("OK ",f," | bones=",sk.get_bone_count()," | clips=",checked)
		count+=1
		model.queue_free()
		await process_frame
	print("RESULT models=",count," clips=",clips," errors=",errors)
	quit(1 if errors>0 or count!=20 or clips!=111 else 0)
func _initialize():
	call_deferred("run_test")
