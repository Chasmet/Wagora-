extends Node3D

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#17192d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#7481b5")
	env.ambient_light_energy = 0.13
	var wrld := WorldEnvironment.new()
	wrld.environment = env
	add_child(wrld)
	var camera := Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0.70, 0.76, 1.33)
	camera.look_at(Vector3(0,0.43,0))
	camera.fov = 30.0
	camera.current = true
	var directional := DirectionalLight3D.new()
	add_child(directional)
	directional.rotation_degrees = Vector3(-35,-35,0)
	directional.light_color = Color("#8c9cd8")
	directional.light_energy = 0.22
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(8,8)
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color("#484a63")
	floor_material.roughness = 0.88
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	floor_node.material_override = floor_material
	add_child(floor_node)
	# Small rocks and crystals show real illumination of nearby geometry.
	for i in 12:
		var angle := i * TAU / 12.0
		var stone := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.10
		sphere.height = 0.20
		stone.mesh = sphere
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#636482") if i % 3 != 0 else Color("#768ed5")
		material.roughness = 0.66
		stone.material_override = material
		stone.position = Vector3(cos(angle) * (0.48 + 0.08 * (i % 3)),0.05,sin(angle) * (0.48 + 0.08 * (i % 3)))
		stone.scale = Vector3(0.9,0.8 + (i % 3) * 0.22,0.85)
		add_child(stone)
	var ui := CanvasLayer.new()
	add_child(ui)
	var panel := VBoxContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 22
	panel.offset_right = -22
	panel.offset_top = -126
	panel.offset_bottom = -18
	ui.add_child(panel)
	var title := Label.new()
	title.text = "NIM — Aura astrale"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	panel.add_child(title)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(buttons)
	for pair in [["Repos","Nim_Rest"],["Exploration","Nim_Inspect"],["Impulsion","Nim_Light_Pulse"],["Défense","Nim_Defensive_Attack"],["Normal","Nim_Idle_Hover"]]:
		var button := Button.new()
		button.text = pair[0]
		button.custom_minimum_size.y = 44.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func(): $Nim.play_action(StringName(pair[1])))
		buttons.add_child(button)
