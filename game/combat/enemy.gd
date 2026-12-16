extends Node2D

## Positions passed to gameplay signals are in room coordinates, like position.
## Only the owner advances live combat, so dialogue and menu pauses are exact.
signal fell
signal danger(at: Vector2, radius: float, amount: int)
signal shoot(at: Vector2, velocity: Vector2, color: Color)
signal cue(id: String)
signal impact(force: float)

const Art := preload("res://combat/enemy_art.gd")
const TARGET_HEIGHT := 58.0
# Title, life, hurt radius, centre height, pursuit speed, preferred attack distance.
const STATS := {
    "rat": ["黑鼠", 3, 38, 37, 142, 190],
    "fly": ["鸣翅蝇", 3, 37, 44, 148, 360],
    "mage": ["灰烬术士", 4, 44, 62, 80, 740],
    "boar": ["铁鬃野猪", 5, 55, 51, 108, 590],
    "crusher": ["重压", 6, 54, 59, 90, 430],
    "moto": ["阴翳机车", 14, 75, 69, 180, 1400],
    "car": ["越野", 26, 105, 94, 164, 1800],
    "knight": ["暮城三骑士", 32, 84, 109, 206, 480],
    "bird": ["黑暗大鸟", 34, 88, 94, 195, 1400],
    "whale": ["黑鲸 · 利维坦", 38, 108, 100, 158, 1400],
    "fish": ["黑刺河豚", 36, 97, 99, 152, 820],
    "beast": ["小年兽", 42, 91, 91, 214, 580],
    "evil": ["纳福兽", 54, 104, 108, 194, 720],
}
# Cues stay consistent across regions. Each phase has its own rhythm.
const PATTERNS := {
    "rat": [["pounce"]],
    "fly": [["dive"]],
    "mage": [["spark"]],
    "boar": [["rush"]],
    "crusher": [["drop"]],
    "moto": [["rush", "flock"]],
    "car": [["crush", "exit", "return"], ["drop", "gap", "strafe"]],
    "knight": [["lance", "ring", "drop"], ["lance", "drop", "ring"]],
    "bird": [["dive", "gust"], ["dive", "gust", "drop"]],
    "whale": [["surge", "gap"], ["gap", "surge", "drop"]],
    "fish": [["fan", "inflate"], ["inflate", "surge", "fan"]],
    "beast": [["pounce", "drop", "petals"], ["petals", "pounce", "drop", "ring"]],
    "evil": [["pounce", "ring", "drop"], ["gap", "burst", "drop", "ring"]],
}
# Wind-up, active, punish window in seconds. Rush durations scale with distance.
const TIMES := {
    "pounce": [0.48, 0.39, 0.82], "dive": [0.62, 0.8, 1.05],
    "spark": [0.84, 0.18, 1.34], "rush": [0.74, 0.8, 1.28],
    "drop": [0.68, 0.87, 1.32], "flock": [0.81, 0.42, 1.24],
    "crush": [0.8, 0.65, 1.38], "exit": [0.87, 1.0, 0.15],
    "return": [1.06, 1.0, 1.65], "strafe": [1.06, 1.94, 1.52],
    "gap": [1.14, 1.5, 1.11], "lance": [0.63, 0.42, 1.0],
    "ring": [0.8, 0.82, 0.94], "gust": [0.81, 0.46, 0.98],
    "surge": [0.74, 0.9, 1.25], "fan": [0.82, 0.32, 1.02],
    "inflate": [0.87, 0.54, 1.21], "petals": [0.7, 0.38, 0.94],
    "burst": [0.82, 0.52, 0.88],
}

var kind: String = "rat"
var hp: int
var max_hp: int
var dead: bool
var is_boss: bool
var facing: float
var hit_radius: float
var body_h: float
var ground: float
var left: float
var right: float
var state := "appear"
var move_id := ""
var clock := 0.0
var elapsed := 0.0
var duration := 1.0
var stride := 0.0
var flash := 0.0
var fade := 0.0
var push := 0.0
var offset_x := 0.0
var origin := Vector2.ZERO
var destination := Vector2.ZERO
var aim := Vector2.ZERO
var lanes := PackedFloat32Array()
var volley := PackedFloat32Array()
var gap_x := 0.0
var _phase := 1
var _index := 0
var _fired := 0
var _active_time := 0.0
var _alert := false
var _art := Art.new()

func setup(type: String, spot: Vector2, left_bound: float, right_bound: float) -> void:
    kind = type if type in STATS else "rat"
    max_hp = STATS[kind][1]
    hp = max_hp
    hit_radius = STATS[kind][2]
    body_h = STATS[kind][3]
    is_boss = PATTERNS[kind].size() == 2
    left = minf(left_bound, right_bound)
    right = maxf(left_bound, right_bound)
    ground = spot.y
    position = Vector2(clampf(spot.x, left, right), ground)
    facing = -1.0 if spot.x > (left + right) * 0.5 else 1.0
    dead = false
    _phase = 1
    _index = 0
    clock = 0.0
    fade = 0.0
    flash = 0.0
    push = 0.0
    stride = 0.0
    offset_x = 0.0
    move_id = ""
    _alert = is_boss or kind == "moto"
    _enter("appear", 1.08 if _alert else 0.38)
    queue_redraw()

func title() -> String:
    if kind == "evil" and _phase == 2:
        return "恶意聚集体"
    return STATS[kind][0]

func phase_index() -> int:
    return _phase

func center() -> Vector2:
    return position + Vector2(offset_x, -body_h)

func ratio() -> float:
    return clampf(elapsed / duration, 0.0, 1.0)

func _enter(next: String, seconds: float) -> void:
    state = next
    elapsed = 0.0
    duration = seconds
    origin = position

func _die_frame(value: float) -> void:
    fade = value
    queue_redraw()

func hurt(amount: int, direction: float) -> bool:
    if dead or amount <= 0:
        return false
    hp = maxi(0, hp - amount)
    flash = 0.12
    _alert = true
    if hp == 0:
        dead = true
        state = "gone"
        if is_inside_tree():
            var dissolve := create_tween()
            dissolve.tween_method(_die_frame, 0.0, 1.0, 1.04 if is_boss else 0.55)
            dissolve.tween_callback(queue_free)
        impact.emit(12.0 if is_boss else 3.0)
        fell.emit()
        return true
    if is_boss and _phase == 1 and hp * 2 <= max_hp:
        _phase = 2
        if kind == "evil":
            body_h = 143.0
        _index = 0
        offset_x = 0.0
        move_id = ""
        _enter("shift", 1.16)
        cue.emit("boss")
        impact.emit(8.0)
    elif not is_boss and kind != "moto" and state != "attack":
        push = signf(direction) * (85.0 if kind in ["boar", "crusher"] else 200.0)
        if state in ["appear", "pursue"]:
            _enter("stagger", 0.16)
    queue_redraw()
    return true

func tick(delta: float, target: Vector2) -> void:
    if dead or delta <= 0.0:
        return
    var old_x := position.x
    clock += delta
    elapsed += delta
    flash = maxf(0.0, flash - delta)
    if push != 0.0:
        position.x += push * delta
        push = move_toward(push, 0, 1410.0 * delta)
        position.x = clampf(position.x, left, right)
    match state:
        "appear", "shift", "stagger", "rest":
            if state == "shift":
                position.y = lerpf(origin.y, ground, smoothstep(0.0, 0.72, ratio()))
            if elapsed >= duration:
                _enter("pursue", 1.0)
        "pursue":
            _pursue(delta, target)
        "windup":
            if elapsed >= duration:
                _enter("attack", _active_time)
                push = 0.0
                cue.emit(_sound())
                _attack()
        "attack":
            _attack()
    if kind == "fish" and state != "shift":
        # Inflate about a point above the floor so the lower spines stay in view.
        if state == "attack" and move_id == "inflate":
            position.y = ground - maxf(57.0, inflation_radius() - body_h)
        else:
            position.y = move_toward(position.y, ground - 57.0, 176.0 * delta)
    position.x = clampf(position.x, left, right)
    stride += absf(position.x - old_x)
    queue_redraw()

func _pursue(delta: float, target: Vector2) -> void:
    var dx := target.x - position.x
    if not _alert:
        if absf(dx) > 730.0 or absf(target.y - ground) > 325.0:
            return
        _alert = true
        elapsed = 0.0
    var pattern: Array = PATTERNS[kind][_phase - 1]
    var next: String = pattern[_index % pattern.size()]
    if next == "return":
        facing = 1.0 if position.x < (left + right) * 0.5 else -1.0
    elif absf(dx) > 5:
        facing = signf(dx)
    var reach: float = STATS[kind][5]
    match next:
        "ring", "inflate": reach = 290
        "crush": reach = 720
        "return", "exit", "gap", "strafe": reach = INF
    var speed: float = STATS[kind][4]
    var can_walk := (facing > 0 and position.x < right) or (facing < 0 and position.x > left)
    if kind == "fly" or kind == "bird":
        position.y = move_toward(position.y, ground - 128.0 - 21.0 * sin(clock * 3.5), 234.0 * delta)
    if absf(dx) > reach and can_walk:
        position.x = clampf(position.x + facing * speed * delta, left, right)
    elif elapsed > (0.34 if kind in ["fly", "bird"] else 0.12):
        _windup(next, target)
        _index += 1

func _sound() -> String:
    match move_id:
        "dive", "rush", "crush", "exit", "return", "strafe", "surge": return "dash"
        "pounce", "lance": return "slash"
        "drop": return "dash"
    return "spell"

func _windup(next: String, target: Vector2) -> void:
    move_id = next
    _fired = 0
    aim = target - Vector2(0, TARGET_HEIGHT)
    destination = Vector2(clampf(target.x, left, right), ground)
    var seconds: float = TIMES[next][0]
    _active_time = TIMES[next][1]
    if is_boss and _phase == 2 and kind != "car":
        seconds *= 0.89
        _active_time *= 0.92
    match next:
        "crush", "pounce", "dive", "lance", "rush", "return", "exit", "surge":
            var past := 120.0 if is_boss or kind == "moto" else 55.0
            if next == "exit":
                destination.x = (right if facing > 0 else left) + facing * 290
            else:
                destination.x = clampf(target.x + facing * past, left, right)
            var distance := absf(destination.x - center().x)
            if next in ["rush", "crush", "exit", "return", "surge"]:
                _active_time = maxf(0.38, distance / (990.0 if is_boss else 840.0))
            elif next == "dive":
                _active_time = maxf(0.63, distance / 1050.0)
            elif next == "pounce" and is_boss:
                _active_time = maxf(0.57, distance / 820.0)
        "strafe":
            facing = 1.0 if position.x <= (left + right) * 0.5 else -1.0
            destination.x = right if facing > 0 else left
        "gap":
            _prepare_lanes()
        "spark", "flock", "gust", "fan", "petals", "burst":
            var spread := 0.24
            match next:
                "spark": volley = PackedFloat32Array([0.0])
                "gust": volley = PackedFloat32Array([0.0, -0.32 * facing])
                "burst": volley = PackedFloat32Array([-0.62, -0.31, 0, 0.31, 0.62])
                _: volley = PackedFloat32Array([-spread, 0.0, spread])
    _enter("windup", seconds)
    cue.emit("warning")

func _prepare_lanes() -> void:
    # Consecutive pillars sweep in one direction. Three empty slots form a refuge.
    var count := maxi(5, roundi((right - left) / 112.0))
    var pitch := (right - left) / float(count)
    var near := roundi((aim.x - left) / maxf(1, pitch))
    var gap_index := clampi(near + (2 if near * 2 <= count else -2), 2, count - 2)
    gap_x = left + pitch * gap_index
    lanes.clear()
    for step in count + 1:
        var i := step if facing > 0 else count - step
        if absi(i - gap_index) > 1 and absf((i - gap_index) * pitch) > 150.0:
            lanes.append(left + pitch * i)

func _attack() -> void:
    var t := ratio()
    match move_id:
        "rush", "crush", "exit", "return", "surge", "lance":
            var travel := t
            if move_id == "exit":
                travel = t * (0.67 + t * 0.33)
            elif move_id == "lance":
                travel = 1.0 - pow(1.0 - t, 2.6)
            var start_x := origin.x - facing * 290 if move_id == "return" else origin.x
            var x := lerpf(start_x, destination.x, travel)
            position.x = clampf(x, left, right)
            offset_x = x - position.x
            if kind == "car":
                # Two low circles fit the axles. A single large circle clips jumps.
                for side in [-1.0, 1.0]:
                    danger.emit(center() + Vector2(side * 66, 13), 76.0, 1)
            elif move_id == "lance":
                for i in 3:
                    danger.emit(center() + Vector2(facing * (34 + 64 * i), 23), 42.0, 1)
            else:
                danger.emit(center() + Vector2(facing * hit_radius * 0.36, 0), hit_radius, 1)
        "pounce", "dive":
            position = origin.lerp(destination, t)
            if move_id == "pounce":
                position.y -= (89.0 if is_boss else 34.0) * sin(t * PI)
            else:
                position.y = lerpf(origin.y, ground, smoothstep(0, 0.7, t))
            danger.emit(center() + Vector2(14 * facing, 0), hit_radius, 1)
        "drop":
            position.x = lerpf(origin.x, destination.x, smoothstep(0, 0.77, t))
            position.y = lerpf(origin.y, ground, t) - (412.0 if is_boss else 282.0) * sin(PI * pow(t, 1.38))
            if t >= 0.88:
                danger.emit(center(), hit_radius, 1)
            if t >= 0.98:
                danger.emit(Vector2(destination.x, ground - 50), blast_radius(), 1)
        "ring":
            for side in [-1, 1]:
                danger.emit(Vector2(position.x + side * wave_radius(), ground - 52), 56.0, 1)
        "inflate":
            danger.emit(center(), inflation_radius(), 1)
        "gap":
            for i in lanes.size():
                if lane_age(i) >= 0 and lane_age(i) < 0.45:
                    for z in 3:
                        danger.emit(Vector2(lanes[i], ground - 51 - z * 94), 59.0, 1)
        "strafe":
            position.x = lerpf(origin.x, destination.x, t)
            position.y = ground - 380.0 * minf(1, minf(t, 1.0 - t) * 4)
            if _fired < 4 and t >= 0.23 + _fired * 0.18:
                shoot.emit(center() + Vector2(0, 80), Vector2(0, 492), Color("ff855d"))
                _fired += 1
        _:
            if _fired == 0:
                var at := muzzle()
                for angle in volley:
                    var velocity := shot_direction().rotated(angle) * (465.0 if is_boss else 366.0)
                    shoot.emit(at, velocity, Color("ff8762"))
                _fired = 1
    if t >= 1.0:
        if move_id in ["drop", "rush", "pounce", "dive", "crush", "return", "strafe", "surge"]:
            cue.emit("land")
            impact.emit(11.0 if is_boss else 4.0)
        _enter("rest", TIMES[move_id][2])

func blast_radius() -> float:
    return hit_radius + (62.0 if is_boss else 26.0)

func wave_radius() -> float:
    return 44.0 + 646.0 * ratio()

func inflation_radius() -> float:
    return 116.0 + 136.0 * sin(PI * ratio())

func lane_age(i: int) -> float:
    return elapsed - 0.96 * float(i) / maxi(1, lanes.size() - 1)

func muzzle() -> Vector2:
    return center() + Vector2(facing * hit_radius * 0.8, -8)

func shot_direction() -> Vector2:
    var direction := muzzle().direction_to(aim)
    return Vector2(facing, 0) if direction.is_zero_approx() else direction

func _draw() -> void:
    if max_hp:
        _art.paint(self)
