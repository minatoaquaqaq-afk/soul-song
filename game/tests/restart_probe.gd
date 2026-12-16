extends SceneTree

const Store := preload("res://core/save_store.gd")

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() == 2 and args[0] == "verify" and args[1].is_valid_int():
        var other := Store.new("user://restart_test_" + args[1])
        var observed := other.read_slot(3)
        var ok: bool = observed.get("owner") == args[1] and observed.get("text") == "跨进程" and other.read_slot(2).is_empty()
        print("reader PID ",OS.get_process_id(), " verified: ",ok)
        if ok:
            var path := "user://restart_test_" + args[1]
            if DirAccess.remove_absolute(path.path_join("slot_3.sav")) != OK or DirAccess.remove_absolute(path) != OK:
                quit(2)
                return
        quit(0 if ok else 1)
        return
    if args.size() != 2 or args[0] != "write" or not args[1].is_valid_int():
        quit(2)
        return
    var folder := "user://restart_test_" + args[1]
    if DirAccess.dir_exists_absolute(folder):
        quit(2)
        return
    var save := Store.new(folder)
    var result := save.write_slot(3, {"owner": args[1], "text": "跨进程"})
    print("writer PID ", OS.get_process_id(), " result: ", result)
    quit(0 if result == OK else 1)
