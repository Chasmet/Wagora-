extends SceneTree

var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("verify")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL: ", message)

func frames(count: int) -> void:
	for i in count:
		await process_frame

func verify() -> void:
	var packed: PackedScene = load("res://assets/effects/nim/NimLuminous.tscn")
	var nim = packed.instantiate()
	root.add_child(nim)
	await frames(4)
	check(is_instance_valid(nim.aura), "Aura instance")
	check(is_instance_valid(nim.attachment), "BoneAttachment3D")
	if not is_instance_valid(nim.aura):
		quit(1)
		return
	var aura = nim.aura
	check(nim.attachment.bone_name == "body" and nim.attachment.bone_idx >= 0, "Attachment to animated body bone")
	check(aura.current_mode == &"idle", "Idle mode")
	check(aura.motes.multimesh.instance_count == 20, "Medium particle count")
	check(aura.light.light_energy > 0.1 and aura.light.omni_range > 1.0, "Real omni light is active")
	var idle_energy: float = aura.light.light_energy
	var pos1: Vector3 = nim.attachment.global_position
	await frames(20)
	var pos2: Vector3 = nim.attachment.global_position
	check(pos1.distance_to(pos2) > 0.0001, "Aura parent follows animated hover")
	pos1 = aura._submitted_mote_positions[0]
	await frames(12)
	pos2 = aura._submitted_mote_positions[0]
	check(pos1.distance_to(pos2) > 0.0001, "Animated 3D orbit")
	nim.play_action(&"Nim_Light_Pulse")
	await frames(15)
	check(aura.current_mode == &"guide", "Guiding light linked to GLB animation")
	check(aura.pulse_progress >= 0.0 and aura.pulse_progress < 1.0, "Animated pulse")
	check(aura.light.light_energy > idle_energy, "Dynamic light brightens")
	nim.play_action(&"Nim_Defensive_Attack")
	await frames(15)
	check(aura.current_mode == &"defend", "Defensive animation switches aura")
	check(aura.pulse_power > 1.0, "Defensive pulse")
	await frames(100)
	check(aura.current_mode == &"idle", "Return to idle after action")
	check(aura.pulse_progress == -1.0, "Pulse stops")
	nim.play_action(&"Nim_Rest")
	await frames(60)
	check(aura.current_mode == &"rest", "Rest mode")
	check(aura.light.light_energy < idle_energy, "Rest dims real light")
	aura.set_quality_level(0)
	check(aura.motes.multimesh.instance_count == 8, "Low mobile quality")
	aura.set_quality_level(2)
	check(aura.motes.multimesh.instance_count == 32, "High quality")
	aura.enable_world_light = false
	await frames(3)
	check(not aura.light.visible, "World light can be disabled")
	aura.reduce_motion = true
	aura.trigger_pulse()
	await frames(3)
	check(aura.corona.material_override.get_shader_parameter("wave_progress") == -1.0, "Reduced motion removes visible wave")
	var second = packed.instantiate()
	root.add_child(second)
	await frames(3)
	check(second.aura.corona.material_override != aura.corona.material_override, "Instances have separate shader material")
	check(second.aura.motes.multimesh != aura.motes.multimesh, "Instances have separate particle mesh")
	print("NIM_AURA_TEST: ", "PASS" if failures.is_empty() else "FAIL", " failures=",failures.size(), "; rig, light, motes, pulse, transitions, quality, reduced motion, isolation.")
	quit(0 if failures.is_empty() else 1)
