class_name CrewSprite
extends Sprite2D
## Animation is presentation-only: local deck motion avoids walking while sailing.
var facing: int = 0

func facing_direction(input_direction: Vector2 = Vector2.ZERO) -> Vector2:
	# Capture a turn immediately on button-down, before the next animation tick.
	var index := facing
	if input_direction.length_squared() > 0.01:
		var horizontal := absf(input_direction.x) > absf(input_direction.y) * (0.8 if facing in [1, 2] else 1.25)
		index = (2 if input_direction.x > 0 else 1) if horizontal else (0 if input_direction.y > 0 else 3)
	return [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP][index]

var clock: float = 0.0
var swimming: bool = false
var moving: bool = false
var last_position: Vector2
var last_outside: bool = false
var last_respawn: int = 0
var last_hurt := -1
var hurt_flash := 0.0
@onready var crew: CharacterBody2D = get_parent()

func _ready() -> void:
	# Sample after movement, once per physics tick. Render-only frames must not
	# reset the walk cycle when no new physics displacement has occurred.
	process_physics_priority = 100
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	last_position = crew.position
	refresh(0)

func _physics_process(delta: float) -> void:
	refresh(delta)

func refresh(delta: float) -> void:
	var appearance: CharacterAppearance = crew.character_appearance
	if appearance == null: return
	var presented: Vector2 = crew.position + (crew.presentation_offset if crew.is_overboard else crew.get_parent().global_transform.basis_xform_inv(crew.presentation_offset))
	var displacement := presented - last_position
	if not crew.is_overboard and crew.get_parent() is Node2D:
		displacement = crew.get_parent().global_transform.basis_xform(displacement)
	var transition: bool = last_outside != crew.is_overboard or last_respawn != crew.respawn_serial
	last_position = presented
	last_outside = crew.is_overboard
	last_respawn = crew.respawn_serial
	if last_hurt >= 0 and crew.hurt_serial != last_hurt: hurt_flash = 0.35
	last_hurt = crew.hurt_serial
	hurt_flash = maxf(0.0, hurt_flash - delta)
	self_modulate = Color(1.0, 0.3, 0.25) if hurt_flash > 0.0 else Color.WHITE
	# Only rotate the climbing art: name labels, wake and walking stay upright.
	rotation = crew.get_parent().global_rotation if crew.access_motion == &"climb" else 0.0
	if _punch_parts:
		_punch_parts=false
		queue_redraw()
	if _show_action(appearance):
		return
	if _show_punch(appearance):
		return
	var traversing: bool = crew.access_motion != &""
	var next_swimming: bool = crew.is_overboard and not crew.on_land and (not traversing or crew.access_motion in [&"surface", &"align"])
	if swimming != next_swimming or transition: clock = 0
	swimming = next_swimming
	moving = not transition and delta > 0 and displacement.length() > 0.03 and displacement.length() < 150 and not crew.using_station and not crew.inventory_open and not crew.island_challenge
	if moving:
		# Keep the chosen axis near diagonals and ignore tiny reconciliation nudges.
		if displacement.length() > 0.4:
			var horizontal := absf(displacement.x) > absf(displacement.y) * (0.8 if facing in [1, 2] else 1.25)
			if horizontal: facing = 2 if displacement.x > 0 else 1
			else: facing = 0 if displacement.y > 0 else 3
	if traversing:
		moving = true
		if crew.access_motion in [&"jump", &"dunk", &"surface"]: facing = 1
		elif crew.access_motion == &"climb": facing = 3
		elif crew.access_motion == &"step_on":
			var direction: Vector2 = crew.get_parent().global_transform.basis_xform(Vector2.RIGHT)
			facing = (2 if direction.x > 0 else 1) if absf(direction.x) > absf(direction.y) else (0 if direction.y > 0 else 3)
	if crew.using_station and crew.active_station is HelmStation:
		var toward_wheel: Vector2 = crew.active_station.global_position - crew.global_position
		if absf(toward_wheel.x) > absf(toward_wheel.y): facing = 2 if toward_wheel.x > 0 else 1
		else: facing = 0 if toward_wheel.y > 0 else 3
		moving = false
	var atlas := appearance.swim_atlas if swimming else appearance.walk_atlas
	if atlas == null: return
	texture = atlas
	region_enabled = false
	hframes = appearance.columns
	vframes = appearance.rows
	var rate := appearance.swim_fps if swimming else appearance.walk_fps
	# A gentle continuous tread when stationary in water; no idle foot shuffling.
	if swimming or moving: clock += delta * (rate if moving else 2.5)
	else: clock = 0
	# Each appearance declares its authored stride order and neutral passing pose.
	var cycle := appearance.walk_cycle
	var column: int = int(clock) % hframes if swimming else (cycle[int(clock) % cycle.size()] if moving and not cycle.is_empty() else appearance.idle_column)
	# A single side row removes differences in generated left/right silhouettes.
	flip_h = facing == 2
	frame = (1 if facing == 2 else facing) * hframes + column
	# Keep the head anchored even when source-sheet padding varies by column.
	var offsets := appearance.swim_column_offsets if swimming else appearance.walk_column_offsets
	var correction: float = offsets[column] if column < offsets.size() else 0.0
	offset = Vector2(correction if flip_h else -correction, 0)
	scale = Vector2.ONE * appearance.frame_world_size / (atlas.get_width() / float(hframes))
	position = Vector2(0, -appearance.frame_world_size * ((appearance.water_anchor if swimming else appearance.feet_anchor) - 0.5))
	if crew.chop_visual > 0:
		var swing := sin((1.0-crew.chop_visual/0.48)*PI)
		rotation += swing*0.15*signf(crew.chop_direction.x)
		position += crew.chop_direction*swing*3.0
		facing = (2 if crew.chop_direction.x > 0 else 1) if absf(crew.chop_direction.x)>absf(crew.chop_direction.y) else (0 if crew.chop_direction.y>0 else 3)
		frame = (1 if facing==2 else facing)*hframes+appearance.idle_column
		flip_h = facing==2
	if swimming:
		# Continuous stroke phase avoids snapping at frame boundaries. Only the
		# visual moves: collision, movement and the water wake stay at the surface.
		position.y += sin(clock * TAU / hframes) * appearance.swim_bob_height
	if crew.access_motion == &"jump":
		position.y -= sin(crew.access_progress * PI) * 18.0
	elif crew.access_motion == &"climb":
		position.y -= sin(crew.access_progress * TAU * 2.0)
	elif crew.access_motion == &"surface":
		var rise: float = smoothstep(0.0, 1.0, crew.access_progress)
		position.y += (1.0 - rise) * 9.0
		self_modulate = Color(0.4, 0.67, 0.85, 0.25).lerp(Color.WHITE, rise)
	elif crew.access_motion == &"dunk":
		position.y += crew.access_progress * 10.0
		self_modulate = Color(0.4, 0.67, 0.85, 0.3)

# Punches articulate the original idle-frame arm; the head/body artwork and
# source-pixel scale never switch to a separately generated character.
var _punch_parts := false
var _punch_pose := 0.0
var _punch_source := Rect2()
var _punch_arm := Rect2()
var _punch_pivot := Vector2.ZERO
var _punch_angle := 0.0
var _punch_origin := Vector2.ZERO
var _punch_atlas: Texture2D

func _show_punch(appearance: CharacterAppearance) -> bool:
	if crew.chop_visual <= 0 or crew.chop_item != &"" or crew.health <= 0:
		return false
	facing = (2 if crew.chop_direction.x > 0 else 1) if absf(crew.chop_direction.x)>absf(crew.chop_direction.y) else (0 if crew.chop_direction.y>0 else 3)
	var progress := clampf(1.0-crew.chop_visual/0.48,0,1)
	texture=appearance.walk_atlas
	region_enabled=false
	hframes=appearance.columns
	vframes=appearance.rows
	frame=(1 if facing==2 else facing)*hframes+appearance.idle_column
	flip_h=facing==2
	var correction := appearance.walk_column_offsets[appearance.idle_column] if appearance.idle_column<appearance.walk_column_offsets.size() else 0.0
	offset=Vector2(correction if flip_h else -correction,0)
	var cell := texture.get_size()/Vector2(hframes,vframes)
	scale=Vector2.ONE*appearance.frame_world_size/cell.x
	position=Vector2(0,-appearance.frame_world_size*(appearance.feet_anchor-0.5))
	rotation=0
	swimming=false
	moving=false
	# First and last poses are the actual idle frame, including its registration.
	if progress<0.14 or progress>0.88: return true
	if facing>=appearance.punch_arm_regions.size() or facing>=appearance.punch_arm_pivots.size() or facing>=appearance.punch_arm_angles.size(): return true
	_punch_pose = smoothstep(0.14,0.42,progress) if progress<0.42 else 1.0-smoothstep(0.58,0.88,progress)
	_punch_source=Rect2(Vector2(appearance.idle_column,1 if facing==2 else facing)*cell,cell)
	_punch_origin=-cell*0.5+Vector2(-correction,0)
	_punch_arm=appearance.punch_arm_regions[facing]
	_punch_pivot=appearance.punch_arm_pivots[facing]
	_punch_angle=appearance.punch_arm_angles[facing]*_punch_pose
	_punch_atlas=texture
	texture=null
	_punch_parts=true
	queue_redraw()
	return true

func _draw() -> void:
	if not _punch_parts: return
	var mirror := Vector2(-1,1) if flip_h else Vector2.ONE
	draw_set_transform(Vector2.ZERO,0,mirror)
	var arm := _punch_arm
	var size := _punch_source.size
	# Retain every original pixel outside the moving sleeve/hand rectangle.
	for part in [Rect2(0,0,size.x,arm.position.y),Rect2(0,arm.end.y,size.x,size.y-arm.end.y),Rect2(0,arm.position.y,arm.position.x,arm.size.y),Rect2(arm.end.x,arm.position.y,size.x-arm.end.x,arm.size.y)]:
		draw_texture_rect_region(_punch_atlas,Rect2(_punch_origin+part.position,part.size),Rect2(_punch_source.position+part.position,part.size))
	# The torso continues underneath the sleeve. Reuse adjacent tunic pixels at
	# 1:1 source scale so articulation reveals cloth rather than a rectangular hole.
	var cloth := Rect2(96,arm.position.y,24,arm.size.y) if facing in [1,2] else Rect2(92 if facing==0 else 125,arm.position.y,20,arm.size.y)
	var cloth_position := Vector2(119 if facing in [1,2] else (73 if facing==0 else 149),arm.position.y)
	draw_texture_rect_region(_punch_atlas,Rect2(_punch_origin+cloth_position,cloth.size),Rect2(_punch_source.position+cloth.position,cloth.size))
	# Rotate the authored sleeve and fist around its shoulder, not an added shape.
	var shoulder_turn := (Vector2(-32,0) if facing in [1,2] else (Vector2(10,12) if facing==0 else Vector2(0,-12)))*_punch_pose
	draw_set_transform((_punch_origin+_punch_pivot+shoulder_turn)*mirror,_punch_angle*mirror.x,mirror)
	draw_texture_rect_region(_punch_atlas,Rect2(arm.position-_punch_pivot,arm.size),Rect2(_punch_source.position+arm.position,arm.size))

func _show_action(appearance: CharacterAppearance) -> bool:
	var phase: StringName = crew.access_motion
	if phase not in [&"jump", &"dunk", &"climb"] or appearance.action_atlas == null:
		return false
	var frames := appearance.climb_frames if phase == &"climb" else appearance.jump_frames
	if frames.is_empty(): return false
	var t: float = crew.access_progress
	var index: int
	if phase == &"climb": index = int(t * frames.size() * 2.0) % frames.size()
	elif phase == &"dunk": index = frames.size() - 1
	else: index = mini(int(t * frames.size()), frames.size() - 1)
	var source: int = frames[index]
	if source < 0 or source >= appearance.action_regions.size() or source >= appearance.action_anchors.size():
		return false
	texture = appearance.action_atlas
	hframes = 1
	vframes = 1
	frame = 0
	region_enabled = true
	region_filter_clip_enabled = true
	region_rect = appearance.action_regions[source]
	offset = region_rect.size * 0.5 - (appearance.action_anchors[source] - region_rect.position)
	scale = Vector2.ONE * appearance.action_pixel_scale
	flip_h = false
	facing = 3 if phase == &"climb" else 1
	swimming = false
	moving = true
	position = Vector2.ZERO
	if phase == &"jump":
		var flight := clampf((t - 0.15) / 0.85, 0, 1)
		position.y -= sin(flight * PI) * 22.0
	elif phase == &"climb":
		position.y -= sin(t * TAU * 2.0)
	else:
		# The tucked body sinks into the sea before the swimming silhouette rises.
		position.y += smoothstep(0, 1, t) * 14.0
		scale *= lerpf(1.0, 0.9, t)
		self_modulate = Color.WHITE.lerp(Color(0.35, 0.6, 0.82, 0.18), smoothstep(0, 0.8, t))
	return true
