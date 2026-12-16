extends SceneTree

var driver = preload("res://core/walkthrough.gd").new()
func _initialize()->void:call_deferred("play")
func play()->void:
    var app = load("res://main.tscn").instantiate()
    root.add_child(app)
    driver.run(app)
