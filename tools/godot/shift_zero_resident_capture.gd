extends SceneTree
## Native 1080p capture of the imported resident rigs and motion.

const REVIEW := preload("res://scenes/qa/shift_zero_residents_review.tscn")

func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() != 1 or DisplayServer.get_name() != "Windows" or root.size != Vector2i(1920, 1080) \
            or RenderingServer.get_current_rendering_method() != "forward_plus":
        push_error("Use native Windows Forward+ at 1920x1080 with -- OUTPUT_DIRECTORY")
        quit(2)
        return
    var review := REVIEW.instantiate()
    root.add_child(review)
    var directory := args[0]
    if not review.valid or DirAccess.make_dir_recursive_absolute(directory) != OK:
        quit(1)
        return
    for step in 40:
        await RenderingServer.frame_post_draw
    var ok := await _capture(directory.path_join("residents-idle.png"))
    review.set_walk(true)
    for pose: float in [0.55, 0.89, 1.13]:
        review.elapsed = pose
        for index in review.animations.size():
            review.animations[index].seek(pose + index * 0.09, true)
        ok = await _capture(directory.path_join("residents-walk-%03d.png" % roundi(pose*100.0))) and ok
    print("RESIDENT_CAPTURE_OK" if ok else "RESIDENT_CAPTURE_FAIL")
    quit(0 if ok else 1)

func _capture(path: String) -> bool:
    for frame in 3:
        await RenderingServer.frame_post_draw
    var shot := root.get_texture().get_image()
    return shot != null and shot.get_size() == Vector2i(1920, 1080) and shot.save_png(path) == OK
