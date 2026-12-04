extends SceneTree
func _initialize() -> void:
	root.add_child.call_deferred(load("res://tests/punch_visual_suite.gd").new())
