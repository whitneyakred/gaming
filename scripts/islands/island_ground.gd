class_name IslandGround
extends Node2D
## Static layered polygons share one terrain atlas. No per-frame rebuilds or tiles.
const ATLAS := preload("res://assets/terrain/island_materials.png")
const GROUND := preload("res://shaders/island_ground.gdshader")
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
var decoration_ms := 0.0
var _court: Polygon2D

func ring(points: PackedVector2Array, distance: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points: result.append(point.normalized()*maxf(1.0,point.length()+distance))
	return result

func fill(points: PackedVector2Array, color: Color, type: int = -1, shift := Vector2.ZERO) -> Polygon2D:
	var surface := Polygon2D.new()
	surface.polygon = points
	surface.color = color
	surface.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if type >= 0:
		var paint := ShaderMaterial.new()
		paint.shader = GROUND
		paint.set_shader_parameter("atlas",ATLAS)
		paint.set_shader_parameter("quadrant",Vector2(type%2,type/2))
		paint.set_shader_parameter("offset",shift)
		paint.set_shader_parameter("tone",color.r)
		paint.set_shader_parameter("palette",Vector3(habitat_tint.r,habitat_tint.g,habitat_tint.b) if type == 0 else Vector3.ONE)
		surface.material = paint
	add_child(surface)
	polygon_count += 1
	return surface

func edge(points: PackedVector2Array, width: float, color: Color) -> void:
	var line := Line2D.new()
	line.points = points
	line.closed = true
	line.width = width
	line.default_color = color
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.round_precision = 2
	add_child(line)

func blob(center: Vector2, radius: Vector2, phase: float, count: int = 32) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count:
		var angle := TAU*i/count
		points.append((center+Vector2.from_angle(angle)*radius*(1.0+sin(angle*5.0+phase)*0.04+sin(angle*9.0+phase)*0.015)).snapped(Vector2(3,3)))
	return points

func build(coast: PackedVector2Array, seed_value: int, clearing: bool, half := Vector2(560,460)) -> void:
	coast_points = coast
	terrain_seed = seed_value
	biome_index = IslandHabitat.biome(seed_value)
	habitat_tint = IslandHabitat.tint(seed_value) if clearing else Color.WHITE
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var shift := Vector2(rng.randf_range(0,2400),rng.randf_range(0,2400))
	# One narrow mesh shades just the water margin, not the entire island rectangle.
	var shallows := Polygon2D.new()
	shallows.polygon = coast+ring(coast,190)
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
	fill(coast,Color.WHITE,1,shift)
	edge(ring(coast,-3),3,Color("f4e4c9"))
	var grass := ring(coast,-130.0)
	for i in grass.size(): grass[i] += grass[i].normalized()*sin(i*0.61+seed_value)*20.0
	fill(ring(grass,15),Color("bda17f"))
	fill(ring(grass,5),Color("586d4b"))
	fill(grass,Color.WHITE,0,shift)
	edge(grass,3,Color("9cad78"))
	# Irregular overlapping meadows and moss islands break up the flat green fill.
	for patch in 16:
		var angle := rng.randf_range(0,TAU)
		var center := Vector2.from_angle(angle)*rng.randf_range(650,1550)
		var points := blob(center,Vector2(rng.randf_range(120,330),rng.randf_range(90,250)),rng.randf_range(0,TAU),24)
		var inside := true
		for point in points:
			if not Geometry2D.is_point_in_polygon(point,grass):
				inside = false
				break
		if not inside: continue
		var rock := patch % 6 == 0
		var tone := rng.randf_range(0.82,1.13)
		fill(points,Color(tone,tone,tone),2 if rock else 0,shift+center*0.4)
	if clearing:
		# Organic superellipse: guarantee the rectangular physics arena fits inside it.
		var court := PackedVector2Array()
		var radius := half*1.18+Vector2(25,25)
		var phase := rng.randf_range(0,TAU)
		for i in 64:
			var angle := TAU*i/64.0
			var direction := Vector2.from_angle(angle)
			var point := Vector2(signf(direction.x)*pow(absf(direction.x),0.35),signf(direction.y)*pow(absf(direction.y),0.35))*radius
			point *= 1.0+sin(angle*5+phase)*0.025+sin(angle*9+phase)*0.012
			court.append(point.snapped(Vector2(3,3)))
		clearing_polygon = court
		edge(court,10,Color("758060"))
		_court = fill(court,Color(0.96,0.96,0.96),3,shift)
		var paint := _court.material as ShaderMaterial
		paint.set_shader_parameter("meadow_blend",0.32 if biome_index in [0,3] else 0.18)


func add_habitat(plants: Array[Dictionary]) -> void:
	if details_built: return
	details_built = true
	var started := Time.get_ticks_usec()
	trails = IslandHabitat.trails(coast_points,plants,terrain_seed)
	# Insert routes below the clearing, so branches meet without overlapping seams.
	for trail in trails:
		var line := Line2D.new()
		line.points = trail
		line.width = 58
		line.default_color = Color("a0926e")
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.round_precision = 3
		add_child(line)
		move_child(line,_court.get_index())
		var path := line.duplicate() as Line2D
		path.width = 46
		path.default_color = Color.WHITE
		path.material = _court.material.duplicate()
		path.material.set_shader_parameter("meadow_blend",0.08)
		add_child(path)
		move_child(path,_court.get_index())
	if not trails.is_empty(): path_polygon = trails[0]
	# Quiet scenic endpoints make the branching paths lead somewhere distinct.
	var props: Array[String] = [
		"tiki_island/4_props/ruin_fallen_blocks.png",
		"parrot_point_island/5_props/hibiscus_bush.png",
		"treasure_island/2_props/driftwood_planks.png",
		"tiki_island/4_props/stone_head.png",
		"crab_cove_island/4_props/tide_rock_1.png"]
	for trail in trails:
		var at := trail[-1] + Vector2(0,-50)
		if Geometry2D.is_point_in_polygon(at,coast_points):
			var landmark := MinigameArt.sprite(self,props[biome_index],at)
			landmark.name = "ScenicLandmark"
			landmark.scale = Vector2.ONE*1.6
	cover = IslandGroundCover.new()
	cover.name = "GroundCover"
	add_child(cover)
	cover.build(coast_points,clearing_polygon,trails,terrain_seed)
	decoration_ms = (Time.get_ticks_usec()-started)/1000.0
