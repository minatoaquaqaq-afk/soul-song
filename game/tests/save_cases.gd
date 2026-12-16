extends RefCounted

const Store := preload("res://core/save_store.gd")

var _errors: Array[String] = []


func run() -> Array[String]:
    _errors = []
    var root := "user://save_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
    if DirAccess.make_dir_absolute(root) != OK:
        _errors.append("Cannot create isolated test directory")
        return _errors
    _exercise(root)
    for file in DirAccess.get_files_at(root):
        _check(DirAccess.remove_absolute(root.path_join(file)) == OK, "Test file cleanup failed")
    _check(DirAccess.remove_absolute(root) == OK, "Test directory cleanup failed")
    return _errors


func _exercise(root: String) -> void:
    var store := Store.new(root)
    var first := {1: 9007199254740993, "1": [&"中文", 1.0, false, null, Vector2i(3, -4)]}
    var nested: Dictionary[int, PackedByteArray] = {42: PackedByteArray([1, 2, 3])}
    var second := {"n": 2, "nested": nested}
    var other := {"n": 8}
    for slot in [0, 4]:
        _check(store.write_slot(slot, other) != OK, "Invalid slot accepted")
        _check(store.read_slot(slot).is_empty(), "Invalid slot returned data")
    _check(store.read_slot(1).is_empty(), "Missing slot returned data")
    _check(store.write_slot(1, first) == OK, "First save failed")
    _check(store.write_slot(2, other) == OK, "Second slot failed")
    _check(store.write_slot(3, second) == OK, "Third slot failed")
    var draft := Store.new(root).read_slot(1)
    _check(var_to_bytes(draft) == var_to_bytes(first), "Keys, values or types changed on reload")
    if draft.has("1"):
        draft["1"].clear()  # Cancel without submitting the modified draft.
    _check(store.read_slot(1) == first, "Cancelled edit changed stored data")
    _check(store.write_slot(1, second) == OK, "Overwrite failed")
    _check(var_to_bytes(store.read_slot(1)) == var_to_bytes(second), "Typed dictionary changed")
    _check(store.read_slot(2) == other and store.read_slot(3) == second, "Slots interfered")

    var primary := root.path_join("slot_1.sav")
    var backup := primary + ".bak"
    var pending := primary + ".tmp"
    if not FileAccess.file_exists(primary) or not FileAccess.file_exists(backup):
        _errors.append("Missing primary or backup")
        return
    var intact := FileAccess.get_file_as_bytes(primary)
    var previous := FileAccess.get_file_as_bytes(backup)
    var cycle := {}
    cycle["self"] = cycle
    var invalid_inputs := [
        {}, {"object": [self]}, {self: "key"}, {"bad": NAN}, cycle,
        {"bad": Vector2(INF, 1)}, {"bad": PackedFloat32Array([NAN])},
        {"bad": Color(0, 0, 1, INF)}, {"bad": Callable(self, "run")},
    ]
    for invalid in invalid_inputs:
        _check(store.write_slot(1, invalid) != OK, "Invalid save accepted")
    cycle.clear()
    _check(FileAccess.get_file_as_bytes(primary) == intact, "Invalid save changed primary")
    _check(FileAccess.get_file_as_bytes(backup) == previous, "Invalid save changed backup")

    _check(DirAccess.make_dir_absolute(pending) == OK, "Cannot block temporary file")
    _check(store.write_slot(1, other) != OK, "Blocked write reported success")
    _check(DirAccess.remove_absolute(pending) == OK, "Cannot unblock temporary file")
    _replace(pending, previous)
    _check(store.read_slot(1) == second, "Uncommitted temporary file took precedence")
    var damaged := intact.duplicate()
    damaged[-1] ^= 1
    _replace(primary, damaged)
    _check(Store.new(root).read_slot(1) == first, "Checksum failure did not recover backup")
    _check(store.write_slot(1, other) == OK, "Could not save after recovery")
    _check(store.read_slot(1) == other, "Recovered slot did not commit new data")
    _check(FileAccess.get_file_as_bytes(backup) == previous, "Corrupt primary replaced backup")
    _check(store.write_slot(1, second) == OK, "Backup rotation failed")
    _check(DirAccess.remove_absolute(primary) == OK, "Cannot simulate interrupted replacement")
    _replace(pending, intact)
    _check(Store.new(root).read_slot(1) == other, "Interrupted replacement lost last commit")
    _replace(primary, PackedByteArray([1, 2, 3]))
    _replace(backup, FileAccess.get_file_as_bytes(root.path_join("slot_2.sav")))
    _check(store.read_slot(1).is_empty(), "Truncated or foreign slot accepted")
    _check(store.read_slot(2) == other and store.read_slot(3) == second, "Recovery crossed slots")
    var blocked := root.path_join("slot_2.sav.bak")
    _check(DirAccess.make_dir_absolute(blocked) == OK, "Cannot block backup")
    _check(store.write_slot(2, first) != OK, "Blocked rotation reported success")
    _check(store.read_slot(2) == other, "Blocked rotation lost primary")
    _check(DirAccess.remove_absolute(blocked) == OK, "Cannot unblock backup")


func _replace(path: String, bytes: PackedByteArray) -> void:
    var file := FileAccess.open(path, FileAccess.WRITE)
    _check(file != null and file.store_buffer(bytes), "Failed to stage simulated interruption")


func _check(condition: bool, message: String) -> void:
    if not condition:
        _errors.append(message)
