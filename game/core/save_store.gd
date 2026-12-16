class_name SaveStore
extends RefCounted

## Single writer. Only call write_slot after the player confirms an overwrite.
const FORMAT := "SoulSong/1/%d\n"
const DIGEST_BYTES := 32
const MAX_FILE_BYTES := 16 * 1024 * 1024
const MAX_DEPTH := 64

var _root: String


func _init(root: String = "user://profiles") -> void:
    _root = root


func read_slot(slot: int) -> Dictionary:
    if not _valid_slot(slot):
        return {}
    var path := _path(slot)
    var current := _read_verified(path, slot)
    # A pending file is never committed, even when it has a valid checksum.
    return _read_verified(path + ".bak", slot) if current.is_empty() else current


func write_slot(slot: int, data: Dictionary) -> Error:
    if not _valid_slot(slot) or data.is_empty() or not _valid_value(data):
        return ERR_INVALID_PARAMETER
    var payload := var_to_bytes(data)
    var record := (FORMAT % slot).to_utf8_buffer()
    if payload.is_empty() or record.size() + payload.size() + DIGEST_BYTES > MAX_FILE_BYTES:
        return ERR_INVALID_DATA
    record.append_array(payload)
    record.append_array(_digest(record))

    var error := DirAccess.make_dir_recursive_absolute(_root)
    if error != OK:
        return error
    var path := _path(slot)
    var pending := path + ".tmp"
    var file := FileAccess.open(pending, FileAccess.WRITE)
    if file == null:
        return FileAccess.get_open_error()
    var written := file.store_buffer(record)
    file.close()
    if not written or var_to_bytes(_read_verified(pending, slot)) != payload:
        DirAccess.remove_absolute(pending)
        return ERR_FILE_CANT_WRITE

    # Never rotate a damaged primary over the last good backup. If interrupted
    # between the renames, read_slot will find the previous commit in .bak.
    if not _read_verified(path, slot).is_empty():
        error = DirAccess.rename_absolute(path, path + ".bak")
    if error == OK:
        error = DirAccess.rename_absolute(pending, path)
    if error != OK:
        DirAccess.remove_absolute(pending)
    return error


func _valid_slot(slot: int) -> bool:
    return slot >= 1 and slot <= 3 and not _root.is_empty()


func _path(slot: int) -> String:
    return _root.path_join("slot_%d.sav" % slot)


func _read_verified(path: String, slot: int) -> Dictionary:
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {}
    var header := (FORMAT % slot).to_utf8_buffer()
    var length := file.get_length()
    if length <= header.size() + DIGEST_BYTES or length > MAX_FILE_BYTES:
        return {}
    var record := file.get_buffer(length - DIGEST_BYTES)
    var digest := file.get_buffer(DIGEST_BYTES)
    if record.slice(0, header.size()) != header or digest != _digest(record):
        return {}
    # bytes_to_var deliberately disallows deserializing objects.
    var value: Variant = bytes_to_var(record.slice(header.size()))
    if value is Dictionary and _valid_value(value):
        return value
    return {}


func _digest(bytes: PackedByteArray) -> PackedByteArray:
    var context := HashingContext.new()
    context.start(HashingContext.HASH_SHA256)
    context.update(bytes)
    return context.finish()


func _valid_value(value: Variant, depth: int = 0) -> bool:
    if depth > MAX_DEPTH:
        return false
    match typeof(value):
        TYPE_OBJECT, TYPE_RID, TYPE_SIGNAL, TYPE_CALLABLE:
            return false
        TYPE_FLOAT:
            return is_finite(value)
        TYPE_VECTOR2, TYPE_VECTOR3, TYPE_VECTOR4, TYPE_RECT2, TYPE_TRANSFORM2D, \
                TYPE_TRANSFORM3D, TYPE_PLANE, TYPE_QUATERNION, TYPE_AABB, TYPE_BASIS:
            return value.is_finite()
        TYPE_COLOR:
            return (is_finite(value.r) and is_finite(value.g)
                    and is_finite(value.b) and is_finite(value.a))
        TYPE_PROJECTION:
            return (value.x.is_finite() and value.y.is_finite()
                    and value.z.is_finite() and value.w.is_finite())
        TYPE_DICTIONARY:
            if value.get_typed_key_builtin() == TYPE_OBJECT or value.get_typed_value_builtin() == TYPE_OBJECT:
                return false
            for key in value:
                if not _valid_value(key, depth + 1) or not _valid_value(value[key], depth + 1):
                    return false
        TYPE_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, \
                TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, \
                TYPE_PACKED_VECTOR4_ARRAY, TYPE_PACKED_COLOR_ARRAY:
            if value is Array and value.get_typed_builtin() == TYPE_OBJECT:
                return false
            for item in value:
                if not _valid_value(item, depth + 1):
                    return false
    return true
