extends Node3D
var ext_scene: Node3D
var room_scene: Node3D
var cam: Camera3D
var title_label: Label
var angle := 0.0
var interior := false
var ext_players: Array[AnimationPlayer] = []
func spawn_model(path: String, p: Node) -> Node3D:
    var sc = load("res://models/" + path)
    if not sc is PackedScene:
        push_error("Asset manquant: " + path)
        return null
    var instance = sc.instantiate() as Node3D
    p.add_child(instance)
    return instance
func _ready():
    var environment_node = WorldEnvironment.new()
    var env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.012, 0.024, 0.044)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.73, 0.82, 0.92)
    env.ambient_light_energy = 0.55
    environment_node.environment = env
    add_child(environment_node)
    ext_scene = spawn_model("WAGORA-Elytron-Exterieur-animated.glb", self)
    room_scene = spawn_model("WAGORA-Elytron-Salle-du-Conseil-animated.glb", self)
    if ext_scene == null or room_scene == null:
        return
    room_scene.position = Vector3(1500, 0, 0)
    for n in ["Veyran", "Dorian-Vale", "Sareth", "Odran", "Malken"]:
        var marker = room_scene.find_child("Socket_Doyen_" + n.replace("-", "_"),true,false) as Node3D
        if marker != null:
            var actor = spawn_model("WAGORA-Conseil-"+n+"-V2-Visage-animated.glb", room_scene)
            if actor != null:
                actor.global_transform = marker.global_transform
                play_first(actor, "Idle_Breathe")
    play_first(ext_scene, "Gravity_Ring_Rotation")
    play_first(room_scene, "Renaissance_Hologram")
    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-47, -38, 0)
    sun.light_energy = 1.65
    sun.shadow_enabled = true
    add_child(sun)
    var fill = OmniLight3D.new()
    fill.position = room_scene.position + Vector3(0,4.2,0)
    fill.omni_range = 18
    fill.light_energy = 3.2
    fill.light_color = Color(0.71,0.87,1)
    add_child(fill)
    cam = Camera3D.new()
    cam.far = 2500
    add_child(cam)
    cam.make_current()
    var ui = CanvasLayer.new()
    add_child(ui)
    title_label = Label.new()
    title_label.position = Vector2(24,22)
    title_label.add_theme_font_size_override("font_size",22)
    ui.add_child(title_label)
    var button = Button.new()
    button.text = "Changer de plan"
    button.position = Vector2(24,64)
    button.pressed.connect(toggle_shot)
    ui.add_child(button)
    set_camera()
func play_first(root: Node3D, clip: String):
    var p = root.find_children("*","AnimationPlayer",true,false)
    if p.size() > 0 and p[0].has_animation(clip):
        var a = p[0].get_animation(clip)
        a.loop_mode = Animation.LOOP_LINEAR
        p[0].play(clip)
func toggle_shot():
    interior = not interior
    set_camera()
func set_camera():
    if cam == null: return
    ext_scene.visible = not interior
    room_scene.visible = interior
    if interior:
        cam.position = room_scene.position + Vector3(0,3.55,7.3)
        cam.look_at(room_scene.position + Vector3(0,1.5,-0.5))
        cam.fov = 70
        title_label.text = "ÉLYTRON / Salle du Conseil des Cinq"
    else:
        cam.position = Vector3(168,105,-206)
        cam.look_at(Vector3.ZERO)
        cam.fov = 48
        title_label.text = "ÉLYTRON / Observatoire orbital"
func _unhandled_input(event):
    if event.is_action_pressed("ui_accept"):
        toggle_shot()
