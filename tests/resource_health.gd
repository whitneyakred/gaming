extends SceneTree
func _initialize() -> void:
 root.add_child.call_deferred(load("res://tests/resource_health_suite.gd").new())
