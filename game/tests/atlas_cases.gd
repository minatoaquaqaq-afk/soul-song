extends RefCounted

# Exercise only the atlas and the documented story flags. No scene or player state is mutated.
const BACK := {"left":"right", "right":"left", "up":"down", "down":"up"}
const ABILITIES := {
    "blade":"1-1", "soul":"1-7", "fire":"1-21", "light":"2-13", "shadow":"2-13",
    "dash":"3-3", "song":"3-17", "wall":"4-9", "moonstep":"4-34", "chain":"4-34b",
    "cat":"5-22", "ice":"5-25", "dive":"6-3", "slam":"6-11", "arc":"6-13",
    "swim":"6-31", "dream":"7-2", "double":"ship",
}
const BOSS := {
    "moto":"1-17", "car":"1-21", "knight":"3-28", "bird":"4-37",
    "whale":"5-24", "fish":"6-30", "beast":"7-24", "evil":"final",
}
const MEMORY := ["7-5", "7-7", "7-15", "7-12"]
const RESCUES := ["knight", "bird", "whale", "fish"]
const REGIONS := {"knight":[2,3], "bird":[4], "whale":[5], "fish":[6]}
const SKIP := ["double", "fire", "shadow", "chain", "ice", "arc"]

var rooms: Dictionary = {}
var errors: Array[String] = []

func run() -> Array[String]:
    errors.clear()
    if not ResourceLoader.exists("res://world/atlas.gd"):
        errors.append("Missing world/atlas.gd")
        return errors
    rooms = load("res://world/atlas.gd").new().rooms
    _check_rooms()
    if not errors.is_empty():
        return errors
    _check_opening()
    _check_ability_gates()
    _check_rescue_orders()
    _check_full_map()
    return errors

func _check_rooms() -> void:
    var positions := {}
    var names := {}
    var totals := {}
    var bosses := {}
    var edges := {}
    var starts := {}
    var counts := {}
    var safe := {}
    for id in rooms:
        var r: Dictionary = rooms[id]
        if r.id != id or r.name.is_empty() or names.has(r.name) or positions.has(r.pos):
            errors.append("Duplicate or invalid room %s / %s / %s" % [id, r.name, r.pos])
        positions[r.pos] = id
        names[r.name] = id
        if not r.pos is Vector2i or r.region not in range(1,10) or r.layout not in range(10) or r.danger not in range(5):
            errors.append("Invalid coordinates, region, terrain or danger: " + id)
        if r.exits.is_empty() or r.bg not in ["shelter","city","chapel","forest","castle","moon","snow","ocean","spring","dawn","ship"]:
            errors.append("Missing exit or invalid background: " + id)
        if (r.rest or r.npc != "" or r.boss != "") and r.danger > 0:
            errors.append("Ambient enemies at a rest, story or boss point: " + id)
        counts[r.region] = counts.get(r.region, 0) + 1
        starts[r.region] = id
        if r.rest:
            safe[r.region] = true
        if r.boss != "":
            if bosses.has(r.boss):
                errors.append("Duplicate boss: " + r.boss)
            bosses[r.boss] = id
        for reward in r.rewards:
            totals[reward] = totals.get(reward, 0) + 1
        for side in r.needs:
            if not r.exits.has(side) or r.needs[side] == "":
                errors.append("Gate without destination or requirement: %s %s" % [id, side])
        var adjacent := {}
        for side in r.exits:
            var to: String = r.exits[side]
            if side not in BACK or to not in rooms or to == id or adjacent.has(to):
                errors.append("Missing, duplicate or invalid exit: %s %s -> %s" % [id, side, to])
                continue
            adjacent[to] = true
            var dest: Dictionary = rooms[to]
            if dest.exits.get(BACK[side]) != id:
                errors.append("Non-reciprocal exit: %s %s -> %s" % [id, side, to])
            if dest.region == r.region:
                edges[r.region] = edges.get(r.region, 0) + 1
            var back: String = dest.needs.get(BACK[side], "")
            if id == "1-5" and to == "1-7":
                if side in r.needs or back != "short":
                    errors.append("The sanctuary must close behind the player until chapel entry")
            elif back != r.needs.get(side, "") and not (id == "1-7" and to == "1-5"):
                errors.append("Potentially locked return from %s to %s" % [to, id])
    for region in range(1,8):
        if region not in safe or edges.get(region,0) < 2 * counts.get(region,0):
            errors.append("Missing rest point or loop in region %d" % region)
    if bosses != BOSS:
        errors.append("Unexpected boss locations: %s" % str(bosses))
    for ability in ABILITIES:
        if totals.get(ability,0) != 1 or not _has(ABILITIES[ability], ability):
            errors.append("Missing or displaced ability: " + ability)
    for i in range(4):
        var key := "memory%d" % (i+1)
        if totals.get(key,0) != 1 or not _has(MEMORY[i], key):
            errors.append("Missing or displaced " + key)
    for i in range(1,31):
        if totals.get("c%d" % i,0) != 1:
            errors.append("Charm c%d must occur exactly once" % i)
    if not _has("1-4","c1") or not _has("1-6","blue"):
        errors.append("Misplaced first charm or optional blue slot")
    var expected := {"blue":5, "blue_plus":11, "purple":2, "hp":16, "mp":10, "lore":22}
    for key in expected:
        if totals.get(key,0) != expected[key]:
            errors.append("Map total for %s: %d instead of %d" % [key, totals.get(key,0), expected[key]])
    if errors.is_empty():
        for region in range(1,8):
            if _reachable(_full_flags(), starts[region], [region]).size() != counts[region]:
                errors.append("Disconnected internal route in region %d" % region)

func _has(id: String, reward: String) -> bool:
    return id in rooms and reward in rooms[id].rewards

func _reachable(flags: Dictionary, start := "1-1", regions: Array = []) -> Dictionary:
    var seen := {start:true}
    var pending := [start]
    while not pending.is_empty():
        var id: String = pending.pop_back()
        var r: Dictionary = rooms[id]
        for side in r.exits:
            var to: String = r.exits[side]
            if to in seen or (not regions.is_empty() and rooms[to].region not in regions):
                continue
            if side in r.needs and r.needs[side] not in flags:
                continue
            seen[to] = true
            pending.append(to)
    return seen

func _check_opening() -> void:
    if _reachable({}).size() != 1:
        errors.append("Can leave the shelter unarmed")
    var f := {"blade":true}
    var initial := _reachable(f)
    if initial.size() != 6 or not initial.has_all(["1-1","1-2","1-3","1-5","1-6","1-7"]):
        errors.append("Unexpected opening before soul: %s" % str(initial.keys()))
    if rooms["1-2"].needs.get("right") != "short" or rooms["1-7"].needs.get("left") != "short":
        errors.append("Church shortcut must open from inside")
    if rooms["1-3"].needs.get("left") != "soul" or rooms["1-3"].needs.get("up") != "soul":
        errors.append("First crossroads must require soul on left and up")
    f.soul = true
    if _reachable(f, "1-7").size() != 2 or not _reachable(f, "1-7").has("1-8"):
        errors.append("Returning before entering the chapel is possible")
    f.short = true
    var back := _reachable(f, "1-8")
    if not back.has_all(["1-2","1-3","1-4","1-9","1-17"]) or "1-21" in back:
        errors.append("Can skip the elite, or opening detour blocked")
    f.leaving = true
    if "1-21" in _reachable(f):
        errors.append("Can skip the elite after leaving")
    f.moto = true
    if "1-21" not in _reachable(f):
        errors.append("Cannot reach car without optional items")
    f.car = true
    var after := _reachable(f, "1-21")
    if "1-8" not in after or "2-1" in after or "4-1" in after:
        errors.append("Incorrect return path before lighting the chapel")
    f.lit = true
    var lit := _reachable(f, "1-8")
    if not lit.has_all(["2-1","4-1"]) or "ship" in lit or "5-8" in lit or "6-1" in lit or "7-1" in lit:
        errors.append("Incorrect options immediately after lighting the chapel")

# Collect only mandatory abilities, repeatedly walking from the city. No warping, purchases,
# optional charms, cross-route skills or assumed rewards behind a locked door.
func _discover(flags: Dictionary, regions: Array, omit := "") -> Dictionary:
    while true:
        var seen := _reachable(flags, "1-1", regions)
        var before := flags.size()
        for id in seen:
            for reward in rooms[id].rewards:
                if reward in ABILITIES and reward not in SKIP and reward != omit:
                    flags[reward] = true
        if flags.size() == before:
            return seen
    return {}

func _check_ability_gates() -> void:
    # A new ability must be available on its own route and make a difference afterwards.
    var targets := {
        "light":"knight", "dash":"knight", "song":"knight",
        "wall":"bird", "moonstep":"bird", "cat":"whale",
        "dive":"fish", "slam":"fish", "swim":"fish",
    }
    for key in targets:
        var f := {"blade":true,"soul":true,"short":true,"leaving":true,"moto":true,
                  "car":true,"lit":true,"ship_open":true,"sky":true}
        var boss: String = targets[key]
        var regions := [1,8]
        regions.append_array(REGIONS[boss])
        var before := _discover(f, regions, key)
        if ABILITIES[key] not in before:
            errors.append("Ability locked behind itself: " + key)
        if BOSS[boss] in before:
            errors.append("Can bypass required ability: " + key)
        f[key] = true
        if BOSS[boss] not in _discover(f, regions):
            errors.append("Route still blocked after collecting " + key)

func _check_rescue_orders() -> void:
    var count := 0
    for first in ["knight","bird"]:
        for second in RESCUES:
            if second == first:
                continue
            for third in RESCUES:
                if third in [first,second]:
                    continue
                for last in RESCUES:
                    if last not in [first,second,third]:
                        _check_order([first,second,third,last])
                        count += 1
    if count != 12:
        errors.append("Expected 12 rescue orders")

func _check_order(order: Array) -> void:
    var f := {"blade":true,"soul":true,"short":true,"leaving":true,"moto":true,"car":true,"lit":true}
    var regions := [1]
    for boss in order:
        regions.append_array(REGIONS[boss])
        var seen := _discover(f, regions)
        if BOSS[boss] not in seen:
            errors.append("Cannot reach %s on route %s" % [boss, order])
            return
        f[boss] = true
        if boss == order[0]:
            f.ship_open = true
            regions.append(8)
            var dock := _reachable(f)
            if "ship" not in dock or "5-8" in dock or "6-1" in dock:
                errors.append("Incorrect opening of airship from %s" % boss)
            f.sky = true
            if not _reachable(f).has_all(["5-8","6-1"]):
                errors.append("Cannot choose snow or sea before double jump")
        if "7-1" in _reachable(f):
            errors.append("Season forest accessible before four")
    f.four = true
    if "7-2" not in _reachable(f):
        errors.append("Cannot reach dream without dream")
    for id in MEMORY:
        if id in _reachable(f):
            errors.append("Memory accessible without dream: " + id)
    f.dream = true
    var dream := _reachable(f)
    if not dream.has_all(MEMORY) or BOSS.beast in dream:
        errors.append("Memory locations or their final gate are incorrect")
    f.memories = true
    if BOSS.beast not in _reachable(f):
        errors.append("Cannot reach beast after all memories")
    f.beast = true
    if "final" in _reachable(f):
        errors.append("Cannot enter final before evacuation")
    f.ready = true
    if "final" not in _reachable(f):
        errors.append("Cannot enter final on route %s" % str(order))

func _full_flags() -> Dictionary:
    var f := {"short":true,"leaving":true,"lit":true,"ship_open":true,"sky":true,
              "four":true,"memories":true,"ready":true}
    for boss in BOSS:
        f[boss] = true
    for ability in ABILITIES:
        f[ability] = true
    return f

func _check_full_map() -> void:
    var seen := _reachable(_full_flags())
    for id in rooms:
        if id not in seen:
            errors.append("Unreachable room even with all abilities: " + id)
