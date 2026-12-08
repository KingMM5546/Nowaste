extends "res://tools/godot/first_street_night_review.gd"
## Matched art views through the production player camera.

const ART_POSES := {
    "east-pavement": [Vector3(6.1, 1.68, -17.6), Vector3(9.37, 2.22, -27.8)],
    "receiving-yard": [Vector3(-1.6, 1.68, -35.8), Vector3(-8.72, 2.20, -30.20)],
    "annex-and-crossing": [Vector3(-3.67, 1.68, 1.42), Vector3(9.46, 2.9, -0.12)],
    "second-shift": [Vector3(2.56, 1.68, 1.5), Vector3(-9.45, 3.1, 0.12)],
}

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() != 3 or args[0] not in ["before", "after"] or DisplayServer.get_name() != "Windows" \
            or root.size != SIZE or RenderingServer.get_current_rendering_method() != "forward_plus":
        push_error("Use native Windows Forward+ at 1920x1080 with -- before|after OUTPUT_DIRECTORY EXACT_SHA")
        quit(2)
        return
    subject = args[0]
    output_dir = args[1]
    _check(DirAccess.make_dir_recursive_absolute(output_dir) == OK, "capture output")
    var main := MAIN.instantiate()
    root.add_child(main)
    current_scene = main
    street = main.get_node("FirstStreet")
    var player := street.get_node("Player") as CharacterBody3D
    player.set_physics_process(false)
    player.set_process_unhandled_input(false)
    eye = player.get_node("Camera3D")
    graphics = root.get_node("GraphicsSettings")
    graphics.call("select_preset", "High", false)
    print("SHIFT_ZERO_ART_RUN ", args[2], " ", RenderingServer.get_video_adapter_name(), " ", root.size)
    for night: bool in [false, true]:
        _night(night)
        for name: String in ART_POSES:
            var pose: Array = ART_POSES[name]
            eye.global_position = pose[0]
            eye.look_at(pose[1])
            await _warm()
            var path := output_dir.path_join("%s-%s-%s.png" % [subject, "night" if night else "day", name])
            var shot := root.get_texture().get_image()
            _check(shot.get_size() == SIZE and shot.save_png(path) == OK, path)
            print("SHIFT_ZERO_ART_CAPTURE ", path.get_file())
    _finish()
