extends Node

var _paused_for_focus := false
var _current_window_mode := Window.MODE_WINDOWED
var _window_rect := Rect2i()
var _focus_overlay: CanvasLayer
var shutting_down := false
var _replay

func _ready() -> void:
    # Child scenes inherit a pausable node. Focus management must always run.
    var stage := Node.new()
    stage.name = "Stage"
    stage.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(stage)
    get_tree().auto_accept_quit=false
    var font := SystemFont.new()
    font.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "SimHei"])
    var ui_theme := Theme.new()
    ui_theme.default_font = font
    ui_theme.default_font_size = 30
    get_window().theme = ui_theme
    _focus_overlay = _notice("已暂停", 120)
    _focus_overlay.hide()
    var session:=preload("res://world/session.gd").new()
    if "--verify-first" in OS.get_cmdline_user_args():
        session.sandbox=true
        session.store=preload("res://core/save_store.gd").new("user://verification/empty")
        _replay=preload("res://core/walkthrough.gd").new()
    stage.add_child(session)
    if _replay!=null:
        set_process(false)
        _replay.run.call_deferred(self)

func _notice(message: String, level: int) -> CanvasLayer:
    var layer := CanvasLayer.new()
    layer.layer = level
    add_child(layer)
    var backdrop := ColorRect.new()
    backdrop.theme = get_window().theme
    backdrop.color = Color(0.018, 0.027, 0.042, 0.95)
    layer.add_child(backdrop)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var label := Label.new()
    label.text = message
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    backdrop.add_child(label)
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    return layer

func _notification(what: int) -> void:
    if not is_node_ready() or DisplayServer.get_name() == "headless":
        return
    if what == NOTIFICATION_WM_CLOSE_REQUEST and not shutting_down:
        shutting_down=true
        get_node("Stage").queue_free()
        await get_tree().create_timer(.32,true,false,true).timeout
        get_tree().quit()
        return
    if _replay!=null:return
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        set_focus_lost(true)
    elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
        set_focus_lost(false)

func _process(_delta: float) -> void:
    if DisplayServer.get_name() == "headless":
        return
    # A minimized Windows game can still report focus until another app takes it.
    var window := get_window()
    var inactive := window.mode == Window.MODE_MINIMIZED or not window.has_focus()
    if inactive != _paused_for_focus:
        set_focus_lost(inactive)

func set_focus_lost(lost: bool) -> void:
    if lost and not get_tree().paused:
        _paused_for_focus = true
        get_tree().paused = true
        _focus_overlay.show()
        for action in InputMap.get_actions():
            if Input.is_action_pressed(action):
                Input.action_release(action)
    elif not lost and _paused_for_focus:
        _paused_for_focus = false
        get_tree().paused = false
        _focus_overlay.hide()

func _input(event: InputEvent) -> void:
    if not (event is InputEventKey and event.pressed and not event.echo):
        return
    var window := get_window()
    if event.keycode == KEY_F11:
        if window.mode == Window.MODE_FULLSCREEN:
            window.mode = _current_window_mode
            if _current_window_mode == Window.MODE_WINDOWED and _window_rect.has_area():
                _restore_window.call_deferred()
        else:
            _current_window_mode = window.mode
            _window_rect = Rect2i(window.position, window.size)
            window.mode = Window.MODE_FULLSCREEN
        get_viewport().set_input_as_handled()


func _restore_window() -> void:
    var window := get_window()
    if window.mode == Window.MODE_WINDOWED:
        window.size = _window_rect.size
        window.position = _window_rect.position
