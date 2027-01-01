extends SceneTree

func _initialize() -> void:
    call_deferred("_capture_max_scene")

func _capture_max_scene() -> void:
    var packed := load("res://scenes/main.tscn") as PackedScene
    if packed == null:
        push_error("Could not load main scene")
        quit(1)
        return
    var game := packed.instantiate()
    root.add_child(game)
    for i in range(24):
        await process_frame
    game.call("_set_graphics", 4)
    # Capture the MAX preset using its procedural fallback immediately.
    # The optional 4K HDRI downloads in the actual game and is not required
    # to finish before a CI screenshot can be produced.
    for i in range(45):
        await process_frame
    var frame := root.get_texture().get_image()
    var error := frame.save_png("build/SKYBOND-MAX-preview.png")
    if error != OK:
        push_error("Screenshot save failed: %s" % error_string(error))
        quit(1)
        return
    print("Saved MAX preset scene render to build/SKYBOND-MAX-preview.png")
    quit()
