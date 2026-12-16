extends RefCounted

func run() -> Array[String]:
    var errors: Array[String] = []
    var scene_path: String = ProjectSettings.get_setting("application/run/main_scene", "")
    if not ResourceLoader.exists(scene_path):
        errors.append("No main scene")
        return errors
    var scene := load(scene_path) as PackedScene
    if not scene or not scene.can_instantiate():
        errors.append("Main scene cannot be instantiated")
        return errors
    var app := scene.instantiate()
    var tree := Engine.get_main_loop() as SceneTree
    tree.root.add_child(app)
    await tree.process_frame
    if not app.has_method("set_focus_lost"):
        errors.append("Missing focus management")
    else:
        app.set_focus_lost(true)
        if not tree.paused:
            errors.append("Lost focus must pause")
        app.set_focus_lost(false)
        if tree.paused:
            errors.append("Pause held after focus returned")
        tree.paused = true
        app.set_focus_lost(true)
        app.set_focus_lost(false)
        if not tree.paused:
            errors.append("Focus change cleared an existing user pause")
        tree.paused = false
    if ProjectSettings.get_setting("display/window/stretch/aspect") != "keep":
        errors.append("Viewport aspect must be preserved")
    app.free()
    await tree.create_timer(.35).timeout
    return errors
