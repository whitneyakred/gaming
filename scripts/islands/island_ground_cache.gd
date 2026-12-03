class_name IslandGroundCache
extends Node2D
## Cache only the visible static ground, never the moving foliage or game state.
## Two 2048-square RGBA targets at most (~32 MiB); offscreen targets are released.
const MAX_SIDE := 2048
const MAX_ACTIVE := 2
const MARGIN := 192.0
static var active: Array[IslandGroundCache] = []
static var last_bake_frame := -1
var sources: Array[Node2D] = []
var source_indices: Array[int] = []
var ground_bounds := Rect2()
var buffer: SubViewport
var picture: Sprite2D
var cached_bounds := Rect2()
var sampling_pixel := 1.25
var pending := false
var last_visible := 0
var bakes := 0
var enabled := true

func configure(nodes: Array[Node2D], bounds: Rect2) -> void:
	sources = nodes
	for source in sources: source_indices.append(source.get_index())
	ground_bounds = bounds
	if DisplayServer.get_name() == "headless": set_process(false)

func _process(_delta: float) -> void:
	if not enabled:
		_release()
		return
	var camera := get_viewport().get_camera_2d()
	if camera == null: return
	var half := get_viewport_rect().size / camera.zoom * 0.5
	var view := Rect2(to_local(camera.get_screen_center_position()) - half, half * 2.0)
	if not view.intersects(ground_bounds):
		if Time.get_ticks_msec() - last_visible > 2000: _release()
		return
	last_visible = Time.get_ticks_msec()
	if pending: return
	# Recover fine detail after zooming in, without reallocating on every step
	# of an animated zoom. Movement alone keeps the target allocation stable.
	if is_instance_valid(buffer) and sampling_pixel > _preferred_pixel(view.size): _release()
	var needed := view.intersection(ground_bounds)
	if is_instance_valid(buffer) and cached_bounds.encloses(needed): return
	if not is_instance_valid(buffer) and active.size() >= MAX_ACTIVE: return
	# One cache refresh per rendered frame across all islands.
	if last_bake_frame == Engine.get_process_frames(): return
	last_bake_frame = Engine.get_process_frames()
	_bake(needed.grow(MARGIN).intersection(ground_bounds))

func _preferred_pixel(view_size: Vector2) -> float:
	var wanted := view_size + Vector2.ONE * (MARGIN * 2.0 + 2.5)
	return 1.25 * maxf(1.0, ceil(maxf(wanted.x, wanted.y) / (MAX_SIDE * 1.25)))

func _bake(area: Rect2) -> void:
	if not is_instance_valid(buffer):
		active.append(self)
		buffer = SubViewport.new()
		# Keep the target allocation stable while moving, including coastal views
		# where the visible land rectangle changes size every frame.
		var wanted := get_viewport_rect().size / get_viewport().get_camera_2d().zoom + Vector2.ONE * (MARGIN * 2.0 + 2.5)
		var resolution := 1.25 * maxf(1.0, ceil(maxf(wanted.x, wanted.y) / (MAX_SIDE * 1.25)))
		buffer.size = Vector2i((wanted / resolution).ceil())
		buffer.disable_3d = true
		buffer.transparent_bg = true
		buffer.world_2d = World2D.new()
		buffer.gui_disable_input = true
		buffer.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(buffer)
		for source in sources:
			# Keep the original geometry buffers alive across cache lifetimes.
			# Only the drawing destination changes; local vertices stay identical.
			source.reparent(buffer, false)
		picture = Sprite2D.new()
		picture.centered = false
		picture.region_enabled = true
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.texture = buffer.get_texture()
		add_child(picture)
	# Align samples with the authored 1.25-world-pixel paint grid. Zoomed-out
	# views use a whole multiple of that grid to stay inside the memory budget.
	var pixel := 1.25 * maxf(1.0, ceil(maxf((area.size.x + 2.5) / buffer.size.x, (area.size.y + 2.5) / buffer.size.y) / 1.25))
	sampling_pixel = pixel
	var origin := (area.position / pixel).floor() * pixel
	var dimensions := Vector2i(((area.end - origin) / pixel).ceil())
	picture.region_rect = Rect2(Vector2.ZERO, Vector2(dimensions))
	buffer.canvas_transform = Transform2D(0.0, Vector2.ONE / pixel, 0.0, -origin / pixel)
	cached_bounds = Rect2(origin, Vector2(dimensions) * pixel)
	picture.position = origin
	picture.scale = Vector2.ONE * pixel
	# The viewport texture dependency renders the buffer before the picture.
	# Geometry stays in the buffer's world during refreshes.
	picture.show()
	pending = true
	bakes += 1
	buffer.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_instance_valid(buffer): return
	buffer.render_target_update_mode = SubViewport.UPDATE_DISABLED
	pending = false

func _release() -> void:
	if not is_instance_valid(buffer): return
	active.erase(self)
	for i in sources.size():
		if is_instance_valid(sources[i]):
			sources[i].reparent(get_parent(), false)
			get_parent().move_child(sources[i], source_indices[i])
	if is_instance_valid(picture): picture.queue_free()
	if is_instance_valid(buffer): buffer.queue_free()
	picture = null
	buffer = null
	pending = false
	cached_bounds = Rect2()

func _exit_tree() -> void:
	active.erase(self)
