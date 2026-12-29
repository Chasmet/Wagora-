extends Node3D
## Standalone visual recipe, not a complete chapter. No gameplay damage or mandatory camera shake.
var catalog: Dictionary
var world: Node3D
var cam: Camera3D
var hud: Label
var chapter: int = 0
var ambient: GPUParticles3D
var burst: GPUParticles3D
var flash: OmniLight3D
var wave: MeshInstance3D
var effect_timer: float = 0.0
var reduced_effects: bool = false
var camera_base := Vector3(8, 5.3, -8)
var rng := RandomNumberGenerator.new()
var clock: float = 0.0

func _ready() -> void:
    catalog = JSON.parse_string(FileAccess.get_file_as_string("res://Registre-WAGORA-Lot02.json"))
    rng.seed = 1873
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(16, 16)
    layer.add_child(panel)
    hud = Label.new()
    hud.add_theme_font_size_override("font_size", 17)
    panel.add_child(hud)
    var buttons := HBoxContainer.new()
    buttons.position = Vector2(16, 90)
    layer.add_child(buttons)
    for pair in [["Précédent", -1], ["Suivant", 1], ["Effet", 0], ["Effets réduits", 2]]:
        var b := Button.new()
        b.text = pair[0]
        if pair[1] == 0:
            b.pressed.connect(trigger_effect)
        elif pair[1] == 2:
            b.pressed.connect(toggle_reduced)
        else:
            b.pressed.connect(change_chapter.bind(int(pair[1])))
        buttons.add_child(b)
    load_chapter(0)

func change_chapter(delta: int) -> void:
    load_chapter(posmod(chapter + delta, 10))

func toggle_reduced() -> void:
    reduced_effects = not reduced_effects
    if is_instance_valid(ambient):
        ambient.amount = 32 if reduced_effects else 120
    if is_instance_valid(burst):
        burst.amount = 18 if reduced_effects else 72

func add_model(path: String, pos: Vector3 = Vector3.ZERO) -> Node3D:
    var scene := load("res://" + path) as PackedScene
    assert(scene != null, path)
    var inst := scene.instantiate() as Node3D
    world.add_child(inst)
    inst.position = pos
    for ap in inst.find_children("*", "AnimationPlayer", true, false):
        var anim := ap as AnimationPlayer
        if anim.get_animation_list().size() > 0:
            var clip: StringName = anim.get_animation_list()[0]
            anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
            anim.play(clip)
    return inst

func collision_plate(pos: Vector3, size: Vector3) -> void:
    var body := StaticBody3D.new()
    world.add_child(body)
    body.position = pos
    var shape := BoxShape3D.new()
    shape.size = size
    var coll := CollisionShape3D.new()
    coll.shape = shape
    body.add_child(coll)

func load_chapter(index: int) -> void:
    chapter = index
    if is_instance_valid(world):
        remove_child(world)
        world.queue_free()
    world = Node3D.new()
    add_child(world)
    var data: Dictionary = catalog.chapters[index]
    var folder := "assets/CH%02d-%s/WAGORA-CH%02d-" % [index + 1, data.slug, index + 1]
    add_model(folder + "Panorama-anime.glb")
    add_model(folder + "Gare-anime.glb")
    for j in range(6):
        add_model(folder + "Rail-Droit.glb", Vector3(0, 0, j * 8))
        collision_plate(Vector3(0, -0.12, j * 8 + 4), Vector3(2.1, 0.26, 8))
    # The curved and sloped modules exist independently; this preview prioritises the straight vista.
    collision_plate(Vector3(3, -0.16, 4), Vector3(4.5, 0.32, 8))
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    var tint := Color.html(data.sky_color)
    sky_mat.sky_top_color = tint.darkened(0.35)
    sky_mat.sky_horizon_color = tint.lightened(0.35)
    sky_mat.ground_bottom_color = Color(0.12, 0.14, 0.17)
    sky_mat.ground_horizon_color = tint
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = tint.lightened(0.6)
    env.ambient_light_energy = 0.75
    env.fog_enabled = true
    env.fog_light_color = tint
    env.fog_density = 0.013 if index != 8 else 0.032
    var we := WorldEnvironment.new()
    we.environment = env
    world.add_child(we)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-42, -30, 0)
    sun.light_color = Color(1.0, 0.91, 0.78) if index in [0, 1, 3, 7] else Color(0.77, 0.86, 1.0)
    sun.light_energy = 1.3 if index not in [2, 8, 9] else 0.7
    sun.shadow_enabled = true
    world.add_child(sun)
    cam = Camera3D.new()
    world.add_child(cam)
    cam.position = camera_base
    cam.look_at(Vector3(0, 1.7, 18))
    cam.fov = 69
    cam.current = true
    ambient = make_particles(false, index)
    ambient.position = Vector3(0, 5.5, 20)
    ambient.emitting = true
    burst = make_particles(true, index)
    burst.position = Vector3(6, 1.5, 18)
    burst.emitting = false
    flash = OmniLight3D.new()
    flash.position = burst.position
    flash.light_color = Color.html(data.glow)
    flash.omni_range = 9.0
    flash.light_energy = 0
    world.add_child(flash)
    wave = MeshInstance3D.new()
    var ring := TorusMesh.new()
    ring.inner_radius = 0.88
    ring.outer_radius = 1.0
    ring.rings = 24
    ring.ring_segments = 8
    var wm := StandardMaterial3D.new()
    wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    wm.albedo_color = Color.html(data.glow)
    wm.albedo_color.a = 0.55
    ring.material = wm
    wave.mesh = ring
    wave.position = burst.position - Vector3(0,0.65,0)
    wave.visible = false
    world.add_child(wave)
    hud.text = "%02d · %s — %s\n%s\nAperçu de ressources • flèches / espace" % [index + 1, data.name, data.station, data.effects]
    effect_timer = 0
    clock = 0

func make_particles(explosion: bool, index: int) -> GPUParticles3D:
    var p := GPUParticles3D.new()
    p.amount = (18 if reduced_effects else 72) if explosion else (32 if reduced_effects else 120)
    p.lifetime = 1.45 if explosion else 5.0
    p.one_shot = explosion
    p.explosiveness = 0.91 if explosion else 0.0
    p.visibility_aabb = AABB(Vector3(-40,-20,-40),Vector3(80,40,80))
    p.emitting = false
    var pm := ParticleProcessMaterial.new()
    pm.direction = Vector3(0, 1, 0) if explosion else Vector3(0.5,-0.65,0.12)
    pm.spread = 85.0 if explosion else 30.0
    pm.gravity = Vector3(0,-5,0) if explosion else Vector3(0,0.03 if index in [2,3,7,9] else -0.08,0)
    pm.initial_velocity_min = 2.5 if explosion else 0.12
    pm.initial_velocity_max = 7.5 if explosion else 0.8
    pm.damping_min = 0.4
    pm.damping_max = 1.3
    pm.scale_min = 0.3 if explosion else 0.15
    pm.scale_max = 1.2 if explosion else 0.65
    if not explosion:
        pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
        pm.emission_box_extents = Vector3(12, 4, 25)
    var colors: Array[Color] = [Color("c4d79a"), Color("a6df83"), Color("c49cff"), Color("ff6c32"), Color("b9f4ff"), Color("e6f3ff"), Color("a3d8ff"), Color("ffc44c"), Color("ded0e5"), Color("86e4ff")]
    pm.color = colors[index]
    # Per-chapter direction, spread, gravity and speed: water is a geyser,
    # snow falls, ash rises, the factory sparks, ruins shed stone.
    if explosion:
        match index:
            0, 8:
                pm.gravity = Vector3(0,-8,0)
                pm.initial_velocity_max = 5.2
            1:
                pm.gravity = Vector3(0,-1.2,0)
                pm.initial_velocity_max = 3.8
            2:
                pm.initial_velocity_max = 6.2
                pm.gravity = Vector3(0,-6,0)
            3:
                pm.spread = 36
                pm.initial_velocity_max = 9.0
            4:
                pm.spread = 20
                pm.initial_velocity_min = 4.0
                pm.initial_velocity_max = 8.5
                pm.gravity = Vector3(0,-7,0)
            5:
                pm.direction = Vector3(0.7,0.5,0.2)
                pm.gravity = Vector3(0,-2.0,0)
            6, 9:
                pm.gravity = Vector3.ZERO
                pm.initial_velocity_max = 7.0
            7:
                pm.direction = Vector3(1,0.6,0)
                pm.spread = 45
                pm.gravity = Vector3(0,-8,0)
    elif index in [3,7]:
        pm.direction = Vector3(0.3,1,0.1)
    elif index == 5:
        pm.direction = Vector3(1,-0.5,0)
        pm.initial_velocity_max = 1.6
    p.process_material = pm
    var mesh := SphereMesh.new()
    mesh.radius = 0.16 if explosion else 0.09
    mesh.height = mesh.radius * 2
    mesh.radial_segments = 6
    mesh.rings = 3
    var material := StandardMaterial3D.new()
    material.albedo_color = colors[index]
    material.emission_enabled = index in [2,3,7,9] or explosion
    material.emission = colors[index]
    material.emission_energy_multiplier = 1.2
    mesh.material = material
    if explosion and index in [0,2,7,8]:
        var shard := BoxMesh.new()
        shard.size = Vector3(0.20,0.33,0.15) if index != 2 else Vector3(0.11,0.44,0.12)
        shard.material = material
        p.draw_pass_1 = shard
    elif index == 1:
        var leaf := BoxMesh.new()
        leaf.size = Vector3(0.22,0.025,0.1)
        leaf.material = material
        p.draw_pass_1 = leaf
    else:
        p.draw_pass_1 = mesh
    world.add_child(p)
    return p

func trigger_effect() -> void:
    if is_instance_valid(burst):
        burst.restart()
        burst.emitting = true
        effect_timer = 1.0
        wave.visible = chapter in [2,3,4,6,9] and not reduced_effects
        if not reduced_effects:
            flash.light_energy = 3.0

func _process(delta: float) -> void:
    if not is_instance_valid(world):
        return
    clock += delta
    effect_timer = maxf(0.0, effect_timer - delta)
    flash.light_energy = 0.0 if reduced_effects else effect_timer * 2.5
    if is_instance_valid(wave) and wave.visible:
        wave.scale = Vector3.ONE * (0.25 + (1.0-effect_timer)*4.0)
        var wm := wave.mesh.material as StandardMaterial3D
        var col := wm.albedo_color
        col.a = effect_timer * 0.55
        wm.albedo_color = col
        if effect_timer <= 0.0 or reduced_effects:
            wave.visible = false
    cam.position = camera_base + Vector3(sin(clock*0.35)*0.45, sin(clock*0.26)*0.12, 0)

func _unhandled_key_input(event: InputEvent) -> void:
    if event.is_pressed() and not event.is_echo():
        if event.is_action_pressed("ui_right"):
            change_chapter(1)
        elif event.is_action_pressed("ui_left"):
            change_chapter(-1)
        elif event.is_action_pressed("ui_accept"):
            trigger_effect()
