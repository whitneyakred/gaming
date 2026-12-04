extends CanvasLayer
var marker_layer: CanvasLayer
var close_hint: Label


func _ready() -> void:
	_create_close_hint()
	GameWindow.preferences_changed.connect(_sync_close_hint)
	close_map()
	marker_layer = CanvasLayer.new()
	marker_layer.layer = 19
	marker_layer.add_child(load("res://scripts/map_system/marker_hud.gd").new())
	get_parent().add_child.call_deferred(marker_layer)

func _input(event: InputEvent) -> void:
	if IslandChallenges.local_active(): return
	if event is InputEventKey and event.echo:
		return

	if event.is_action_pressed("toggle_map") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_TAB):
		if MapState.map_open:
			close_map()
		else:
			open_map()

		get_viewport().set_input_as_handled()
		return

	if not MapState.map_open:
		return

	if event.is_action_pressed("ui_cancel"):
		close_map()
		get_viewport().set_input_as_handled()


func open_map() -> void:
	MapState.map_open = true
	show()
	_sync_close_hint()

func close_map() -> void:
	MapState.map_open = false
	if close_hint != null: close_hint.hide()
	hide()

func _sync_close_hint() -> void:
	if close_hint != null:
		close_hint.visible = MapState.map_open and GameWindow.preferences.get("show_prompts", true)

func _create_close_hint() -> void:
	close_hint = Label.new()
	close_hint.name = "CloseMapHint"
	close_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	close_hint.offset_left = -300
	close_hint.offset_top = -70
	close_hint.offset_right = -24
	close_hint.offset_bottom = -36
	close_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	close_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	close_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_hint.add_theme_color_override("font_color", Color(0.92, 0.84, 0.62, 1))
	close_hint.add_theme_color_override("font_outline_color", Color(0.09, 0.09, 0.11, 1))
	close_hint.add_theme_constant_override("outline_size", 4)
	close_hint.add_theme_font_size_override("font_size", 15)
	var keys: Array[String] = []
	for event in InputMap.action_get_events(&"toggle_map"):
		var key := ""
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			key = OS.get_keycode_string(code)
		else:
			key = event.as_text()
		if not key.is_empty() and not keys.has(key): keys.append(key)
	close_hint.text = "Press %s to close map" % " / ".join(keys) if not keys.is_empty() else "Close map"
	add_child(close_hint)

func _exit_tree() -> void:
	MapState.map_open = false
	if is_instance_valid(marker_layer): marker_layer.queue_free()
