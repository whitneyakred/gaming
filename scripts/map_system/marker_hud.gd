extends Control
## Screen-edge waypoints; local drawing only, no per-frame network traffic.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hint := Label.new()
	hint.text = "M = Open Map"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color("f5e4c5"))
	hint.add_theme_color_override("font_shadow_color", Color("142238"))
	hint.add_theme_constant_override("shadow_offset_x", 1)
	hint.add_theme_constant_override("shadow_offset_y", 1)
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -220
	hint.offset_top = -40
	hint.offset_right = -18
	hint.offset_bottom = -18
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
func _process(_delta: float) -> void:
	visible = MapState.has_player_position and not MapState.map_open
	if visible: queue_redraw()
func _draw() -> void:
	var bounds := get_viewport_rect().grow(-42.0)
	var origin := MapState.player_position
	var scene := get_tree().current_scene
	var ship := scene.get_node_or_null("Ship") if scene else null
	var player: Node2D = NetworkSession.players.get(NetworkSession.local_id) if NetworkSession.online else (ship.player if ship is Ship else null)
	if is_instance_valid(player): origin = player.global_position
	for id: int in MapState.crew_markers:
		var world: Vector2 = MapState.crew_markers[id]
		var at: Vector2 = get_viewport().get_canvas_transform() * world
		var point := at.clamp(bounds.position, bounds.end)
		var color := MapState.marker_color(id)
		draw_circle(point, 8, Color("172331"))
		draw_circle(point, 6, color, false, 2)
		draw_string(HarborTheme.UI_FONT, point + Vector2(-28, 25), "%d m" % roundi(origin.distance_to(world)/maxf(MapState.pixels_per_meter,0.001)), HORIZONTAL_ALIGNMENT_CENTER, 62, 15, color)
