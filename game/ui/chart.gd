extends "res://art/ink.gd"

# Orthogonal schematic, not the workbook's landmark coordinates. The two
# airship routes use paired ferry symbols instead of crossing the old city.
const PLOT := {
    "1-1":Vector2(-1,0), "1-2":Vector2(0,0), "1-3":Vector2(0,-1),
    "1-4":Vector2(0,-2), "1-5":Vector2(1,-1), "1-6":Vector2(2,-1),
    "1-7":Vector2(1,0), "1-8":Vector2(3,0), "1-9":Vector2(-1,-1),
    "1-10":Vector2(-1,-2), "1-11":Vector2(-1,-3), "1-12":Vector2(-1,-5),
    "1-13":Vector2(0,-5), "1-14":Vector2(2,-5), "1-15":Vector2(2,-4),
    "1-16":Vector2(0,-3), "1-17":Vector2(3,-4), "1-18":Vector2(3,-3),
    "1-19":Vector2(4,-1), "1-20":Vector2(3,-1), "1-21":Vector2(4,0),
    "1-22":Vector2(-3,-1), "1-23":Vector2(-3,-2), "1-24":Vector2(-3,-3),
    "1-25":Vector2(-2,-3), "1-side":Vector2(2,-3),
    "ship":Vector2(4,-2), "final":Vector2(4,-3),

    "2-1":Vector2(5,0), "2-2":Vector2(6,0), "2-9":Vector2(8,-1),
    "2-12":Vector2(8,0), "2-13":Vector2(6,-1), "2-14":Vector2(7,-1),
    "2-17":Vector2(6,2), "2-20":Vector2(9,2),
    "3-1":Vector2(9,0), "3-3":Vector2(11,0), "3-4":Vector2(10,0),
    "3-5":Vector2(10,-1), "3-6":Vector2(9,-1), "3-8":Vector2(11,-1),
    "3-9":Vector2(12,0), "3-11":Vector2(14,0), "3-13":Vector2(12,-1),
    "3-16":Vector2(12,-3), "3-17":Vector2(12,-2), "3-19":Vector2(14,-1),
    "3-21":Vector2(14,1), "3-22":Vector2(11,1), "3-23":Vector2(11,2),
    "3-26":Vector2(14,-3), "3-28":Vector2(13,-3),
    "3-AB10":Vector2(11,-3), "3-AB12":Vector2(11,-2),

    "4-1":Vector2(3,4), "4-3":Vector2(4,4), "4-4":Vector2(5,4),
    "4-9":Vector2(3,8), "4-10":Vector2(3,7), "4-11":Vector2(4,7),
    "4-12":Vector2(4,8), "4-13":Vector2(5,8), "4-14":Vector2(6,8),
    "4-17":Vector2(7,8), "4-18":Vector2(8,8), "4-20":Vector2(6,7),
    "4-22":Vector2(7,7), "4-27":Vector2(6,6), "4-28":Vector2(6,5),
    "4-30":Vector2(7,5), "4-33":Vector2(6,4), "4-34":Vector2(6,3),
    "4-34b":Vector2(9,3), "4-36":Vector2(8,5), "4-37":Vector2(9,5),
    "4-AP8":Vector2(8,6), "4-AP11":Vector2(8,7),

    "5-1":Vector2(-4,-3), "5-2":Vector2(-6,-3), "5-3":Vector2(-7,-3),
    "5-4":Vector2(-7,-2), "5-8":Vector2(-6,-1), "5-9":Vector2(-8,-1),
    "5-12":Vector2(-9,-1), "5-13":Vector2(-8,-2), "5-15":Vector2(-10,-3),
    "5-16":Vector2(-9,-2), "5-18":Vector2(-10,-1), "5-19":Vector2(-10,-2),
    "5-22":Vector2(-8,-3), "5-24":Vector2(-8,-4),
    "5-25":Vector2(-7,-4), "5-26":Vector2(-4,-4),

    "6-1":Vector2(-4,-1), "6-2":Vector2(-5,0), "6-3":Vector2(-4,-2),
    "6-4":Vector2(-4,0), "6-7":Vector2(-4,1), "6-8":Vector2(-3,0),
    "6-11":Vector2(-2,0), "6-12":Vector2(-2,2), "6-13":Vector2(-3,1),
    "6-14":Vector2(-3,2), "6-17":Vector2(-5,1), "6-21":Vector2(-7,0),
    "6-22":Vector2(-7,2), "6-23":Vector2(-6,1), "6-27":Vector2(-6,2),
    "6-30":Vector2(-7,3), "6-31":Vector2(-4,2), "6-C22":Vector2(-7,1),

    "7-1":Vector2(0,1), "7-2":Vector2(0,3), "7-4":Vector2(-1,3),
    "7-5":Vector2(-1,1), "7-7":Vector2(1,1), "7-9":Vector2(1,2),
    "7-10":Vector2(1,3), "7-12":Vector2(1,4), "7-14":Vector2(0,4),
    "7-15":Vector2(-1,4), "7-24":Vector2(0,5)
}
const DIR := {"left":Vector2.LEFT, "up":Vector2.UP, "right":Vector2.RIGHT, "down":Vector2.DOWN}
const CARDINAL := {"left":"左", "up":"上", "right":"右", "down":"下"}
const AREA := ["","枝江废都","烛夜之林","永夜古堡","银月荒沙","雪上云海","蓝色深渊","四季树庭","远航飞艇","终曲"]
const LABELS := {
    "1-12":Vector2(1.4,-1.1), "2-13":Vector2(1,-1.1), "3-8":Vector2(1.4,-3.1),
    "4-14":Vector2(-.5,1.15), "5-25":Vector2(0,-1.1), "6-31":Vector2(0,1.25),
    "7-1":Vector2(0,5.35), "ship":Vector2(.15,-2.2)
}
const TINT := ["", "90c0c0", "b7b2dc", "d2abcd", "e6ca95", "b4d3ed", "74d4da", "e6abb5", "d7d4a3", "f1c9a1"]
const DARK := Color("091922")
const IVORY := Color("f7edd8")
const PALE := Color("b4ced0")
const GOLD := Color("e7c58a")
const ICE := Color("8af6ef")
const AMBER := Color("ffac8f")
const VIEW := Rect2(72,158,1326,724)
const MINI := Rect2(1534,112,340,185)
const STEP := Vector2(195,102)
const MINI_STEP := Vector2(60,38)
const ZMIN := 0.20
const ZMAX := 1.55
const Ink := preload("res://art/ink.gd")
enum Mark { ROAD, UNKNOWN, LOCK, TRY, FERRY, LAMP, REST, HERO }

var g
var zoom:float = 1.0
var pan:Vector2 = Vector2.ZERO
var _mini := false
var _serif := SystemFont.new()
var _sans := SystemFont.new()
var _frame := Control.new()
var _paper := Ink.new()
var _rooms:Dictionary = {}
var _edges:Array[Dictionary] = []
var _notes:Array[Dictionary] = []
var _index := 0
var _reading := false
var _here := ""
var _focus := ""
var _stamp := Vector3i(-1,-1,-1)
var _bounds := Rect2()
var _pad := false
var _device := -1
var _drag := false
var _dragged := false
var _anchor := Vector2.ZERO

func _ready() -> void:
    _serif.font_names = PackedStringArray(["STZhongsong","STSong","SimSun","Microsoft YaHei"])
    _serif.font_weight = 600
    _sans.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
    _frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _frame.clip_contents = true
    add_child(_frame)
    _frame.add_child(_paper)
    _paper.draw.connect(_draw_routes)
    visibility_changed.connect(_on_visible)
    _set_frame()
    _on_visible()

func _on_visible() -> void:
    _drag = false
    if is_visible_in_tree():
        center_current()

func _set_frame() -> void:
    var r := Rect2(MINI.position+Vector2(7,48),MINI.size-Vector2(14,56)) if _mini else VIEW
    _frame.position = r.position
    _frame.size = r.size

func set_mini(value:bool) -> void:
    if _mini == value:
        return
    _mini = value
    _drag = false
    _set_frame()
    center_current()

func center_current() -> void:
    if g == null or not g.room.has("id") or not PLOT.has(g.room.id):
        return
    _here = g.room.id
    _index = 0
    _reading = false
    zoom = 1.0
    pan = PLOT[_here]
    _collect()
    _redraw()

func _version() -> Vector3i:
    return Vector3i(g.s.visited.size(),g.s.ways.size(),g.s.flags.size())

# Every room exposes its doors on entry. Never look up the name, region,
# location or loot of the room beyond a frontier.
func _collect() -> void:
    _stamp = _version()
    _bounds = Rect2(pan,Vector2.ZERO)
    _rooms.clear()
    _edges.clear()
    _notes.clear()
    var listed := {}
    var passed := {}
    for id:String in g.s.visited:
        if g.s.visited[id] and PLOT.has(id) and g.atlas.rooms.has(id):
            _rooms[id] = g.atlas.rooms[id]
            _bounds = _bounds.expand(PLOT[id])
    for id:String in _rooms:
        var r:Dictionary = _rooms[id]
        for side:String in r.exits:
            var dest:String = r.exits[side]
            var pair:String = id+"/"+dest if id < dest else dest+"/"+id
            var gate:String = r.needs.get(side,"")
            # Extra, direction-specific story conditions from room.locked().
            if id == "1-3" and side in ["up","left"] and g.has("soul") and not g.has("short"):
                gate = "short"
            if id == "1-21" and side != "up" and not g.has("car"):
                gate = "car"
            var known := _rooms.has(dest)
            var mark := Mark.ROAD if known else Mark.UNKNOWN
            if gate != "" and not g.has(gate):
                mark = Mark.LOCK
            elif gate != "" and not g.has("open:"+pair):
                mark = Mark.TRY
            elif known and gate == "sky":
                mark = Mark.FERRY
            var e := {"id":id,"side":side,"gate":gate,"mark":mark,"to":dest if known else ""}
            _edges.append(e)
            if mark in [Mark.TRY, Mark.LOCK, Mark.UNKNOWN] and not listed.has(pair):
                listed[pair] = true
                _notes.append(e)
            # Both directions must appear in room details. Ordinary map lines
            # only need one copy. Airship symbols remain on both endpoints.
            e.draw = not passed.has(pair) or gate == "sky"
            if e.draw and known and gate != "sky":
                passed[pair] = e
            elif not e.draw and mark == Mark.LOCK:
                passed[pair].draw = false
                e.draw = true
    _notes.sort_custom(func(a,b):
        if a.mark != b.mark:
            return a.mark > b.mark
        return pan.distance_squared_to(PLOT[a.id]) < pan.distance_squared_to(PLOT[b.id]))

func _redraw() -> void:
    pan = pan.clamp(_bounds.position,_bounds.end)
    _focus = _nearest(pan)
    queue_redraw()
    _paper.queue_redraw()

func _nearest(point:Vector2) -> String:
    var best := ""
    var limit := INF
    for id:String in _rooms:
        var dist:float = ((PLOT[id]-point)*STEP).length_squared()
        if dist < limit:
            limit = dist
            best = id
    return best

func _jump_to(id:String) -> void:
    if not _rooms.has(id):
        return
    pan = PLOT[id]
    zoom = maxf(zoom,0.90)
    _redraw()

func _next_note() -> void:
    if not _notes.is_empty():
        if _reading:
            _index = (_index+1)%_notes.size()
        _reading = true
        _jump_to(_notes[_index].id)

func _overview() -> void:
    pan = _bounds.get_center()
    var ratio := VIEW.size/((_bounds.size+Vector2(1.2,1.35))*STEP)
    zoom = clampf(minf(ratio.x,ratio.y),ZMIN,1.0)
    _redraw()
    _focus = _here

func _zoom(factor:float, pivot := Vector2.ZERO) -> void:
    var next := clampf(zoom*factor,ZMIN,ZMAX)
    if not is_equal_approx(next,zoom):
        pan += pivot/STEP*(1.0/zoom-1.0/next)
        zoom = next
        _redraw()

func _input(event:InputEvent) -> void:
    if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > .25):
        _pad = true
        _device = event.device
    elif event is InputEventKey and event.pressed:
        _pad = false
    if not is_visible_in_tree() or _mini or _rooms.is_empty():
        return
    if event is InputEventKey and event.pressed:
        match event.keycode:
            KEY_SPACE: center_current()
            KEY_F: _overview()
            KEY_TAB: _next_note()
            KEY_J, KEY_MINUS, KEY_KP_SUBTRACT: _zoom(1.0/1.16)
            KEY_K, KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: _zoom(1.16)
        queue_redraw()
    elif event is InputEventJoypadButton and event.pressed:
        match event.button_index:
            JOY_BUTTON_A: center_current()
            JOY_BUTTON_X: _overview()
            JOY_BUTTON_Y: _next_note()
        queue_redraw()
    elif event is InputEventMouseButton:
        var pos:Vector2 = event.position
        if event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                _anchor = pos
                _drag = VIEW.has_point(pos)
                _dragged = false
            elif _drag and not _dragged and VIEW.has_point(pos):
                var cell := pan+(pos-VIEW.get_center())/(STEP*zoom)
                var id := _nearest(cell)
                if (cell-PLOT[id]).abs().x < 0.45 and (cell-PLOT[id]).abs().y < 0.43:
                    _jump_to(id)
            if not event.pressed:
                _drag = false
        elif event.pressed and VIEW.has_point(pos):
            if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
                var up:bool = event.button_index == MOUSE_BUTTON_WHEEL_UP
                _zoom(1.13 if up else 1.0/1.13,pos-VIEW.get_center())
    elif event is InputEventMouseMotion and _drag:
        if _anchor.distance_to(event.position) > 5.0:
            _dragged = true
        if _dragged:
            pan -= event.relative/(STEP*zoom)
            _redraw()

func _process(delta:float) -> void:
    if not is_visible_in_tree() or g == null or not g.room.has("id"):
        return
    if g.room.id != _here or _version() != _stamp:
        center_current()
    if _mini:
        return
    var move := Vector2(
        float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
        float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
    # Follow the pad that opened or last controlled the map. Other connected
    # controllers must not contribute drifting axes or add to its scroll speed.
    if _pad and _device >= 0:
        var pad := _device
        var stick := Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y))
        var z := Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y)
        if stick.length() > 0.25:
            move += stick
        if absf(z) > 0.25:
            _zoom(exp(-z*1.5*delta))
        move += Vector2(
            float(Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_RIGHT))-float(Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_LEFT)),
            float(Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_DOWN))-float(Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_UP)))
    if not move.is_zero_approx():
        pan += move.limit_length()*delta*660.0/(STEP*zoom)
        _redraw()

func _label(canvas:CanvasItem, at:Vector2, text:String, size:int, color:Color, centered := false, title := false) -> void:
    var font := _serif if title else _sans
    var offset := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*0.5 if centered else 0.0
    var pos := at+Vector2(-offset,(font.get_ascent(size)-font.get_descent(size))*0.5)
    canvas.draw_string(font,pos.round(),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _diamond(c:CanvasItem, p:Vector2, size:Vector2, color:Color) -> void:
    c.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*size,p+Vector2.RIGHT*size,p+Vector2.DOWN*size,p+Vector2.LEFT*size]),color)

func _symbol(c:Ink, mark:int, position_:Vector2, scale_:float = 1.0) -> void:
    c.draw_set_transform(position_,0.0,Vector2.ONE*scale_)
    match mark:
        Mark.HERO:
            c.shape([[-12,0],[-21,-9,-25,2,-32,-6],[-31,2,-24,9,-15,4],[-21,10],[-12,7]],Color("e24451"),1.4,DARK)
            c.shape([[-8,8],[-20,4,-11,-16,-19,-23],[-9,-16,-1,-27,8,-14],[11,-13,13,-13,14,-16],[18,-6,12,5,9,7]],Color("ebf9ff"),1.3,DARK)
            c.ellipse(Vector2(2,0),Vector2(11,10),Color("09121f"))
            for x in [-1,7]:
                c.ellipse(Vector2(x,-1),Vector2(1.8,3.7),IVORY)
            c.shape([[-11,5],[-5,8,6,9,12,5],[9,11],[3,12],[-1,17],[-4,12],[-12,10]],Color("fb555d"),1.6,DARK)
        Mark.REST, Mark.LAMP:
            var lit := mark == Mark.LAMP
            var col := GOLD if lit else PALE
            c.shape([[0,4],[-12,1,0,-9,-2,-16],[9,-6,10,1,0,4]],col if lit else DARK,1.8,col)
            if lit:
                c.shape([[-1,3],[-5,-2,2,-3,1,-7],[6,0,2,1,-1,3]],IVORY)
            c.stroke([[-12,1],[-9,8,9,8,12,1]],col,2.4)
            c.stroke([[0,7],[0,11]],col,2.5)
            c.stroke([[-6,12],[6,12]],col,2.3)
        Mark.FERRY:
            c.shape([[-13,-3],[-12,-14,10,-12,14,-3],[10,6,-10,5,-13,-3]],GOLD)
            c.stroke([[-12,-3],[14,-3]],DARK,1.6)
            c.stroke([[-7,2],[-4,9],[5,9],[9,1]],GOLD,2.0)
            c.stroke([[-13,-4],[-17,-7],[-17,0],[-13,-3]],GOLD,1.8)
        Mark.LOCK:
            c.stroke([[-6,-1],[-6,-15,6,-15,6,-1]],AMBER,2.8)
            c.shape([[-10,-2],[10,-2],[10,8],[0,12],[-10,8]],AMBER)
            c.ellipse(Vector2(0,3.2),Vector2(2,2),DARK)
            c.stroke([[0,4],[0,8]],DARK,2)
        Mark.TRY:
            c.shape([[0,-14],[3,-4],[13,0],[3,4],[0,14],[-3,4],[-13,0],[-3,-4]],ICE)
            _diamond(c,Vector2.ZERO,Vector2(2.6,5.5),DARK)
            c.draw_arc(Vector2.ZERO,10,0,TAU,24,Color(ICE,0.8),1.3,true)
        Mark.UNKNOWN:
            c.stroke([[-6,-5],[-6,-13,7,-13,6,-5],[5,0,0,-1,0,4]],IVORY,2.9)
            c.draw_circle(Vector2(0,10),1.8,IVORY,true,-1,true)
        Mark.ROAD:
            c.shape([[-14,-3],[-9,-9],[9,-9],[14,-3],[14,3],[9,9],[-9,9],[-14,3]],Color("294751"),1.7,PALE)
    c.draw_set_transform(Vector2.ZERO)

func _rim(c:Ink, p:Vector2, h:Vector2, color:Color, width:float, fill:Color) -> void:
    var bevel := minf(11,h.y*0.45)
    var knots := PackedVector2Array()
    for sign_ in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
        var off := Vector2(0,bevel) if sign_.x == sign_.y else Vector2(bevel,0)
        knots.append(p+(h-off)*sign_)
        knots.append(p+(h+off-Vector2.ONE*bevel)*sign_)
    if fill.a > 0:
        c.draw_colored_polygon(knots,fill)
    knots.append(knots[0])
    c.draw_polyline(knots,color,width,true)

func _draw_routes() -> void:
    if _rooms.is_empty():
        return
    var step := MINI_STEP if _mini else STEP*zoom
    var center := _frame.size/2
    var visible_box := Rect2(Vector2.ZERO,_frame.size).grow(step.x)
    var small := _mini or zoom < 0.69
    var factor := 0.52 if _mini else clampf(zoom,0.405,1.24)
    var half := step*(Vector2(.255,.19) if small else Vector2(.36,.24))
    var w := clampf(3.7*factor,1.6,4.4)
    var marker := []
    for e in _edges:
        if not e.draw:
            continue
        var p:Vector2 = center+(PLOT[e.id]-pan)*step
        var end:Vector2 = p+DIR[e.side]*step*0.50
        var connected:bool = e.to != "" and e.gate != "sky"
        if connected:
            end = center+(PLOT[e.to]-pan)*step
        if not Rect2(p,end-p).abs().grow(3).intersects(visible_box):
            continue
        var col := Color("96bdc3")
        if e.mark == Mark.LOCK:
            col = AMBER
        elif e.mark == Mark.TRY:
            col = ICE
        elif not connected:
            col = GOLD if e.mark == Mark.FERRY else IVORY
        # An ink clearance separates intersecting tower paths, never a junction.
        _paper.draw_line(p,end,DARK,w+6.0*factor,true)
        if e.mark == Mark.ROAD or not connected:
            _paper.draw_line(p,end,col,w,true)
        else:
            _paper.draw_dashed_line(p,end,col,w,10.0*factor,true,true)
        if e.mark != Mark.ROAD:
            if connected and (end-p).length() > (step*DIR[e.side]).length()*1.1:
                marker.append([p+DIR[e.side]*step*.5,e.mark])
                marker.append([end-DIR[e.side]*step*.5,e.mark])
            else:
                marker.append([p.lerp(end,.5) if connected else end,e.mark])
    for n in marker:
        var p:Vector2 = n[0]
        _paper.draw_circle(p,16*factor,DARK,true,-1,true)
        _symbol(_paper,n[1],p,factor)
    for id:String in _rooms:
        var at:Vector2 = center+(PLOT[id]-pan)*step
        if not visible_box.has_point(at):
            continue
        var r:Dictionary = _rooms[id]
        var selected := not _mini and id == _focus
        var hero := id == _here
        var tone := Color(TINT[r.region])
        if hero:
            _paper.glow(at,step.x*.85,ICE,.44 if small else .23,Vector2(1,.62))
        var fill := DARK.lerp(ICE if hero else tone,.30 if hero else .15)
        _rim(_paper,at,half,ICE if hero else tone,2.4 if hero else 1.45,fill)
        if selected:
            _rim(_paper,at,half+Vector2.ONE*7*factor,GOLD,2.1,Color.TRANSPARENT)
        if small:
            if hero:
                var badge := maxf(.64,factor)
                _paper.draw_circle(at,17*badge,DARK,true,-1,true)
                _paper.draw_arc(at,17*badge,0,TAU,28,ICE,1.6,true)
                _symbol(_paper,Mark.HERO,at,badge)
            elif r.rest:
                _paper.draw_circle(at,14*factor,DARK,true,-1,true)
                _symbol(_paper,Mark.LAMP if id in g.s.ways else Mark.REST,at,factor*1.04)
            continue
        var font_size := mini(30,roundi(23*zoom))
        if r.name.length() >= 6:
            font_size = mini(font_size,roundi(20*zoom))
        _label(_paper,at,r.name,font_size,Color.WHITE if hero else IVORY,true)
        if hero:
            _symbol(_paper,Mark.HERO,at+Vector2(-half.x*.68,-half.y-5*factor),factor*1.14)
        if r.rest:
            var lamp := at+Vector2(half.x*.76,half.y+4*factor)
            _paper.draw_circle(lamp,17*factor,DARK,true,-1,true)
            _symbol(_paper,Mark.LAMP if id in g.s.ways else Mark.REST,lamp,factor*.97)
    if small and not _mini:
        for anchor:String in LABELS:
            if not _rooms.has(anchor):
                continue
            var at:Vector2 = center+(PLOT[anchor]+LABELS[anchor]-pan)*step
            var region:int = _rooms[anchor].region
            if Rect2(Vector2.ZERO,_frame.size).grow_individual(-54,-14,-54,-14).has_point(at):
                _label(_paper,at,AREA[region],22,Color(TINT[region]),true,true)

func _draw() -> void:
    if _rooms.is_empty():
        return
    if _mini:
        gradient(MINI.position,MINI.end,Color("06151feb"),Color("091721c0"))
        draw_line(MINI.position,MINI.position+Vector2(MINI.size.x,0),Color(GOLD,.72),1.5,true)
        _diamond(self,MINI.position,Vector2(4,4),GOLD)
        _diamond(self,MINI.position+Vector2(MINI.size.x,0),Vector2(4,4),GOLD)
        var mid := MINI.position+Vector2(MINI.size.x/2,25)
        _label(self,mid,_rooms[_here].name,25,IVORY,true,true)
        _diamond(self,mid-Vector2(116,0),Vector2(7,3),GOLD)
        _diamond(self,mid+Vector2(116,0),Vector2(7,3),GOLD)
        return
    _backdrop()
    _header()
    _details()
    _footer()

func _rule(x:float, y:float, z:float) -> void:
    draw_line(Vector2(x,y),Vector2(z,y),Color(GOLD,.45),1.0,true)
    _diamond(self,Vector2(x,y),Vector2(5,3),GOLD)
    _diamond(self,Vector2(z,y),Vector2(5,3),GOLD)

func _compass(p:Vector2, r:float, fade:float) -> void:
    var col := Color(GOLD,fade)
    draw_arc(p,r*.77,0,TAU,96,col,1.5,true)
    draw_arc(p,r*.86,0,TAU,96,Color(GOLD,fade*.55),1.0,true)
    for i in 32:
        var u := Vector2.from_angle(i*TAU/32.0)
        if i%4:
            draw_line(p+u*r*.78,p+u*r*.84,col,1,true)
            continue
        var long:float = 1.14 if i%8 == 0 else .65
        var a := p+u*r*long
        var b := p+u.rotated(.66)*r*.24
        var d := p+u.rotated(-.66)*r*.24
        draw_colored_polygon(PackedVector2Array([a,b,p]),col)
        draw_polyline(PackedVector2Array([b,a,d]),col,1.3,true)
    draw_circle(p,r*.21,Color(DARK,fade),true,-1,true)
    draw_arc(p,r*.19,0,TAU,24,col,1.6,true)
    _diamond(self,p,Vector2.ONE*r*.11,col)

func _backdrop() -> void:
    gradient(Vector2.ZERO,Vector2(1920,1080),Color("0a2028fa"),Color("07131df7"))
    draw_rect(VIEW,Color("071621aa"))
    glow(VIEW.get_center(),790,Color("3d9e9d"),.13,Vector2(1,.69))
    _compass(Vector2(1134,402),198,.068)
    # Faint, hand-drawn isobaths stay behind the map at every magnification.
    for i in 8:
        var v := float(i)*12
        stroke([[73,440+v],[178,560+v,166,669+v,351,651+v],[610,628+v,455,753+v,755,796+v]],
            Color(PALE,.067),1.2)
        stroke([[1090+v,159],[1056+v,248,982+v,289,1046+v,340],[1133+v,410,979+v,506,1311+v,534]],
            Color(PALE,.048),1.3)
    for i in 108:
        var v := Vector2(110+posmod(i*359,1253),190+posmod(i*i*31,656))
        _diamond(self,v,Vector2(1.4,2.6) if i%9 else Vector2(3.4,6),Color(PALE,.18 if i%9 else .33))
    draw_rect(VIEW,Color(GOLD,.32),false,1.0)
    for p in [VIEW.position,Vector2(VIEW.end.x,VIEW.position.y),Vector2(VIEW.position.x,VIEW.end.y),VIEW.end]:
        var u:Vector2 = (VIEW.get_center()-p).sign()
        draw_polyline(PackedVector2Array([p+u*Vector2(0,38),p+u*Vector2(0,14),p+u*Vector2(14,0),p+u*Vector2(38,0)]),GOLD,1.8,true)
        _diamond(self,p,Vector2(4,4),GOLD)

func _header() -> void:
    _compass(Vector2(117,85),43,1.0)
    _label(self,Vector2(192,84),"探索地图",54,IVORY,false,true)
    draw_line(Vector2(452,62),Vector2(452,111),Color(GOLD,.55),1.3,true)
    _symbol(self,Mark.HERO,Vector2(518,88),1.15)
    var location:String = AREA[_rooms[_here].region]
    if location != _rooms[_here].name:
        location += "   /   "+_rooms[_here].name
    _label(self,Vector2(559,86),location,29,ICE)
    _label(self,Vector2(1236,89),"缩放   %d%%"%roundi(zoom*100),23,PALE)
    _label(self,Vector2(1450,87),"已探索",23,PALE)
    _label(self,Vector2(1543,85),str(_rooms.size()),36,IVORY,false,true)
    _symbol(self,Mark.LAMP,Vector2(1687,85),1.0)
    _label(self,Vector2(1712,87),"已点亮",23,PALE)
    _label(self,Vector2(1810,85),str(g.s.ways.size()),36,GOLD,false,true)

func _description(e:Dictionary) -> String:
    if e.mark == Mark.LOCK:
        return "需要 "+g.p.title(e.gate)
    if e.mark == Mark.TRY:
        var action:Dictionary = {"blade":"挥击","soul":"魂灵跳","dream":"梦剑","cat":"变成白猫","song":"歌唱","swim":"水中冲刺","dash":"冲刺","moonstep":"碎月","slam":"下砸","light":"萤火灯笼","wall":"攀墙","double":"二段跳","dive":"潜水"}
        if action.has(e.gate):
            return "可尝试 · "+action[e.gate]
        if e.to != "":
            return "可前往 "+_rooms[e.to].name
        return "可尝试通行"
    if e.mark == Mark.UNKNOWN:
        return "尚未探索"
    return _rooms[e.to].name

func _details() -> void:
    var r:Dictionary = _rooms[_focus]
    var start := Vector2(1450,184)
    _rule(start.x,158,1848)
    _label(self,start+Vector2(0,12),"航线" if r.region == 8 else AREA[r.region],24,Color(TINT[r.region]))
    if _focus == _here:
        _label(self,Vector2(1750,196),"所在地",23,ICE)
    _label(self,start+Vector2(0,74),r.name,42,IVORY,false,true)
    if r.rest:
        var lit:bool = _focus in g.s.ways
        _symbol(self,Mark.LAMP if lit else Mark.REST,Vector2(1463,320))
        _label(self,Vector2(1496,320),"魂灯已点亮" if lit else "休息后点亮魂灯",23,GOLD if lit else PALE)
    _rule(start.x,360,1848)
    _label(self,Vector2(1450,401),"出口",29,GOLD,false,true)
    var y := 460.0
    for side in DIR:
        for e in _edges:
            if e.id == _focus and e.side == side:
                _label(self,Vector2(1452,y),CARDINAL[side],23,PALE)
                _symbol(self,e.mark,Vector2(1514,y),1.0)
                var col := AMBER if e.mark == Mark.LOCK else (ICE if e.mark == Mark.TRY else IVORY)
                _label(self,Vector2(1551,y),_description(e),23,col)
                y += 53
    _rule(start.x,671,1848)
    _label(self,Vector2(1450,711),"探路笔记",29,GOLD,false,true)
    if _notes.is_empty():
        _label(self,Vector2(1451,777),"已知出口均已连通。",24,PALE)
        return
    _label(self,Vector2(1778,711),"%d / %d"%[_index+1,_notes.size()],21,PALE,true)
    var next:Dictionary = _notes[_index]
    _symbol(self,next.mark,Vector2(1465,774),1.08)
    _label(self,Vector2(1497,774),_rooms[next.id].name+"  ·  向"+CARDINAL[next.side],26,IVORY)
    _label(self,Vector2(1497,824),_description(next),23,AMBER if next.mark == Mark.LOCK else ICE)

func _footer() -> void:
    var labels := ["已探索","未探索","受阻","可尝试","飞艇航线","已点亮","休息点","当前位置"]
    for i in labels.size():
        var point := Vector2(100+224*i,938)
        _symbol(self,i,point,1.0)
        _label(self,point+Vector2(32,0),labels[i],23,IVORY)
    _rule(74,978,1848)
    var keys := ["WASD / 方向键","滚轮 / J K","空格","F","Tab","M / Esc"]
    if _pad:
        keys = ["左摇杆 / 十字键","右摇杆","A","X","Y","B"]
    var tips := ["平移","缩放","回到当前位置","总览","定位笔记","关闭"]
    var stops := [72,427,760,1112,1318,1650]
    for i in tips.size():
        var x:int = stops[i]
        var span := _sans.get_string_size(keys[i],HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+32
        _rim(self,Vector2(x+span/2,1024),Vector2(span/2,22),Color(GOLD,.54),1.2,Color("102631"))
        _label(self,Vector2(x+span/2,1024),keys[i],22,GOLD,true)
        _label(self,Vector2(x+span+14,1024),tips[i],23,PALE)

