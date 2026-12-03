class_name IslandGround
extends Node2D
## Painted island ground: one shallows ring and one land mesh shaded in the island-art palette.
const SHORE := preload("res://shaders/island_shore.gdshader")
var polygon_count := 0
var clearing_polygon := PackedVector2Array()
var path_polygon := PackedVector2Array()
var trails: Array[PackedVector2Array] = []
var coast_points := PackedVector2Array()
var terrain_seed := 1
var biome_index := 0
var habitat_tint := Color.WHITE
var details_built := false
var cover: IslandGroundCover
var decor: IslandDecor
var scene_path := ""
var decoration_ms := 0.0
var ground_cache: IslandGroundCache

func ring(points: PackedVector2Array, distance: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points: result.append(point.normalized()*maxf(1.0,point.length()+distance))
	return result

const LAND := preload("res://shaders/island_land.gdshader")
const TRAIL := preload("res://shaders/island_trail.gdshader")
## Inland distances (world px) of the rings that carry the beach-distance field.
const LAND_RINGS := [0.0, 40.0, 100.0, 170.0, 260.0, 400.0, 620.0, 900.0]
## Per habitat: dark blotches, light blotches, flowers, rocks, beach width.
const MEADOWS := [
	[0.40, 0.16, 0.05, 0.0, 140.0],
	[0.26, 0.24, 0.22, 0.0, 150.0],
	[0.20, 0.30, 0.07, 0.0, 190.0],
	[0.42, 0.14, 0.04, 0.12, 140.0],
	[0.30, 0.22, 0.12, 0.16, 165.0],
]
var land: MeshInstance2D
var clearing_radius := Vector2.ZERO
var arena_half := Vector2.ZERO
var beach_width := 150.0
## Clearing shape (mirrored in island_land / island_trail shaders): per-side radii
## for +x/+y and -x/-y, and two outward-only harmonics (amp2, phase2, amp3, phase3).
const CLEARING_CORE := 1.34
const CLEARING_EXPONENT := 3.2
var clearing_pos := Vector2.ZERO
var clearing_neg := Vector2.ZERO
var clearing_wobble := Vector4.ZERO

## Shape norm: < 1 inside the clearing's solid core.
func clearing_norm(point: Vector2) -> float:
	if point.length() < 1.0: return 0.0
	var radius := Vector2(clearing_pos.x if point.x >= 0 else clearing_neg.x, clearing_pos.y if point.y >= 0 else clearing_neg.y)
	var u := (point/radius).abs()
	var n := pow(pow(u.x,CLEARING_EXPONENT)+pow(u.y,CLEARING_EXPONENT),1.0/CLEARING_EXPONENT)
	var angle := point.angle()
	var grow := 1.0+clearing_wobble.x*(0.5+0.5*sin(2.0*angle+clearing_wobble.y))+clearing_wobble.z*(0.5+0.5*sin(3.0*angle+clearing_wobble.w))
	return n/grow

## Island-local point on the core's edge in a direction.
func clearing_edge(angle: float) -> Vector2:
	var direction := Vector2.from_angle(angle)
	return direction/clearing_norm(direction*100.0)*100.0

func _set_clearing_uniforms(paint: ShaderMaterial) -> void:
	paint.set_shader_parameter("clearing_pos",clearing_pos)
	paint.set_shader_parameter("clearing_neg",clearing_neg)
	paint.set_shader_parameter("clearing_wobble",clearing_wobble)
	paint.set_shader_parameter("clearing_exponent",CLEARING_EXPONENT)

func build(coast: PackedVector2Array, seed_value: int, clearing: bool, half := Vector2(560,460), scene := "") -> void:
	coast_points = coast
	terrain_seed = seed_value
	scene_path = scene
	biome_index = IslandHabitat.biome(seed_value)
	habitat_tint = IslandHabitat.tint(seed_value) if clearing else Color.WHITE
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var shift := Vector2(rng.randf_range(0,2400),rng.randf_range(0,2400)).snapped(Vector2(3,3))
	# One narrow mesh shades just the water margin, not the entire island rectangle.
	var shallows := Polygon2D.new()
	shallows.polygon = coast+ring(coast,420)
	var colors := PackedColorArray()
	for i in coast.size(): colors.append(Color(0,0,0,1))
	for i in coast.size(): colors.append(Color(1,0,0,1))
	shallows.vertex_colors = colors
	var faces: Array[PackedInt32Array] = []
	for i in coast.size():
		var j := (i+1)%coast.size()
		faces.append(PackedInt32Array([i,j,j+coast.size(),i+coast.size()]))
	shallows.polygons = faces
	var water := ShaderMaterial.new()
	water.shader = SHORE
	shallows.material = water
	add_child(shallows)
	polygon_count += 1
	if clearing:
		# Soft, lopsided clearing. Every term only grows the shape outward from a
		# core that already covers the rectangular physics arena (corner norm ~0.93).
		arena_half = half
		clearing_radius = half*CLEARING_CORE+Vector2(20,20)
		clearing_pos = clearing_radius*Vector2(rng.randf_range(1.0,1.16),rng.randf_range(1.0,1.16))
		clearing_neg = clearing_radius*Vector2(rng.randf_range(1.0,1.16),rng.randf_range(1.0,1.16))
		clearing_wobble = Vector4(rng.randf_range(0.04,0.11),rng.randf_range(0,TAU),rng.randf_range(0.03,0.08),rng.randf_range(0,TAU))
		var court := PackedVector2Array()
		for i in 96: court.append(clearing_edge(TAU*i/96.0).snapped(Vector2(3,3)))
		clearing_polygon = court
	land = _land_mesh(coast)
	var paint := ShaderMaterial.new()
	paint.shader = LAND
	var look: Array = MEADOWS[biome_index] if clearing else [0.34, 0.2, 0.08, 0.0, 150.0]
	paint.set_shader_parameter("offset",shift)
	paint.set_shader_parameter("dark_amount",look[0])
	paint.set_shader_parameter("light_amount",look[1])
	paint.set_shader_parameter("flower_density",look[2])
	paint.set_shader_parameter("rock_amount",look[3])
	beach_width = look[4]
	paint.set_shader_parameter("beach_width",look[4])
	if biome_index == 1: paint.set_shader_parameter("flower_c",Color("e8c27a"))
	paint.set_shader_parameter("has_clearing",clearing)
	if clearing:
		_set_clearing_uniforms(paint)
		var style := IslandHabitat.floor_style(scene)
		paint.set_shader_parameter("floor_mode",style.mode)
		for key in ["base","patch","dark","speck","line","moss","light"]:
			if style.has(key): paint.set_shader_parameter("floor_"+key,Color(style[key]))
		paint.set_shader_parameter("floor_has_light",style.has("light"))
		paint.set_shader_parameter("floor_moss_amount",style.get("moss_amount",0.0))
		paint.set_shader_parameter("floor_flowers",style.get("flowers",0.0))
	land.material = paint
	add_child(land)
	polygon_count += 1


## Concentric rings from the coast inward; vertex red = inland distance / 1000.
func _land_mesh(coast: PackedVector2Array) -> MeshInstance2D:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var count := coast.size()
	for inset in LAND_RINGS:
		for point in coast:
			var length := point.length()
			var inner := maxf(length-inset,length*0.08)
			points.append(point.normalized()*inner)
			colors.append(Color((length-inner)/1000.0,0,0,1))
	points.append(Vector2.ZERO)
	colors.append(Color(1.0,0,0,1))
	var faces: Array[PackedInt32Array] = []
	for r in LAND_RINGS.size()-1:
		for i in count:
			var j := (i+1)%count
			faces.append(PackedInt32Array([r*count+i,r*count+j,(r+1)*count+j,(r+1)*count+i]))
	var last := (LAND_RINGS.size()-1)*count
	for i in count:
		faces.append(PackedInt32Array([last+i,last+(i+1)%count,points.size()-1]))
	var indices := PackedInt32Array()
	# Persistent mesh buffers survive moving the static ground into/out of the
	# cache viewport. Transient Polygon2D buffers were invalidly reused by WebGL.
	for face in faces:
		var outline := PackedVector2Array()
		for index in face: outline.append(points[index])
		for index in Geometry2D.triangulate_polygon(outline): indices.append(face[index])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mesh := MeshInstance2D.new()
	mesh.name = "Land"
	mesh.mesh = surface
	return mesh


func add_habitat(plants: Array[Dictionary]) -> void:
	if details_built: return
	details_built = true
	var started := Time.get_ticks_usec()
	trails = IslandHabitat.trails(coast_points,plants,terrain_seed)
	# Insert routes below the clearing, so branches meet without overlapping seams.
	for trail in trails:
		var line := Line2D.new()
		line.points = trail
		line.width = 54
		line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.round_precision = 3
		var paint := ShaderMaterial.new()
		paint.shader = TRAIL
		paint.set_shader_parameter("offset",land.material.get_shader_parameter("offset"))
		if clearing_radius != Vector2.ZERO: _set_clearing_uniforms(paint)
		else:
			paint.set_shader_parameter("clearing_pos",Vector2(1,1))
			paint.set_shader_parameter("clearing_neg",Vector2(1,1))
		line.material = paint
		add_child(line)
	if not trails.is_empty(): path_polygon = trails[0]
	cover = IslandGroundCover.new()
	cover.name = "GroundCover"
	add_child(cover)
	cover.build(coast_points,clearing_polygon,trails,terrain_seed)
	if not clearing_polygon.is_empty():
		decor = IslandDecor.new()
		decor.name = "Decor"
		add_child(decor)
		var island := get_parent() as WorldIsland
		decor.build(self,plants,island.dock_offset if island != null else Vector2.INF)
	decoration_ms = (Time.get_ticks_usec()-started)/1000.0
	var static_layers: Array[Node2D] = [land]
	for child in get_children():
		if child is Line2D: static_layers.append(child)
	var bounds := Rect2(coast_points[0], Vector2.ZERO)
	for point in coast_points: bounds = bounds.expand(point)
	ground_cache = IslandGroundCache.new()
	ground_cache.name = "GroundCache"
	add_child(ground_cache)
	# The cache replaces ground/path layers below plants and set dressing.
	move_child(ground_cache, get_children().find(land) + 1)
	ground_cache.configure(static_layers, bounds.grow(2.5))
