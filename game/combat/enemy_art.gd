extends RefCounted

# Inked silhouettes with hinged parts. Curves are sampled once in model space.
const INK := Color("0b0e19")
const DARK := Color("191c2d")
const SLATE := Color("30374e")
const STEEL := Color("586783")
const RIM := Color("a7ccda")
const BONE := Color("f5e5c6")
const GOLD := Color("cca069")
const RUST := Color("965050")
const RED := Color("cc594d")
const FIRE := Color("ff8159")
const LIGHT := Color("fff3bf")
const SOUL := Color("9af8ec")

static var paths := {}
var _stack: Array[Transform2D] = []
var _matrix := Transform2D.IDENTITY
var g: Node2D
var e
var time: float
var t: float
var prep: float
var rest: float
var step: float
var attack: bool
var second: bool
var eye: Color

func _push(x: float, y: float, angle := 0.0, sx := 1.0, sy := 1.0) -> void:
    _stack.append(_matrix)
    _matrix = _matrix * Transform2D(angle, Vector2(sx, sy), 0.0, Vector2(x, y))
    g.draw_set_transform_matrix(_matrix)

func _pop() -> void:
    _matrix = _stack.pop_back()
    g.draw_set_transform_matrix(_matrix)

func _path(code: String) -> PackedVector2Array:
    if paths.has(code):
        return paths[code]
    var tokens := code.split(" ", false)
    var points := PackedVector2Array()
    var i := 0
    while i < tokens.size():
        if tokens[i] == "Q" or tokens[i] == "C":
            var cubic := tokens[i] == "C"
            var a := points[points.size() - 1]
            var b := Vector2(float(tokens[i+1]), float(tokens[i+2]))
            var c := Vector2(float(tokens[i+3]), float(tokens[i+4]))
            var d := c
            if cubic:
                d = Vector2(float(tokens[i+5]), float(tokens[i+6]))
            else:
                c = d.lerp(b, 2.0 / 3.0)
                b = a.lerp(b, 2.0 / 3.0)
            var n := clampi(ceili((a.distance_to(b) + b.distance_to(c) + c.distance_to(d)) / 8), 5, 22)
            for j in range(1, n + 1):
                points.append(a.bezier_interpolate(b, c, d, float(j) / n))
            i += 7 if cubic else 5
        else:
            points.append(Vector2(float(tokens[i]), float(tokens[i+1])))
            i += 2
    paths[code] = points
    return points

func _p(code: String, fill: Color, weight := 3.0, edge := INK) -> void:
    var points := _path(code)
    g.draw_colored_polygon(points, fill)
    if weight > 0.0:
        # Packed arrays alias cached geometry. Close the outline on a fresh copy.
        points = points.duplicate()
        if not points[0].is_equal_approx(points[-1]):
            points.append(points[0])
        g.draw_polyline(points, edge, weight, true)

func _f(code: String, fill: Color) -> void:
    _p(code, fill, 0.0)

func _l(code: String, ink: Color, weight := 2.0) -> void:
    g.draw_polyline(_path(code), ink, weight, true)

func _o(x: float, y: float, rx: float, ry: float, fill: Color, edge := 0.0) -> void:
    _push(x, y, 0.0, 1.0, ry / rx)
    g.draw_circle(Vector2.ZERO, rx, fill, true, -1.0, true)
    if edge > 0:
        g.draw_circle(Vector2.ZERO, rx, INK, false, edge, true)
    _pop()

func _glow(x: float, y: float, radius: float, col: Color, strength := 1.0) -> void:
    for i in range(5, 0, -1):
        g.draw_circle(Vector2(x, y), radius * i / 5.0, Color(col, strength * (0.17 - 0.027 * i)))

func _star(x: float, y: float, size: float, col: Color, angle := 0.0) -> void:
    _push(x, y, angle, size * 0.1, size * 0.1)
    _f("0 -10 Q 1 -1 7 0 Q 1 1 0 10 Q -1 1 -7 0 Q -1 -1 0 -10", col)
    _pop()

func _eye(x: float, y: float, size: float, angle := 0.0) -> void:
    var blink := maxf(0, (sin(time * 1.68 + 1) - 0.994) / 0.006)
    _push(x, y, angle, size * 0.1, size * 0.1 * (1 - blink * 0.95 * (1 - prep)))
    _o(0, 0, 14, 10, INK)
    _glow(0, 0, 24 + prep * 18, eye)
    _f("-11 0 Q 2 -12 11 -3 Q 4 11 -11 0", eye)
    _o(2, -1, 2.7, 5.0, LIGHT)
    _pop()

func paint(enemy) -> void:
    e = enemy
    g = enemy
    time = e.clock
    t = e.ratio()
    prep = smoothstep(0.0, 0.85, t) if e.state == "windup" else 0
    attack = e.state == "attack"
    second = e.phase_index() == 2
    rest = (1.0 - smoothstep(0.34, 1.0, t)) if e.state == "rest" else 0
    step = sin(e.stride * 0.051)
    eye = LIGHT if attack or prep > 0.72 else FIRE
    if e.dead:
        _death()
    else:
        _alive()
    e = null
    g = null

func _alive() -> void:
    var air: float = e.ground - e.position.y
    var r: float = e.hit_radius
    var facing: float = e.facing
    if absf(e.offset_x) < 150.0:
        var alpha := 0.42 - minf(0.29, air * 0.0006)
        _o(0, air, r * 1.39, 10.0, Color(INK, alpha))
        _o(0, air, r * 0.94, 6.0, Color(INK, alpha))
    _indicators()
    var f: float = e.flash / 0.12
    var entry := smoothstep(0.0, 0.62, t) if e.state == "appear" else 1.0
    var bob := sin(time * 3.6)
    var squash := 1.0 + 0.022 * bob - prep * 0.084 - rest * 0.10 + f * 0.06
    var lean := 0.0
    if e.kind in ["whale", "fish", "fly", "bird"] or (e.kind == "evil" and second):
        bob = sin(time * 2.7) * 8 - 12
    else:
        bob = 0.0
    if e.kind in ["car", "moto"]:
        squash = 1.0
        if e.move_id != "gap":
            lean = -prep * (0.19 if e.kind == "moto" else 0.052) + rest * 0.05
            bob -= absf(lean) * 72.0
    elif attack and e.move_id == "dive":
        lean = 0.42 * sin(PI * t)
    elif attack and e.move_id in ["lance", "pounce", "rush"]:
        lean = 0.19 * sin(PI * t)
    elif e.state == "rest":
        lean = rest * 0.1
    var rise := 0.2 + 0.8 * entry
    if e.kind == "moto" and e.move_id == "flock":
        rise *= 1.0 - prep * 0.55
    _push(e.offset_x - facing * 9 * f, bob, facing * (lean - 0.092 * f), facing * (2.0 - squash), squash * rise)
    match e.kind:
        "rat": _rat()
        "fly": _fly()
        "mage": _mage()
        "boar": _boar()
        "crusher": _crusher()
        "moto": _motor()
        "car": _rover()
        "knight": _knight()
        "bird": _bird()
        "whale": _whale()
        "fish": _puffer()
        "beast": _nian()
        "evil":
            if second:
                _malice()
            else:
                _guardian()
    _pop()
    if e.kind == "moto" and (entry < 1 or e.move_id == "flock" and (prep > 0.0 or attack)):
        _flock(1 - entry if entry < 1 else (1.0 - t if attack else prep))
    if e.state == "shift":
        _phase()
    if f > 0.0:
        _glow(0, -e.body_h, r * 1.6, LIGHT, 1.7 * f)
        _star(0, -e.body_h, r * f, Color.WHITE, -0.7)
    if e.state == "windup":
        var core := Vector2(e.offset_x, -e.body_h)
        var top := core - Vector2(0, r * 1.35 + 20)
        if absf(e.offset_x) < 150:
            g.draw_arc(top, 14, -PI / 2, TAU * t - PI / 2, 22, LIGHT, 2.1, true)
            _star(top.x, top.y, 8 + 5 * prep, FIRE)
    if e.state == "rest" and t < 0.4 and e.move_id in ["drop", "pounce", "surge", "dive", "rush", "crush", "return"]:
        _dust(t * 2.5, r)

func _indicators() -> void:
    var charge: bool = e.state == "windup"
    if not charge and not attack:
        return
    var floor_y: float = e.ground - e.position.y
    var dx: float = e.destination.x - e.position.x
    var f: float = e.facing
    var c := Color(FIRE, 0.57 + 0.28 * prep)
    match e.move_id:
        "drop":
            var radius: float = e.blast_radius()
            _push(dx, floor_y)
            _o(0, -5, radius, 15.0, Color(RED, 0.32))
            g.draw_line(Vector2(-radius, -6), Vector2(radius, -6), c, 4, true)
            for side in [-1, 1]:
                _star(radius * side, -6, 17.0, LIGHT)
            var y := -42.0 - 8 * sin(time * 12)
            _push(0, y)
            _l("-22 -15 0 5 22 -15", FIRE, 6)
            _l("-11 -22 0 -12 11 -22", LIGHT, 3)
            _pop()
            _pop()
        "gap":
            _push(0, floor_y)
            var safe: float = e.gap_x - e.position.x
            _o(safe, -5, 92, 10, Color(SOUL, 0.33))
            for side in [-1, 1]:
                _star(safe + side * 78, -24, 11 + 3 * sin(10 * time), SOUL)
            for i in e.lanes.size():
                var age: float = e.lane_age(i) if attack else -1.0
                if age > 0.56:
                    continue
                _push(e.lanes[i] - e.position.x, 0)
                _o(0, -4, 54.0, 8, Color(INK, 0.72))
                if age < 0:
                    _l("-47 -5 Q 0 -13 47 -5", c, 3)
                    _star(0, -23 - 4 * sin(time * 9 + i), 12 + 3 * prep, FIRE)
                else:
                    var height := 1.0 - smoothstep(0.45, 0.56, age)
                    _push(0, 0, 0, 1.0, maxf(height, 0.01))
                    _p("-56 0 Q -39 -90 -54 -218 -29 -192 Q -39 -241 6 -314 Q 9 -227 37 -210 49 -244 Q 33 -105 55 0", DARK, 2, FIRE)
                    _f("-38 0 Q -23 -95 3 -257 Q -2 -139 25 -105 21 -158 Q 48 -77 36 0", INK)
                    _l("-17 -45 -4 -144 7 -131", RED, 4)
                    _pop()
                _pop()
            _pop()
        "ring":
            var radius: float = e.wave_radius() if attack else lerpf(152, 44, prep)
            for side in [-1.0, 1.0]:
                _push(side * radius, floor_y - 52, 0.0, side, 1.0)
                _glow(0, 0, 87, FIRE)
                if attack:
                    _p("-93 -14 Q -25 0 -14 -53 Q 34 -47 52 10 Q 31 51 -57 46 Q -23 41 -18 22 Q -54 20 -93 -14", RED, 3, FIRE)
                    _f("-48 3 Q 12 7 1 -31 Q 30 -5 23 10 Q 16 29 -21 31 Q 5 12 -48 3", LIGHT)
                g.draw_arc(Vector2.ZERO, 46, -PI, PI, 36, c, 4, true)
                _pop()
        "inflate":
            var radius: float = e.inflation_radius() if attack else 252
            g.draw_arc(Vector2(0, -e.body_h), radius, -PI, PI, 80, c, 4, true)
        "strafe":
            for i in 4:
                if attack and i < e._fired:
                    continue
                var x: float = lerpf(e.origin.x, e.destination.x, 0.23 + i * 0.18) - e.position.x
                g.draw_dashed_line(Vector2(x, floor_y - 345), Vector2(x, floor_y), Color(FIRE, 0.56), 2.8, 10)
                _star(x, floor_y - 10, 12, FIRE)
        "spark", "flock", "gust", "fan", "petals", "burst":
            if charge:
                var at: Vector2 = e.muzzle() - e.position
                for a in e.volley:
                    var ray: Vector2 = e.shot_direction().rotated(a) * 350.0
                    g.draw_dashed_line(at, at + ray, Color(FIRE, 0.64), 2.5, 11)
                _glow(at.x, at.y, 32 + 21 * prep, FIRE)
        _:
            if charge:
                var start := Vector2(0, floor_y - 18)
                if e.move_id == "lance":
                    dx += f * 162.0
                var end := Vector2(dx, floor_y - 18)
                g.draw_line(start, end, Color(INK, 0.63), 6.0, true)
                g.draw_line(start, end, c, 2.5, true)
                var count := clampi(roundi(absf(dx) / 115), 1, 12)
                for i in count:
                    var x: float = dx * (i + fposmod(time * 2.2, 1)) / count
                    _push(x, floor_y - 18, 0.0, f, 1.0)
                    _l("-12 -9 0 0 -12 9", LIGHT, 3)
                    _pop()
                if e.move_id == "return":
                    _push(f * 32, floor_y - 105, 0.0, f, 1.0)
                    _glow(0, 0, 85, FIRE)
                    for i in 3:
                        _push(i * 31, 0)
                        _l("-22 -35 0 0 -22 35", LIGHT, 7)
                        _pop()
                    _pop()

func _dust(progress: float, r: float) -> void:
    for i in 12:
        var side := -1.0 if i % 2 else 1.0
        var x := side * (r * 0.61 + (54 + i * 8) * progress)
        var y := -sin(PI * progress) * (10 + i * 3)
        var size := (10 + i * 0.75) * (1 - progress) + 1
        _o(x, y, size * 1.5, size, Color(RIM, 0.45 * (1 - progress)))

func _phase() -> void:
    var color := SOUL if e.kind == "evil" else FIRE
    var radius := 80.0 + 230 * t
    _push(0, -e.body_h)
    g.draw_arc(Vector2.ZERO, radius, 0, TAU, 92, Color(color, 1 - t), 5, true)
    for i in 16:
        var point := Vector2.from_angle(i * TAU / 16 + 0.37 * t) * (radius + 25 * sin(i * 8))
        _star(point.x, point.y, 20.0 * (1 - t), color, i * PI / 8)
    if e.kind == "evil":
        _push(-52 * t, -140 * t, 0.0, 0.38, 0.38)
        _guardian()
        _pop()
        _glow(-52 * t, -140 * t - 40, 100, SOUL)
    _pop()

func _death() -> void:
    var a: float = e.fade
    var r: float = e.hit_radius
    var hue := FIRE if e.kind == "evil" else SOUL
    _push(e.offset_x, -e.body_h)
    if a < 0.31:
        _glow(0, 0, r * (1.35 + a), hue, 2.4 - a * 5)
        _star(0, 0, r * (1.52 - a * 4.0), LIGHT, a * 3)
    for i in (30 if e.is_boss else 13):
        var axis := Vector2.from_angle(i * 2.4)
        var point := axis * (0.22 + sin(a * 1.8) * (1 + 0.44 * sin(i))) * r * 1.56
        point.y -= a * a * (45 + 3 * i)
        var size := (1.0 - a) * (4 + fposmod(i * 32, 14))
        _star(point.x, point.y, maxf(0.01, size), hue if i % 3 else INK, i + a * 5)
    _pop()

func _paw(x: float, y: float, size: float, swing: float, color: Color) -> void:
    _push(x, y, swing, size, size)
    _p("-10 -5 Q -13 8 -5 22 10 22 Q 16 16 6 14 9 -4", color, 2.8)
    _l("-3 20 -1 15", INK, 1.6)
    _pop()

func _rat() -> void:
    _push(-35, -33, 0.16 * sin(time * 5.8))
    _l("0 0 C -42 3 -36 -42 -68 -39 Q -90 -39 -77 -17", INK, 7.6)
    _l("0 0 C -42 3 -36 -42 -68 -39 Q -90 -39 -77 -17", RUST, 3.8)
    _f("-81 -26 Q -80 -16 -71 -13 -78 -24", RIM)
    _pop()
    _paw(-21, -22, 0.93, -0.4 * step, SLATE)
    _paw(24, -22, 0.9, 0.48 * step, INK)
    _p("-47 -16 Q -61 -45 -49 -66 -52 -51 Q -45 -78 -15 -78 -25 -72 Q 3 -79 21 -54 Q 36 -39 22 -19 Q 2 -6 -47 -16", DARK)
    _f("-49 -29 Q -53 -60 -26 -71 Q -3 -73 7 -59 -18 -60 -7 -55 Q -36 -59 -49 -29", SLATE)
    _l("-47 -51 Q -37 -70 -16 -72", RIM, 2.1)
    _paw(-36, -24, 1.08, 0.54 * step, STEEL)
    _paw(11, -22, 0.96, -0.5 * step, SLATE)
    _push(17, -46, -0.23 * prep + 0.052 * sin(time * 5))
    _p("1 -16 Q 8 -45 24 -38 Q 39 -26 19 -10", SLATE)
    _p("-21 -8 Q 4 -34 27 -12 Q 38 1 54 9 Q 51 20 30 22 33 29 13 23 18 29 Q -7 27 -21 -8", SLATE)
    _f("-10 6 Q 9 19 43 12 Q 35 19 23 18 25 22 Q 3 20 -10 6", STEEL)
    _p("-14 -2 C -54 -11 -42 -51 -14 -41 Q 4 -34 -3 -10", STEEL)
    _f("-17 -8 Q -41 -20 -29 -32 Q -11 -42 -10 -13 Q -15 -23 -17 -8", RUST)
    _l("-36 -25 Q -34 -44 -18 -40", BONE, 2.1)
    _p("34 19 40 19 39 27", BONE, 1.5)
    _o(51, 9, 5.5, 4.2, INK)
    _l("38 12 8 11", RIM, 1.5)
    _l("39 15 15 19", RIM, 1.3)
    _eye(16, -2, 10, 0.41)
    _pop()

func _fly() -> void:
    for i in 2:
        _push(-8, -61, sin(time * 29 + i) * 0.43 - i * 0.67)
        _p("5 1 C -8 -59 -65 -81 -68 -54 Q -70 -19 5 1", Color("a8dadab6"), 2.7, STEEL)
        _l("-3 -5 Q -21 -26 -60 -52", RIM, 2.0)
        _l("-29 -30 -59 -31", RIM, 1.4)
        _pop()
    _p("-64 -43 Q -42 -72 -12 -64 Q 11 -56 -1 -29 Q -24 -17 -64 -43", DARK)
    _l("-45 -55 Q -32 -52 -39 -34", GOLD, 5.5)
    _l("-33 -61 Q -17 -52 -24 -29", RUST, 6)
    _p("-25 -23 Q -38 -62 -4 -75 Q 21 -80 32 -52 Q 31 -21 -25 -23", SLATE)
    for i in 3:
        _push(-13 + i * 13, -29, sin(time * 8 + i) * 0.17 - 0.31 * prep)
        _l("0 0 -10 16 -6 28", INK, 4.5)
        _l("0 0 -9 15", STEEL, 1.8)
        _pop()
    _push(22, -43, 0.13 * sin(time * 6))
    _l("6 -20 Q 7 -54 29 -51", INK, 3)
    _o(29, -51, 3.8, 3.8, GOLD)
    _p("9 13 Q 10 26 34 34 22 6", BONE)
    _p("-23 3 C -32 -38 28 -47 35 -14 Q 43 17 10 21 Q -14 24 -23 3", DARK)
    _o(9, -6, 19, 21, RUST, 3)
    _f("-5 6 Q -9 -21 12 -24 Q 28 -22 25 -3 Q 5 -12 -5 6", RED)
    _glow(10, -7, 28, FIRE)
    _o(10, -6, 6, 13, eye)
    _o(1, -15, 4.0, 4.0, LIGHT)
    _pop()

func _mage() -> void:
    _push(0, -6 + sin(time * 3.3) * 5)
    for i in 3:
        _push(-21 + 15 * i, -55, 0.27 * sin(time * 4 + i))
        _p("-14 0 Q -6 22 -28 53 Q -7 49 8 35 4 49 Q 24 31 16 1", SLATE)
        _pop()
    _p("-28 -80 C -48 -37 -24 -29 -68 -11 Q -45 -13 -35 -20 -47 -4 Q -20 -8 -9 -21 Q 9 -21 24 -11 Q 19 -36 31 -73", DARK)
    _p("-14 -77 Q -10 -44 2 -20 12 -13 14 -31 27 -21 Q 20 -59 34 -71", RUST)
    _l("-10 -69 Q -3 -36 9 -26", GOLD, 2.8)
    _push(-3, -85, -prep * 0.22)
    _p("-49 20 C -26 4 -35 -27 4 -54 Q -1 -38 35 -20 48 -6 39 -6 Q 37 18 30 25 Q -11 39 -49 20", SLATE, 4)
    _f("-38 14 Q -17 -25 -1 -41 Q -2 -27 -7 -17 Q -17 -8 -38 14", STEEL)
    _p("-11 7 Q 9 -23 32 -16 Q 42 9 25 20 Q -1 22 -11 7", INK)
    _l("-26 -3 Q -18 -30 4 -52", RIM)
    _l("-13 7 Q 7 -26 32 -18", GOLD, 2.6)
    _eye(14, 3, 8.3, 0.4)
    _o(31, 2, 2.8, 4.3, eye)
    _pop()
    _p("-36 -72 Q 7 -56 31 -67 22 -52 Q 0 -43 -36 -72", RED, 2)
    _p("-21 -55 Q -9 -42 26 -52 Q 22 -26 -2 -25 Q -16 -26 -21 -55", SLATE)
    _l("14 -49 Q 10 -38 16 -31", GOLD, 3)
    _push(51, -55 - 11 * prep, 0.12 - 0.28 * prep)
    _l("0 -6 0 49", INK, 8)
    _l("0 -6 0 48", GOLD, 3)
    _p("-19 -29 Q 2 9 20 -29 Q 22 -1 0 7 Q -21 2 -19 -29", GOLD, 2.3)
    _glow(0, -24, 28 + prep * 20, FIRE)
    _f("-4 -14 Q -14 -18 -4 -33 -3 -25 Q 6 -36 0 -43 Q 22 -18 4 -14", eye)
    _pop()
    _pop()

func _boar() -> void:
    _paw(-39, -29, 1.25, -step * 0.53, INK)
    _paw(31, -29, 1.25, step * 0.53, INK)
    _l("-51 -49 C -105 -48 -83 -92 -76 -74 Q -74 -63 -97 -70", INK, 5)
    _p("-65 -31 Q -87 -70 -38 -85 -56 -103 -21 -96 -32 -117 3 -99 1 -115 Q 45 -98 57 -60 Q 70 -32 27 -19 22 -12 -4 -22 -3 -14 Q -37 -18 -65 -31", DARK, 4)
    _f("-63 -44 Q -71 -79 -31 -82 -40 -95 Q 4 -74 -10 -49 -13 -62 Q -44 -76 -63 -44", SLATE)
    _l("-51 -77 Q -42 -84 -31 -84 -48 -98 -16 -90 -24 -109 9 -92", RIM, 2.4)
    _paw(-56, -31, 1.47, step * 0.47, STEEL)
    _paw(10, -31, 1.47, -step * 0.47, SLATE)
    _push(33, -55, prep * 0.33 - 0.08 * step)
    _p("7 -1 Q 61 34 69 -15 Q 85 27 51 30", BONE, 3)
    _p("-35 -5 Q -32 -39 3 -50 Q 25 -45 38 -20 55 -8 56 18 26 30 -12 19 -6 33 -32 13 -30 25 -45 5", SLATE, 3.8)
    _p("-9 -25 Q -40 -21 -44 -50 Q -22 -48 -9 -25", RUST)
    _f("-5 -44 Q 14 -53 37 -20 55 -7 38 -1 Q 13 -23 -5 -44", STEEL)
    _l("-8 -43 Q 3 -53 15 -41 32 -21", RIM, 2.2)
    _p("35 -6 57 -10 Q 70 -2 60 15 41 18 Q 33 12 35 -6", RUST)
    _o(50, 4, 3.5, 7.0, INK)
    _p("0 17 Q 24 23 27 -10 Q 40 19 20 26 Q 9 28 0 17", BONE, 2.8)
    _eye(8, -12, 13, 0.44)
    _pop()

func _crusher() -> void:
    _paw(-32, -25, 1.08, step * 0.28, SLATE)
    _paw(22, -25, 1.08, -step * 0.28, SLATE)
    _p("-49 -26 -54 -92 -43 -118 27 -128 44 -118 50 -30 22 -14 -23 -15", SLATE, 4)
    _f("-45 -104 -35 -116 28 -124 39 -114 -4 -103 -17 -110 -22 -102", STEEL)
    _l("-39 -116 27 -125 39 -115", RIM, 3)
    _p("-24 -88 25 -96 41 -77 39 -39 2 -26 -30 -45", DARK)
    _f("-15 -67 17 -87 32 -69 12 -41", INK)
    _l("5 -119 11 -104 -4 -90 6 -77", INK, 2.5)
    _eye(11, -67, 17, 0.09)
    for side in [-1, 1]:
        _push(49 * side, -53 - 22 * prep, -0.25 * side * prep, side, 1.0)
        _p("-10 -25 9 -32 26 -19 30 16 19 32 -18 29 -22 -4", SLATE, 3.7)
        _p("-22 -13 23 -22 28 -9 -21 0", GOLD, 2)
        _f("-16 11 29 2 25 20 17 28 -16 26", DARK)
        _l("-4 9 -3 27", INK, 3)
        _l("10 7 12 27", INK, 3)
        _pop()

func _wheel(x: float, y: float, radius: float) -> void:
    _push(x, y, 0.0, radius / 44, radius / 44)
    _o(0, 0, 43, 43, DARK, 5)
    _push(0, 0, e.stride / radius)
    for i in 12:
        var angle := i * PI / 6
        g.draw_arc(Vector2.ZERO, 40, angle, angle + 0.24, 4, INK, 7, true)
    _o(0, 0, 29, 29, STEEL, 3)
    _o(0, 0, 23, 23, DARK, 2)
    for i in 5:
        _push(0, 0, TAU * i / 5)
        _f("-6 -6 -5 -23 4 -23 2 -8", STEEL)
        _pop()
    _o(0, 0, 10, 10, GOLD, 3)
    _o(0, 0, 5, 5, INK)
    _pop()
    g.draw_arc(Vector2.ZERO, 29.0, 3.0, 5.8, 18, RIM, 2, true)
    _pop()

func _smoke(x: float, y: float, size: float) -> void:
    _push(x, y, sin(time * 6) * 0.11, size, size)
    _f("4 10 C -54 25 -48 -44 -92 -33 Q -56 -48 -43 -29 C -61 -65 -99 -38 -134 -79 Q -105 -60 -45 -66 C -3 -61 -26 -21 4 10", INK)
    _f("-22 -18 Q -34 -64 -87 -58 Q -30 -71 -22 -18", SLATE)
    for i in 6:
        var d := fposmod(time * 1.9 + i * 0.157, 1.0)
        _o(-d * (89 + i * 9), -d * (40 + i * 11), 1 + 5 * (1 - d), 2.4, FIRE if i % 3 == 1 else INK)
    _pop()

func _motor() -> void:
    _wheel(-68, -35, 35)
    _wheel(72, -35, 35)
    _push(0, sin(time * 19) * 1.4)
    _smoke(-79, -62, 0.63)
    _p("-119 -80 Q -81 -96 -32 -78 6 -82 24 -61 27 -31 -14 -23 -39 -32 -55 -63", SLATE, 4)
    _p("-98 -60 Q -87 -85 -48 -71 -30 -49 -72 -60", STEEL)
    _l("-101 -78 -68 -85 -31 -75", RIM, 2.5)
    _l("-72 -34 6 -44 27 -92", INK, 13)
    _l("-72 -34 6 -44 27 -92", STEEL, 6)
    _o(-8, -52, 19, 18, DARK, 4)
    _l("-22 -52 4 -59", GOLD, 3)
    _l("-18 -45 3 -51", GOLD, 2)
    _p("38 -52 Q 62 -89 103 -57 112 -40 Q 82 -69 50 -40", SLATE)
    _l("72 -35 40 -111 22 -113", INK, 12)
    _l("72 -35 40 -111 22 -113", STEEL, 6)
    _p("34 -94 81 -112 70 -98 Q 72 -83 63 -75 34 -78", SLATE, 3.5)
    _eye(60, -90, 10.0, -0.3)
    _push(-16, -79, prep * 0.13)
    _p("-24 4 Q -52 -31 -12 -57 Q 27 -48 40 -27 45 -17 -4 -10", DARK)
    _push(-10, -27, 0.13 * sin(time * 7))
    _p("0 0 Q -87 12 -114 -68 Q -73 -38 -46 -49 -85 -70 Q -24 -63 5 -31", SLATE, 3.4)
    _l("-103 -58 Q -63 -30 -25 -48", RIM, 2)
    _f("-86 -44 Q -55 -9 -13 -21 Q -58 -14 -86 -44", STEEL)
    _pop()
    _p("-20 -39 -35 -79 -12 -68 -19 -90 Q 11 -58 33 -66 Q 49 -62 48 -53 73 -38 Q 38 -41 30 -28 -13 -24", SLATE, 3.5)
    _p("40 -53 Q 60 -50 73 -38 39 -40", BONE, 2)
    _l("-22 -71 -10 -61 -14 -79 Q 4 -59 24 -64", RIM)
    _p("-17 -32 Q 17 -16 34 -34 29 -17 Q 1 -9 -17 -32", RED)
    _eye(25, -49, 9.5, 0.41)
    _pop()
    _pop()

func _flock(extent: float) -> void:
    for i in 9:
        var angle := i * 2.4 + time * 1.2
        var x := cos(angle) * (70 + extent * 153)
        var y := -73 - extent * (107 + sin(angle) * 129)
        var flap := 0.38 * sin(19 * time + i)
        _push(x, y, flap * 0.23, e.facing, 1.0)
        _p("-19 0 Q -8 -2 5 -8 18 -4 12 -2 Q 3 6 -19 0", DARK, 1.6)
        _push(0, 0, flap)
        _p("0 2 Q -20 -3 -26 -28 -3 -15 4 -4", INK, 1.5)
        _pop()
        _o(8, -5, 1.8, 1.8, FIRE)
        _pop()

func _rover() -> void:
    _smoke(-116, -94, 1.0 if second else 0.62)
    _push(0, sin(time * 23) * (2.8 if prep > 0 else 1.0) + rest * 6)
    # Spare tyre, flag, strapped luggage and painted evacuation map.
    _p("-146 -148 -121 -142 -120 -67 -152 -73 -158 -128", SLATE, 4)
    for i in 5:
        _push(-146 + i * 0.8, -137 + i * 12)
        _l("-7 3 16 -4", INK, 5)
        _pop()
    _push(-46, -184, 0.1 * sin(time * 4.1))
    _l("0 4 -18 -61", INK, 4)
    _p("-16 -58 Q -54 -72 -102 -41 -79 -45 -95 -25 Q -48 -50 -11 -37", RED, 3)
    _f("-77 -36 Q -51 -58 -21 -51 Q -50 -52 -77 -36", GOLD)
    _o(-18, -60, 4, 4, BONE)
    _pop()
    _p("-99 -177 -90 -199 Q -59 -210 -7 -199 1 -181", RUST)
    _l("-72 -199 -77 -183", DARK, 7)
    _l("-37 -202 -38 -184", DARK, 7)
    _p("-135 -78 -127 -159 -108 -184 Q -56 -194 36 -183 85 -135 132 -125 151 -77 133 -48 -130 -44", SLATE, 5)
    _f("-124 -125 -112 -158 -86 -175 31 -180 55 -148 16 -161 -85 -148", STEEL)
    _l("-126 -161 -107 -183 Q -36 -194 36 -182 85 -134 131 -125", RIM, 3.2)
    _p("-113 -122 -104 -165 -52 -168 -55 -121", DARK, 4)
    _p("-39 -122 -37 -169 17 -168 52 -124", DARK, 4)
    _f("-36 -164 15 -165 28 -148 -36 -133", SLATE)
    _p("31 -167 39 -165 82 -128 63 -126", INK)
    _p("-102 -150 -74 -159 -61 -134 -82 -126 -96 -128", BONE, 2)
    _l("-95 -139 -86 -144 -78 -136 -70 -143", RED, 2.7)
    _l("-48 -111 -46 -66 37 -67 48 -113", INK, 2.6)
    _l("-35 -100 -22 -101", RIM, 4.6)
    _f("-26 -89 22 -96 5 -86 18 -87 -33 -77", STEEL)
    _p("-132 -121 -113 -122 -114 -100 -136 -98", RED)
    _p("49 -114 140 -119 156 -87 134 -60 59 -65", DARK, 4)
    _p("63 -112 Q 94 -111 142 -123 Q 140 -98 122 -94 82 -90", INK, 4)
    _f("64 -108 Q 91 -108 137 -117 119 -106 82 -99", eye)
    _glow(108, -107, 50 + prep * 42, FIRE, 1.24)
    _l("89 -102 129 -112", LIGHT, 3.0)
    _p("85 -78 156 -87 167 -77 161 -61 90 -58", STEEL, 4)
    for i in 5:
        _push(107 + i * 10, -79 - i)
        _l("0 2 -2 14", INK, 4)
        _pop()
    _p("-140 -53 Q -137 -103 -86 -110 Q -43 -113 -21 -67 40 -69 Q 61 -112 93 -101 Q 132 -93 136 -48", DARK, 4)
    _l("-136 -68 Q -125 -103 -85 -108 Q -41 -109 -25 -67", STEEL, 5)
    _l("47 -73 Q 70 -112 111 -93", STEEL, 5)
    if second:
        _smoke(40, -162, 0.9)
        _l("-22 -151 -6 -129 -17 -94 1 -71 7 -91 29 -82", FIRE, 3.2)
        _eye(18, -144, 19.0, 0.13)
    _pop()
    _wheel(-81, -44, 46)
    _wheel(84, -44, 46)

func _knight() -> void:
    var red: bool = e.move_id == "drop"
    var ash: bool = e.move_id == "ring"
    var cloth := RUST if red else (INK if ash else Color("493d63"))
    var flame := FIRE if red else (Color("e091f3") if ash else BONE)
    var ring := 76 - 26 * prep + 9 * sin(time * 3)
    _push(0, -178, time * 0.5)
    g.draw_arc(Vector2.ZERO, ring, 0.0, TAU, 75, Color(flame, 0.4), 9, true)
    g.draw_arc(Vector2.ZERO, ring, 0.0, TAU, 75, flame, 2.5, true)
    for i in 12:
        _push(0, 0, PI * i / 6)
        _push(0, -ring, 0.28 * sin(time * 9 + i))
        _f("-7 0 Q 2 -10 -3 -26 Q 11 -15 7 0", flame)
        _pop()
        _pop()
    _pop()
    _push(-31, -142, 0.084 * sin(time * 4.2))
    _p("15 0 Q -65 -12 -95 60 -79 49 Q -111 92 -144 102 Q -110 112 -84 95 -111 132 Q -70 128 -28 99 -33 126 31 87", cloth, 4)
    _f("-77 90 Q -35 40 -38 20 Q -19 37 -23 63 9 90 -26 82 -61 102 -54 84", DARK)
    _l("5 -3 Q -62 4 -88 49", STEEL, 3)
    _pop()
    for side in [-1, 1]:
        _push(side * 26, -62, side * (step * 0.26 + 0.17))
        _p("-16 -11 16 -5 13 40 Q 35 49 32 59 -12 59 -15 43", DARK, 4)
        _p("-17 -5 12 -11 22 6 7 24 -10 18", STEEL, 3)
        _l("-12 -4 12 -8 18 6", RIM, 2.5)
        _pop()
    _p("-43 -145 32 -151 50 -101 32 -93 55 -49 10 -63 -7 -39 -28 -65 -62 -42 -42 -100 -58 -122", SLATE, 4)
    _p("-46 -126 Q -2 -103 43 -138 45 -109 -4 -82", STEEL)
    _l("-43 -121 -2 -96 42 -126", RIM, 3.1)
    _p("-47 -93 35 -92 35 -80 -45 -79", RUST, 2)
    _p("-6 -98 7 -87 -5 -73 -16 -85", GOLD, 2)
    _push(0, -178, 0.13 * prep)
    if not red and not ash:
        _p("17 -39 Q -47 -98 -140 -49 -98 -49 Q -149 -30 -158 -4 Q -125 -27 -87 -26 -113 -12 Q -91 -9 -43 -22 -63 9 -17 0", RIM, 3)
        _f("-102 -50 Q -45 -74 8 -40 Q -33 -56 -102 -50", BONE)
    elif ash:
        for i in 7:
            _o(-97 + 26 * sin(time * 2 + i), 10 * i - 17, 5, 5, INK)
            _star(-97 + 26 * sin(time * 2 + i), 10 * i - 17, 5, flame)
    _p("-60 18 Q -61 -64 11 -64 Q 61 -63 60 -10 70 18 34 48 -32 41", RED if red else SLATE, 4)
    _p("-31 -28 Q -4 -59 51 -39 Q 62 -3 49 21 21 47 -20 23", STEEL, 4)
    _f("-25 -29 Q 6 -50 47 -36 51 -20 25 -31 -15 -10", RIM)
    _f("29 -25 37 -12 42 7 23 39 13 5", SLATE)
    _p("11 -45 22 -67 34 -41 24 -17", GOLD, 2.8)
    _p("-43 -27 -84 -44 -54 -4 -76 -13 -47 20 -20 16", RIM, 3)
    _eye(4, -3, 14, 0.48)
    _eye(43, -5, 9, -0.62)
    _l("9 12 14 26", INK, 3)
    _l("21 8 24 31", INK, 3)
    _pop()
    _p("-58 -151 Q -29 -132 15 -131 Q 38 -136 53 -148 40 -119 Q -11 -104 -58 -151", cloth, 3)
    var thrust: bool = attack and e.move_id == "lance"
    _push(30 if thrust else -9 - prep * 33, -87, -0.04 if thrust else -0.68 + 0.52 * prep)
    _p("-42 -6 48 -7 48 7 -40 8 -49 0", GOLD)
    _p("32 -13 163 -8 205 0 165 8 32 13", RIM, 3.7)
    _f("39 0 185 0 156 7 42 12", STEEL)
    _p("21 -33 44 -8 44 8 21 33 28 8 27 -8", GOLD)
    _p("-6 -10 11 -12 18 7 8 15 -9 12 -18 3", SLATE)
    _pop()
    _p("-68 -83 Q -92 -137 -45 -148 Q -12 -138 -18 -109 -40 -78", STEEL, 4)
    _l("-70 -110 Q -63 -140 -41 -143", RIM, 3)

func _feather(length: float, width: float, tint: Color) -> void:
    _push(0, 0, 0.0, length / 100, width / 20)
    _p("3 0 Q -28 -22 -71 -9 -67 -4 -78 -7 -100 3 Q -48 22 3 0", tint, 2)
    _f("-7 -2 Q -38 -12 -89 3 Q -45 -4 -7 -2", Color(RIM, 0.44))
    _pop()

func _bird() -> void:
    var plumage := Color("2a4758")
    var flap := sin(time * 5.4) * 0.28 + prep * 0.44
    if attack and e.move_id == "dive":
        flap = 0.65 - 1.23 * sin(PI * t)
    _push(-23, -88, -0.4 + 0.16 * sin(time * 3))
    _feather(175, 27, DARK)
    _push(0, 0, 0.23)
    _feather(218, 29, plumage)
    _pop()
    _pop()
    _push(21, -138, 1.92 - flap * 0.49, 0.75, 0.9)
    for i in 5:
        _push(0, 0, i * 0.14)
        _feather(157 - i * 12, 30, DARK)
        _pop()
    _pop()
    for i in 2:
        _push(-24 + i * 56, -55, 0.24 * sin(time * 2.7))
        _p("-9 0 -5 39 Q 28 32 25 53 Q 12 43 5 46 -7 53 -21 41 -17 10", GOLD, 3)
        _pop()
    _p("-94 -76 Q -85 -117 25 -163 Q 96 -164 91 -100 Q 70 -15 18 -21 Q -47 -21 -94 -76", plumage, 4)
    _f("-28 -59 Q 45 -52 80 -112 Q 75 -54 27 -26 Q -23 -22 -28 -59", STEEL)
    _push(49, -134, 0.1 * sin(4 * time) + 0.19 * prep)
    _p("-55 -2 Q -76 -49 -111 -65 -66 -59 -93 -85 Q -49 -80 -30 -64 Q 46 -80 61 -22 Q 69 24 37 34 39 45 -3 38 -9 52 -40 29", DARK, 4)
    _f("-76 -78 Q -53 -74 -28 -60 Q 34 -75 53 -32 Q 1 -51 -10 -39", plumage)
    _l("-41 -62 Q 32 -80 54 -35", RIM, 2.7)
    _p("48 -18 Q 95 -8 108 21 Q 89 13 48 17 37 0", GOLD, 4)
    _f("42 -2 90 10 47 13", RUST)
    _p("-20 -8 Q 5 -2 30 10 Q 5 34 -24 12 -9 10", RIM, 2.2)
    _eye(24, -14, 19, 0.36)
    _pop()
    _push(-10, -107, flap + 0.23)
    for i in 6:
        _push(-9, -8, 0.76 - 0.2 * i)
        _feather(194 - i * 19, 35 - 0.7 * i, DARK if i % 2 else plumage)
        _pop()
    _p("-121 -97 Q -55 -99 0 -33 Q 23 9 -14 14 Q -71 21 -110 -30 -76 -16 -106 -61 -79 -47", plumage, 3.2)
    _f("-115 -92 Q -60 -94 -25 -51 -44 -56 -30 -41 Q -76 -52 -115 -92", STEEL)
    _l("-112 -94 Q -45 -96 -2 -32", RIM, 2.4)
    if second:
        _l("-76 -52 -31 -22 -60 -21 -40 -8", FIRE, 3)
    _pop()

func _cloud() -> void:
    _p("-103 5 Q -66 3 -60 -20 Q -54 -58 -26 -49 Q -9 -86 22 -63 Q 35 -57 33 -38 Q 63 -44 68 -12 Q 81 6 112 7 Q 0 19 -103 5", STEEL, 3)
    _f("-82 5 Q -52 -6 -45 -17 Q -35 -28 -21 -22 C -32 -49 4 -65 14 -45 Q 9 -51 -1 -46 Q -18 -25 17 -19 Q 50 -27 50 -8 79 7", RIM)
    _l("-35 -45 Q -4 -23 7 -42", Color("d5ebe7"), 3)

func _whale() -> void:
    var sea := Color("344a65")
    _push(-114, -112, 0.31 * sin(time * 2.9))
    _p("14 -20 Q -48 -22 -71 -65 Q -84 -107 -144 -100 Q -136 -70 -99 -54 Q -138 -26 -161 -49 Q -143 8 -83 -23 -21 22", sea, 4)
    _f("-137 -96 Q -89 -95 -82 -58 Q -96 -77 -137 -96", RIM)
    _l("-129 -33 Q -94 -33 -79 -46", STEEL, 3)
    _pop()
    _push(31, -177, 0, 0.73, 0.74)
    _cloud()
    _pop()
    _p("-187 -164 Q -135 -152 -108 -163 Q -41 -212 90 -195 Q 184 -183 186 -105 Q 188 -64 133 -37 Q 16 22 -91 -77 -88 -60 -142 -102 -162 -98", DARK, 5)
    _f("-159 -150 Q -124 -144 -95 -162 Q -26 -201 92 -191 Q 138 -187 163 -154 Q 131 -169 99 -159 113 -146 Q 4 -184 -70 -124", sea)
    _l("-143 -151 Q -121 -149 -100 -165 Q -30 -204 90 -191 Q 139 -183 161 -160", RIM, 3.2)
    _p("-25 -65 C 21 -36 122 -48 184 -106 Q 179 -43 104 -28 Q 23 -7 -25 -65", STEEL, 3)
    _f("80 -48 Q 143 -67 180 -98 Q 155 -59 80 -48", BONE)
    for i in 4:
        _push(52 + i * 22, -36 - i * 5, -0.4 + i * 0.2)
        _l("-6 -12 0 7", DARK, 2.5)
        _pop()
    _l("55 -140 Q 91 -114 127 -144", GOLD, 3)
    _l("70 -151 Q 82 -139 99 -146", GOLD, 2)
    _star(108, -141, 12, BONE)
    _eye(82, -103, 19, 0.21)
    _push(-39, -99, -0.38 + 0.3 * sin(time * 3.2) + 0.45 * prep)
    _p("25 10 C 16 -30 -41 -16 -70 6 Q -107 36 -161 22 Q -134 66 -78 58 Q -2 61 25 10", sea, 4)
    _f("-147 32 Q -43 51 17 4 Q -52 85 -147 32", STEEL)
    _l("-84 16 Q -30 -23 14 -6", RIM, 2.6)
    _pop()
    for i in 5:
        var x := -56 + 28 * i
        var y := -165 + 14 * sin(time * 2 + i)
        _star(x, y, 4 + 3 * sin(time * 2 + i), BONE)
    if second:
        _l("-77 -151 -30 -151 -54 -131 -18 -129 -22 -98 17 -106", FIRE, 3)
    _push(-114, -23, -0.04, 0.69, 0.56)
    _cloud()
    _pop()

func _puffer() -> void:
    var deep := Color("253c54")
    var teal := Color("366676")
    var inflate: bool = e.move_id == "inflate"
    var growth := 1 + (0.18 * prep if inflate else -0.04 * prep)
    if attack and inflate:
        growth = e.inflation_radius() / 155.0
    _push(0, -94, sin(time * 2.8) * 0.056, growth, growth)
    _push(-78, 0, sin(time * 6) * 0.31)
    _p("12 -15 Q -46 -59 -82 -45 Q -44 -10 -78 43 Q -31 46 15 7", teal, 4)
    _l("-61 -33 -19 -11 -49 -12 -22 7 -58 21", SOUL, 2)
    _pop()
    for i in 14:
        var angle := i * TAU / 16 + 0.47
        _push(0, 0, angle)
        var size := 0.83 + (0.21 if i % 2 else 0.0) + 0.08 * sin(time * 4 + i)
        _push(80, 0, sin(time * 3 + i * 6) * 0.08, size, 1.0)
        _p("-14 -19 64 -7 Q 34 -1 -12 21", INK, 2)
        _f("-10 -15 54 -7 -8 -4", STEEL)
        _pop()
        _pop()
    _p("-97 8 C -105 -100 33 -133 92 -56 Q 115 -23 101 20 C 80 116 -82 120 -97 8", deep, 5)
    _f("-88 -22 Q -60 -106 37 -86 Q 70 -80 91 -51 58 -65 70 -47 Q 26 -64 -20 -44 -16 -57", teal)
    _l("-90 -27 Q -53 -118 43 -84", RIM, 3.6)
    _p("-63 48 Q 26 76 96 23 C 61 106 -28 94 -63 48", STEEL, 2.6)
    for i in 6:
        var a := 2.35 + i * 0.44
        var p := Vector2.from_angle(a) * Vector2(78, 71)
        _o(p.x, p.y, 5, 5, SOUL)
        _o(p.x + 12, p.y + 3, 2.4, 2.4, SOUL)
    _push(-26, 12, 0.23 * sin(time * 6.5))
    _p("8 -8 Q -9 -28 -51 5 -37 8 -52 24 Q -3 37 8 -8", teal, 3)
    _l("-34 12 -6 -2", SOUL, 2.7)
    _pop()
    _p("69 2 Q 98 -19 113 0 Q 122 9 110 15 Q 125 27 105 35 Q 90 37 74 22", RUST, 3.7)
    _l("92 15 112 14", INK, 3)
    _eye(45, -16, 24, 0.32)
    if second:
        _l("-32 -55 -1 -23 -19 -5 6 31 -17 42", FIRE, 3)
    _pop()

func _plum(x: float, y: float, radius: float, color: Color) -> void:
    for i in 5:
        var v := Vector2.from_angle(TAU * i / 5) * radius * 0.58
        _o(x + v.x, y + v.y, radius * 0.44, radius * 0.44, color)
    _o(x, y, radius * 0.27, radius * 0.27, GOLD)

func _antler() -> void:
    _p("-8 3 Q -14 -44 -53 -67 Q -46 -73 -26 -64 Q -34 -83 -24 -106 Q -22 -79 -12 -61 3 -87 Q 9 -80 0 -43 24 -62 Q 13 -40 8 -27 7 0", GOLD, 3)
    _l("-3 -7 Q -6 -35 -27 -56", BONE, 3)

func _nian() -> void:
    var coat := Color("8d3949")
    var mane := Color("de6655")
    var trim := Color("ffc6a3")
    var pulse := sin(time * 4.4)
    _push(-86, -85, pulse * 0.2)
    _p("-4 20 C -83 16 -21 -43 -75 -54 Q -102 -47 -90 -15 Q -130 -31 -109 -73 C -76 -128 -2 -70 -14 -35 Q -29 -13 21 -3", coat, 4)
    _f("-97 -65 C -63 -104 -5 -64 -20 -40 Q -40 -75 -74 -70 -63 -80", mane)
    _l("-114 -64 Q -87 -120 -35 -78", trim, 3)
    _pop()
    _paw(-74, -53, 2.32, step * 0.3, DARK)
    _paw(74, -47, 2.06, -step * 0.3, DARK)
    _p("-113 -63 Q -138 -144 -45 -155 Q 16 -166 78 -95 64 -42 -5 -35 Q -63 -20 -113 -63", coat, 4)
    _f("-103 -99 Q -93 -159 -44 -146 Q -90 -112 -72 -70", mane)
    _p("-108 -77 Q -61 -119 -30 -65 -53 -31 -86 -32", DARK, 3.5)
    _paw(-95, -48, 2.17, -step * 0.36, mane)
    _paw(2, -54, 2.42, step * 0.36, coat)
    _plum(-88, -109, 16, BONE)
    _push(32, -116, 0.072 * pulse - 0.23 * prep)
    _p("-12 -59 Q 7 -87 -8 -125 Q 40 -92 34 -49", GOLD, 3)
    _l("-5 -79 Q 9 -74 31 -80", RUST, 3)
    for side in [-1, 1]:
        _push(side * 54, -47, 0.19 * side, side, 1)
        _p("0 22 Q 64 20 57 -42 Q 15 -49 -8 -13", coat, 4)
        _p("5 6 Q 36 9 44 -28 Q 13 -31 5 6", trim, 2)
        _pop()
    _p("-79 16 Q -99 -7 -78 -36 Q -76 -76 -37 -61 Q 0 -96 32 -65 Q 65 -73 82 -31 Q 109 -15 99 21 83 17 92 34 74 33 79 57 46 48 7 79 -37 62 -67 67 -55 44 -94 48", coat, 4.5)
    _p("-70 19 Q -96 -20 -58 -32 Q -70 -68 -33 -59 Q -13 -78 12 -60 Q 66 -80 77 -28 Q 110 -7 84 32 59 25 71 50 -4 46 -50 26 -38 43 -74 38", mane, 3.4)
    _p("-29 19 Q -48 -14 -12 -23 38 -37 Q 69 -32 76 -1 66 31 Q 21 64 -29 19", DARK, 3.2)
    _p("-40 -30 Q -70 -21 -57 0 Q -83 -2 -66 -35 Q -45 -63 1 -28 6 -16", trim, 3)
    _p("44 -32 Q 76 -69 89 -18 64 -25 46 -14", trim, 3)
    _eye(-12, -4, 22, 0.32)
    _eye(66, -7, 15, -0.46)
    _p("-10 24 Q -11 9 27 9 Q 68 4 72 24 Q 71 55 38 61 Q -2 63 -10 24", trim, 3.2)
    _p("15 11 Q 34 -1 56 10 Q 50 26 34 30 Q 20 27 15 11", DARK)
    _l("4 33 Q 20 45 34 30 Q 49 43 64 32", INK, 3)
    _p("5 35 19 40 13 53", BONE, 2)
    _p("48 40 61 36 57 49", BONE, 2)
    _plum(19, -49, 16, BONE)
    if second:
        _smoke(-54, -16, 0.66)
    _pop()
    _push(5, -58, 0.21 * pulse)
    _l("-23 -15 0 8 25 -6", RED, 7)
    _o(0, 18, 13, 13, GOLD, 2.7)
    _l("0 19 0 30", INK, 3)
    _o(0, 18, 4, 4, INK)
    _pop()

func _guardian() -> void:
    var jade := Color("286075")
    var mist := Color("8cbeb6")
    var sway := sin(time * 3.2)
    _push(-83, -105, sway * 0.17)
    _p("-4 24 Q -61 25 -60 -17 C -58 -56 -94 -35 -120 -78 Q -95 -62 -67 -74 Q -89 -86 -87 -106 C -63 -75 -21 -90 -26 -32 Q -33 -3 -3 -9", jade, 4)
    _f("-99 -67 Q -39 -77 -45 -31 Q -61 -62 -99 -67", mist)
    _l("-53 -63 Q -29 -56 -37 -20", GOLD, 3)
    _pop()
    for i in 4:
        var swing := step * 0.27 * (-1 if i == 1 or i == 2 else 1)
        var x := [-86.0, -37.0, 10.0, 47.0]
        _push(x[i], -76, swing + (0.23 if i < 2 else -0.11))
        _p("-15 -1 12 0 4 42 16 64 10 72 -9 70 -17 39", DARK, 4)
        _p("-10 57 14 55 25 74 -11 74", GOLD, 3)
        _l("-10 39 7 36", RIM, 3)
        _pop()
    _p("-114 -77 Q -111 -154 -31 -135 Q 18 -121 39 -188 Q 72 -168 79 -128 Q 87 -62 37 -50 Q -54 -71 -93 -43", jade, 4)
    _p("-102 -96 Q -82 -139 -33 -127 Q -9 -119 21 -154 Q 11 -85 -39 -90 Q -68 -92 -90 -67", SLATE, 3)
    _l("-97 -86 Q -77 -118 -43 -107 Q -7 -99 9 -131", GOLD, 4)
    _push(-24, -123, 0.14 * sway + 0.35 * prep)
    for i in 5:
        _push(0, 0, 0.23 + 0.22 * i)
        _feather(152 - i * 14, 26, BONE if i == 1 else mist)
        _pop()
    _pop()
    _push(65, -157, sway * 0.071 - 0.16 * prep)
    for side in [-1, 1]:
        _push(8 + 22 * side, -28, 0.18 * side, -side, 1)
        _antler()
        _pop()
    _p("-25 -18 Q -36 -42 -90 -46 Q -78 -2 -42 2 Q -26 -4 -25 -18", mist, 4)
    _f("-80 -40 Q -64 -20 -45 -13 Q -45 -23 -80 -40", jade)
    _p("-37 -22 Q -80 -24 -63 26 Q -75 21 -82 11 Q -89 46 -46 74 -41 65 -23 100 1 61 9 78 39 31", mist, 4)
    _p("-37 -32 Q 7 -60 41 -19 Q 50 -6 70 10 61 34 21 37 2 22 -16 28 -28 14 -31 38 -53 9", DARK, 4)
    _p("-29 -32 Q 6 -53 35 -20 28 -12 -2 -22", BONE, 2.5)
    _p("27 -22 44 -8 68 11 54 21 33 5", RIM, 2.7)
    _eye(9, -2, 17, 0.38)
    _star(-14, 12, 8, GOLD)
    _o(63, 15, 8, 7, INK)
    _l("23 23 Q 37 29 60 24", BONE, 2.2)
    _pop()
    _p("4 -118 Q 45 -85 85 -109 79 -96 Q 40 -69 9 -102", RED, 3.5)
    _push(54, -90, 0.23 * sway)
    _l("0 0 0 20", GOLD, 4)
    _p("0 6 13 25 0 43 -13 25", GOLD, 3)
    _star(0, 24, 12, SOUL)
    _pop()

func _malice() -> void:
    _push(0, -139)
    var pulse := sin(time * 3.2)
    for i in 10:
        _push(0, 0, i * TAU / 10 + time * 0.31)
        var curl := sin(4 * time + i * 0.7)
        _push(52, 0, curl * 0.31, 0.84 + 0.27 * curl + prep * 0.32, 1.0)
        _p("-3 -34 C 107 -55 75 54 143 26 Q 114 63 83 44 Q 96 63 99 64 Q 64 55 65 36 Q 47 9 -7 33", DARK, 3)
        _f("19 -30 Q 76 -21 74 19 Q 39 -15 19 -30", Color("804063"))
        if i % 2:
            _o(62, 6, 9, 7, INK)
            _o(62, 6, 3, 5, FIRE)
        _pop()
        _pop()
    _push(0, 0, pulse * 0.13, 1.0 + 0.07 * pulse, 1.0 - 0.07 * pulse)
    _p("-101 -2 Q -60 -59 -101 -114 Q -36 -94 -18 -41 Q 4 -73 -1 -113 Q 47 -71 44 -39 83 -95 72 -18 97 -49 Q 106 13 80 48 50 42 37 83 9 66 -16 108 -38 60 -71 76 -66 33", INK, 4, Color("833b59"))
    _p("-72 -5 Q -11 -91 79 -4 Q 17 79 -72 -5", Color("8d284f"), 3.8, FIRE)
    _f("-65 -4 Q 16 -46 72 -3 Q 7 48 -65 -4", RED)
    _glow(7, 0, 76, FIRE)
    _o(9, -1, 30, 33, FIRE)
    _o(12, -2, 18, 29, INK)
    _star(15, -2, 18, BONE)
    _l("-23 52 3 67 -5 40 30 43", RUST, 3)
    _pop()
    _pop()
