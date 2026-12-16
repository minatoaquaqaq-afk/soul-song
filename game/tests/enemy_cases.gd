extends RefCounted

const Enemy := preload("res://combat/enemy.gd")
const FOES := ["rat", "fly", "mage", "boar", "crusher", "moto", "car", "knight",
        "bird", "whale", "fish", "beast", "evil"]
const GROUND := 850.0
const STEP := 1.0 / 60.0

func run() -> Array[String]:
    var errors: Array[String] = []
    for kind in FOES:
        _exercise(kind, errors)
    _check_approach(errors)
    _check_car(errors)
    return errors

func _exercise(kind: String, errors: Array[String]) -> void:
    var foe := Enemy.new()
    foe.setup(kind, Vector2(1170, GROUND), 110, 1810)
    if foe.kind != kind or foe.title().is_empty() or foe.hp != foe.max_hp or foe.dead:
        errors.append(kind + " setup failed")
    if foe.is_boss != (FOES.find(kind) >= 6) or foe.phase_index() != 1:
        errors.append(kind + " wrong encounter type")
    var record := {"hits":0, "shots":0, "fell":0, "bad":false}
    var player := Vector2(790, GROUND)
    var torso := player - Vector2(0, 58)
    foe.danger.connect(func(at: Vector2, radius: float, amount: int):
        if not at.is_finite() or radius <= 0.0 or amount != 1:
            record.bad = true
        if at.distance_to(torso) <= radius + 32.0:
            record.hits += 1)
    foe.shoot.connect(func(at: Vector2, v: Vector2, _c: Color):
        if v.length() < 150 or not at.is_finite() or not v.is_finite():
            record.bad = true
        record.shots += 1
        if Geometry2D.get_closest_point_to_segment(torso, at, at + v * 5).distance_to(torso) < 44:
            record.hits += 1)
    foe.fell.connect(func(): record.fell += 1)
    for phase in range(1, 3 if foe.is_boss else 2):
        if phase == 2:
            if not foe.hurt(ceili(foe.max_hp * 0.5), -1) or foe.phase_index() != 2:
                errors.append(kind + " did not switch at half health")
        record.hits = 0
        for frame in 1200:
            foe.tick(STEP, player)
            if not foe.center().is_finite() or foe.position.y > GROUND + 0.1 or foe.position.x < 110 or foe.position.x > 1810:
                errors.append(kind + " left the arena")
                break
            if frame < 30 and (record.hits or record.shots):
                errors.append(kind + " attacked on entry")
                break
        if record.hits == 0 or record.bad:
            errors.append("%s phase %d could not hit a stationary player" % [kind, phase])
        if kind == "car" and phase == 1 and record.shots:
            errors.append("car fired before second phase")
        record.shots = 0
    if foe.hurt(0, 1) or not foe.hurt(100, -1) or not foe.dead or foe.hp != 0:
        errors.append(kind + " hurt contract failed")
    var hits: int = record.hits
    foe.tick(STEP, player)
    if foe.hurt(1, 1) or record.fell != 1 or record.hits != hits:
        errors.append(kind + " post-mortem effect")
    foe.free()

func _check_approach(errors: Array[String]) -> void:
    var foe := Enemy.new()
    var spawn := Vector2(1450, GROUND)
    foe.setup("rat", spawn, 1000, 1680)
    for frame in 180:
        foe.tick(STEP, Vector2(150, GROUND))
    if foe.position.distance_to(spawn) > 80.0:
        errors.append("rat tracked the player from across the room")
    foe.hurt(1, 1)
    if foe.hp != foe.max_hp - 1 or foe.phase_index() != 1:
        errors.append("ordinary damage changed phase")
    foe.free()

func _check_car(errors: Array[String]) -> void:
    var car := Enemy.new()
    car.setup("car", Vector2(1460, GROUND), 110, 1810)
    var player := Vector2(830, GROUND)
    var counts := {"direct":0, "jump":0, "return":false, "drop":false, "gap":false, "strafe":false}
    car.danger.connect(func(at: Vector2, radius: float, _amount: int):
        if car.phase_index() == 1:
            if at.distance_to(player - Vector2(0, 58)) <= radius + 32:
                counts.direct += 1
            if at.distance_to(player - Vector2(0, 308)) <= radius + 32:
                counts.jump += 1)
    for frame in 1080:
        car.tick(STEP, player)
        if car.move_id == "return" and car.state == "windup":
            counts["return"] = true
    car.hurt(13, 1)
    for frame in 1080:
        car.tick(STEP, player)
        if car.state == "windup" and car.move_id in ["drop", "gap", "strafe"]:
            counts[car.move_id] = true
    if counts.direct == 0 or counts.jump != 0 or not counts["return"] or not counts.drop or not counts.gap or not counts.strafe:
        errors.append("car telegraphs or jump clearance missing " + str(counts))
    car.free()
