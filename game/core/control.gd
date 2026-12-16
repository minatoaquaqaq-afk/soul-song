extends RefCounted

# Registered once, in one place. Menus consume the same events as the game.
const BINDINGS = {
    "left":[[KEY_A,KEY_LEFT],[JOY_BUTTON_DPAD_LEFT]],
    "right":[[KEY_D,KEY_RIGHT],[JOY_BUTTON_DPAD_RIGHT]],
    "up":[[KEY_W,KEY_UP],[JOY_BUTTON_DPAD_UP]],
    "down":[[KEY_S,KEY_DOWN],[JOY_BUTTON_DPAD_DOWN]],
    "interact":[[KEY_W,KEY_E,KEY_F,KEY_ENTER],[JOY_BUTTON_Y]],
    "jump":[[KEY_K,KEY_SPACE],[JOY_BUTTON_A]],
    "attack":[[KEY_J],[JOY_BUTTON_X]],
    "dash":[[KEY_SHIFT],[JOY_BUTTON_LEFT_SHOULDER]],
    "heal":[[KEY_C],[JOY_BUTTON_B]],
    "toggle":[[KEY_R],[JOY_BUTTON_RIGHT_SHOULDER]],
    "cycle":[[KEY_L],[JOY_BUTTON_RIGHT_STICK]],
    "pause":[[KEY_ESCAPE],[JOY_BUTTON_START]],
    "map":[[KEY_M],[JOY_BUTTON_BACK]],
    "mini":[[KEY_TAB],[]],
    "bag":[[KEY_I,KEY_B],[JOY_BUTTON_LEFT_STICK]],
    "slam":[[KEY_H],[]],"cat":[[KEY_N],[]],"moon":[[KEY_Q],[]],
    "song":[[KEY_Z],[]],"dream":[[KEY_U],[]],
    "accept":[[KEY_ENTER,KEY_F,KEY_E,KEY_SPACE,KEY_K,KEY_J],[JOY_BUTTON_A,JOY_BUTTON_Y]],
    "back":[[KEY_ESCAPE,KEY_BACKSPACE],[JOY_BUTTON_B,JOY_BUTTON_START]],
}
var pad_mode:=false
var combo_used:=false

func _init()->void:
    for a:String in BINDINGS:
        var key:="soul_"+a
        if InputMap.has_action(key): continue
        InputMap.add_action(key,.3)
        for k in BINDINGS[a][0]:
            var ke:=InputEventKey.new()
            ke.keycode=k
            InputMap.action_add_event(key,ke)
        for k in BINDINGS[a][1]:
            var b:=InputEventJoypadButton.new()
            b.button_index=k
            InputMap.action_add_event(key,b)
        if a in ["left","right","up","down"]:
            var joy:=InputEventJoypadMotion.new()
            joy.axis=JOY_AXIS_LEFT_X if a in ["left","right"] else JOY_AXIS_LEFT_Y
            joy.axis_value=-1 if a in ["left","up"] else 1
            InputMap.action_add_event(key,joy)

func held(a:String) -> bool:
    return Input.is_action_pressed("soul_"+a)
func tap(a:String) -> bool:
    return Input.is_action_just_pressed("soul_"+a)

func gamepad()->Dictionary:
    var pad:={}
    for a in BINDINGS:
        pad[a]=tap(a)
    pad.x=Input.get_axis("soul_left","soul_right")
    for k in ["down","up","heal"]:pad[k]=held(k)
    pad.jump_hold=held("jump")
    if pad_mode and tap("cycle"):combo_used=false
    if pad_mode and held("cycle"):
        for k in ["up","down","left","right","jump"]:
            if tap(k):
                combo_used=true
                pad[{"up":"song","down":"slam","left":"cat","right":"dream","jump":"moon"}[k]]=true
                pad.interact=false
                pad.jump=false
        pad.cycle=false
    if pad_mode and Input.is_action_just_released("soul_cycle"):
        pad.cycle=not combo_used
        combo_used=false
    return pad
