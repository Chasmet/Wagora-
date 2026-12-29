extends SceneTree
var failures := 0
func _initialize() -> void:
    call_deferred("run")
func check(value: bool, message: String) -> void:
    if not value:
        failures += 1
        push_error(message)
func run() -> void:
    var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://Registre-WAGORA-Lot02.json"))
    var imports := 0
    var clips := 0
    for d in data.resources:
        var scene := load("res://" + d.file) as PackedScene
        check(scene != null, d.file)
        if scene == null:
            continue
        var n := scene.instantiate()
        root.add_child(n)
        imports += 1
        check(n.find_children("*","MeshInstance3D",true,false).size() > 0, "No mesh: "+d.file)
        if d.type == "rail":
            check(n.find_child("RailStart",true,false) != null, "RailStart "+d.file)
            check(n.find_child("RailEnd",true,false) != null, "RailEnd "+d.file)
        if int(d.animations) > 0:
            var anims := n.find_children("*","AnimationPlayer",true,false)
            check(anims.size() > 0, "No animation "+d.file)
            if anims.size() > 0:
                var ap := anims[0] as AnimationPlayer
                var list := ap.get_animation_list()
                check(list.size() == 1, "Expected one clip "+d.file)
                if list.size() > 0:
                    var clip := ap.get_animation(list[0])
                    check(clip.length > 0.5 and clip.get_track_count() > 0,"Bad clip "+d.file)
                    ap.play(list[0])
                    ap.seek(clip.length*0.34,true)
                    clips += 1
        n.free()
    var demo := load("res://qa/demo.tscn") as PackedScene
    check(demo != null,"Demo scene")
    if demo != null:
        var inst := demo.instantiate()
        root.add_child(inst)
        for i in range(10):
            inst.load_chapter(i)
            inst.trigger_effect()
            check(inst.chapter == i and inst.burst.emitting and inst.effect_timer > 0,"Effect chapter %d" % (i+1))
        inst.free()
    print("WAGORA LOT02: ", imports, "/50 imports; ", clips, "/20 clips; 10 scenes/effets; errors=", failures)
    quit(1 if failures else 0)
