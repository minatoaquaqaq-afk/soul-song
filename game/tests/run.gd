extends SceneTree

const TEST_FILES := [
    "res://tests/boot_cases.gd",
    "res://tests/save_cases.gd",
    "res://tests/enemy_cases.gd",
    "res://tests/atlas_cases.gd",
    "res://tests/journey_cases.gd",
    "res://tests/fight_cases.gd",
    "res://tests/soul_cases.gd",
    "res://tests/traversal_cases.gd",
]

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var failures: Array[String] = []
    for path in TEST_FILES:
        if not ResourceLoader.exists(path):
            failures.append("Missing test suite " + path)
            continue
        var script: Script = load(path)
        if not script or not script.can_instantiate():
            failures.append("Unavailable test suite " + path)
            continue
        var suite: RefCounted = script.new()
        var issues: Variant = await suite.run()
        if not issues is Array:
            failures.append("Aborted suite " + path)
        elif issues.is_empty():
            print("PASS ", path)
        else:
            for message in issues:
                failures.append(path + " -> " + str(message))
    for issue in failures:
        printerr("FAIL ", issue)
    print("Tests completed. Failures: ", failures.size())
    quit(0 if failures.is_empty() else 1)
