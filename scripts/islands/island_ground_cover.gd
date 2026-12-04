class_name IslandGroundCover
extends MultiMeshInstance2D
## One instanced draw per island, no per-blade nodes, physics, or network updates.
const ATLAS := preload("res://assets/terrain/ground_cover.png")
const WIND := preload("res://shaders/ground_cover.gdshader")
var locations := PackedVector2Array()
var motes: MultiMeshInstance2D
func _ready() -> void:
	GameWindow.preferences_changed.connect(update_motion)
func update_motion() -> void:
	var amount := 0.0 if GameWindow.preferences.get("reduced_motion",false) else 1.0
	if material: material.set_shader_parameter("wind_strength",amount)
	if is_instance_valid(motes):
		motes.visible = amount > 0

func build(coast: PackedVector2Array, court: PackedVector2Array, trails: Array[PackedVector2Array], seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 381703
	var habitat := IslandHabitat.biome(seed_value)
	var target_count: int = [650,480,290,570,420][habitat]
	locations.clear()
	# Random continuous positions plus broad noise patches avoid rows and uniform density.
	var density := FastNoiseLite.new()
	density.seed = seed_value
	density.frequency = 0.0025
	density.fractal_octaves = 2
	var occupied := {}
	var sprites: Array[Dictionary] = []
	for attempt in 8000:
		if sprites.size() >= target_count: break
		var point := Vector2(rng.randf_range(-2400,2400),rng.randf_range(-2400,2400)).snapped(Vector2(3,3))
		var richness := smoothstep(-0.35,0.35,density.get_noise_2dv(point))
		if rng.randf() > 0.03+0.85*richness*richness: continue
		if not Geometry2D.is_point_in_polygon(point+point.normalized()*145,coast): continue
		# Also test the point itself: is_point_in_polygon can miscount when its ray
		# passes exactly through a (3px-snapped) coast vertex, as on rough v3 coasts.
		if not Geometry2D.is_point_in_polygon(point,coast): continue
		if Geometry2D.is_point_in_polygon(point,court): continue
		if IslandHabitat.trail_distance(point,trails)<62: continue
		var cell := Vector2i((point/48.0).floor())
		var crowded := false
		for y in range(cell.y-1,cell.y+2):
			for x in range(cell.x-1,cell.x+2):
				for other: Vector2 in occupied.get(Vector2i(x,y),[]):
					if point.distance_squared_to(other)<48.0*48.0: crowded = true
		if crowded: continue
		if not occupied.has(cell): occupied[cell] = []
		occupied[cell].append(point)
		var kind: int = IslandHabitat.COVER[habitat][rng.randi_range(0,4)]
		sprites.append({"point":point,"kind":kind,"size":rng.randf_range(44,94),"phase":rng.randf(),"tone":rng.randf_range(0.88,1.08)})
		locations.append(point)
	sprites.sort_custom(func(a: Dictionary,b: Dictionary)->bool: return a.point.y<b.point.y)
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_2D
	instances.use_colors = true
	instances.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	instances.mesh = quad
	instances.instance_count = sprites.size()
	for i in sprites.size():
		var entry: Dictionary = sprites[i]
		var size: float = entry.size
		# Independent presentation variation leaves the seeded placement stream intact.
		if entry.kind == 5:
			entry.kind = [5,8,9,10][i % 4]
			size *= [0.75,0.55,0.45,0.35][i % 4]
			size = minf(size,[42.0,28.0,26.0,22.0][i % 4])
		instances.set_instance_transform_2d(i,Transform2D(Vector2(-size if entry.kind >= 8 and i%2 == 0 else size,0),Vector2(0,size),entry.point-Vector2(0,size*0.3)))
		instances.set_instance_color(i,Color(entry.tone,entry.tone,entry.tone,1))
		instances.set_instance_custom_data(i,Color(entry.kind,entry.phase,0,0))
	multimesh = instances
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var paint := ShaderMaterial.new()
	paint.shader = WIND
	paint.set_shader_parameter("cover_atlas",ATLAS)
	paint.set_shader_parameter("rock_atlas",PixelItemIcons.ATLAS)
	for i in 3:
		var region := PixelItemIcons.texture(29+i).region
		var atlas_size := PixelItemIcons.ATLAS.get_size()
		paint.set_shader_parameter(["rock_region_a","rock_region_b","rock_region_c"][i],Vector4(region.position.x/atlas_size.x,region.position.y/atlas_size.y,region.size.x/atlas_size.x,region.size.y/atlas_size.y))
	material = paint
	# A few local pollen/firefly pixels give the understory movement without particles.
	motes = MultiMeshInstance2D.new()
	var sparks := MultiMesh.new()
	sparks.transform_format = MultiMesh.TRANSFORM_2D
	sparks.use_colors = true
	sparks.use_custom_data = true
	sparks.mesh = quad
	sparks.instance_count = mini(18,locations.size())
	for i in sparks.instance_count:
		var point := locations[i*locations.size()/sparks.instance_count]
		sparks.set_instance_transform_2d(i,Transform2D(Vector2(3,0),Vector2(0,3),point-Vector2(0,20)))
		var color := Color("c6d995") if habitat in [0,3] else Color("e8cba7")
		color.a = 0.6
		sparks.set_instance_color(i,color)
		sparks.set_instance_custom_data(i,Color(rng.randf(),0,0,0))
	motes.multimesh = sparks
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://shaders/island_motes.gdshader")
	motes.material = glow
	add_child(motes)
	update_motion()
