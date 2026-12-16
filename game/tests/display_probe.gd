extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    if DisplayServer.get_name() == "headless":
        printerr("Display test requires a graphics device")
        quit(2)
        return
    var world := (load("res://main.tscn") as PackedScene).instantiate()
    root.add_child(world)
    var out_dir := OS.get_environment("SOULSONG_SCREEN_DIR")
    if out_dir.is_empty() or not out_dir.is_absolute_path():
        quit(2)
        return
    var font := root.theme.default_font
    for letter in "魂灵之歌工程验证窗口检查":
        if not font.has_char(letter.unicode_at(0)):
            printerr("Missing ",letter)
            quit(1)
            return
    var sizes := [Vector2i(960,540), Vector2i(1024,640)]
    for size in sizes:
        root.size = size
        for i in range(5):
            await process_frame
        await RenderingServer.frame_post_draw
        var image := root.get_texture().get_image()
        if image.is_empty() or image.save_png(out_dir.path_join("viewport_%dx%d.png" % [size.x,size.y])) != OK:
            printerr("No image")
            quit(1)
            return
        print("CAPTURE ", root.size, " view ", image.get_size(), " ", RenderingServer.get_video_adapter_name())
    if "--check-fullscreen" in OS.get_cmdline_user_args():
        var event := InputEventKey.new()
        event.keycode = KEY_F11
        event.pressed = true
        var original_mode := root.mode
        var original_size := root.size
        print("WINDOW size before ", original_size, " desktop ", DisplayServer.screen_get_size())
        for expected in [Window.MODE_FULLSCREEN, original_mode]:
            Input.parse_input_event(event)
            for i in range(6):
                await process_frame
            await RenderingServer.frame_post_draw
            if root.mode != expected:
                printerr("F11 failed: expected mode ", expected, " observed ",root.mode)
                quit(1)
                return
            var frame := root.get_texture().get_image()
            var scale_ratio := minf(root.size.x / 1920.0, root.size.y / 1080.0)
            var expected_pixels := Vector2(1920, 1080) * scale_ratio
            if expected_pixels.distance_to(Vector2(frame.get_size())) > 2.0:
                printerr("Aspect ratio mismatch: ", frame.get_size(), " expected ",expected_pixels)
                quit(1)
                return
            if expected == Window.MODE_FULLSCREEN:
                if frame.save_png(out_dir.path_join("fullscreen.png")) != OK:
                    quit(1)
                    return
            print("MODE ", expected, " view ", frame.get_size(), " window ", root.size)
            if "--check-focus" in OS.get_cmdline_user_args():
                if not await _test_focus(expected):
                    quit(3)
                    return
            if root.mode == original_mode and original_size != root.size:
                printerr("Window dimensions changed on return")
                quit(1)
                return
            var release := event.duplicate() as InputEventKey
            release.pressed = false
            Input.parse_input_event(release)
            await process_frame
    quit(0)

func _test_focus(mode: int) -> bool:
    if not root.has_focus() or paused:
        printerr("Test window did not initially have focus")
        return false
    root.mode = Window.MODE_MINIMIZED
    for i in range(20):
        await process_frame
        if root.mode == Window.MODE_MINIMIZED and paused:
            break
    var paused_while_away := root.mode == Window.MODE_MINIMIZED and paused
    print("MINIMIZE observed ", root.mode, " focused=", root.has_focus(), " paused=", paused)
    root.mode = mode
    root.grab_focus()
    for i in range(20):
        await process_frame
        if root.has_focus() and not paused:
            break
    var restored := root.has_focus() and not paused
    print("FOCUS mode ",mode," paused=",paused_while_away," restored=",restored)
    return paused_while_away and restored
