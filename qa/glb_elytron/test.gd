extends SceneTree
var failures := 0
func _initialize():
    call_deferred("run")
func check(ok: bool, message: String):
    if not ok:
        failures += 1
        printerr("FAIL: ", message)
func load_model(file: String) -> Node3D:
    var scene = load("res://models/" + file)
    check(scene is PackedScene, file + " import")
    if scene is PackedScene:
        var n = scene.instantiate() as Node3D
        get_root().add_child(n)
        return n
    return null
func get_player(n: Node3D) -> AnimationPlayer:
    var players = n.find_children("*", "AnimationPlayer", true, false)
    check(players.size() == 1, n.name + " AnimationPlayer")
    return players[0] if players.size() > 0 else null
func get_nodes(n: Node3D) -> Array:
    return n.find_children("*", "Node3D", true, false)
func check_motion(n: Node3D, p: AnimationPlayer, clip: String) -> bool:
    if p == null or not p.has_animation(clip):
        return false
    var nodes = get_nodes(n)
    p.play(clip)
    p.advance(0.0)
    var before = []
    for node in nodes:
        before.push_back(node.transform)
    p.advance(p.get_animation(clip).length * 0.39)
    var changed := false
    for i in range(nodes.size()):
        if not nodes[i].transform.is_equal_approx(before[i]):
            changed = true
            break
    p.stop()
    return changed
func run():
    var exterior = load_model("WAGORA-Elytron-Exterieur-animated.glb")
    var room = load_model("WAGORA-Elytron-Salle-du-Conseil-animated.glb")
    if exterior == null or room == null:
        quit(1)
        return
    var ep = get_player(exterior)
    var rp = get_player(room)
    for clip in ["Gravity_Ring_Rotation", "Drive_Pulse", "Sensor_Sweep", "Docking_Gates"]:
        var result = check_motion(exterior, ep, clip)
        check(result, "exterior " + clip)
        print("EXTERIEUR ", clip, " mouvement=", result)
    for clip in ["Chamber_Doors", "Renaissance_Hologram"]:
        var result = check_motion(room, rp, clip)
        check(result, "salle " + clip)
        print("SALLE ", clip, " mouvement=", result)
    for m in ["Socket_Docking_Port", "Socket_Docking_Starboard", "Socket_Camera_Exterior", "Socket_Engine_Audio", "Socket_Interior_Centre"]:
        check(exterior.find_child(m, true, false) != null, "socket extérieur "+m)
    for n in ["Veyran", "Dorian-Vale", "Sareth", "Odran", "Malken"]:
        var marker_name = "Socket_Doyen_" + n.replace("-", "_")
        var seat_name = "Socket_Seat_" + n.replace("-", "_")
        var marker = room.find_child(marker_name, true, false) as Node3D
        var seat = room.find_child(seat_name, true, false) as Node3D
        check(marker != null and seat != null, "positions " + n)
        var model = load_model("WAGORA-Conseil-"+n+"-V2-Visage-animated.glb")
        if model == null: continue
        if marker != null:
            model.global_transform = marker.global_transform
            var front = model.global_basis.z.normalized()
            var to_center = Vector3(-model.position.x, 0, -model.position.z).normalized()
            check(front.dot(to_center) > 0.99, n + " facing table")
        var p = get_player(model)
        var skeletons = model.find_children("*", "Skeleton3D", true, false)
        var bones = skeletons[0].get_bone_count() if skeletons.size() > 0 else 0
        var max_shapes = 0
        for mesh in model.find_children("*", "MeshInstance3D", true, false):
            if mesh.mesh != null: max_shapes = maxi(max_shapes, mesh.mesh.get_blend_shape_count())
        var clips = p.get_animation_list() if p != null else []
        check(bones == 46 and clips.size() == 20 and max_shapes == 10, n + " skeleton/animations/morphs")
        for a in clips:
            p.play(a)
            p.advance(0.0)
            p.advance(0.1)
            p.stop()
        print("DOYEN ", n, " | os=", bones, " | clips=", clips.size(), " | morphs=", max_shapes, " | points=", marker != null and seat != null)
    print("BILAN erreurs=", failures)
    quit(1 if failures else 0)
