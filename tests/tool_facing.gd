extends SceneTree
func _initialize() -> void:
	root.add_child.call_deferred(load("res://tests/tool_facing_suite.gd").new())
